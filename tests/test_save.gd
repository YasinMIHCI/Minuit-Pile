extends GutTest
## La sauvegarde : écrire, relire, et résister aux fichiers abîmés.
## On travaille sur des instances neuves et un fichier de test, jamais sur la vraie partie.

const PATH: String = "user://test_save_unit.json"

var _save: SaveManager
var _locale: String


func before_each() -> void:
	_save = SaveManager.new()
	autofree(_save)
	_locale = TranslationServer.get_locale()


func after_each() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	TranslationServer.set_locale(_locale)


func _new_systems() -> Array[Node]:
	var memory := MemoryStore.new()
	var loop := LoopManager.new()
	var settings := GameSettings.new()
	autofree(memory)
	autofree(loop)
	autofree(settings)
	return [memory, loop, settings]


func test_missing_file_gives_empty_data() -> void:
	assert_eq(SaveManager.read_file("user://does_not_exist.json"), {})


func test_unreadable_file_gives_empty_data() -> void:
	_remove(PATH + SaveManager.BACKUP_SUFFIX)
	_write_raw(PATH, "ceci n'est pas du JSON {")
	assert_eq(SaveManager.read_file(PATH), {})


func test_a_damaged_save_falls_back_on_the_previous_one() -> void:
	_remove(PATH)
	_remove(PATH + SaveManager.BACKUP_SUFFIX)
	assert_true(SaveManager.write_file(PATH, {"version": 1, "loop_number": 3}))
	assert_false(FileAccess.file_exists(PATH + SaveManager.TEMP_SUFFIX), "le fichier d'écriture a disparu")
	assert_true(SaveManager.write_file(PATH, {"version": 1, "loop_number": 4}))
	assert_eq(int(SaveManager.read_file(PATH + SaveManager.BACKUP_SUFFIX).get("loop_number", 0)), 3, "la copie de secours garde la précédente")
	# Le PC s'éteint pendant l'écriture : le fichier est coupé en deux.
	_write_raw(PATH, "{\"version\": 1, \"loop_nu")
	assert_eq(int(SaveManager.read_file(PATH).get("loop_number", 0)), 3, "on reprend la copie de secours")
	_remove(PATH)
	assert_eq(int(SaveManager.read_file(PATH).get("loop_number", 0)), 3, "fichier disparu : la copie de secours aussi")
	_remove(PATH + SaveManager.BACKUP_SUFFIX)


func _write_raw(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_full_round_trip_through_a_file() -> void:
	var systems := _new_systems()
	var memory := systems[0] as MemoryStore
	var loop := systems[1] as LoopManager
	var settings := systems[2] as GameSettings
	memory.learn(&"test_invitation")
	memory.learn(&"poison_bottle")
	loop.loop_number = 7
	settings.wait_time_scale = 45.0
	settings.invert_mouse_y = true
	assert_true(SaveManager.write_file(PATH, _save.build_data(memory, loop, settings)))

	var data := SaveManager.read_file(PATH)
	assert_eq(int(data.get("version", 0)), SaveManager.SAVE_VERSION)
	var reloaded := _new_systems()
	var memory2 := reloaded[0] as MemoryStore
	var loop2 := reloaded[1] as LoopManager
	var settings2 := reloaded[2] as GameSettings
	_save.apply_data(data, memory2, loop2, settings2)
	assert_true(memory2.knows(&"test_invitation"))
	assert_true(memory2.knows(&"poison_bottle"))
	assert_eq(loop2.loop_number, 7)
	assert_eq(settings2.wait_time_scale, 45.0)
	assert_true(settings2.invert_mouse_y)


func test_bad_values_are_ignored_or_clamped() -> void:
	var systems := _new_systems()
	var memory := systems[0] as MemoryStore
	var loop := systems[1] as LoopManager
	var settings := systems[2] as GameSettings
	var data := {
		"loop_number": -5,
		"memories": "pas une liste",
		"settings": {
			"mouse_sensitivity": 99.0,
			"wait_time_scale": "vite",
			"locale": "klingon",
		},
	}
	_save.apply_data(data, memory, loop, settings)
	assert_eq(loop.loop_number, 1)
	assert_eq(memory.get_count(), 0)
	assert_eq(settings.mouse_sensitivity, 0.05, "ramené au maximum")
	assert_eq(settings.wait_time_scale, 30.0, "valeur invalide : on garde l'ancienne")
	assert_eq(settings.locale, "fr", "langue inconnue : retour au français")
