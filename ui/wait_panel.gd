class_name WaitPanel
extends CanvasLayer
## Le panneau « Attendre jusqu'à... », affiché quand le joueur est assis.
## On choisit l'heure par demi-heures (boutons, flèches ou molette), puis le temps file
## en accéléré jusqu'à cette heure. Le monde continue de vivre pendant l'attente.

## Émis quand le joueur veut se lever.
signal stand_up_requested

const STEP_MINUTES: int = 30

## Minute visée par l'attente.
var target_minute: int = 0

@onready var _chooser: Control = %Chooser
@onready var _buttons: Control = %Buttons
@onready var _progress: Control = %Progress
@onready var _time_label: Label = %TimeLabel
@onready var _progress_label: Label = %ProgressLabel


func _ready() -> void:
	visible = false
	(%Minus as Button).pressed.connect(change_target.bind(-1))
	(%Plus as Button).pressed.connect(change_target.bind(1))
	(%Start as Button).pressed.connect(start_waiting)
	(%StandUp as Button).pressed.connect(_request_stand_up)
	(%Stop as Button).pressed.connect(stop_waiting)
	Clock.wait_ended.connect(_on_wait_ended)


func _process(_delta: float) -> void:
	if not visible:
		return
	if not Clock.is_waiting() and target_minute < get_min_target():
		target_minute = get_min_target()
	_refresh()


func open() -> void:
	target_minute = get_default_target()
	visible = true
	_refresh()


func close() -> void:
	if Clock.is_waiting():
		Clock.cancel_wait()
	visible = false


## Change l'heure visée de steps demi-heures.
func change_target(steps: int) -> void:
	if Clock.is_waiting():
		return
	target_minute = clampi(target_minute + steps * STEP_MINUTES, get_min_target(), GameClock.END_MINUTE)
	_refresh()


func start_waiting() -> void:
	if Clock.is_waiting():
		return
	Clock.wait_until(target_minute)
	_refresh()


func stop_waiting() -> void:
	Clock.cancel_wait()
	_refresh()


## La plus petite heure qu'on peut choisir : la prochaine demi-heure.
func get_min_target() -> int:
	return mini((floori(float(Clock.minute) / STEP_MINUTES) + 1) * STEP_MINUTES, GameClock.END_MINUTE)


## L'heure proposée en s'asseyant : la prochaine heure pile.
func get_default_target() -> int:
	var next_hour := (floori(float(Clock.minute) / GameClock.MINUTES_PER_HOUR) + 1) * GameClock.MINUTES_PER_HOUR
	return mini(next_hour, GameClock.END_MINUTE)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var handled := true
	if Clock.is_waiting():
		if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept"):
			stop_waiting()
		else:
			handled = false
	elif event.is_action_pressed(&"ui_up") or _is_wheel(event, MOUSE_BUTTON_WHEEL_UP):
		change_target(1)
	elif event.is_action_pressed(&"ui_down") or _is_wheel(event, MOUSE_BUTTON_WHEEL_DOWN):
		change_target(-1)
	elif event.is_action_pressed(&"ui_accept"):
		start_waiting()
	elif event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"interact"):
		_request_stand_up()
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _refresh() -> void:
	var waiting := Clock.is_waiting()
	_chooser.visible = not waiting
	_buttons.visible = not waiting
	_progress.visible = waiting
	_time_label.text = GameClock.format_time(target_minute)
	_progress_label.text = tr("WAIT_IN_PROGRESS") % GameClock.format_time(Clock.get_wait_target() if Clock.is_waiting() else target_minute)


func _request_stand_up() -> void:
	stand_up_requested.emit()


func _on_wait_ended(_reached: bool) -> void:
	if visible:
		target_minute = get_default_target()
		_refresh()


static func _is_wheel(event: InputEvent, button: MouseButton) -> bool:
	var mouse_event := event as InputEventMouseButton
	return mouse_event != null and mouse_event.pressed and mouse_event.button_index == button
