class_name SaveManager
extends Node
## Lit et écrit la sauvegarde (singleton « Save »), dans user://save.json.
## On n'y garde que ce qui survit à la boucle : souvenirs, numéro de boucle, réglages.
## Il n'y a pas de sauvegarde au milieu d'une boucle : en relançant le jeu,
## on reprend au début de la boucle avec tous ses souvenirs.

const SAVE_VERSION: int = 1
const DEFAULT_PATH: String = "user://save.json"

var save_path: String = DEFAULT_PATH
## Les fins déjà vues (pour le menu des fins). Survivent à la boucle, comme les souvenirs.
var endings_seen: Array[String] = []


func _ready() -> void:
	load_game()
	Memory.memory_learned.connect(_on_memory_learned)
	Loop.loop_started.connect(_on_loop_started)
	Settings.changed.connect(save_game)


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
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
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
	endings_seen.clear()
	var saved_endings: Variant = data.get("endings_seen", [])
	if saved_endings is Array:
		for entry: Variant in saved_endings as Array:
			if entry is String and not endings_seen.has(entry as String):
				endings_seen.append(entry as String)


static func write_file(path: String, data: Dictionary) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Sauvegarde impossible (%s) : %s" % [path, error_string(FileAccess.get_open_error())])
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return true


## Lit un fichier de sauvegarde. Renvoie un dictionnaire vide s'il manque ou s'il est illisible.
static func read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary:
		return json.data as Dictionary
	push_warning("Sauvegarde illisible, ignorée : %s" % path)
	return {}


## Note une fin vue, et sauvegarde.
func record_ending(ending_id: StringName) -> void:
	if not endings_seen.has(String(ending_id)):
		endings_seen.append(String(ending_id))
	save_game()


func _on_memory_learned(_memory_id: StringName) -> void:
	save_game()


func _on_loop_started(_loop_number: int) -> void:
	save_game()
