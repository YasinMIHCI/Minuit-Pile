class_name LoopTransition
extends CanvasLayer
## L'écran de fin de boucle : la montre ramène le temps en arrière (l'image tourne à l'envers,
## perd ses couleurs, la montre apparaît et ses aiguilles s'emballent à reculons), fondu au noir,
## une phrase, puis l'heure du retour (début de la journée).
## Il appartient au singleton Loop, donc il survit au rechargement du manoir.

const REWIND_TIME: float = 1.8
const FADE_OUT_TIME: float = 0.9
const TEXT_FADE_TIME: float = 0.4
const TEXT_HOLD_TIME: float = 1.6
const FADE_IN_TIME: float = 1.0
## Vitesse maximale des aiguilles, en tours par seconde (négatif : à l'envers).
const MAX_SPIN: float = -6.0

var _rewind: ColorRect
var _rewind_material: ShaderMaterial
var _watch: RewindWatch
var _black: ColorRect
var _label: Label
var _whoosh: AudioStreamPlayer
var _ticks: AudioStreamPlayer
var _tick_timer: float = 0.0


func _init() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS

	_rewind = ColorRect.new()
	_rewind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rewind.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rewind_material = ShaderMaterial.new()
	_rewind_material.shader = load("res://shaders/rewind.gdshader") as Shader
	_rewind.material = _rewind_material
	_rewind.visible = false
	add_child(_rewind)

	_black = ColorRect.new()
	_black.color = Color(0.0, 0.0, 0.0, 0.0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_black)

	_watch = RewindWatch.new()
	_watch.modulate.a = 0.0
	add_child(_watch)

	_label = Label.new()
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override(&"font_size", 48)
	_label.modulate.a = 0.0
	add_child(_label)

	_whoosh = AudioStreamPlayer.new()
	_whoosh.stream = SfxSynth.rewind_whoosh()
	_whoosh.volume_db = -6.0
	add_child(_whoosh)
	_ticks = AudioStreamPlayer.new()
	_ticks.stream = SfxSynth.tick()
	_ticks.volume_db = -10.0
	add_child(_ticks)


func _process(delta: float) -> void:
	# Le tic-tac suit la vitesse des aiguilles.
	if absf(_watch.spin_speed) < 0.05 or _watch.modulate.a < 0.05:
		return
	_tick_timer -= delta
	if _tick_timer <= 0.0:
		_ticks.play()
		_tick_timer = clampf(0.5 / absf(_watch.spin_speed), 0.04, 0.5)


## Le retour en arrière (après un délai), le noir, puis affiche text.
func play_out(text: String, delay: float) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay, true, false, true).timeout
	var viewport_size := get_viewport().get_visible_rect().size
	_rewind_material.set_shader_parameter(&"aspect", viewport_size.x / maxf(viewport_size.y, 1.0))
	_rewind_material.set_shader_parameter(&"strength", 0.0)
	_rewind.visible = true
	_watch.spin_speed = -0.3
	_whoosh.play()
	var tween := create_tween().set_parallel(true)
	tween.tween_method(_set_strength, 0.0, 1.0, REWIND_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_watch, ^"modulate:a", 1.0, REWIND_TIME * 0.6)
	tween.tween_property(_watch, ^"spin_speed", MAX_SPIN, REWIND_TIME).set_ease(Tween.EASE_IN)
	tween.chain().tween_property(_black, ^"color:a", 1.0, FADE_OUT_TIME)
	await tween.finished
	_rewind.visible = false
	var fade := create_tween()
	fade.tween_property(_watch, ^"modulate:a", 0.0, 0.3)
	await fade.finished
	_watch.spin_speed = 0.0
	await _show_text(text)


## Le bilan de la boucle sur fond noir : ce qu'on a appris, la question à creuser.
func show_recap(data: Dictionary) -> void:
	if not LoopRecap.has_content(data):
		return
	var recap := LoopRecap.new()
	add_child(recap)
	await recap.play(data)
	recap.queue_free()


## Affiche text sur fond noir, puis rallume l'image.
func play_in(text: String) -> void:
	await _show_text(text)
	var tween := create_tween()
	tween.tween_property(_black, ^"color:a", 0.0, FADE_IN_TIME)
	await tween.finished


func _set_strength(value: float) -> void:
	_rewind_material.set_shader_parameter(&"strength", value)


func _show_text(text: String) -> void:
	_label.text = text
	var tween := create_tween()
	tween.tween_property(_label, ^"modulate:a", 1.0, TEXT_FADE_TIME)
	tween.tween_interval(TEXT_HOLD_TIME)
	tween.tween_property(_label, ^"modulate:a", 0.0, TEXT_FADE_TIME)
	await tween.finished
