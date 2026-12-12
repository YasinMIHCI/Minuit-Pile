@tool
class_name TimelineView
extends Control
## Le dessin de la chronologie (diagramme de Gantt) : une ligne par personnage, du début de la
## journée du manoir à minuit et quart,
## plus une ligne pour les événements. Survoler un morceau affiche le détail.
## Clair = trajet, plein = activité sur place, contour jaune = variante (dépend d'un drapeau).

const NAME_COLUMN: float = 190.0
const HEADER_HEIGHT: float = 26.0
const ROW_HEIGHT: float = 36.0
const PIXELS_PER_MINUTE: float = 1.8
const MARGIN_RIGHT: float = 140.0

const COLOR_GRID: Color = Color(1, 1, 1, 0.08)
const COLOR_GRID_HOUR: Color = Color(1, 1, 1, 0.18)
const COLOR_TEXT: Color = Color(0.92, 0.9, 0.86)
const COLOR_TEXT_DARK: Color = Color(0.08, 0.07, 0.06)
const COLOR_VARIANT: Color = Color(1.0, 0.82, 0.25)
const COLOR_DONE: Color = Color(0.4, 0.85, 0.45)
const COLOR_CANCELLED: Color = Color(0.95, 0.35, 0.3)
const COLOR_LOOP_END: Color = Color(0.85, 0.15, 0.15, 0.8)

var model: TimelineModel = null:
	set(value):
		model = value
		refresh()

var _scale: float = 1.0
var _bars: Dictionary[StringName, Array] = {}
var _marks: Array[TimelineModel.EventMark] = []


func _ready() -> void:
	if Engine.is_editor_hint() and is_part_of_edited_scene():
		return
	_scale = EditorInterface.get_editor_scale() if Engine.is_editor_hint() else 1.0
	mouse_filter = Control.MOUSE_FILTER_STOP


## Relit le modèle (après une simulation) et redessine.
func refresh() -> void:
	_bars.clear()
	_marks.clear()
	if model != null:
		for def: CharacterDef in model.characters:
			_bars[def.character_id] = model.get_bars(def.character_id)
		_marks = model.get_event_marks()
	var rows := (model.characters.size() if model != null else 0) + 1
	custom_minimum_size = Vector2(NAME_COLUMN + (GameClock.END_MINUTE - _first_minute()) * PIXELS_PER_MINUTE + MARGIN_RIGHT, HEADER_HEIGHT + rows * ROW_HEIGHT + 8.0) * _scale
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var font_size := int(get_theme_default_font_size())
	_draw_grid(font, font_size)
	if model == null or model.characters.is_empty():
		draw_string(font, Vector2(8, HEADER_HEIGHT + 22) * _scale, ToolText.text("TIMELINE_EMPTY"), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, COLOR_TEXT)
		return
	for row: int in model.characters.size():
		var def := model.characters[row]
		var top := _row_top(row)
		draw_string(font, Vector2(8 * _scale, top + ROW_HEIGHT * 0.65 * _scale), ToolText.text(def.name_key), HORIZONTAL_ALIGNMENT_LEFT, NAME_COLUMN * _scale - 12, font_size, COLOR_TEXT)
		for bar: TimelineModel.Bar in _bars.get(def.character_id, []):
			_draw_bar(bar, top, font, font_size)
	_draw_events(font, font_size)
	if model.loop_end_minute >= 0:
		var x := _x(model.loop_end_minute)
		draw_line(Vector2(x, HEADER_HEIGHT * _scale), Vector2(x, size.y), COLOR_LOOP_END, 3.0 * _scale)


func _draw_grid(font: Font, font_size: int) -> void:
	for minute: int in range(_first_minute(), GameClock.END_MINUTE + 1, 15):
		var x := _x(minute)
		var is_hour := minute % GameClock.MINUTES_PER_HOUR == 0
		draw_line(Vector2(x, HEADER_HEIGHT * 0.6 * _scale), Vector2(x, size.y), COLOR_GRID_HOUR if is_hour else COLOR_GRID, 1.0)
		if is_hour:
			draw_string(font, Vector2(x + 3 * _scale, HEADER_HEIGHT * 0.7 * _scale), ToolText.format_time(minute), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, COLOR_TEXT)


func _draw_bar(bar: TimelineModel.Bar, top: float, font: Font, font_size: int) -> void:
	var color := _room_color(bar.spot_id)
	var y := top + 4 * _scale
	var height := (ROW_HEIGHT - 8) * _scale
	# Le trajet, en clair.
	if bar.arrival > bar.start:
		draw_rect(Rect2(_x(bar.start), y, _x(bar.arrival) - _x(bar.start), height), Color(color, 0.35))
	# L'activité sur place, en plein.
	var activity_rect := Rect2(_x(bar.arrival), y, maxf(_x(bar.end) - _x(bar.arrival), 0.0), height)
	draw_rect(activity_rect, color)
	if bar.entry != null and bar.entry.is_variant():
		draw_rect(Rect2(_x(bar.start), y, _x(bar.end) - _x(bar.start), height), COLOR_VARIANT, false, 2.0 * _scale)
	if activity_rect.size.x > 40 * _scale:
		var label := "%s · %s" % [bar.activity, bar.spot_id]
		draw_string(font, Vector2(activity_rect.position.x + 4 * _scale, y + height * 0.68), label, HORIZONTAL_ALIGNMENT_LEFT, activity_rect.size.x - 8 * _scale, font_size - 2, COLOR_TEXT_DARK)


func _draw_events(font: Font, font_size: int) -> void:
	var row := model.characters.size()
	var top := _row_top(row)
	draw_string(font, Vector2(8 * _scale, top + ROW_HEIGHT * 0.65 * _scale), ToolText.text("TIMELINE_EVENTS_ROW"), HORIZONTAL_ALIGNMENT_LEFT, NAME_COLUMN * _scale - 12, font_size, COLOR_TEXT)
	var middle := top + ROW_HEIGHT * 0.3 * _scale
	# Les noms sont posés sur deux lignes pour ne pas se chevaucher (le détail est dans l'infobulle).
	var free_from: Array[float] = [0.0, 0.0]
	for mark: TimelineModel.EventMark in _marks:
		if mark.minute < 0:
			continue
		var color := COLOR_DONE if mark.done else COLOR_CANCELLED
		var x := _x(mark.minute)
		if mark.trigger >= 0 and mark.trigger < mark.minute:
			# Reporté : un trait depuis l'heure prévue.
			draw_line(Vector2(_x(mark.trigger), middle), Vector2(x, middle), color, 2.0 * _scale)
		_draw_diamond(Vector2(x, middle), 7.0 * _scale, color)
		var label := String(mark.event.event_id)
		var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 3).x
		for line: int in free_from.size():
			if x >= free_from[line]:
				var baseline := middle + (5 + line * (font_size - 1)) * _scale
				draw_string(font, Vector2(x + 9 * _scale, baseline), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 3, color)
				free_from[line] = x + 9 * _scale + width + 8 * _scale
				break
		# Un petit losange aussi sur la ligne de chaque participant.
		for participant: EventParticipant in mark.event.participants:
			var participant_row := _character_row(participant.character_id)
			if participant_row >= 0:
				_draw_diamond(Vector2(x, _row_top(participant_row) + 3 * _scale), 4.0 * _scale, color)


func _draw_diamond(center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array([
		center + Vector2(0, -radius), center + Vector2(radius, 0),
		center + Vector2(0, radius), center + Vector2(-radius, 0),
	])
	draw_colored_polygon(points, color)


func _get_tooltip(at_position: Vector2) -> String:
	if model == null:
		return ""
	var minute := (at_position.x / _scale - NAME_COLUMN) / PIXELS_PER_MINUTE + _first_minute()
	if minute < _first_minute():
		return ""
	var row := floori((at_position.y / _scale - HEADER_HEIGHT) / ROW_HEIGHT)
	if row >= 0 and row < model.characters.size():
		for bar: TimelineModel.Bar in _bars.get(model.characters[row].character_id, []):
			if minute >= bar.start and minute < bar.end:
				return _bar_tooltip(bar)
	elif row == model.characters.size():
		var best: TimelineModel.EventMark = null
		for mark: TimelineModel.EventMark in _marks:
			if mark.minute >= 0 and absf(mark.minute - minute) < 12.0 and (best == null or absf(mark.minute - minute) < absf(best.minute - minute)):
				best = mark
		if best != null:
			return _event_tooltip(best)
	return ToolText.format_time(floori(minute))


func _bar_tooltip(bar: TimelineModel.Bar) -> String:
	var text := ToolText.text("TIMELINE_BAR_TIP") % [bar.activity, bar.spot_id,
		ToolText.format_time(floori(bar.start)), ToolText.format_time(floori(bar.end)), ToolText.format_time(ceili(bar.arrival))]
	if bar.entry != null and bar.entry.is_variant():
		var conditions := PackedStringArray()
		for flag: StringName in bar.entry.required_flags:
			conditions.append(String(flag))
		for flag: StringName in bar.entry.forbidden_flags:
			conditions.append("!" + String(flag))
		text += "\n" + ToolText.text("TIMELINE_VARIANT") % ", ".join(conditions)
	return text


func _event_tooltip(mark: TimelineModel.EventMark) -> String:
	var key := "TIMELINE_EVENT_DONE" if mark.done else "TIMELINE_EVENT_CANCELLED"
	var text := ToolText.text(key) % [mark.event.event_id, ToolText.format_time(mark.minute)]
	if mark.trigger >= 0 and mark.minute > mark.trigger:
		text += " " + ToolText.text("TIMELINE_EVENT_POSTPONED") % (mark.minute - mark.trigger)
	var effects := PackedStringArray()
	for effect: EventEffect in mark.event.effects:
		if effect != null and mark.done:
			effects.append(effect.describe())
	if not effects.is_empty():
		text += "\n→ " + ", ".join(effects)
	return text


func _x(minute: float) -> float:
	return (NAME_COLUMN + (minute - _first_minute()) * PIXELS_PER_MINUTE) * _scale


## La première minute dessinée : le début de la journée du manoir (arrondi à l'heure).
func _first_minute() -> int:
	if model == null:
		return 0
	return model.day_start_minute - model.day_start_minute % GameClock.MINUTES_PER_HOUR


func _row_top(row: int) -> float:
	return (HEADER_HEIGHT + row * ROW_HEIGHT) * _scale


func _character_row(character_id: StringName) -> int:
	for row: int in model.characters.size():
		if model.characters[row].character_id == character_id:
			return row
	return -1


## Une couleur par pièce, toujours la même pour une pièce donnée.
static func _room_color(spot_id: StringName) -> Color:
	var room := String(spot_id).get_slice(".", 0)
	var hue := float(absi(room.hash()) % 360) / 360.0
	return Color.from_hsv(hue, 0.45, 0.85)
