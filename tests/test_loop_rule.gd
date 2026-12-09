extends GutTest
## La règle d'or de la boucle, sur les vrais singletons :
## au retour à 9h, seuls Memory, Settings et le compteur de Loop survivent.

var _guard := GlobalStateGuard.new()


func before_each() -> void:
	_guard.capture()


func after_each() -> void:
	_guard.restore()


func test_new_loop_resets_the_world_but_keeps_memories() -> void:
	var loop_before := Loop.loop_number
	Memory.learn(&"test_rule_memory")
	WorldState.set_flag(&"test_rule_flag")
	Clock.set_minute(300)
	Clock.wait_until(400)
	Settings.invert_mouse_y = not Settings.invert_mouse_y
	var invert_before := Settings.invert_mouse_y

	Loop.advance_to_next_loop()

	# Ce qui est remis à zéro.
	assert_false(WorldState.has_flag(&"test_rule_flag"), "les drapeaux sont vidés")
	assert_eq(WorldState.get_all().size(), 0)
	assert_eq(Clock.minute, 0, "retour à 9h00")
	assert_false(Clock.is_waiting(), "l'attente est annulée")
	# Ce qui survit.
	assert_true(Memory.knows(&"test_rule_memory"), "les souvenirs restent")
	assert_eq(Loop.loop_number, loop_before + 1, "le compteur avance")
	assert_eq(Settings.invert_mouse_y, invert_before, "les réglages restent")
	Settings.invert_mouse_y = not Settings.invert_mouse_y


func test_new_loop_is_saved() -> void:
	Memory.learn(&"test_rule_memory")
	Loop.advance_to_next_loop()
	var data := SaveManager.read_file(GlobalStateGuard.TEST_SAVE_PATH)
	assert_eq(int(data.get("loop_number", 0)), Loop.loop_number)
	var memories: Variant = data.get("memories", [])
	assert_true(memories is Array)
	assert_has(memories as Array, "test_rule_memory")


func test_learning_a_memory_saves_at_once() -> void:
	Memory.learn(&"test_rule_memory_2")
	var data := SaveManager.read_file(GlobalStateGuard.TEST_SAVE_PATH)
	var memories: Variant = data.get("memories", [])
	assert_has(memories as Array, "test_rule_memory_2")


func test_every_end_reason_has_a_text_and_a_delay() -> void:
	for reason_name: String in LoopManager.EndReason.keys():
		var reason: int = LoopManager.EndReason[reason_name]
		var key := LoopManager.get_reason_text_key(reason as LoopManager.EndReason)
		assert_eq(key, "LOOP_END_" + reason_name)
		assert_ne(tr(key), key, "texte traduit pour " + key)
		assert_true(LoopManager.DELAY_BEFORE_FADE.has(reason), "délai défini pour " + reason_name)


func test_ending_flag_starts_false() -> void:
	assert_false(Loop.is_ending)
