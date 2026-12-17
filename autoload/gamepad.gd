class_name GamepadSupport
extends Node
## La manette (singleton `Gamepad`) : les boutons de chaque action, le regard au stick droit,
## et l'appareil utilisé en dernier (clavier et souris, ou manette) pour afficher les bonnes
## touches à l'écran. Le Steam Deck se présente comme une manette Xbox.
##
## Disposition (noms Xbox) :
## stick gauche : marcher · stick droit : regarder · A : agir · X : action secondaire ·
## Y : la montre · Vue (Back) : le carnet · Menu (Start) : la pause · LB ou clic du stick gauche :
## courir · LT : s'accroupir · RB ou RT maintenu (montre sortie) : revenir à 9h00 ·
## LB / RB : onglets du carnet · croix directionnelle : les menus.

## Émis quand le joueur passe du clavier à la manette, ou l'inverse.
signal device_changed(using_gamepad: bool)

## Les boutons de chaque action.
const BUTTONS: Dictionary[StringName, Array] = {
	&"interact": [JOY_BUTTON_A],
	&"interact_alt": [JOY_BUTTON_X],
	&"toggle_watch": [JOY_BUTTON_Y],
	&"toggle_notebook": [JOY_BUTTON_BACK],
	&"pause": [JOY_BUTTON_START],
	&"sprint": [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_LEFT_STICK],
	&"rewind": [JOY_BUTTON_RIGHT_SHOULDER],
	&"tab_previous": [JOY_BUTTON_LEFT_SHOULDER],
	&"tab_next": [JOY_BUTTON_RIGHT_SHOULDER],
}
## Les axes de chaque action : [axe, sens].
const AXES: Dictionary[StringName, Array] = {
	&"move_left": [JOY_AXIS_LEFT_X, -1.0],
	&"move_right": [JOY_AXIS_LEFT_X, 1.0],
	&"move_forward": [JOY_AXIS_LEFT_Y, -1.0],
	&"move_back": [JOY_AXIS_LEFT_Y, 1.0],
	&"look_left": [JOY_AXIS_RIGHT_X, -1.0],
	&"look_right": [JOY_AXIS_RIGHT_X, 1.0],
	&"look_up": [JOY_AXIS_RIGHT_Y, -1.0],
	&"look_down": [JOY_AXIS_RIGHT_Y, 1.0],
	&"crouch": [JOY_AXIS_TRIGGER_LEFT, 1.0],
	&"rewind": [JOY_AXIS_TRIGGER_RIGHT, 1.0],
}
## Les actions qui n'existent que pour la manette (créées au lancement).
const PAD_ONLY_ACTIONS: Array[StringName] = [&"look_left", &"look_right", &"look_up", &"look_down", &"tab_previous", &"tab_next"]
## Zone morte des sticks : en dessous, le stick est au repos.
const STICK_DEADZONE: float = 0.18
## Courbe du regard : 1 = linéaire ; plus grand = plus précis près du centre.
const LOOK_CURVE: float = 2.0
## Il faut pousser un stick au moins jusque-là pour passer en mode manette.
const DEVICE_SWITCH_AXIS: float = 0.5
## La souris doit bouger d'au moins autant (pixels) pour repasser au clavier et à la souris.
const DEVICE_SWITCH_MOUSE: float = 6.0

## Le nom des boutons, manette Xbox (et Steam Deck).
const XBOX_LABELS: Dictionary[int, String] = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "View", JOY_BUTTON_START: "Menu",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
}
## Le nom des boutons, manette PlayStation (clés de traduction pour les quatre symboles).
const PLAYSTATION_LABELS: Dictionary[int, String] = {
	JOY_BUTTON_A: "PAD_PS_CROSS", JOY_BUTTON_B: "PAD_PS_CIRCLE", JOY_BUTTON_X: "PAD_PS_SQUARE", JOY_BUTTON_Y: "PAD_PS_TRIANGLE",
	JOY_BUTTON_BACK: "Share", JOY_BUTTON_START: "Options",
	JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
}
const XBOX_TRIGGERS: Dictionary[int, String] = {JOY_AXIS_TRIGGER_LEFT: "LT", JOY_AXIS_TRIGGER_RIGHT: "RT"}
const PLAYSTATION_TRIGGERS: Dictionary[int, String] = {JOY_AXIS_TRIGGER_LEFT: "L2", JOY_AXIS_TRIGGER_RIGHT: "R2"}

## Vrai si le joueur a utilisé la manette en dernier.
var using_gamepad: bool = false
## La manette utilisée en dernier (pour la vibration et le nom des boutons).
var device: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	register_bindings()


## Ajoute les boutons et les axes de la manette aux actions (sans toucher au clavier).
static func register_bindings() -> void:
	for action: StringName in PAD_ONLY_ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.1)
	for action: StringName in BUTTONS:
		if not InputMap.has_action(action):
			continue
		for button: int in BUTTONS[action]:
			var event := InputEventJoypadButton.new()
			event.button_index = button as JoyButton
			event.device = -1
			_add_once(action, event)
	for action: StringName in AXES:
		if not InputMap.has_action(action):
			continue
		var event := InputEventJoypadMotion.new()
		event.axis = int(AXES[action][0]) as JoyAxis
		event.axis_value = float(AXES[action][1])
		event.device = -1
		_add_once(action, event)


static func _add_once(action: StringName, event: InputEvent) -> void:
	for existing: InputEvent in InputMap.action_get_events(action):
		if existing.is_match(event, true):
			return
	InputMap.action_add_event(action, event)


func _input(event: InputEvent) -> void:
	var pad := false
	var keyboard_or_mouse := false
	if event is InputEventJoypadButton:
		pad = (event as InputEventJoypadButton).pressed
	elif event is InputEventJoypadMotion:
		pad = absf((event as InputEventJoypadMotion).axis_value) > DEVICE_SWITCH_AXIS
	elif event is InputEventKey or event is InputEventMouseButton:
		keyboard_or_mouse = event.is_pressed()
	elif event is InputEventMouseMotion:
		keyboard_or_mouse = (event as InputEventMouseMotion).relative.length() > DEVICE_SWITCH_MOUSE
	if pad:
		device = event.device
		_set_using_gamepad(true)
	elif keyboard_or_mouse:
		_set_using_gamepad(false)


func _set_using_gamepad(value: bool) -> void:
	if value == using_gamepad:
		return
	using_gamepad = value
	device_changed.emit(value)


## Le stick droit, zone morte et courbe appliquées (longueur de 0 à 1).
static func get_look_vector() -> Vector2:
	var raw := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down", STICK_DEADZONE)
	var length := raw.length()
	if length <= 0.0:
		return Vector2.ZERO
	return raw / length * pow(minf(length, 1.0), LOOK_CURVE)


## Le nom du bouton (ou de la gâchette) d'une action, « ? » s'il n'y en a pas.
func get_action_label(action: StringName) -> String:
	if not InputMap.has_action(action):
		return "?"
	var playstation := is_playstation()
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventJoypadButton:
			var labels := PLAYSTATION_LABELS if playstation else XBOX_LABELS
			var label: String = labels.get(int((event as InputEventJoypadButton).button_index), "")
			if not label.is_empty():
				return tr(label) if label.begins_with("PAD_") else label
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventJoypadMotion:
			var triggers := PLAYSTATION_TRIGGERS if playstation else XBOX_TRIGGERS
			var label: String = triggers.get(int((event as InputEventJoypadMotion).axis), "")
			if not label.is_empty():
				return label
	return "?"


## Vrai si la manette utilisée est une manette PlayStation.
func is_playstation() -> bool:
	var joy_name := Input.get_joy_name(device).to_lower()
	return joy_name.contains("ps4") or joy_name.contains("ps5") or joy_name.contains("playstation") \
		or joy_name.contains("dualsense") or joy_name.contains("dualshock") or joy_name.contains("sony")


## Fait vibrer la manette (si on joue à la manette et que les secousses sont permises).
func rumble(weak: float, strong: float, duration: float) -> void:
	if using_gamepad and Settings.camera_shake:
		Input.start_joy_vibration(device, weak, strong, duration)
