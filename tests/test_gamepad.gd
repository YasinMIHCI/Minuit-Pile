extends GutTest
## Jouer à la manette (étape 8.1) : boutons des actions, regard au stick droit, noms des boutons
## à l'écran, réponses des dialogues à la croix directionnelle.

const BALLOON_SCENE: PackedScene = preload("res://ui/dialogue/dialogue_balloon.tscn")

var _guard := GlobalStateGuard.new()


func before_each() -> void:
	_guard.capture()


func after_each() -> void:
	for action: StringName in [&"look_left", &"look_right", &"look_up", &"look_down"]:
		Input.action_release(action)
	Gamepad.using_gamepad = false
	_guard.restore()


func test_every_action_has_its_gamepad_button() -> void:
	for action: StringName in GamepadSupport.BUTTONS:
		assert_true(_has_pad_event(action, true), "%s a son bouton" % action)
	for action: StringName in GamepadSupport.AXES:
		assert_true(_has_pad_event(action, false), "%s a son axe" % action)
	# Le clavier est toujours là.
	assert_true(InputMap.action_get_events(&"interact").any(func(e: InputEvent) -> bool: return e is InputEventKey), "E reste")
	# Changer une touche du clavier garde les boutons de la manette.
	Settings.bind_key("interact", KEY_G)
	assert_true(_has_pad_event(&"interact", true), "A reste après un changement de touche")
	Settings.reset_key_bindings()


func test_the_right_stick_looks_around_with_a_dead_zone_and_a_curve() -> void:
	Input.action_press(&"look_right", 0.1)
	assert_eq(GamepadSupport.get_look_vector(), Vector2.ZERO, "un stick qui frôle le centre ne bouge pas")
	Input.action_press(&"look_right", 0.5)
	var half := GamepadSupport.get_look_vector().x
	assert_between(half, 0.05, 0.4, "à mi-course, on tourne doucement (précis)")
	Input.action_press(&"look_right", 1.0)
	assert_almost_eq(GamepadSupport.get_look_vector().x, 1.0, 0.01, "à fond, à pleine vitesse")
	Input.action_release(&"look_right")
	Input.action_press(&"look_up", 1.0)
	assert_almost_eq(GamepadSupport.get_look_vector().y, -1.0, 0.01, "vers le haut")


func test_labels_follow_the_last_device_used() -> void:
	_send_joypad_button(JOY_BUTTON_A)
	assert_true(Gamepad.using_gamepad, "un bouton de la manette : mode manette")
	assert_eq(InputLabels.get_action_label(&"interact"), "A")
	assert_eq(InputLabels.get_action_label(&"interact_alt"), "X")
	assert_eq(InputLabels.get_action_label(&"toggle_notebook"), "View")
	assert_eq(InputLabels.get_action_label(&"crouch"), "LT", "une gâchette")
	assert_eq(GameSettings.get_key_name("interact"), "E", "la liste des touches des options reste au clavier")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	key.pressed = true
	Gamepad._input(key)
	assert_false(Gamepad.using_gamepad, "une touche du clavier : retour au clavier")
	assert_eq(InputLabels.get_action_label(&"interact"), "E")


func test_a_light_touch_of_the_stick_does_not_switch_device() -> void:
	var motion := InputEventJoypadMotion.new()
	motion.axis = JOY_AXIS_LEFT_X
	motion.axis_value = 0.2
	Gamepad._input(motion)
	assert_false(Gamepad.using_gamepad, "un stick qui dérive un peu ne change rien")
	motion.axis_value = 0.9
	Gamepad._input(motion)
	assert_true(Gamepad.using_gamepad)


func test_dialogue_answers_can_be_picked_with_the_dpad() -> void:
	var balloon := BALLOON_SCENE.instantiate() as DialogueBalloon
	add_child_autofree(balloon)
	var resource := DialogueManager.create_resource_from_text("""~ start
test_butler: Que puis-je pour vous ?
- Rien
	test_butler: Bien.
- Le thé
	test_butler: À dix heures et demie.
=> END
""") as DialogueResource
	balloon.open(resource, "start")
	for i: int in 20:
		if balloon.get_current_line() != null:
			break
		await wait_process_frames(1)
	balloon.advance()  # le texte s'écrit tout de suite
	await wait_process_frames(2)
	var responses := balloon.get_node("%Responses") as VBoxContainer
	var first := responses.get_child(0) as Button
	assert_eq(first.focus_mode, Control.FOCUS_ALL, "les réponses prennent le focus")
	assert_true(first.has_focus(), "la première réponse est choisie d'avance")
	var second := responses.get_child(1) as Button
	second.grab_focus()
	second.pressed.emit()  # A sur la réponse choisie
	for i: int in 20:
		if balloon.get_current_line() != null and balloon.get_current_line().text == "À dix heures et demie.":
			break
		await wait_process_frames(1)
	assert_eq(balloon.get_current_line().text, "À dix heures et demie.", "la deuxième réponse a été choisie")
	balloon.close()


func test_gamepad_look_speed_is_saved() -> void:
	var saved := Settings.to_dict()
	Settings.from_dict({"gamepad_look_speed": 210.0})
	assert_almost_eq(Settings.gamepad_look_speed, 210.0, 0.01)
	assert_almost_eq(float(Settings.to_dict()["gamepad_look_speed"]), 210.0, 0.01)
	Settings.from_dict({"gamepad_look_speed": 9000.0})
	assert_lt(Settings.gamepad_look_speed, 401.0, "valeur bornée")
	Settings.from_dict(saved)


func _has_pad_event(action: StringName, button: bool) -> bool:
	for event: InputEvent in InputMap.action_get_events(action):
		if (button and event is InputEventJoypadButton) or (not button and event is InputEventJoypadMotion):
			return true
	return false


func _send_joypad_button(button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	Gamepad._input(event)
