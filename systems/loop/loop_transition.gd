class_name LoopTransition
extends CanvasLayer
## L'écran de fin de boucle : fondu au noir, une phrase, puis l'heure du retour (9h00).
## Il appartient au singleton Loop, donc il survit au rechargement du manoir.
## L'effet visuel définitif de la montre viendra à l'étape 6.4.

const FADE_OUT_TIME: float = 1.2
const TEXT_FADE_TIME: float = 0.4
const TEXT_HOLD_TIME: float = 1.6
const FADE_IN_TIME: float = 1.0

var _black: ColorRect
var _label: Label


func _init() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS

	_black = ColorRect.new()
	_black.color = Color(0.0, 0.0, 0.0, 0.0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_black)

	_label = Label.new()
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override(&"font_size", 48)
	_label.modulate.a = 0.0
	add_child(_label)


## Fondu au noir (après un délai), puis affiche text.
func play_out(text: String, delay: float) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay, true, false, true).timeout
	var tween := create_tween()
	tween.tween_property(_black, ^"color:a", 1.0, FADE_OUT_TIME)
	await tween.finished
	await _show_text(text)


## Affiche text sur fond noir, puis rallume l'image.
func play_in(text: String) -> void:
	await _show_text(text)
	var tween := create_tween()
	tween.tween_property(_black, ^"color:a", 0.0, FADE_IN_TIME)
	await tween.finished


func _show_text(text: String) -> void:
	_label.text = text
	var tween := create_tween()
	tween.tween_property(_label, ^"modulate:a", 1.0, TEXT_FADE_TIME)
	tween.tween_interval(TEXT_HOLD_TIME)
	tween.tween_property(_label, ^"modulate:a", 0.0, TEXT_FADE_TIME)
	await tween.finished
