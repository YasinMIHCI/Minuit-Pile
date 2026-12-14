class_name Subtitles
extends CanvasLayer
## Les sous-titres des conversations entre personnages, en bas de l'écran.
## Derrière une porte, le nom est remplacé par « Derrière la porte » et une partie
## des mots manque (voir Muffle). Cachés pendant une conversation avec le joueur.

const GROUP: StringName = &"subtitles"
const FADE_TIME: float = 0.15

var _line_key: String = ""
var _direction: int = 0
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
func show_line(line_key: String, speaker_id: StringName, text: String, muffled: bool, understood: bool = true, source: Vector3 = Vector3.INF) -> void:
	var key := "%s|%s|%s" % [line_key, muffled, understood]
	var direction := get_direction(source)
	if key == _line_key and _panel.visible and direction == _direction:
		return
	_line_key = key
	_direction = direction
	_apply_style()
	if muffled:
		_speaker.text = tr("SUBTITLE_MUFFLED").to_upper()
		_speaker.add_theme_color_override(&"font_color", DecoStyle.MUTED)
		_text.text = "[i]%s[/i]" % Muffle.muffle(text, line_key, understood)
		_text.add_theme_color_override(&"default_color", DecoStyle.MUTED)
	else:
		_speaker.text = CharacterLibrary.get_display_name(speaker_id).to_upper()
		_speaker.add_theme_color_override(&"font_color", DecoStyle.GOLD)
	# Accessibilité : une flèche dit si la voix vient de la gauche ou de la droite.
	if direction < 0:
		_speaker.text = "‹ " + _speaker.text
	elif direction > 0:
		_speaker.text = _speaker.text + " ›"
		_text.text = text
		_text.add_theme_color_override(&"default_color", DecoStyle.CREAM)
	_fade_to(1.0)


## D'où vient une voix pour le joueur : -1 à gauche, 1 à droite, 0 devant (ou inconnu,
## ou l'option « direction des voix » coupée).
func get_direction(source: Vector3) -> int:
	if not Settings.voice_direction or not source.is_finite():
		return 0
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return 0
	var local := camera.global_transform.affine_inverse() * source
	# Devant le joueur, dans un cône d'une trentaine de degrés : pas de flèche.
	if local.z < 0.0 and absf(local.x) < -local.z * 0.6:
		return 0
	return -1 if local.x < 0.0 else 1


## Le fond des sous-titres : sombre et transparent, ou opaque (option d'accessibilité).
func _apply_style() -> void:
	var style := DecoStyle.night_panel(28.0, 14.0)
	if Settings.subtitle_background and style is StyleBoxFlat:
		(style as StyleBoxFlat).bg_color = Color(0.0, 0.0, 0.0, 1.0)
	_panel.add_theme_stylebox_override(&"panel", style)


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
