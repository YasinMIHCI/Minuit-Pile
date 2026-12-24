class_name Crosshair
extends Control
## Le viseur : un point discret, qui s'ouvre en anneau doré quand on vise quelque chose, et qui
## « claque » quand on agit. Accessibilité : plus gros, plus contrasté (Settings.large_crosshair).

const DOT_RADIUS: float = 2.6
const RING_RADIUS: float = 11.0
const RING_WIDTH: float = 2.0
const OPEN_SPEED: float = 16.0
const POP_SPEED: float = 7.0
const LARGE_FACTOR: float = 2.0

var _focused: bool = false
## 0 = point, 1 = anneau.
var _open: float = 0.0
## Le claquement d'une action : 1 puis 0.
var _pop: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_focused(focused: bool) -> void:
	_focused = focused


func is_focused() -> bool:
	return _focused


## Une action vient d'être faite.
func pop() -> void:
	_pop = 1.0
	queue_redraw()


func _process(delta: float) -> void:
	var wanted := 1.0 if _focused else 0.0
	if is_equal_approx(_open, wanted) and _pop <= 0.0:
		return
	_open = lerpf(_open, wanted, 1.0 - exp(-OPEN_SPEED * delta))
	if absf(_open - wanted) < 0.01:
		_open = wanted
	_pop = maxf(0.0, _pop - delta * POP_SPEED)
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var scale_factor := LARGE_FACTOR if Settings.large_crosshair else 1.0
	var plain := Color(1.0, 0.9, 0.4) if Settings.large_crosshair else Color(1, 1, 1, 0.8)
	var color := plain.lerp(DecoStyle.GOLD.lightened(0.25), _open)
	var dot := DOT_RADIUS * scale_factor * (1.0 - 0.25 * _open)
	draw_circle(center, dot + 1.2 * scale_factor, Color(0, 0, 0, 0.45), true, -1.0, true)
	draw_circle(center, dot, color, true, -1.0, true)
	if _open < 0.02:
		return
	var radius := (RING_RADIUS * _open - 4.0 * _pop * (1.0 - _pop) * 4.0) * scale_factor
	if radius <= 1.0:
		return
	var width := RING_WIDTH * scale_factor
	draw_arc(center, radius, 0.0, TAU, 40, Color(0, 0, 0, 0.45 * _open), width + 2.0 * scale_factor, true)
	draw_arc(center, radius, 0.0, TAU, 40, Color(color, _open), width, true)
