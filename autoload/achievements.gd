class_name AchievementTracker
extends Node
## Les succès (singleton « Achievements »). Ils se débloquent d'eux-mêmes en suivant la partie
## (fins vues, boucles, souvenirs), sont gardés dans la sauvegarde (comme les fins vues, ils
## survivent à la boucle et à une nouvelle partie) et envoyés à Steam s'il est là (SteamBridge).
## Les noms et descriptions à saisir dans Steamworks : docs/steam/succes.md.

signal unlocked(api_name: String)

## Une fin vue → son succès (nom d'API Steam).
const ENDING_PREFIX: String = "ENDING_"
const FIRST_REWIND: String = "FIRST_REWIND"
const LOOP_20: String = "LOOP_20"
const SECRET_PASSAGES: String = "SECRET_PASSAGES"
const VICTOR_REMEMBERS: String = "VICTOR_REMEMBERS"
const HALF_MEMORIES: String = "HALF_MEMORIES"
const ALL_ENDINGS: String = "ALL_ENDINGS"
## Les souvenirs des deux passages secrets.
const PASSAGE_MEMORIES: Array[StringName] = [&"passage_library_study", &"passage_cellar_office"]
const VICTOR_MEMORY: StringName = &"photographer_remembers"
## La fin « taxi » (refuser l'invitation) ne compte pas pour « toutes les fins ».
const SIDE_ENDINGS: Array[StringName] = [&"taxi"]

## Les succès débloqués (noms d'API).
var unlocked_ids: Array[String] = []
var steam := SteamBridge.new()


## Tous les succès du jeu (noms d'API), dans l'ordre de Steamworks.
static func get_all_ids() -> Array[String]:
	var ids: Array[String] = []
	for ending_id: StringName in EndingRules.ENDINGS:
		ids.append(ending_api_name(ending_id))
	ids.append_array([FIRST_REWIND, LOOP_20, SECRET_PASSAGES, VICTOR_REMEMBERS, HALF_MEMORIES, ALL_ENDINGS])
	return ids


static func ending_api_name(ending_id: StringName) -> String:
	return ENDING_PREFIX + String(ending_id).to_upper()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not Debug.scripted_run and not _running_tests():
		steam.start()
	Memory.memory_learned.connect(func(_id: StringName) -> void: check_all())
	Loop.loop_started.connect(func(_number: int) -> void: check_all())
	Save.ending_recorded.connect(func(_id: StringName) -> void: check_all())
	# Une sauvegarde d'avant les succès : on rattrape ce qui est déjà fait ; et on renvoie à Steam
	# ce qui a été débloqué sans lui (jeu lancé hors de Steam).
	check_all()
	for api_name: String in unlocked_ids:
		steam.set_achievement(api_name)
	steam.store()


func _process(_delta: float) -> void:
	steam.poll()


func is_unlocked(api_name: String) -> bool:
	return unlocked_ids.has(api_name)


## Débloque un succès (une seule fois). Renvoie vrai s'il vient d'être débloqué.
func unlock(api_name: String) -> bool:
	if unlocked_ids.has(api_name) or not get_all_ids().has(api_name):
		return false
	unlocked_ids.append(api_name)
	steam.set_achievement(api_name)
	steam.store()
	unlocked.emit(api_name)
	return true


## Regarde où en est le joueur et débloque ce qui est mérité.
func check_all() -> void:
	var gained := false
	var real_endings := 0
	for ending_id: StringName in EndingRules.ENDINGS:
		if Save.endings_seen.has(String(ending_id)):
			gained = unlock(ending_api_name(ending_id)) or gained
			if not SIDE_ENDINGS.has(ending_id):
				real_endings += 1
	if real_endings >= EndingRules.ENDINGS.size() - SIDE_ENDINGS.size():
		gained = unlock(ALL_ENDINGS) or gained
	if Loop.loop_number >= 2:
		gained = unlock(FIRST_REWIND) or gained
	if Loop.loop_number >= 20:
		gained = unlock(LOOP_20) or gained
	if PASSAGE_MEMORIES.all(func(id: StringName) -> bool: return Memory.knows(id)):
		gained = unlock(SECRET_PASSAGES) or gained
	if Memory.knows(VICTOR_MEMORY):
		gained = unlock(VICTOR_REMEMBERS) or gained
	if get_memory_share() >= 0.5:
		gained = unlock(HALF_MEMORIES) or gained
	if gained and is_inside_tree():
		Save.save_game()


## La part des souvenirs du jeu que le joueur connaît (0 à 1), sans ceux des tests.
static func get_memory_share() -> float:
	var total := 0
	var known := 0
	for memory_id: StringName in MemoryLibrary.get_all():
		if String(memory_id).begins_with("test_"):
			continue
		total += 1
		if Memory.knows(memory_id):
			known += 1
	return float(known) / float(total) if total > 0 else 0.0


## Remet les succès lus dans la sauvegarde.
func load_save_data(data: Variant) -> void:
	unlocked_ids.clear()
	if not data is Array:
		return
	for entry: Variant in data as Array:
		if entry is String and get_all_ids().has(entry as String) and not unlocked_ids.has(entry as String):
			unlocked_ids.append(entry as String)


func _running_tests() -> bool:
	return OS.get_cmdline_args().has("res://addons/gut/gut_cmdln.gd")
