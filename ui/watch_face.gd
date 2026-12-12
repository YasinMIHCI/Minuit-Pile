class_name WatchFace
extends RefCounted
## Le dessin de la montre de l'Agence (style Art déco, étape 4.3), partagé par la montre à gousset
## du HUD et par l'effet de retour en arrière : couronne, boîtier à gradins, cadran en soleil,
## chiffres d'affiche, aiguilles en losange et petite trotteuse.
## Toutes les mesures suivent le rayon du cadran (125 pixels pour la montre du HUD).

const REFERENCE_RADIUS: float = 125.0
const GOLD_DARK: Color = DecoStyle.GOLD_DARK
const GOLD: Color = DecoStyle.GOLD
const FACE: Color = DecoStyle.CREAM
const INK: Color = DecoStyle.INK


## La couronne à gradins et l'anneau, au-dessus du boîtier.
static func draw_crown(canvas: CanvasItem, center: Vector2, radius: float) -> void:
	var s := radius / REFERENCE_RADIUS
	var bow := center + Vector2(0.0, -radius - 52.0 * s)
	canvas.draw_arc(bow, 15.0 * s, 0.0, TAU, 32, GOLD, 5.0 * s, true)
	var top := Rect2(center + Vector2(-15.0 * s, -radius - 40.0 * s), Vector2(30.0, 10.0) * s)
	canvas.draw_rect(top, GOLD)
	canvas.draw_rect(Rect2(center + Vector2(-10.0 * s, -radius - 30.0 * s), Vector2(20.0, 12.0) * s), GOLD_DARK)
	canvas.draw_rect(top, GOLD_DARK, false, 1.5 * s)


## La chaîne qui part de l'anneau vers le haut à gauche (hors de l'écran pour la montre du HUD).
static func draw_chain(canvas: CanvasItem, center: Vector2, radius: float, links: int = 14) -> void:
	var s := radius / REFERENCE_RADIUS
	var bow := center + Vector2(0.0, -radius - 52.0 * s)
	for i: int in links:
		var link := bow + Vector2(-8.0 * i, -11.0 * i - 14.0) * s
		canvas.draw_arc(link, 6.0 * s, 0.0, TAU, 12, GOLD_DARK if i % 2 == 0 else GOLD, 3.0 * s, true)


## Le boîtier : ombre, lunette à gradins et douze encoches.
static func draw_case(canvas: CanvasItem, center: Vector2, radius: float) -> void:
	var s := radius / REFERENCE_RADIUS
	canvas.draw_circle(center + Vector2(4.0, 6.0) * s, radius + 20.0 * s, Color(0.0, 0.0, 0.0, 0.35), true, -1.0, true)
	canvas.draw_circle(center, radius + 18.0 * s, GOLD_DARK, true, -1.0, true)
	canvas.draw_circle(center, radius + 15.0 * s, GOLD, true, -1.0, true)
	canvas.draw_circle(center, radius + 8.0 * s, GOLD_DARK, true, -1.0, true)
	canvas.draw_circle(center, radius + 6.0 * s, GOLD, true, -1.0, true)
	for i: int in 12:
		var direction := _direction(TAU * i / 12.0)
		canvas.draw_line(center + direction * (radius + 9.0 * s), center + direction * (radius + 14.0 * s), GOLD_DARK, 3.0 * s, true)


## Le cadran : rayons en soleil, chemin de fer des minutes, bâtons et chiffres Art déco,
## petit cadran des secondes à 6 heures.
static func draw_dial(canvas: CanvasItem, center: Vector2, radius: float) -> void:
	var s := radius / REFERENCE_RADIUS
	canvas.draw_circle(center, radius, FACE, true, -1.0, true)
	var sunburst := FACE.darkened(0.06)
	for i: int in 72:
		var direction := _direction(TAU * i / 72.0)
		canvas.draw_line(center + direction * radius * 0.08, center + direction * radius * 0.84, sunburst, 2.0 * s, true)
	canvas.draw_arc(center, radius * 0.95, 0.0, TAU, 96, INK, 1.2 * s, true)
	canvas.draw_arc(center, radius * 0.87, 0.0, TAU, 96, INK, 1.2 * s, true)
	for i: int in 60:
		var direction := _direction(TAU * i / 60.0)
		var width := (3.0 if i % 5 == 0 else 1.2) * s
		canvas.draw_line(center + direction * radius * 0.87, center + direction * radius * 0.95, INK, width, true)

	var font := DecoStyle.display_font()
	var font_size := maxi(8, roundi(36.0 * s))
	for hour: int in [12, 3, 9]:
		var text := str(hour)
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
		var spot := center + _direction(TAU * (hour % 12) / 12.0) * radius * 0.68
		var baseline := spot + Vector2(-text_size.x * 0.5, (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5)
		canvas.draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, INK)
	for hour: int in [1, 2, 4, 5, 7, 8, 10, 11]:
		var direction := _direction(TAU * hour / 12.0)
		var side := Vector2(-direction.y, direction.x)
		var outer := center + direction * radius * 0.84
		var inner := center + direction * radius * 0.66
		canvas.draw_colored_polygon(PackedVector2Array([outer + side * 4.5 * s, outer - side * 4.5 * s, inner - side * 2.0 * s, inner + side * 2.0 * s]), INK)

	# Petite trotteuse à 6 heures.
	var seconds_center := get_seconds_center(center, radius)
	canvas.draw_circle(seconds_center, radius * 0.2, FACE, true, -1.0, true)
	canvas.draw_arc(seconds_center, radius * 0.2, 0.0, TAU, 48, INK, 1.2 * s, true)
	for i: int in 12:
		var direction := _direction(TAU * i / 12.0)
		canvas.draw_line(seconds_center + direction * radius * 0.15, seconds_center + direction * radius * 0.2, INK, 1.2 * s, true)


## Les aiguilles (angles en radians, 0 = midi, sens des aiguilles d'une montre) et le verre.
static func draw_hands(canvas: CanvasItem, center: Vector2, radius: float, hour_angle: float, minute_angle: float, seconds_angle: float) -> void:
	var s := radius / REFERENCE_RADIUS
	var seconds_center := get_seconds_center(center, radius)
	canvas.draw_line(seconds_center, seconds_center + _direction(seconds_angle) * radius * 0.17, DecoStyle.BURGUNDY, 2.0 * s, true)
	canvas.draw_circle(seconds_center, 3.0 * s, DecoStyle.BURGUNDY, true, -1.0, true)
	draw_hand(canvas, center, hour_angle, radius * 0.5, 13.0 * s)
	draw_hand(canvas, center, minute_angle, radius * 0.8, 9.0 * s)
	canvas.draw_circle(center, 9.0 * s, GOLD, true, -1.0, true)
	canvas.draw_circle(center, 4.0 * s, INK, true, -1.0, true)
	# Reflet sur le verre.
	canvas.draw_arc(center, radius * 0.82, PI * 1.08, PI * 1.38, 24, Color(1.0, 1.0, 1.0, 0.35), 5.0 * s, true)


## Une aiguille en losange (style « cathédrale » simplifié).
static func draw_hand(canvas: CanvasItem, center: Vector2, angle: float, length: float, width: float) -> void:
	var direction := _direction(angle)
	var side := Vector2(-direction.y, direction.x)
	var widest := center + direction * length * 0.62
	var points := PackedVector2Array([
		center - direction * length * 0.14,
		widest + side * width * 0.5,
		center + direction * length,
		widest - side * width * 0.5,
	])
	canvas.draw_colored_polygon(points, INK)
	canvas.draw_line(center, center + direction * length * 0.9, GOLD_DARK, 1.0, true)


## Le centre du petit cadran des secondes.
static func get_seconds_center(center: Vector2, radius: float) -> Vector2:
	return center + Vector2(0.0, radius * 0.42)


static func _direction(angle: float) -> Vector2:
	return Vector2(sin(angle), -cos(angle))
