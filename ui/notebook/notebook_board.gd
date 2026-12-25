class_name NotebookBoard
extends NotebookCanvas
## Le schéma de l'enquête : les fiches de NotebookCards, leurs images et les flèches entre elles.

const LINK: Color = Color(0.8, 0.77, 0.68, 0.5)
const LINK_WIDTH: float = 2.0
const TITLE_HEIGHT: float = 0.27

var _cards: Dictionary[String, Dictionary] = {}
var _links: Array[Dictionary] = []
## Les souvenirs appris depuis la dernière fois qu'on a refermé le carnet.
var _fresh: Array[StringName] = []


## Met à jour le schéma d'après ce que le joueur sait.
func show_knowledge(known: Array[StringName], fresh: Array[StringName]) -> void:
	var built := NotebookCards.build(known)
	_cards.clear()
	_places.clear()
	_fresh = fresh
	for card: Dictionary in built["cards"]:
		var id := String(card["id"])
		_cards[id] = card
		var card_size := NotebookCards.size_of(card)
		_places[id] = Rect2((card["at"] as Vector2) - card_size * 0.5, card_size)
	_links.assign(built["links"])
	if not selection.is_empty() and not _cards.has(selection):
		selection = ""
	queue_redraw()


## Cadre le schéma sur ce qu'on vient d'apprendre (sinon sur la fiche choisie, ou la mission).
func open_view() -> void:
	var fresh := get_fresh_card()
	if not fresh.is_empty():
		select(fresh)
	var focus := selection if not selection.is_empty() else "mission"
	frame(_places[focus].get_center() if _places.has(focus) else _bounds().get_center())


func get_card(id: String) -> Dictionary:
	return _cards.get(id, {})


func get_cards() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	result.assign(_cards.values())
	return result


func get_links() -> Array[Dictionary]:
	return _links


## La première fiche qui contient du nouveau ("" s'il n'y en a pas).
func get_fresh_card() -> String:
	for index: int in range(_fresh.size() - 1, -1, -1):
		var id := String(NotebookCards.find_card(_fresh[index]).get("id", ""))
		if _cards.has(id):
			return id
	return ""


func has_news(card: Dictionary) -> bool:
	return (card["known"] as Array[StringName]).any(func(memory: StringName) -> bool: return _fresh.has(memory))


func _draw() -> void:
	_draw_background()
	for link: Dictionary in _links:
		_draw_link(String(link["from"]), String(link["to"]))
	for id: String in _cards:
		if id != selection:
			_draw_card(_cards[id])
	if _cards.has(selection):
		_draw_card(_cards[selection])


## Un trait d'une fiche à l'autre, avec un chevron au milieu qui dit le sens.
func _draw_link(from: String, to: String) -> void:
	var a := _to_screen(_places[from].get_center())
	var b := _to_screen(_places[to].get_center())
	var way := (b - a).normalized()
	if way == Vector2.ZERO:
		return
	var lit := selection == from or selection == to
	var color := Color(DecoStyle.GOLD, 0.95) if lit else LINK
	var width := maxf(LINK_WIDTH * _zoom * (1.5 if lit else 1.0), 1.0)
	draw_line(a, b, color, width, true)
	# Le milieu de la partie visible (entre les bords des deux fiches).
	var start := a + way * _edge(_places[from].size, way)
	var end := b - way * _edge(_places[to].size, way)
	var middle := (start + end) * 0.5
	var side := way.orthogonal() * 7.0 * _zoom
	var back := way * 9.0 * _zoom
	draw_colored_polygon(PackedVector2Array([middle + back * 0.7, middle - back * 0.7 + side, middle - back * 0.7 - side]), color)


## Distance du milieu d'une fiche à son bord, dans cette direction (pixels de l'écran).
func _edge(card_size: Vector2, way: Vector2) -> float:
	var half := card_size * 0.5 * _zoom
	return minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001))


func _draw_card(card: Dictionary) -> void:
	var id := String(card["id"])
	var rect := _rect_to_screen(_places[id])
	if not rect.intersects(Rect2(Vector2.ZERO, size)):
		return
	var color := NotebookCards.get_color(card)
	var rumor := int(card["state"]) == NotebookCards.State.RUMOR
	var big := bool(card["big"])
	if rumor:
		color = color.lerp(Color(0.35, 0.36, 0.4), 0.45)
	draw_rect(Rect2(rect.position + Vector2(4, 5) * _zoom, rect.size), Color(0, 0, 0, 0.45))
	draw_rect(rect, Color(0.03, 0.032, 0.045))
	var title := Rect2(rect.position, Vector2(rect.size.x, rect.size.y * TITLE_HEIGHT))
	draw_rect(title, color)
	var margin := 5.0 * _zoom
	_draw_title(NotebookCards.get_title(card).to_upper(), title.grow_individual(-margin, -2.0 * _zoom, -margin, -2.0 * _zoom), 24.0 if big else 20.0, DecoStyle.INK)
	var picture := Rect2(rect.position + Vector2(0, title.size.y), rect.size - Vector2(0, title.size.y)).grow(-3.0 * _zoom)
	var texture := NotebookCards.get_picture(id)
	if rumor or bool(card["open"]) or texture == null:
		draw_rect(picture, color.darkened(0.8))
		_draw_title("?", picture, 92.0 if big else 66.0, color, DecoStyle.display_font())
	else:
		_draw_cover(texture, picture, Color.WHITE.lerp(color, 0.3))
	draw_rect(rect, color, false, maxf(2.0 * _zoom, 1.0))
	if not rumor and int(card["missing"]) > 0:
		# Trois points : il reste des choses à trouver ici.
		for i: int in 3:
			draw_circle(rect.end - Vector2(12 + i * 9, 11) * _zoom, 2.8 * _zoom, DecoStyle.GOLD, true, -1.0, true)
	if has_news(card):
		_draw_star(rect.position + Vector2(rect.size.x, 0), 15.0 * _zoom)
	if id == selection:
		draw_rect(rect.grow(5.0 * _zoom), DecoStyle.CREAM, false, maxf(3.0 * _zoom, 2.0))
	elif id == _hovered:
		draw_rect(rect.grow(4.0 * _zoom), Color(DecoStyle.CREAM, 0.55), false, maxf(2.0 * _zoom, 1.0))


## Une étoile dorée : du nouveau sur cette fiche.
func _draw_star(at: Vector2, radius: float) -> void:
	draw_circle(at, radius * 0.95, Color(0.03, 0.032, 0.045), true, -1.0, true)
	draw_colored_polygon(star_points(at, radius), DecoStyle.GOLD.lightened(0.25))


static func star_points(at: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in 8:
		points.append(at + Vector2.from_angle(TAU * i / 8.0 - PI * 0.5) * (radius if i % 2 == 0 else radius * 0.42))
	return points


## L'image remplit le cadre sans se déformer.
func _draw_cover(texture: Texture2D, rect: Rect2, tint: Color) -> void:
	var full := texture.get_size()
	var ratio := minf(full.x / rect.size.x, full.y / rect.size.y)
	var part := rect.size * ratio
	draw_texture_rect_region(texture, rect, Rect2((full - part) * 0.5, part), tint)
