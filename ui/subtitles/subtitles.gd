class_name Subtitles
extends CanvasLayer
## Les sous-titres des conversations entre personnages, en bas de l'écran.
## Derrière une porte, le nom est remplacé par « Derrière la porte » et une partie
## des mots manque (voir Muffle). Cachés pendant une conversation avec le joueur.

const GROUP: StringName = &"subtitles"
const FADE_TIME: float = 0.15

var _line_key: String = ""
var _fade: Tween

@onready var _panel: PanelContainer = %Panel
@onready var _speaker: Label = %Speaker
@onready var _text: RichTextLabel = %Text


func _ready() -> void:
	add_to_group(GROUP)
	_panel.add_theme_stylebox_override(&"panel", DecoStyle.night_panel(28.0, 14.0))
	(_panel.get_parent() as Control).theme = DecoStyle.get_theme()
	_speaker.add_theme_font_override(&"font", DecoStyle.title_font())
	_speaker.add_theme_color_override(&"font_color", DecoStyle.GOLD)
	_text.add_theme_font_override(&"normal_font", DecoStyle.body_font())
	_text.add_theme_font_override(&"italics_font", DecoStyle.body_italic_font())
	_text.add_theme_font_override(&"bold_font", DecoStyle.body_bold_font())
	_panel.modulate.a = 0.0
	_panel.visible = false


## Affiche une réplique. line_key identifie la réplique (pour ne pas la réafficher en boucle).
func show_line(line_key: String, speaker_id: StringName, text: String, muffled: bool, understood: bool = true) -> void:
	var key := "%s|%s|%s" % [line_key, muffled, understood]
	if key == _line_key and _panel.visible:
		return
	_line_key = key
	if muffled:
		_speaker.text = tr("SUBTITLE_MUFFLED").to_upper()
		_speaker.add_theme_color_override(&"font_color", DecoStyle.MUTED)
		_text.text = "[i]%s[/i]" % Muffle.muffle(text, line_key, understood)
		_text.add_theme_color_override(&"default_color", DecoStyle.MUTED)
	else:
		_speaker.text = CharacterLibrary.get_display_name(speaker_id).to_upper()
		_speaker.add_theme_color_override(&"font_color", DecoStyle.GOLD)
		_text.text = text
		_text.add_theme_color_override(&"default_color", DecoStyle.CREAM)
	_fade_to(1.0)


## Cache le sous-titre affiché.
func clear() -> void:
	if _line_key.is_empty():
		return
	_line_key = ""
	_fade_to(0.0)


## Vrai si un sous-titre est affiché.
func is_showing() -> bool:
	return not _line_key.is_empty()


## Le texte affiché (sans les balises), pour les tests.
func get_shown_text() -> String:
	return _text.get_parsed_text() if is_showing() else ""


func get_shown_speaker() -> String:
	return _speaker.text if is_showing() else ""


func _fade_to(alpha: float) -> void:
	if _fade != null and _fade.is_valid():
		_fade.kill()
	if alpha > 0.0:
		_panel.visible = true
	_fade = create_tween()
	_fade.tween_property(_panel, ^"modulate:a", alpha, FADE_TIME)
	if alpha <= 0.0:
		_fade.tween_callback(_panel.hide)
