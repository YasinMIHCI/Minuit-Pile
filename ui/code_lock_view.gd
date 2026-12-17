class_name CodeLockView
extends CanvasLayer
## Composer un code : des molettes de chiffres en laiton.
## Flèches gauche/droite pour choisir la molette, haut/bas (ou la molette de la souris) pour
## tourner, chiffres du clavier pour taper directement, Entrée pour essayer, Échap pour partir.

signal closed

var is_open: bool = false

var _lock: CodeLock
var _digits: PackedInt32Array = []
var _selected: int = 0
var _labels: Array[Label] = []
var _row: HBoxContainer
var _message: Label
var _hint: Label
var _panel: PanelContainer


func _ready() -> void:
	layer = 5
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override(&"panel", DecoStyle.night_panel(48.0, 32.0))
	center.add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 20)
	_panel.add_child(column)
	var title := Label.new()
	title.text = tr("LOCK_TITLE")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override(&"font", DecoStyle.display_font())
	title.add_theme_font_size_override(&"font_size", 30)
	title.add_theme_color_override(&"font_color", DecoStyle.GOLD)
	column.add_child(title)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override(&"separation", 14)
	column.add_child(_row)
	_message = Label.new()
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_theme_font_override(&"font", DecoStyle.body_italic_font())
	_message.add_theme_font_size_override(&"font_size", 22)
	_message.add_theme_color_override(&"font_color", DecoStyle.CREAM)
	column.add_child(_message)
	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_override(&"font", DecoStyle.title_font())
	_hint.add_theme_font_size_override(&"font_size", 17)
	_hint.add_theme_color_override(&"font_color", DecoStyle.MUTED)
	column.add_child(_hint)


func open(lock: CodeLock) -> void:
	_lock = lock
	_digits.resize(lock.get_digit_count())
	_digits.fill(0)
	_selected = 0
	for label: Label in _labels:
		label.queue_free()
	_labels.clear()
	for i: int in _digits.size():
		var label := Label.new()
		label.custom_minimum_size = Vector2(64, 86)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_override(&"font", DecoStyle.display_font())
		label.add_theme_font_size_override(&"font_size", 52)
		_row.add_child(label)
		_labels.append(label)
	_message.text = ""
	_hint.text = tr("LOCK_HINT_PAD" if Gamepad.using_gamepad else "LOCK_HINT")
	_refresh()
	visible = true
	is_open = true


func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	_lock = null
	closed.emit()


## Le code actuellement composé, par exemple « 1206 ».
func get_code() -> String:
	var text := ""
	for digit: int in _digits:
		text += str(digit)
	return text


## Compose un code entier et l'essaie (utilisé par la console de debug).
func submit_code(attempt: String) -> bool:
	for i: int in mini(attempt.length(), _digits.size()):
		_digits[i] = attempt.unicode_at(i) - 48 if attempt[i].is_valid_int() else 0
	_refresh()
	return _try()


func _try() -> bool:
	if _lock == null:
		return false
	if _lock.try_code(get_code()):
		close()
		return true
	_message.text = tr("LOCK_WRONG")
	var tween := create_tween()
	tween.tween_property(_panel, "position:x", _panel.position.x + 12.0, 0.05)
	tween.tween_property(_panel, "position:x", _panel.position.x - 12.0, 0.08)
	tween.tween_property(_panel, "position:x", _panel.position.x, 0.05)
	return false


func _turn(amount: int) -> void:
	_digits[_selected] = posmod(_digits[_selected] + amount, 10)
	_message.text = ""
	_refresh()


func _refresh() -> void:
	for i: int in _labels.size():
		_labels[i].text = str(_digits[i])
		_labels[i].add_theme_color_override(&"font_color", DecoStyle.GOLD if i == _selected else DecoStyle.MUTED)


## Flèches, croix directionnelle et stick gauche : choisir et tourner une molette ; A essaie le
## code, B repart. Renvoie vrai si l'événement a servi.
func _navigate(event: InputEvent) -> bool:
	if event.is_action_pressed(&"ui_left", true):
		_selected = maxi(_selected - 1, 0)
		_refresh()
	elif event.is_action_pressed(&"ui_right", true):
		_selected = mini(_selected + 1, _digits.size() - 1)
		_refresh()
	elif event.is_action_pressed(&"ui_up", true):
		_turn(1)
	elif event.is_action_pressed(&"ui_down", true):
		_turn(-1)
	elif event is InputEventJoypadButton and event.is_action_pressed(&"ui_accept"):
		_try()
	elif event is InputEventJoypadButton and event.is_action_pressed(&"ui_cancel"):
		close()
	else:
		return false
	return true


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	var handled := true
	if event is InputEventKey and (event as InputEventKey).pressed:
		var key := (event as InputEventKey).keycode
		if key >= KEY_0 and key <= KEY_9:
			_digits[_selected] = key - KEY_0
			_selected = mini(_selected + 1, _digits.size() - 1)
			_refresh()
		elif key >= KEY_KP_0 and key <= KEY_KP_9:
			_digits[_selected] = key - KEY_KP_0
			_selected = mini(_selected + 1, _digits.size() - 1)
			_refresh()
		elif key == KEY_ENTER or key == KEY_KP_ENTER:
			_try()
		elif key == KEY_ESCAPE:
			close()
		else:
			handled = _navigate(event)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_WHEEL_UP:
				_turn(1)
			MOUSE_BUTTON_WHEEL_DOWN:
				_turn(-1)
			MOUSE_BUTTON_RIGHT:
				close()
			_:
				handled = false
	else:
		handled = _navigate(event)
	if handled:
		get_viewport().set_input_as_handled()
