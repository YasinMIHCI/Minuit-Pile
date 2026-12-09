extends GutTest
## Les drapeaux de la boucle (WorldState). On teste une instance neuve, hors de l'arbre.

var _state: WorldStateStore


func before_each() -> void:
	_state = WorldStateStore.new()
	autofree(_state)
	watch_signals(_state)


func test_unknown_flag_is_not_set() -> void:
	assert_false(_state.has_flag(&"door_open"))
	assert_false(_state.is_flag_set(&"door_open"))
	assert_null(_state.get_flag(&"door_open"))
	assert_eq(_state.get_flag(&"door_open", 7), 7, "valeur par défaut")


func test_set_flag_defaults_to_true() -> void:
	_state.set_flag(&"door_open")
	assert_true(_state.has_flag(&"door_open"))
	assert_true(_state.is_flag_set(&"door_open"))
	assert_signal_emitted_with_parameters(_state, "flag_changed", [&"door_open", true])


func test_false_flag_exists_but_is_not_set() -> void:
	_state.set_flag(&"door_open", false)
	assert_true(_state.has_flag(&"door_open"))
	assert_false(_state.is_flag_set(&"door_open"))


func test_non_bool_values_count_as_set() -> void:
	_state.set_flag(&"glasses_drunk", 0)
	assert_true(_state.is_flag_set(&"glasses_drunk"))
	assert_eq(_state.get_flag(&"glasses_drunk"), 0)


func test_same_value_does_not_emit_again() -> void:
	_state.set_flag(&"door_open", true)
	_state.set_flag(&"door_open", true)
	assert_signal_emit_count(_state, "flag_changed", 1)


func test_clear_flag() -> void:
	_state.set_flag(&"door_open")
	_state.clear_flag(&"door_open")
	assert_false(_state.has_flag(&"door_open"))
	assert_signal_emitted_with_parameters(_state, "flag_changed", [&"door_open", null])


func test_get_all_returns_a_copy() -> void:
	_state.set_flag(&"door_open")
	var all := _state.get_all()
	all[&"other"] = true
	assert_false(_state.has_flag(&"other"))
	assert_eq(_state.get_all().size(), 1)


func test_reset_forgets_everything() -> void:
	_state.set_flag(&"door_open")
	_state.set_flag(&"butler_suspicious", 2)
	_state.reset()
	assert_eq(_state.get_all().size(), 0)
	assert_signal_emitted(_state, "flags_reset")
