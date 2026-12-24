class_name Letterbox
extends CanvasLayer
## Deux bandes noires qui glissent en haut et en bas pendant une conversation, comme au cinéma.

const HEIGHT_RATIO: float = 0.065
const SLIDE_TIME: float = 0.45

var _shown: bool = false
var _amount: float = 0.0
var _top: ColorRect
var _bottom: ColorRect
var _tween: Tween


func _init() -> void:
	layer = 3
	_top = ColorRect.new()
	_bottom = ColorRect.new()
	for bar: ColorRect in [_top, _bottom]:
		bar.color = Color(0.02, 0.018, 0.015)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bar)
	visible = false


func is_shown() -> bool:
	return _shown


func set_shown(value: bool) -> void:
	if value == _shown:
		return
	_shown = value
	visible = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_amount, _amount, 1.0 if value else 0.0, SLIDE_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not value:
		_tween.tween_callback(hide)


func _set_amount(value: float) -> void:
	_amount = value
	var screen := get_viewport().get_visible_rect().size
	var height := screen.y * HEIGHT_RATIO
	for bar: ColorRect in [_top, _bottom]:
		bar.size = Vector2(screen.x, height)
	_top.position = Vector2(0.0, -height * (1.0 - value))
	_bottom.position = Vector2(0.0, screen.y - height * value)
