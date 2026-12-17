class_name GlobalStateGuard
extends RefCounted
## Protège les singletons pendant un test : on note leur état avant, on le remet après,
## et la sauvegarde part dans un fichier de test au lieu de la vraie partie.

const TEST_SAVE_PATH: String = "user://test_save.json"

var _save_path: String
var _memories: Array[String]
var _loop_number: int
var _flags: Dictionary[StringName, Variant]
var _flag_minutes: Dictionary[StringName, int]
var _minute: int
var _day_start_minute: int
var _clock_running: bool
var _locale: String
var _loop_dry_run: bool
var _warn_unknown_memories: bool
var _endings_seen: Array[String]
var _achievements: Array[String]


## À appeler au début du test.
func capture() -> void:
	_save_path = Save.save_path
	_endings_seen = Save.endings_seen.duplicate()
	_achievements = Achievements.unlocked_ids.duplicate()
	_memories = Memory.to_save_data()
	_loop_number = Loop.loop_number
	_flags = WorldState.get_all()
	_flag_minutes.clear()
	for flag: StringName in _flags:
		_flag_minutes[flag] = WorldState.get_flag_minute(flag)
	_minute = Clock.minute
	_day_start_minute = Clock.day_start_minute
	# Les tests partent d'une journée qui commence à 9h00 (le vrai manoir la fait commencer plus tard).
	Clock.day_start_minute = 0
	_clock_running = Clock.running
	_locale = TranslationServer.get_locale()
	Save.save_path = TEST_SAVE_PATH
	_loop_dry_run = Loop.dry_run
	# Une fin de boucle pendant un test ne recharge jamais la scène.
	Loop.dry_run = true
	# Les tests apprennent des souvenirs factices : pas d'avertissement pour eux.
	_warn_unknown_memories = Memory.warn_unknown
	Memory.warn_unknown = false
	Loop.dry_run_reasons.clear()
	Loop.dry_run_endings.clear()
	Clock.running = false


## À appeler à la fin du test.
func restore() -> void:
	Clock.cancel_wait()
	Clock.drama_scale = 1.0
	Memory.load_save_data(_memories)
	Loop.loop_number = _loop_number
	WorldState.reset()
	for flag: StringName in _flags:
		WorldState.set_flag(flag, _flags[flag], _flag_minutes.get(flag, 0))
	Clock.day_start_minute = _day_start_minute
	Clock.set_minute(_minute)
	Clock.running = _clock_running
	TranslationServer.set_locale(_locale)
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))
	Save.save_path = _save_path
	Save.endings_seen = _endings_seen.duplicate()
	Achievements.unlocked_ids = _achievements.duplicate()
	for suffix: String in [SaveManager.BACKUP_SUFFIX, SaveManager.TEMP_SUFFIX]:
		if FileAccess.file_exists(TEST_SAVE_PATH + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH + suffix))
	Loop.dry_run = _loop_dry_run
	Memory.warn_unknown = _warn_unknown_memories
	Loop.dry_run_reasons.clear()
	Loop.dry_run_endings.clear()
