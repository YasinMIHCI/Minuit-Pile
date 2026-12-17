class_name SaveManager
extends Node
## Lit et écrit la sauvegarde (singleton « Save »), dans user://save.json.
## On n'y garde que ce qui survit à la boucle : souvenirs, numéro de boucle, réglages.
## Il n'y a pas de sauvegarde au milieu d'une boucle : en relançant le jeu,
## on reprend au début de la boucle avec tous ses souvenirs.

const SAVE_VERSION: int = 1
const DEFAULT_PATH: String = "user://save.json"
## La sauvegarde précédente, gardée à côté : si le jeu (ou le PC) s'arrête pendant l'écriture,
## ou si le fichier est abîmé, on la relit à sa place.
const BACKUP_SUFFIX: String = ".bak"
const TEMP_SUFFIX: String = ".tmp"

## Émis quand une fin est vue (les succès s'y branchent).
signal ending_recorded(ending_id: StringName)

var save_path: String = DEFAULT_PATH
## Les fins déjà vues (pour le menu des fins). Survivent à la boucle, comme les souvenirs.
var endings_seen: Array[String] = []


func _ready() -> void:
	migrate_old_user_dir()
	load_game()
	Memory.memory_learned.connect(_on_memory_learned)
	Loop.loop_started.connect(_on_loop_started)
	Settings.changed.connect(save_game)


## Le jeu range ses fichiers dans son propre dossier (%APPDATA%/MinuitPile) depuis la version 0.9.
## Avant, Godot les rangeait dans %APPDATA%/Godot/app_userdata/Minuit Pile : on y reprend la
## sauvegarde du joueur, une seule fois (si le nouveau dossier n'en a pas encore).
func migrate_old_user_dir() -> bool:
	if FileAccess.file_exists(DEFAULT_PATH):
		return false
	var old_dir := OS.get_data_dir().path_join("Godot/app_userdata").path_join(str(ProjectSettings.get_setting("application/config/name")))
	var old_save := old_dir.path_join("save.json")
	if old_dir == OS.get_user_data_dir() or not FileAccess.file_exists(old_save):
		return false
	return DirAccess.copy_absolute(old_save, ProjectSettings.globalize_path(DEFAULT_PATH)) == OK


## Écrit la sauvegarde. Renvoie false en cas d'erreur.
func save_game() -> bool:
	return write_file(save_path, build_data(Memory, Loop, Settings))


## Relit la sauvegarde si elle existe. Renvoie false s'il n'y en a pas (ou si elle est illisible).
func load_game() -> bool:
	var data := read_file(save_path)
	if data.is_empty():
		return false
	apply_data(data, Memory, Loop, Settings)
	return true


## Efface la sauvegarde et repart de zéro : plus aucun souvenir, boucle n°1.
func delete_save() -> void:
	for path: String in [save_path, save_path + BACKUP_SUFFIX, save_path + TEMP_SUFFIX]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	Memory.forget_all()
	endings_seen.clear()
	Loop.loop_number = 1


## Rassemble les données à sauvegarder.
func build_data(memory: MemoryStore, loop: LoopManager, settings: GameSettings) -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"loop_number": loop.loop_number,
		"memories": memory.to_save_data(),
		"settings": settings.to_dict(),
		"endings_seen": endings_seen.duplicate(),
		"achievements": Achievements.unlocked_ids.duplicate(),
	}


## Remet les données lues dans les systèmes.
func apply_data(data: Dictionary, memory: MemoryStore, loop: LoopManager, settings: GameSettings) -> void:
	var memories: Variant = data.get("memories", [])
	if memories is Array:
		memory.load_save_data(memories as Array)
	var loop_number: Variant = data.get("loop_number", 1)
	if loop_number is float or loop_number is int:
		loop.loop_number = maxi(1, int(loop_number))
	var saved_settings: Variant = data.get("settings", {})
	if saved_settings is Dictionary:
		settings.from_dict(saved_settings as Dictionary)
	if data.has("achievements"):
		Achievements.load_save_data(data["achievements"])
	endings_seen.clear()
	var saved_endings: Variant = data.get("endings_seen", [])
	if saved_endings is Array:
		for entry: Variant in saved_endings as Array:
			if entry is String and not endings_seen.has(entry as String):
				endings_seen.append(entry as String)


## Écrit sans risque : d'abord dans un fichier à côté, puis l'ancienne sauvegarde devient la
## copie de secours et le nouveau fichier prend sa place.
static func write_file(path: String, data: Dictionary) -> bool:
	var temp_path := path + TEMP_SUFFIX
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		push_error("Sauvegarde impossible (%s) : %s" % [path, error_string(FileAccess.get_open_error())])
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if file.get_error() != OK and file.get_error() != ERR_FILE_EOF:
		push_error("Sauvegarde incomplète (%s)" % path)
		return false
	var absolute := ProjectSettings.globalize_path(path)
	var backup := absolute + BACKUP_SUFFIX
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(backup):
			DirAccess.remove_absolute(backup)
		DirAccess.rename_absolute(absolute, backup)
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(temp_path), absolute) != OK:
		push_error("Sauvegarde impossible à mettre en place (%s)" % path)
		return false
	return true


## Lit un fichier de sauvegarde ; s'il manque ou s'il est abîmé, sa copie de secours.
## Renvoie un dictionnaire vide si rien n'est lisible.
static func read_file(path: String) -> Dictionary:
	for candidate: String in [path, path + BACKUP_SUFFIX]:
		if not FileAccess.file_exists(candidate):
			continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(candidate)) == OK and json.data is Dictionary:
			if candidate != path:
				push_warning("Sauvegarde abîmée : on reprend la copie de secours (%s)" % candidate)
			return json.data as Dictionary
		push_warning("Sauvegarde illisible, ignorée : %s" % candidate)
	return {}


## Note une fin vue, et sauvegarde.
func record_ending(ending_id: StringName) -> void:
	if not endings_seen.has(String(ending_id)):
		endings_seen.append(String(ending_id))
	save_game()
	ending_recorded.emit(ending_id)


func _on_memory_learned(_memory_id: StringName) -> void:
	save_game()


func _on_loop_started(_loop_number: int) -> void:
	save_game()
