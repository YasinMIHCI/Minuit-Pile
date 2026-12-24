class_name ActionPrompt
extends VBoxContainer
## L'invite d'action sous le viseur : une touche dorée et son verbe (« [E] Ouvrir »), une ligne par
## action. Elle arrive en fondu avec un petit élan, et repart aussitôt qu'on ne vise plus rien.

const FADE_IN_TIME: float = 0.12
const FADE_OUT_TIME: float = 0.08
const START_SCALE: float = 0.9
const FONT_SIZE: int = 27

var _rows: Array[PackedStringArray] = []
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_BEGIN
	add_theme_constant_override(&"separation", 8)
	modulate.a = 0.0


## Montre des actions : chacune est [touche, verbe]. Une liste vide cache l'invite.
func show_actions(rows: Array[PackedStringArray]) -> void:
	if rows == _rows:
		return
	var was_empty := _rows.is_empty()
	_rows = rows.duplicate()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	if rows.is_empty():
		_tween.tween_property(self, ^"modulate:a", 0.0, FADE_OUT_TIME)
		return
	_rebuild()
	pivot_offset = Vector2(size.x * 0.5, 0.0)
	if was_empty:
		scale = Vector2.ONE * START_SCALE
	_tween.tween_property(self, ^"modulate:a", 1.0, FADE_IN_TIME)
	_tween.tween_property(self, ^"scale", Vector2.ONE, FADE_IN_TIME * 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func get_rows() -> Array[PackedStringArray]:
	return _rows


func _rebuild() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	for row: PackedStringArray in _rows:
		var line := HBoxContainer.new()
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_constant_override(&"separation", 12)
		var key := PanelContainer.new()
		key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		key.add_theme_stylebox_override(&"panel", _key_box())
		key.add_child(_label(row[0], DecoStyle.title_font(), DecoStyle.INK, 22, 0))
		line.add_child(key)
		line.add_child(_label(row[1], DecoStyle.body_font(), DecoStyle.CREAM, FONT_SIZE, 8))
		add_child(line)


static func _label(text: String, font: Font, color: Color, font_size: int, outline: int) -> Label:
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override(&"font", font)
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	if outline > 0:
		label.add_theme_constant_override(&"outline_size", outline)
		label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.85))
	return label


## Une touche de machine à écrire : laiton, avec une ombre en dessous.
static func _key_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = DecoStyle.GOLD
	box.border_color = DecoStyle.GOLD_DARK
	box.set_border_width_all(2)
	box.border_width_bottom = 5
	box.set_corner_radius_all(6)
	box.content_margin_left = 12.0
	box.content_margin_right = 12.0
	box.content_margin_top = 3.0
	box.content_margin_bottom = 2.0
	return box
