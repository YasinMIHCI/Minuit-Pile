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


func _ready() -> void:
	visible = false
	(%Box as Control).theme = DecoStyle.get_theme()
	var title := $Box/Title as Label
	title.add_theme_font_override(&"font", DecoStyle.display_font())
	title.add_theme_color_override(&"font_color", DecoStyle.GOLD)
	_resume_button.pressed.connect(resume)
	_language_button.pressed.connect(next_language)
	(%Quit as Button).pressed.connect(_on_quit_pressed)
	Settings.changed.connect(_refresh_language_button)
	_refresh_language_button()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"pause"):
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


func _on_quit_pressed() -> void:
	get_tree().quit()
