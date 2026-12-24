class_name DocumentView
extends CanvasLayer
## La lecture d'un document : une feuille de papier au milieu de l'écran, sur le jeu assombri.
## On la repose avec E, Échap ou clic droit. Le temps continue pendant qu'on lit.

## Émis quand on repose le document.
signal closed

const PAPER_WIDTH: float = 760.0
const TILT_DEGREES: float = 0.8

var is_open: bool = false

var _paper: PanelContainer
var _title: Label
var _text: RichTextLabel
var _hint: Label


func _ready() -> void:
	layer = 5
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_paper = PanelContainer.new()
	_paper.custom_minimum_size = Vector2(PAPER_WIDTH, 0)
	_paper.add_theme_stylebox_override(&"panel", DecoStyle.paper_panel(44.0))
	_paper.rotation_degrees = TILT_DEGREES
	_paper.resized.connect(func() -> void: _paper.pivot_offset = _paper.size / 2.0)
	center.add_child(_paper)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 18)
	_paper.add_child(column)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.add_theme_font_override(&"font", DecoStyle.display_font())
	_title.add_theme_font_size_override(&"font_size", 34)
	_title.add_theme_color_override(&"font_color", DecoStyle.BURGUNDY)
	column.add_child(_title)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.add_theme_color_override(&"default_color", DecoStyle.INK)
	column.add_child(_text)
	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_override(&"font", DecoStyle.title_font())
	_hint.add_theme_font_size_override(&"font_size", 18)
	_hint.add_theme_color_override(&"font_color", DecoStyle.GOLD_DARK)
	column.add_child(_hint)


## Montre le document.
func open(title_key: String, text_key: String, handwritten: bool) -> void:
	_title.text = tr(title_key)
	var font := DecoStyle.hand_font() if handwritten else DecoStyle.body_font()
	_text.add_theme_font_override(&"normal_font", font)
	_text.add_theme_font_override(&"bold_font", DecoStyle.body_bold_font() if not handwritten else font)
	_text.add_theme_font_size_override(&"normal_font_size", 30 if handwritten else 26)
	_text.add_theme_font_size_override(&"bold_font_size", 30 if handwritten else 26)
	_text.text = tr(text_key)
	_hint.text = tr("DOCUMENT_HINT") % InputLabels.get_action_label(&"interact")
	visible = true
	is_open = true
	UiMotion.deal(_paper, -5.0, TILT_DEGREES)
	UiFeel.play_paper()


func get_title() -> String:
	return _title.text


func get_text() -> String:
	return _text.get_parsed_text()


## Repose le document.
func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	UiFeel.play_paper(-18.0)
	closed.emit()


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	var right_click := event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT
	if right_click or event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
