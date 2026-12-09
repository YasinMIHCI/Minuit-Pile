class_name PocketWatch
extends Control
## La montre à gousset du détective, dessinée en 2D en bas à droite de l'écran.
## On la sort avec une touche pour lire l'heure (il n'y a pas d'horloge affichée à l'écran).
## En maintenant la touche du remontoir, le détective recommence la journée.
## Le style Art déco définitif viendra à l'étape 4.3.

## Durée d'appui sur le remontoir pour recommencer la journée, en secondes.
const REWIND_HOLD_TIME: float = 2.0
const RADIUS: float = 125.0
## Distance entre le centre de la montre et le coin bas-droit de l'écran.
const CORNER_OFFSET: Vector2 = Vector2(210.0, 210.0)
const SLIDE_TIME: float = 0.35

const GOLD_DARK: Color = Color(0.45, 0.32, 0.12)
const GOLD: Color = Color(0.83, 0.65, 0.3)
const FACE: Color = Color(0.96, 0.93, 0.84)
const INK: Color = Color(0.1, 0.08, 0.06)
const REWIND_COLOR: Color = Color(1.0, 0.88, 0.55)

## Vrai quand la montre est sortie.
var is_out: bool = false
## Vrai si le remontoir peut être utilisé.
var rewind_enabled: bool = true

## 0 = montre sortie, 1 = montre rangée sous l'écran.
var _slide: float = 1.0
var _rewind_progress: float = 0.0
var _slide_tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_update_rewind(delta)
	queue_redraw()


func show_watch() -> void:
	if is_out:
		return
	is_out = true
	visible = true
	_animate_slide(0.0, false)


func hide_watch() -> void:
	if not is_out:
		return
	is_out = false
	_rewind_progress = 0.0
	_animate_slide(1.0, true)


func toggle() -> void:
	if is_out:
		hide_watch()
	else:
		show_watch()


## Progression du remontoir, de 0 à 1.
func get_rewind_progress() -> float:
	return _rewind_progress


func _update_rewind(delta: float) -> void:
	var holding := is_out and rewind_enabled and not Loop.is_ending and Input.is_action_pressed(&"rewind")
	if holding:
		_rewind_progress = minf(_rewind_progress + delta / REWIND_HOLD_TIME, 1.0)
		if _rewind_progress >= 1.0:
			_rewind_progress = 0.0
			Loop.end_loop(LoopManager.EndReason.MANUAL)
	else:
		_rewind_progress = move_toward(_rewind_progress, 0.0, delta * 2.0)


func _animate_slide(target: float, hide_after: bool) -> void:
	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()
	_slide_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_slide_tween.tween_property(self, ^"_slide", target, SLIDE_TIME)
	if hide_after:
		_slide_tween.tween_callback(hide)


func _draw() -> void:
	var hidden_offset := Vector2(0.0, _slide * (RADIUS * 2.0 + CORNER_OFFSET.y + 80.0))
	var center := size - CORNER_OFFSET + hidden_offset

	# Chaîne qui descend hors de l'écran.
	draw_line(center + Vector2(0.0, -RADIUS - 50.0), center + Vector2(-60.0, -RADIUS - 140.0), GOLD_DARK, 4.0, true)

	# Boîtier, couronne et anneau.
	draw_circle(center + Vector2(0.0, -RADIUS - 44.0), 13.0, GOLD, false, 5.0, true)
	draw_rect(Rect2(center + Vector2(-12.0, -RADIUS - 34.0), Vector2(24.0, 22.0)), GOLD)
	draw_circle(center, RADIUS + 16.0, GOLD_DARK, true, -1.0, true)
	draw_circle(center, RADIUS + 10.0, GOLD, true, -1.0, true)
	draw_circle(center, RADIUS, FACE, true, -1.0, true)

	# Graduations : 60 minutes, plus marquées toutes les 5.
	for i: int in 60:
		var angle := TAU * i / 60.0
		var direction := Vector2(sin(angle), -cos(angle))
		var is_hour := i % 5 == 0
		var inner := RADIUS - (16.0 if is_hour else 7.0)
		draw_line(center + direction * inner, center + direction * (RADIUS - 4.0), INK, 4.0 if is_hour else 1.5, true)

	# Aiguilles.
	var precise := Clock.get_precise_minute()
	var minute_angle := TAU * fposmod(precise, 60.0) / 60.0
	var hour_angle := TAU * fposmod(GameClock.START_HOUR + precise / 60.0, 12.0) / 12.0
	_draw_hand(center, hour_angle, RADIUS * 0.52, 7.0)
	_draw_hand(center, minute_angle, RADIUS * 0.8, 4.0)
	draw_circle(center, 8.0, INK, true, -1.0, true)

	# Progression du remontoir.
	if _rewind_progress > 0.0:
		draw_arc(center, RADIUS + 28.0, -PI / 2.0, -PI / 2.0 + TAU * _rewind_progress, 96, REWIND_COLOR, 7.0, true)

	# Indication sous la montre.
	if is_out and rewind_enabled:
		var font := get_theme_default_font()
		var font_size := 20
		var text := tr("WATCH_REWIND_HINT") % InputLabels.get_action_label(&"rewind")
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
		var text_position := center + Vector2(-text_size.x * 0.5, RADIUS + 56.0)
		draw_string_outline(font, text_position, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, 6, Color(0.0, 0.0, 0.0, 0.8))
		draw_string(font, text_position, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color(1.0, 1.0, 1.0, 0.92))


func _draw_hand(center: Vector2, angle: float, length: float, width: float) -> void:
	var direction := Vector2(sin(angle), -cos(angle))
	draw_line(center - direction * length * 0.15, center + direction * length, INK, width, true)
