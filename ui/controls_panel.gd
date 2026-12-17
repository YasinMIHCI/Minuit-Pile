class_name ControlsPanel
extends PanelContainer
## La liste des commandes (menu pause → Commandes) : chaque action, sa touche au clavier (celle
## choisie dans les options) et son bouton à la manette.

signal closed

## Les lignes : [clé du nom, action] ; une action vide = ligne spéciale (voir _keyboard_text).
const ROWS: Array = [
	["CONTROLS_MOVE", &"move"],
	["CONTROLS_LOOK", &"look"],
	["ACTION_NAME_SPRINT", &"sprint"],
	["ACTION_NAME_CROUCH", &"crouch"],
	["ACTION_NAME_INTERACT", &"interact"],
	["ACTION_NAME_INTERACT_ALT", &"interact_alt"],
	["ACTION_NAME_TOGGLE_WATCH", &"toggle_watch"],
	["CONTROLS_REWIND", &"rewind"],
	["ACTION_NAME_TOGGLE_NOTEBOOK", &"toggle_notebook"],
	["CONTROLS_TABS", &"tabs"],
	["CONTROLS_CHOOSE", &"choose"],
	["CONTROLS_PAUSE", &"pause"],
]

var _grid: GridContainer
var _back: Button


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = DecoStyle.get_theme()
	add_theme_stylebox_override(&"panel", DecoStyle.night_panel(36.0, 26.0))
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 18)
	add_child(column)
	var title := Label.new()
	title.text = "PAUSE_CONTROLS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override(&"font", DecoStyle.display_font())
	title.add_theme_font_size_override(&"font_size", 44)
	title.add_theme_color_override(&"font_color", DecoStyle.GOLD)
	column.add_child(title)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override(&"h_separation", 40)
	_grid.add_theme_constant_override(&"v_separation", 8)
	column.add_child(_grid)
	_back = Button.new()
	_back.text = "OPTIONS_BACK"
	_back.pressed.connect(close)
	column.add_child(_back)


func open() -> void:
	refresh()
	visible = true
	_back.grab_focus()


func close() -> void:
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")):
		close()
		get_viewport().set_input_as_handled()


## Remplit le tableau avec les touches actuelles.
func refresh() -> void:
	for child: Node in _grid.get_children():
		child.queue_free()
	_add_row(tr("CONTROLS_ACTION"), tr("CONTROLS_KEYBOARD"), tr("CONTROLS_GAMEPAD"), true)
	for row: Array in ROWS:
		var action: StringName = row[1]
		_add_row(tr(String(row[0])), keyboard_text(action), gamepad_text(action), false)


func _add_row(action: String, keyboard: String, gamepad: String, header: bool) -> void:
	for text: String in [action, keyboard, gamepad]:
		var label := Label.new()
		label.text = text
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		if header:
			label.add_theme_color_override(&"font_color", DecoStyle.GOLD)
		_grid.add_child(label)


## La touche (ou la souris) au clavier.
static func keyboard_text(action: StringName) -> String:
	match action:
		&"move":
			return "%s %s %s %s" % [_key(&"move_forward"), _key(&"move_left"), _key(&"move_back"), _key(&"move_right")]
		&"look":
			return TranslationServer.translate(&"HINT_MOUSE")
		&"tabs":
			return "← →"
		&"choose":
			return TranslationServer.translate(&"CONTROLS_CHOOSE_KEYS")
		&"pause":
			return TranslationServer.translate(&"CONTROLS_ESCAPE")
	return _key(action)


## Le bouton à la manette (noms Xbox, ou PlayStation si c'est la manette branchée).
static func gamepad_text(action: StringName) -> String:
	match action:
		&"move":
			return TranslationServer.translate(&"HINT_LEFT_STICK")
		&"look":
			return TranslationServer.translate(&"HINT_RIGHT_STICK")
		&"tabs":
			return "%s / %s" % [Gamepad.get_action_label(&"tab_previous"), Gamepad.get_action_label(&"tab_next")]
		&"choose":
			return TranslationServer.translate(&"CONTROLS_CHOOSE_PAD") % Gamepad.get_action_label(&"interact")
		&"sprint":
			return "%s / L3" % Gamepad.get_action_label(&"sprint")
		&"rewind":
			return "%s / %s" % [Gamepad.get_action_label(&"rewind"), "RT" if not Gamepad.is_playstation() else "R2"]
	return Gamepad.get_action_label(action)


static func _key(action: StringName) -> String:
	return InputLabels.get_action_label(action, true)
