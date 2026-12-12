extends GutTest
## Les fiches de souvenirs (étape 3.3) : chaque fiche est complète et traduite,
## chaque souvenir cité dans le jeu a sa fiche, et chaque fiche peut vraiment s'obtenir.
## Et la note manuscrite qui s'affiche quand on apprend un souvenir.

## Ce qui fait apprendre un souvenir, dans les scènes, ressources et dialogues.
const GRANT_PATTERNS: PackedStringArray = [
	"(?:memory_id|intro_memory) = &\"([a-z0-9_]+)\"",
	"learn\\(\"([a-z0-9_]+)\"\\)",
	"#memory=([a-z0-9_]+)",
]
## Les listes de souvenirs appris d'un coup (un document lu, ce qu'on voit à minuit,
## le carnet du début) : « memories = Array[StringName]([&"a", &"b"]) ».
## Les indices d'une déduction (clue_memories) ne s'apprennent pas : ils sont seulement cités.
const ARRAY_GRANT_PATTERN: String = "(?<![a-z_])(?!clue_)[a-z_]*memories = Array\\[StringName\\]\\(\\[([^\\]]*)\\]\\)"
const ARRAY_REFERENCE_PATTERN: String = "clue_memories = Array\\[StringName\\]\\(\\[([^\\]]*)\\]\\)"
## Ce qui cite un souvenir sans le faire apprendre.
const REFERENCE_PATTERNS: PackedStringArray = [
	"required_memory = &\"([a-z0-9_]+)\"",
	"true_name_memory = &\"([a-z0-9_]+)\"",
	"knows\\(\"([a-z0-9_]+)\"\\)",
	"~ topic_([a-z0-9_]+)",
]
const SCANNED_EXTENSIONS: PackedStringArray = ["tscn", "tres", "dialogue"]
## On ne lit pas les fiches elles-mêmes (leur memory_id ne fait rien apprendre).
const SKIPPED_DIRS: PackedStringArray = ["res://addons", "res://tests", "res://data/memories", "res://.godot"]
const HUD_SCENE: String = "res://ui/hud.tscn"

var _guard := GlobalStateGuard.new()


func before_each() -> void:
	_guard.capture()


func after_each() -> void:
	_guard.restore()


func test_every_memory_has_a_complete_translated_sheet() -> void:
	var defs := MemoryLibrary.get_all()
	assert_gt(defs.size(), 5, "les fiches sont chargées")
	for memory_id: StringName in defs:
		var def := defs[memory_id]
		assert_eq(def.resource_path.get_file().get_basename(), String(memory_id), "le fichier porte le nom du souvenir")
		for locale: String in ["fr", "en"]:
			TranslationServer.set_locale(locale)
			assert_ne(def.get_title(), def.title_key, "%s : titre traduit en %s" % [memory_id, locale])
			assert_ne(def.get_text(), def.text_key, "%s : texte traduit en %s" % [memory_id, locale])
		for character_id: StringName in def.characters:
			assert_not_null(CharacterLibrary.get_def(character_id), "%s : personnage %s inconnu" % [memory_id, character_id])
		if not def.room.is_empty():
			assert_ne(tr("ROOM_" + def.room.to_upper()), "ROOM_" + def.room.to_upper(), "%s : pièce %s traduite" % [memory_id, def.room])
		for mystery_id: StringName in def.resolves:
			var mystery := MemoryLibrary.get_def(mystery_id)
			assert_not_null(mystery, "%s résout un mystère inconnu : %s" % [memory_id, mystery_id])
			if mystery != null:
				assert_eq(mystery.category, MemoryDef.Category.MYSTERY, "%s ne résout que des mystères" % memory_id)


func test_every_cited_memory_has_a_sheet() -> void:
	var cited := _scan(GRANT_PATTERNS)
	cited.merge(_scan_arrays(ARRAY_GRANT_PATTERN))
	cited.merge(_scan_arrays(ARRAY_REFERENCE_PATTERN))
	cited.merge(_scan(REFERENCE_PATTERNS))
	assert_gt(cited.size(), 5, "le jeu cite des souvenirs")
	for memory_id: String in cited:
		assert_true(MemoryLibrary.has_def(StringName(memory_id)), "%s (cité dans %s) n'a pas de fiche" % [memory_id, cited[memory_id]])


func test_every_memory_can_be_learned_somewhere() -> void:
	var granted := _scan(GRANT_PATTERNS)
	granted.merge(_scan_arrays(ARRAY_GRANT_PATTERN))
	for memory_id: StringName in MemoryLibrary.get_all():
		assert_true(granted.has(String(memory_id)), "rien dans le jeu ne fait apprendre %s" % memory_id)


func test_learning_shows_a_handwritten_note() -> void:
	var hud := (load(HUD_SCENE) as PackedScene).instantiate() as Hud
	add_child_autofree(hud)
	await wait_process_frames(1)
	var note := hud.get_memory_note()
	Memory.forget_all()
	Memory.learn(&"tea_at_1030")
	Memory.learn(&"key_on_mantel")
	Memory.learn(&"tea_at_1030")
	assert_eq(note.get_shown_memory(), &"tea_at_1030", "la première note s'affiche")
	assert_eq(note.get_shown_title(), MemoryLibrary.get_title(&"tea_at_1030"))
	assert_eq(note.get_queue_size(), 1, "la deuxième attend son tour (pas de doublon)")
	note.clear()
	assert_eq(note.get_shown_memory(), &"")


## Les souvenirs trouvés par ces motifs, avec le premier fichier où chacun apparaît.
func _scan(patterns: PackedStringArray) -> Dictionary:
	var found := {}
	var regexes: Array[RegEx] = []
	for pattern: String in patterns:
		regexes.append(RegEx.create_from_string(pattern))
	for path: String in _list_files("res://"):
		var text := FileAccess.get_file_as_string(path)
		for regex: RegEx in regexes:
			for result: RegExMatch in regex.search_all(text):
				if not found.has(result.get_string(1)):
					found[result.get_string(1)] = path
	return found


## Les souvenirs des listes trouvées par ce motif, avec le premier fichier où chacun apparaît.
func _scan_arrays(pattern: String) -> Dictionary:
	var found := {}
	var list_regex := RegEx.create_from_string(pattern)
	var id_regex := RegEx.create_from_string("&\"([a-z0-9_]+)\"")
	for path: String in _list_files("res://"):
		var text := FileAccess.get_file_as_string(path)
		for list: RegExMatch in list_regex.search_all(text):
			for id: RegExMatch in id_regex.search_all(list.get_string(1)):
				if not found.has(id.get_string(1)):
					found[id.get_string(1)] = path
	return found


func _list_files(dir_path: String) -> PackedStringArray:
	var files := PackedStringArray()
	if SKIPPED_DIRS.has(dir_path.trim_suffix("/")):
		return files
	for file_name: String in DirAccess.get_files_at(dir_path):
		if SCANNED_EXTENSIONS.has(file_name.get_extension()):
			files.append(dir_path.path_join(file_name))
	for sub_dir: String in DirAccess.get_directories_at(dir_path):
		if not sub_dir.begins_with("."):
			files.append_array(_list_files(dir_path.path_join(sub_dir)))
	return files
