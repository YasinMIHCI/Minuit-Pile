extends GutTest
## Les drapeaux avec leur minute (FlagSet) : la base des variantes d'emploi du temps.

var _flags: FlagSet


func before_each() -> void:
	_flags = FlagSet.new()


func test_a_flag_remembers_when_it_was_set() -> void:
	assert_true(_flags.set_flag(&"glass_spilled", true, 45))
	assert_eq(_flags.get_flag_minute(&"glass_spilled"), 45)
	assert_eq(_flags.get_flag_minute(&"unknown"), -1, "drapeau absent : -1")


func test_is_flag_set_at_respects_the_minute() -> void:
	_flags.set_flag(&"glass_spilled", true, 45)
	assert_false(_flags.is_flag_set_at(&"glass_spilled", 44), "pas encore posé à 9h44")
	assert_true(_flags.is_flag_set_at(&"glass_spilled", 45))
	assert_true(_flags.is_flag_set_at(&"glass_spilled", 300))


func test_false_value_is_not_set() -> void:
	_flags.set_flag(&"door_open", false, 10)
	assert_true(_flags.has_flag(&"door_open"))
	assert_false(_flags.is_flag_set(&"door_open"))
	assert_false(_flags.is_flag_set_at(&"door_open", 100))


func test_revision_changes_only_on_real_changes() -> void:
	var start := _flags.revision
	_flags.set_flag(&"a", true, 10)
	assert_eq(_flags.revision, start + 1)
	assert_false(_flags.set_flag(&"a", true, 20), "même valeur : rien ne change")
	assert_eq(_flags.revision, start + 1)
	assert_eq(_flags.get_flag_minute(&"a"), 10, "la minute d'origine est gardée")
	_flags.clear_flag(&"a")
	assert_eq(_flags.revision, start + 2)
	assert_false(_flags.clear_flag(&"a"), "déjà effacé")
	_flags.set_flag(&"b", 3, 0)
	_flags.clear()
	assert_true(_flags.get_all().is_empty())
	assert_gt(_flags.revision, start + 2)


func test_negative_minute_becomes_zero() -> void:
	_flags.set_flag(&"a", true, -5)
	assert_eq(_flags.get_flag_minute(&"a"), 0)


func test_truthy_values() -> void:
	assert_true(FlagSet.is_truthy(true))
	assert_true(FlagSet.is_truthy(2))
	assert_true(FlagSet.is_truthy("oui"))
	assert_true(FlagSet.is_truthy(Vector3(1, 0, 0)))
	assert_true(FlagSet.is_truthy(Vector3.ZERO), "une position, même à l'origine")
	assert_true(FlagSet.is_truthy(0), "un nombre compte, même 0")
	assert_true(FlagSet.is_truthy(""), "un texte compte, même vide")
	assert_false(FlagSet.is_truthy(false))
	assert_false(FlagSet.is_truthy(null))


func test_world_state_uses_the_clock_minute() -> void:
	var guard := GlobalStateGuard.new()
	guard.capture()
	Clock.set_minute(120)
	WorldState.reset()
	WorldState.set_flag(&"test_flag")
	assert_eq(WorldState.get_flag_minute(&"test_flag"), 120, "posé à l'heure actuelle")
	WorldState.set_flag(&"test_other", true, 30)
	assert_eq(WorldState.get_flag_minute(&"test_other"), 30, "ou à une minute donnée")
	guard.restore()
