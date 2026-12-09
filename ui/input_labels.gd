class_name InputLabels
## Donne le nom de la touche liée à une action, selon le clavier du joueur.
## Les touches sont définies par leur position (W en QWERTY = Z en AZERTY) :
## on affiche donc la lettre réellement gravée sur le clavier.


static func get_action_label(action: StringName) -> String:
	if not InputMap.has_action(action):
		return "?"
	for event: InputEvent in InputMap.action_get_events(action):
		var key_event := event as InputEventKey
		if key_event == null:
			continue
		var keycode: Key = key_event.keycode
		if key_event.physical_keycode != KEY_NONE:
			keycode = key_event.physical_keycode
			# Sans fenêtre (tests automatiques), on ne peut pas lire la disposition du clavier.
			if DisplayServer.get_name() != "headless":
				var label := DisplayServer.keyboard_get_label_from_physical(key_event.physical_keycode)
				if label != KEY_NONE:
					keycode = label
		if keycode != KEY_NONE:
			return OS.get_keycode_string(keycode)
	return "?"
