class_name NotebookCanvas
extends Control
## Une grande planche qu'on déplace et qu'on agrandit, avec des vignettes à choisir : la base du
## schéma de l'enquête (NotebookBoard) et de la frise de la journée (NotebookDay).
## Souris : glisser pour se déplacer, molette pour zoomer, clic pour choisir. Clavier et manette : les
## flèches passent à la vignette voisine, la planche suit ; le stick droit la fait glisser.

## Une vignette est choisie ("" : aucune).
signal selected(id: String)

const BACKGROUND: Color = Color(0.055, 0.06, 0.085)
const GRID: Color = Color(0.85, 0.67, 0.32, 0.045)
const GRID_STEP: float = 240.0
const MIN_ZOOM: float = 0.42
const MAX_ZOOM: float = 1.5
## En ouvrant le carnet, on ne descend pas sous ce zoom : les titres restent lisibles.
const READING_ZOOM: float = 0.86
const ZOOM_STEP: float = 1.13
const PAN_SPEED: float = 1100.0
## La planche rejoint sa cible en douceur (plus grand = plus vite).
const FOLLOW: float = 11.0
## En dessous de ce déplacement (pixels), un clic reste un clic.
const DRAG_START: float = 5.0

## La vignette choisie.
var selection: String = ""
## Les vignettes : identifiant → rectangle sur la planche.
var _places: Dictionary[String, Rect2] = {}
var _center: Vector2 = Vector2.ZERO
var _target_center: Vector2 = Vector2.ZERO
var _zoom: float = 0.8
var _target_zoom: float = 0.8
var _hovered: String = ""
var _pressed: bool = false
var _dragging: bool = false
var _press_at: Vector2 = Vector2.ZERO


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var stick := Gamepad.get_look_vector()
	if stick != Vector2.ZERO:
		_target_center = _clamped(_target_center + stick * PAN_SPEED * delta / _zoom)
	var weight := 1.0 - exp(-FOLLOW * delta)
	if not is_equal_approx(_zoom, _target_zoom) or _center.distance_to(_target_center) > 0.05:
		_zoom = lerpf(_zoom, _target_zoom, weight)
		_center = _center.lerp(_target_center, weight)
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null:
		if button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom_at(button.position, ZOOM_STEP if button.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / ZOOM_STEP)
			accept_event()
		elif button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed:
				_pressed = true
				_dragging = false
				_press_at = button.position
			else:
				if _pressed and not _dragging:
					select(card_at(button.position))
				_pressed = false
				_dragging = false
			accept_event()
	var motion := event as InputEventMouseMotion
	if motion != null:
		if _pressed and (_dragging or motion.position.distance_to(_press_at) > DRAG_START):
			_dragging = true
			_center = _clamped(_center - motion.relative / _zoom)
			_target_center = _center
			queue_redraw()
		else:
			_hover(card_at(motion.position))


## Choisit une vignette (ou aucune). follow : la planche glisse pour la montrer au milieu.
func select(id: String, follow: bool = false) -> void:
	if not id.is_empty() and not _places.has(id):
		return
	var changed := selection != id
	selection = id
	if follow and not id.is_empty():
		_target_center = _clamped(_places[id].get_center())
	queue_redraw()
	if changed:
		selected.emit(id)


## Passe à la vignette la plus proche dans cette direction (flèches, croix, stick gauche).
func move_selection(direction: Vector2) -> void:
	if _places.is_empty():
		return
	if selection.is_empty():
		select(_nearest(_center), true)
		return
	var from := _places[selection].get_center()
	var best := ""
	var best_score := INF
	for id: String in _places:
		var way := _places[id].get_center() - from
		var ahead := way.dot(direction)
		if id == selection or ahead <= 1.0:
			continue
		# Droit devant d'abord : s'écarter de l'axe coûte plus cher que d'aller loin.
		var score := ahead + 2.2 * absf(way.dot(direction.orthogonal()))
		if score < best_score:
			best_score = score
			best = id
	if not best.is_empty():
		select(best, true)
		UiFeel.play(&"hover")


## Cadre la planche, sans animation : toutes les vignettes si elles restent lisibles, sinon de quoi
## lire autour de ce point.
func frame(focus: Vector2) -> void:
	var box := _bounds()
	var room := (size - Vector2(60, 60)).max(Vector2(100, 100))
	var whole := minf(room.x / maxf(box.size.x, 1.0), room.y / maxf(box.size.y, 1.0))
	_target_zoom = clampf(whole, READING_ZOOM, 1.0)
	_target_center = box.get_center() if whole >= READING_ZOOM else _clamped(focus)
	_zoom = _target_zoom
	_center = _target_center
	queue_redraw()


func get_places() -> Dictionary[String, Rect2]:
	return _places


## La vignette sous ce point de l'écran ("" s'il n'y en a pas).
func card_at(point: Vector2) -> String:
	var world := (point - size * 0.5) / _zoom + _center
	for id: String in _places:
		if _places[id].has_point(world):
			return id
	return ""


func _hover(id: String) -> void:
	if id == _hovered:
		return
	_hovered = id
	mouse_default_cursor_shape = Control.CURSOR_ARROW if id.is_empty() else Control.CURSOR_POINTING_HAND
	queue_redraw()


func _zoom_at(point: Vector2, factor: float) -> void:
	var before := (point - size * 0.5) / _target_zoom + _target_center
	_target_zoom = clampf(_target_zoom * factor, MIN_ZOOM, MAX_ZOOM)
	# Le point sous la souris reste sous la souris.
	_target_center = _clamped(before - (point - size * 0.5) / _target_zoom)
	queue_redraw()


func _bounds() -> Rect2:
	var box := Rect2()
	var first := true
	for id: String in _places:
		box = _places[id] if first else box.merge(_places[id])
		first = false
	return box


func _clamped(point: Vector2) -> Vector2:
	var box := _bounds()
	return point.clamp(box.position, box.end)


func _nearest(point: Vector2) -> String:
	var best := ""
	for id: String in _places:
		if best.is_empty() or _places[id].get_center().distance_to(point) < _places[best].get_center().distance_to(point):
			best = id
	return best


# --- Dessin ------------------------------------------------------------------------------

func _to_screen(point: Vector2) -> Vector2:
	return (point - _center) * _zoom + size * 0.5


func _rect_to_screen(rect: Rect2) -> Rect2:
	return Rect2(_to_screen(rect.position), rect.size * _zoom)


## Le fond : bleu nuit, une fine grille de losanges dorés.
func _draw_background() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACKGROUND)
	var step := GRID_STEP * _zoom
	var origin := _to_screen(Vector2.ZERO)
	var reach := size.x + size.y
	var first := fposmod(origin.x + origin.y, step) - step
	var x := first
	while x < reach + step:
		draw_line(Vector2(x, 0), Vector2(x - size.y, size.y), GRID, 1.0)
		x += step
	x = fposmod(origin.x - origin.y, step) - step - size.y
	while x < size.x + step:
		draw_line(Vector2(x, 0), Vector2(x + size.y, size.y), GRID, 1.0)
		x += step


## Un titre centré dans un rectangle, sur deux lignes au plus, réduit s'il est trop long.
func _draw_title(text: String, rect: Rect2, base_size: float, color: Color, font: Font = null) -> void:
	var used := font if font != null else DecoStyle.card_font()
	var font_size := maxi(int(base_size * _zoom), 6)
	var measure := used.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_size)
	while (measure.y > rect.size.y or measure.x > rect.size.x + 1.0) and font_size > 6:
		font_size -= 1
		measure = used.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_size)
	var top := rect.position.y + (rect.size.y - measure.y) * 0.5 + used.get_ascent(font_size)
	draw_multiline_string(used, Vector2(rect.position.x, top), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_size, 3, color)
