extends GutTest
## Les touches du jeu : chaque action existe, utilise la position physique des touches
## (pour que ZQSD marche sur un clavier AZERTY), et aucune touche ne sert deux fois.

const ACTIONS: Array[StringName] = [
	&"move_forward", &"move_back", &"move_left", &"move_right",
	&"sprint", &"crouch", &"interact", &"interact_alt", &"toggle_watch", &"toggle_notebook", &"rewind", &"pause",
	&"debug_console", &"debug_overlay",
]


func test_every_action_exists_with_a_key() -> void:
	for action: StringName in ACTIONS:
		assert_true(InputMap.has_action(action), "action " + action)
		if InputMap.has_action(action):
			assert_gt(InputMap.action_get_events(action).size(), 0, "touche pour " + action)


func test_keys_use_physical_positions() -> void:
	for action: StringName in ACTIONS:
		for event: InputEvent in InputMap.action_get_events(action):
			var key := event as InputEventKey
			if key != null:
				assert_ne(key.physical_keycode, KEY_NONE, "position physique pour " + action)


func test_forward_is_the_key_under_z_on_azerty() -> void:
	var key := InputMap.action_get_events(&"move_forward")[0] as InputEventKey
	assert_eq(key.physical_keycode, KEY_W, "W en QWERTY = Z en AZERTY")


func test_no_key_is_used_twice() -> void:
	var used: Dictionary[int, StringName] = {}
	for action: StringName in ACTIONS:
		for event: InputEvent in InputMap.action_get_events(action):
			var key := event as InputEventKey
			if key == null:
				continue
			var code := int(key.physical_keycode)
			assert_false(used.has(code), "touche partagée entre %s et %s" % [used.get(code, &""), action])
			used[code] = action


func test_key_label_is_never_empty() -> void:
	for action: StringName in ACTIONS:
		assert_false(InputLabels.get_action_label(action).is_empty(), "nom de touche pour " + action)
