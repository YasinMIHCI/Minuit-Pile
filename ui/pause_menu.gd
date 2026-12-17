class_name PauseMenu
extends CanvasLayer
## Le menu pause (touche Échap) : le jeu et l'horloge s'arrêtent.
## On y choisit aussi la langue (français ou anglais), gardée avec la sauvegarde.

## Le nom de chaque langue, écrit dans cette langue (« Français », « English »).
const LANGUAGE_NAME_KEYS: Dictionary[String, String] = {
	"fr": "LANGUAGE_NAME_FR",
	"en": "LANGUAGE_NAME_EN",
}

@onready var _resume_button: Button = %Resume
@onready var _language_button: Button = %Language
var _options: OptionsPanel
var _controls: ControlsPanel


func _ready() -> void:
	visible = false
	(%Box as Control).theme = DecoStyle.get_theme()
	var title := $Box/Title as Label
	title.add_theme_font_override(&"font", DecoStyle.display_font())
	title.add_theme_color_override(&"font_color", DecoStyle.GOLD)
	_resume_button.pressed.connect(resume)
	_language_button.pressed.connect(next_language)
	(%Quit as Button).pressed.connect(_on_quit_pressed)
	(%Options as Button).pressed.connect(open_options)
	(%MainMenu as Button).pressed.connect(go_to_main_menu)
	var options_center := CenterContainer.new()
	options_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	options_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(options_center)
	_options = OptionsPanel.new()
	_options.visible = false
	_options.closed.connect(func() -> void:
		(%Box as Control).visible = true
		_resume_button.grab_focus())
	options_center.add_child(_options)
	# Les commandes : un bouton juste après « Options ».
	var controls_button := Button.new()
	controls_button.text = "PAUSE_CONTROLS"
	controls_button.custom_minimum_size = Vector2(0, 60)
	controls_button.add_theme_font_size_override(&"font_size", 28)
	controls_button.pressed.connect(open_controls)
	%Box.add_child(controls_button)
	%Box.move_child(controls_button, (%Options as Control).get_index() + 1)
	_controls = ControlsPanel.new()
	_controls.visible = false
	_controls.closed.connect(func() -> void:
		(%Box as Control).visible = true
		controls_button.grab_focus())
	options_center.add_child(_controls)
	# Manette débranchée en pleine partie : on met en pause (on ne joue plus).
	Input.joy_connection_changed.connect(func(_device: int, connected: bool) -> void:
		if not connected and Gamepad.using_gamepad:
			open())
	Settings.changed.connect(_refresh_language_button)
	_refresh_language_button()
	Achievements.steam.overlay_toggled.connect(func(active: bool) -> void:
		if active:
			open())


## Le jeu se met en pause quand on passe à une autre fenêtre (réglage des options).
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and Settings.pause_on_focus_loss and not Debug.scripted_run:
		open()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"pause"):
		return
	if _options.visible or _controls.visible:
		return
	if visible:
		resume()
	else:
		open()
	get_viewport().set_input_as_handled()


func open() -> void:
	if Loop.is_ending or get_tree().paused:
		return
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_resume_button.grab_focus()


func resume() -> void:
	visible = false
	get_tree().paused = false


## Passe à la langue suivante (français → anglais → français…) et l'enregistre.
func next_language() -> void:
	var locales := GameSettings.SUPPORTED_LOCALES
	var index := locales.find(Settings.locale)
	Settings.locale = locales[(index + 1) % locales.size()]
	Settings.apply()
	Save.save_game()


func get_language_text() -> String:
	return _language_button.text


func _refresh_language_button() -> void:
	var name_key: String = LANGUAGE_NAME_KEYS.get(Settings.locale, "LANGUAGE_NAME_FR")
	_language_button.text = tr("PAUSE_LANGUAGE") % tr(name_key)


## Ouvre les options (le menu pause se cache derrière).
func open_options() -> void:
	(%Box as Control).visible = false
	_options.open()


## Ouvre la liste des commandes.
func open_controls() -> void:
	(%Box as Control).visible = false
	_controls.open()


## Quitte la boucle en cours pour l'écran-titre. Rien n'est perdu : les souvenirs sont
## déjà enregistrés, et la boucle reprendra à son début.
func go_to_main_menu() -> void:
	visible = false
	get_tree().paused = false
	get_tree().change_scene_to_file(LoopManager.TITLE_SCENE)


func _on_quit_pressed() -> void:
	get_tree().quit()
