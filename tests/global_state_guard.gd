class_name GlobalStateGuard
extends RefCounted
## Protège les singletons pendant un test : on note leur état avant, on le remet après,
## et la sauvegarde part dans un fichier de test au lieu de la vraie partie.

const TEST_SAVE_PATH: String = "user://test_save.json"

var _save_path: String
var _memories: Array[String]
var _loop_number: int
var _flags: Dictionary[StringName, Variant]
var _minute: int
var _clock_running: bool
var _locale: String


## À appeler au début du test.
func capture() -> void:
	_save_path = Save.save_path
	_memories = Memory.to_save_data()
	_loop_number = Loop.loop_number
	_flags = WorldState.get_all()
	_minute = Clock.minute
	_clock_running = Clock.running
	_locale = TranslationServer.get_locale()
	Save.save_path = TEST_SAVE_PATH
	Clock.running = false


## À appeler à la fin du test.
func restore() -> void:
	Clock.cancel_wait()
	Memory.load_save_data(_memories)
	Loop.loop_number = _loop_number
	WorldState.reset()
	for flag: StringName in _flags:
		WorldState.set_flag(flag, _flags[flag])
	Clock.set_minute(_minute)
	Clock.running = _clock_running
	TranslationServer.set_locale(_locale)
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))
	Save.save_path = _save_path
