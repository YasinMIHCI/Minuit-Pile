class_name OptionsPanel
extends PanelContainer
## Les options (étapes 7.17 et 7.18), ouvertes depuis l'écran-titre ou le menu pause :
## langue, volumes, plein écran, sensibilité de la souris, champ de vision, vitesse du temps,
## et l'accessibilité (taille des textes, secousses de l'image, flashs lumineux).
## Chaque changement s'applique tout de suite et s'enregistre avec la sauvegarde.

signal closed

## Les curseurs : [clé de traduction, réglage, minimum, maximum, pas].
const SLIDERS: Array = [
	["OPTIONS_MASTER_VOLUME", "master_volume", 0.0, 1.0, 0.05],
	["OPTIONS_MUSIC_VOLUME", "music_volume", 0.0, 1.0, 0.05],
	["OPTIONS_EFFECTS_VOLUME", "effects_volume", 0.0, 1.0, 0.05],
	["OPTIONS_AMBIENCE_VOLUME", "ambience_volume", 0.0, 1.0, 0.05],
	["OPTIONS_VOICES_VOLUME", "voices_volume", 0.0, 1.0, 0.05],
	["OPTIONS_MOUSE_SENSITIVITY", "mouse_sensitivity", 0.0005, 0.008, 0.0005],
	["OPTIONS_GAMEPAD_SPEED", "gamepad_look_speed", 60.0, 300.0, 10.0],
	["OPTIONS_FIELD_OF_VIEW", "field_of_view", 60.0, 100.0, 1.0],
	["OPTIONS_CAMERA_MOTION", "camera_motion", 0.0, 1.0, 0.1],
	["OPTIONS_TIME_SPEED", "real_seconds_per_game_hour", 60.0, 360.0, 30.0],
	["OPTIONS_TEXT_SCALE", "text_scale", 0.75, 1.5, 0.05],
	["OPTIONS_TEXT_SPEED", "text_speed", 0.5, 4.0, 0.25],
	["OPTIONS_QUALITY", "quality", 0.0, 3.0, 1.0],
	["OPTIONS_BRIGHTNESS", "brightness", 0.6, 1.5, 0.05],
]
## Les cases à cocher : [clé de traduction, réglage].
const TOGGLES: Array = [
	["OPTIONS_FULLSCREEN", "fullscreen"],
	["OPTIONS_VSYNC", "vsync"],
	["OPTIONS_AUTO_QUALITY", "auto_quality"],
	["OPTIONS_COMPATIBILITY", "compatibility_mode"],
	["OPTIONS_PAUSE_ON_FOCUS_LOSS", "pause_on_focus_loss"],
	["OPTIONS_SHOW_HINTS", "show_hints"],
	["OPTIONS_INVERT_MOUSE", "invert_mouse_y"],
	["OPTIONS_CAMERA_SHAKE", "camera_shake"],
	["OPTIONS_FLASHES", "flashes"],
	["OPTIONS_SUBTITLE_BACKGROUND", "subtitle_background"],
	["OPTIONS_LARGE_CROSSHAIR", "large_crosshair"],
	["OPTIONS_VOICE_DIRECTION", "voice_direction"],
]

var _language_button: Button
var _window_size_button: Button
var _fps_button: Button
var _back_button: Button
var _sliders: Dictionary[String, HSlider] = {}
var _toggles: Dictionary[String, CheckBox] = {}
var _key_buttons: Dictionary[String, Button] = {}
## L'action qui attend sa nouvelle touche, ou "".
var _rebinding: String = ""


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = DecoStyle.get_theme()
	add_theme_stylebox_override(&"panel", DecoStyle.night_panel(36.0, 26.0))
	custom_minimum_size = Vector2(860, 0)
	# Tout ne tient pas à l'écran : on fait défiler (molette ou flèches).
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(820, 860)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# À la manette (ou aux flèches), la page suit le réglage choisi.
	scroll.follow_focus = true
	add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override(&"separation", 10)
	scroll.add_child(column)
	var title := Label.new()
	title.text = "OPTIONS_TITLE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override(&"font", DecoStyle.display_font())
	title.add_theme_font_size_override(&"font_size", 44)
	title.add_theme_color_override(&"font_color", DecoStyle.GOLD)
	column.add_child(title)
	_language_button = Button.new()
	_language_button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_language_button.pressed.connect(_next_language)
	column.add_child(_language_button)
	# Taille de la fenêtre et limite d'images : un bouton qui passe au choix suivant.
	_window_size_button = Button.new()
	_window_size_button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_window_size_button.pressed.connect(_next_window_size)
	column.add_child(_window_size_button)
	_fps_button = Button.new()
	_fps_button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_fps_button.pressed.connect(_next_max_fps)
	column.add_child(_fps_button)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 24)
	column.add_child(grid)
	for entry: Array in SLIDERS:
		var label := Label.new()
		label.text = entry[0]
		grid.add_child(label)
		var slider := HSlider.new()
		slider.min_value = entry[2]
		slider.max_value = entry[3]
		slider.step = entry[4]
		slider.custom_minimum_size = Vector2(320, 32)
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var setting: String = entry[1]
		slider.value_changed.connect(func(value: float) -> void: _set_setting(setting, value))
		grid.add_child(slider)
		_sliders[setting] = slider
	for entry: Array in TOGGLES:
		var box := CheckBox.new()
		box.text = entry[0]
		var setting: String = entry[1]
		box.toggled.connect(func(on: bool) -> void:
			_set_setting(setting, on)
			refresh())
		column.add_child(box)
		_toggles[setting] = box
	# Les touches : un bouton par action ; on clique, puis on appuie sur la nouvelle touche.
	var keys_title := Label.new()
	keys_title.text = "OPTIONS_KEYS"
	keys_title.add_theme_color_override(&"font_color", DecoStyle.GOLD)
	column.add_child(keys_title)
	var keys := GridContainer.new()
	keys.columns = 4
	keys.add_theme_constant_override(&"h_separation", 14)
	column.add_child(keys)
	for action: String in GameSettings.REBINDABLE_ACTIONS:
		var label := Label.new()
		label.text = "ACTION_NAME_" + action.to_upper()
		keys.add_child(label)
		var button := Button.new()
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.custom_minimum_size = Vector2(110, 0)
		button.pressed.connect(func() -> void: _start_rebind(action))
		keys.add_child(button)
		_key_buttons[action] = button
	var reset := Button.new()
	reset.text = "OPTIONS_RESET_KEYS"
	reset.pressed.connect(func() -> void:
		Settings.reset_key_bindings()
		refresh())
	column.add_child(reset)
	_back_button = Button.new()
	_back_button.text = "OPTIONS_BACK"
	_back_button.pressed.connect(close)
	column.add_child(_back_button)


func _ready() -> void:
	refresh()


func _input(event: InputEvent) -> void:
	if _rebinding.is_empty():
		return
	# B sur la manette annule aussi (on ne change que les touches du clavier).
	if event is InputEventJoypadButton and event.is_action_pressed(&"ui_cancel"):
		_rebinding = ""
		refresh()
		get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey or not event.is_pressed():
		return
	var key := event as InputEventKey
	# Échap annule ; toute autre touche devient la touche de l'action.
	if key.physical_keycode != KEY_ESCAPE:
		Settings.bind_key(_rebinding, key.physical_keycode)
	_rebinding = ""
	refresh()
	get_viewport().set_input_as_handled()


func _start_rebind(action: String) -> void:
	_rebinding = action
	_key_buttons[action].text = tr("OPTIONS_PRESS_KEY")


func _unhandled_input(event: InputEvent) -> void:
	if visible and _rebinding.is_empty() and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")):
		close()
		get_viewport().set_input_as_handled()


## Montre les valeurs actuelles des réglages.
func refresh() -> void:
	for setting: String in _sliders:
		_sliders[setting].set_value_no_signal(float(Settings.get(setting)))
	for setting: String in _toggles:
		_toggles[setting].set_pressed_no_signal(bool(Settings.get(setting)))
	for action: String in _key_buttons:
		_key_buttons[action].text = GameSettings.get_key_name(action)
	var name_key: String = PauseMenu.LANGUAGE_NAME_KEYS.get(Settings.locale, "LANGUAGE_NAME_FR")
	_language_button.text = tr("PAUSE_LANGUAGE") % tr(name_key)
	_window_size_button.text = tr("OPTIONS_WINDOW_SIZE") % ("%d × %d" % [Settings.window_size.x, Settings.window_size.y])
	_window_size_button.disabled = Settings.fullscreen
	var fps_text := tr("OPTIONS_FPS_UNLIMITED") if Settings.max_fps == 0 else str(Settings.max_fps)
	_fps_button.text = tr("OPTIONS_MAX_FPS") % fps_text


func open() -> void:
	refresh()
	visible = true
	_language_button.grab_focus()


func close() -> void:
	visible = false
	closed.emit()


## Change un réglage, l'applique et l'enregistre (Settings.changed déclenche la sauvegarde).
func _set_setting(setting: String, value: Variant) -> void:
	if typeof(Settings.get(setting)) == TYPE_INT:
		value = int(value)
	Settings.set(setting, value)
	if setting == "quality":
		Settings.quality_chosen = true
	Settings.apply()
	# La qualité et la qualité automatique dépendent l'une de l'autre.
	if setting == "quality" or setting == "auto_quality":
		refresh()


func _next_window_size() -> void:
	var sizes := GameSettings.get_window_sizes()
	var index := sizes.find(Settings.window_size)
	Settings.window_size = sizes[(index + 1) % sizes.size()]
	Settings.apply()
	refresh()


func _next_max_fps() -> void:
	var choices := GameSettings.FPS_CHOICES
	var index := choices.find(Settings.max_fps)
	Settings.max_fps = choices[(index + 1) % choices.size()]
	Settings.apply()
	refresh()


func _next_language() -> void:
	var locales := GameSettings.SUPPORTED_LOCALES
	var index := locales.find(Settings.locale)
	Settings.locale = locales[(index + 1) % locales.size()]
	Settings.apply()
	refresh()
