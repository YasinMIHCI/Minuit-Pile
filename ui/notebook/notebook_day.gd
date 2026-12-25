class_name NotebookDay
extends NotebookCanvas
## La frise de la journée : de 9h à 0h15, ce qu'on sait qu'il va se passer, à son heure. L'outil du
## joueur qui recommence sa journée : « où dois-je être, et quand ? »

const PIXELS_PER_MINUTE: float = 4.6
const NOTE_SIZE: Vector2 = Vector2(216, 86)
const GAP: float = 10.0
const LAST_MINUTE: int = 915

var _notes: Array[Dictionary] = []


func show_knowledge(known: Array[StringName]) -> void:
	_places.clear()
	_notes.clear()
	# Le bout de chaque étage de la frise : une étiquette change d'étage si la place est prise (au-dessus
	# de la ligne, puis en dessous, puis plus haut…).
	var rows: Array[float] = []
	for def: MemoryDef in NotebookModel.get_places(known):
		if def.minute < 0:
			continue
		var card := NotebookCards.find_card(def.memory_id)
		if card.is_empty():
			continue
		var x := def.minute * PIXELS_PER_MINUTE - 14.0
		var row := 0
		while row < rows.size() and rows[row] > x:
			row += 1
		if row == rows.size():
			rows.append(0.0)
		rows[row] = x + NOTE_SIZE.x + GAP
		var floor_number := row / 2
		var y := -40.0 - (floor_number + 1) * (NOTE_SIZE.y + GAP) if row % 2 == 0 else 62.0 + floor_number * (NOTE_SIZE.y + GAP)
		_places[String(def.memory_id)] = Rect2(Vector2(x, y), NOTE_SIZE)
		_notes.append({"def": def, "color": NotebookCards.get_color(card)})
	if not selection.is_empty() and not _places.has(selection):
		selection = ""
	queue_redraw()


## Toujours la journée entière, même avec une seule étiquette.
func _bounds() -> Rect2:
	var day := Rect2(-60, -240, LAST_MINUTE * PIXELS_PER_MINUTE + 220, 480)
	return day if _places.is_empty() else super._bounds().merge(day)


## Cadre la frise sur l'heure qu'il est.
func open_view() -> void:
	frame(Vector2(clampi(Clock.minute, 0, LAST_MINUTE) * PIXELS_PER_MINUTE, 0.0))


func _draw() -> void:
	_draw_background()
	var start := _to_screen(Vector2.ZERO)
	var end := _to_screen(Vector2(LAST_MINUTE * PIXELS_PER_MINUTE, 0))
	for note: Dictionary in _notes:
		_draw_stem(note["def"] as MemoryDef, note["color"] as Color)
	draw_line(start, end, DecoStyle.GOLD, maxf(3.0 * _zoom, 1.5))
	for minute: int in range(0, GameClock.MIDNIGHT, 60):
		var at := _to_screen(Vector2(minute * PIXELS_PER_MINUTE, 0))
		draw_line(at - Vector2(0, 8) * _zoom, at + Vector2(0, 8) * _zoom, DecoStyle.GOLD, maxf(2.0 * _zoom, 1.0))
		_draw_title(GameClock.format_time(minute), Rect2(at + Vector2(-60, 12) * _zoom, Vector2(120, 34) * _zoom), 23.0, DecoStyle.CREAM)
	# Minuit : l'heure qui compte.
	var midnight := _to_screen(Vector2(GameClock.MIDNIGHT * PIXELS_PER_MINUTE, 0))
	draw_circle(midnight, 11.0 * _zoom, DecoStyle.BURGUNDY.lightened(0.25), true, -1.0, true)
	_draw_title(GameClock.format_time(GameClock.MIDNIGHT), Rect2(midnight + Vector2(-60, 14) * _zoom, Vector2(120, 38) * _zoom), 26.0, DecoStyle.BURGUNDY.lightened(0.45))
	# L'heure qu'il est.
	var now := _to_screen(Vector2(clampi(Clock.minute, 0, LAST_MINUTE) * PIXELS_PER_MINUTE, 0))
	draw_line(Vector2(now.x, 0), Vector2(now.x, size.y), Color(DecoStyle.CREAM, 0.22), maxf(2.0 * _zoom, 1.0))
	draw_colored_polygon(PackedVector2Array([now + Vector2(-9, -20) * _zoom, now + Vector2(9, -20) * _zoom, now + Vector2(0, -4) * _zoom]), DecoStyle.CREAM)
	for note: Dictionary in _notes:
		_draw_note(note["def"] as MemoryDef, note["color"] as Color)


func _draw_stem(def: MemoryDef, color: Color) -> void:
	var foot := _to_screen(Vector2(def.minute * PIXELS_PER_MINUTE, 0))
	var box := _rect_to_screen(_places[String(def.memory_id)])
	var top := box.end.y if box.end.y < foot.y else box.position.y
	draw_line(foot, Vector2(foot.x, top), Color(color, 0.55), maxf(2.0 * _zoom, 1.0))
	draw_circle(foot, 4.5 * _zoom, color, true, -1.0, true)


func _draw_note(def: MemoryDef, color: Color) -> void:
	var id := String(def.memory_id)
	var rect := _rect_to_screen(_places[id])
	draw_rect(Rect2(rect.position + Vector2(3, 4) * _zoom, rect.size), Color(0, 0, 0, 0.45))
	draw_rect(rect, Color(0.05, 0.053, 0.07))
	var band := Rect2(rect.position, Vector2(rect.size.x, 25.0 * _zoom))
	draw_rect(band, color)
	_draw_title(NotebookModel.describe_place_time(def), band.grow(-2.0 * _zoom), 18.0, DecoStyle.INK)
	_draw_title(def.get_title(), Rect2(rect.position + Vector2(6, 28) * _zoom, rect.size - Vector2(12, 32) * _zoom), 21.0, DecoStyle.CREAM, DecoStyle.body_font())
	draw_rect(rect, color, false, maxf(1.5 * _zoom, 1.0))
	if id == selection:
		draw_rect(rect.grow(4.0 * _zoom), DecoStyle.CREAM, false, maxf(3.0 * _zoom, 2.0))
	elif id == _hovered:
		draw_rect(rect.grow(3.0 * _zoom), Color(DecoStyle.CREAM, 0.55), false, maxf(2.0 * _zoom, 1.0))
