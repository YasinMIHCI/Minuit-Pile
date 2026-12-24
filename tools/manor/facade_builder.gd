@tool
class_name FacadeBuilder
extends RefCounted
## Habille l'extérieur du manoir (étape 8.7) avec les morceaux de la façade (FacadePieces) :
## encadrements autour des vraies fenêtres et portes, soubassement, bandeau, corniche, chaînages
## d'angle, fronton à horloge et toits. Tout suit le plan (« facade » dans ManorPlan) ; seul le toit
## principal est fait d'un seul tenant pour le corps principal (constantes de make_facade.py).

const FACES: Array[String] = ["S", "E", "N", "W"]
## Demi-épaisseur des murs extérieurs : la façade est à 20 cm de la ligne du plan.
const HALF_WALL: float = 0.2
## Longueur des bandes et leur hauteur (bas, haut), comme dans make_facade.py.
const STRIPS: Dictionary[String, Dictionary] = {
	"plinth": {"length": 0.7875, "low": -0.56, "high": 0.26},
	"band": {"length": 0.7875, "low": 4.35, "high": 4.93},
	"cornice": {"length": 3.24, "low": 8.46, "high": 9.52},
}
## Le chaînage d'angle couvre cette longueur sur sa face, et celle-ci sur le côté qui tourne.
const CORNER_LENGTH: float = 0.86
const CORNER_RETURN: float = 0.72
## Les murs montent jusque-là (derrière la corniche).
const WALL_TOP: float = 9.45
const UPPER_WALL_TOP: float = 8.0
## Une porte plus large (le garage) garde son cadre simple.
const WIDEST_DOOR: float = 2.2

var _builder: ManorBuilder
var _blocks: Array[Dictionary] = []
## Les places de chaque morceau, par « morceau|face » (une face entière disparaît hors de la vue).
var _places: Dictionary[String, Array] = {}


func build(builder: ManorBuilder, facade: Dictionary) -> void:
	_builder = builder
	for block: Dictionary in facade.get("blocks", []):
		_blocks.append(block)
	for wall: Dictionary in facade.get("blind_walls", []):
		_add_blind_wall(wall)
	for cover: Dictionary in facade.get("covers", []):
		_add_cover(cover)
	_dress_openings()
	for block: Dictionary in _blocks:
		_dress_block(block)
	for item: Array in facade.get("pilasters", []):
		_place("pilaster", String(item[2]), Vector3(float(item[0]), 0.0, float(item[1])))
	for item: Array in facade.get("pediments", []):
		_place("pediment", String(item[2]), Vector3(float(item[0]), 0.0, float(item[1])))
	var parent := Node3D.new()
	parent.name = &"Facade"
	builder._root.add_child(parent)
	for key: String in _places:
		var parts := key.split("|")
		var pieces := FacadePieces.new()
		pieces.name = StringName(parts[0].to_pascal_case() + parts[1])
		pieces.piece = parts[0]
		var places: Array[Transform3D] = []
		places.assign(_places[key])
		pieces.places = places
		# Seuls les toits portent une ombre : le reste ne dépasse que de quelques centimètres.
		if not (parts[0] in ["roof_lining", "tower_roof"]):
			pieces.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(pieces)


## Le sens d'une face : les morceaux regardent vers le sud (+Z).
static func rotation_of(face: String) -> Basis:
	return Basis(Vector3.UP, {"S": 0.0, "E": PI * 0.5, "N": PI, "W": -PI * 0.5}[face])


func _place(piece: String, face: String, at: Vector3, stretch: Vector3 = Vector3.ONE) -> void:
	var key := "%s|%s" % [piece, face]
	if not _places.has(key):
		_places[key] = []
	_places[key].append(Transform3D(rotation_of(face) * Basis.from_scale(stretch), at))


## Un encadrement autour de chaque fenêtre et de chaque porte qui donne dehors.
func _dress_openings() -> void:
	for run: ManorBuilder.WallRun in _builder._runs:
		if (run.before == ManorBuilder.OUTSIDE) == (run.after == ManorBuilder.OUTSIDE):
			continue
		var inside := run.after if run.before == ManorBuilder.OUTSIDE else run.before
		if _builder._wall_material(ManorBuilder.OUTSIDE, inside) != "facade":
			continue
		var outward := -1.0 if run.before == ManorBuilder.OUTSIDE else 1.0
		var face := ("E" if outward > 0.0 else "W") if run.vertical else ("S" if outward > 0.0 else "N")
		for hole: Dictionary in run.holes:
			var data: Dictionary = hole["data"]
			var width := float(hole["b"]) - float(hole["a"])
			var height := float(hole["y1"]) - float(hole["y0"])
			# Ni le garage, ni la porte de la cave (à moitié sous terre).
			if width > WIDEST_DOOR or float(hole["y0"]) < -0.7:
				continue
			var middle := (float(hole["a"]) + float(hole["b"])) * 0.5
			var line := run.line + outward * HALF_WALL
			var at := Vector3(line, float(hole["y0"]), middle) if run.vertical else Vector3(middle, float(hole["y0"]), line)
			if String(data.get("kind", "")) == "window":
				_place("window", face, at, Vector3(width / 1.4, height / 2.4, 1.0))
			elif String((data.get("door", {}) as Dictionary).get("id", "")) == "entree":
				_place("entrance", face, at, Vector3(width / 1.6, height / 2.8, 1.0))
			else:
				_place("doorway", face, at, Vector3(width / 1.4, height / 2.4, 1.0))


## Le tour d'un corps de bâtiment : bandes, angles, haut des murs et toit.
func _dress_block(block: Dictionary) -> void:
	var rect := ManorBuilder.rect_of(block)
	var outer := rect.grow(HALF_WALL)
	for face: String in FACES:
		var vertical := face in ["E", "W"]
		var from := outer.position.y if vertical else outer.position.x
		var to := outer.end.y if vertical else outer.end.x
		var line := {"S": outer.end.y, "N": outer.position.y, "E": outer.end.x, "W": outer.position.x}[face] as float
		for strip: String in STRIPS:
			var own_at_end := face in ["S", "W"]
			var free: Array[Vector2] = [Vector2(from + (CORNER_RETURN if own_at_end else CORNER_LENGTH), to - (CORNER_LENGTH if own_at_end else CORNER_RETURN))]
			for hidden: Vector2 in _hidden_spans(block, face, line, strip):
				free = ManorBuilder._subtract(free, hidden.x, hidden.y)
			for span: Vector2 in free:
				_place_strip(strip, face, line, span)
		# Le haut du mur, entre le plafond de l'étage et le toit.
		var inner := line - (HALF_WALL if face in ["S", "E"] else -HALF_WALL)
		var middle := (from + to) * 0.5
		var tall := WALL_TOP - UPPER_WALL_TOP
		var y := (WALL_TOP + UPPER_WALL_TOP) * 0.5
		var length := to - from - 0.02
		_builder.add_box(_builder._group(""), "WallTop", Vector3(inner, y, middle) if vertical else Vector3(middle, y, inner),
				Vector3(HALF_WALL * 2.0 - 0.02, tall, length) if vertical else Vector3(length, tall, HALF_WALL * 2.0 - 0.02), "facade")
	# Les quatre angles : le morceau est l'angle sud-est, tourné d'un quart de tour à chaque fois.
	for corner: Array in [["S", outer.end.x, outer.end.y], ["E", outer.end.x, outer.position.y],
			["N", outer.position.x, outer.position.y], ["W", outer.position.x, outer.end.y]]:
		var point := Vector2(float(corner[1]), float(corner[2]))
		if not _blocks.any(func(other: Dictionary) -> bool: return other != block and ManorBuilder.rect_of(other).grow(HALF_WALL + 0.05).has_point(point)):
			_place("corner", String(corner[0]), Vector3(point.x, 0.0, point.y))
	var roof := String(block.get("roof", ""))
	if roof == "roof":
		_place("roof", "S", Vector3.ZERO)
		_place("roof_lining", "S", Vector3.ZERO)
	elif not roof.is_empty():
		var size: Vector2 = Vector2(float(block["roof_size"][0]), float(block["roof_size"][1]))
		_place(roof, "S", Vector3(rect.get_center().x, WALL_TOP, rect.get_center().y), Vector3((outer.size.x + 1.0) / size.x, 1.0, (outer.size.y + 1.0) / size.y))


## Les parties d'une bande cachées par une pièce, un autre corps de bâtiment ou une porte.
func _hidden_spans(block: Dictionary, face: String, line: float, strip: String) -> Array[Vector2]:
	var result: Array[Vector2] = []
	var vertical := face in ["E", "W"]
	var outside := line + (0.25 if face in ["S", "E"] else -0.25)
	var low := float(STRIPS[strip]["low"])
	var high := float(STRIPS[strip]["high"])
	var volumes: Array[Rect2] = []
	for other: Dictionary in _blocks:
		if other != block:
			volumes.append(ManorBuilder.rect_of(other).grow(HALF_WALL))
	for room: Dictionary in _builder._rooms:
		var bottom := float(room.get("floor", 0.0))
		if bottom < high and bottom + float(room.get("height", 4.5)) + 0.2 > low:
			for rect: Rect2 in ManorBuilder.rects_of(room):
				volumes.append(rect.grow(HALF_WALL - 0.01))
	for rect: Rect2 in volumes:
		var across := Vector2(rect.position.x, rect.end.x) if vertical else Vector2(rect.position.y, rect.end.y)
		if across.x < outside and across.y > outside:
			result.append(Vector2(rect.position.y, rect.end.y) if vertical else Vector2(rect.position.x, rect.end.x))
	# Les portes coupent le soubassement.
	for run: ManorBuilder.WallRun in _builder._runs:
		if run.vertical != vertical or absf(run.line - line) > HALF_WALL + 0.05:
			continue
		for hole: Dictionary in run.holes:
			if float(hole["y0"]) < high and float(hole["y1"]) > low:
				result.append(Vector2(float(hole["a"]) - 0.2, float(hole["b"]) + 0.2))
	return result


func _place_strip(strip: String, face: String, line: float, span: Vector2) -> void:
	var length := float(STRIPS[strip]["length"])
	var total := span.y - span.x
	if total < 0.1:
		return
	# Les petites bandes unies s'étirent ; la corniche se répète (ses denticules gardent leur taille).
	var number := maxi(1, roundi(total / length)) if strip == "cornice" else maxi(1, ceili(total / 6.0))
	var step := total / number
	for i: int in number:
		var along := span.x + (i + 0.5) * step
		_place(strip, face, Vector3(line, 0.0, along) if face in ["E", "W"] else Vector3(along, 0.0, line), Vector3(step / length, 1.0, 1.0))


## Un mur de façade sans pièce derrière (l'étage au-dessus de la cuisine), avec de fausses fenêtres.
func _add_blind_wall(wall: Dictionary) -> void:
	var from := Vector2(float(wall["from"][0]), float(wall["from"][1]))
	var to := Vector2(float(wall["to"][0]), float(wall["to"][1]))
	var face := String(wall["face"])
	var bottom := float(wall["bottom"])
	var vertical := absf(from.x - to.x) < 0.01
	var middle := (from + to) * 0.5
	var length := from.distance_to(to)
	var tall := UPPER_WALL_TOP - bottom
	var group := _builder._group("")
	_builder.add_box(group, "Wall", Vector3(middle.x, bottom + tall * 0.5, middle.y),
			Vector3(HALF_WALL * 2.0, tall, length) if vertical else Vector3(length, tall, HALF_WALL * 2.0), "facade")
	var outward := rotation_of(face) * Vector3.BACK
	for along: float in wall.get("windows", []):
		var at := Vector3(from.x, 5.4, along) if vertical else Vector3(along, 5.4, from.y)
		at += outward * HALF_WALL
		_place("window", face, at)
		var turn := rotation_of(face)
		_builder.add_box(group, "BlindPane", at + Vector3(0, 1.2, 0), Vector3(1.4, 2.4, 0.03), "window_dark", null, turn)
		for bar: Array in [[0.0, 1.2, 0.05, 2.4], [0.0, 1.73, 1.4, 0.05], [0.0, 0.035, 1.4, 0.07], [0.0, 2.365, 1.4, 0.07],
				[-0.665, 1.2, 0.07, 2.4], [0.665, 1.2, 0.07, 2.4]]:
			_builder.add_box(group, "BlindBar", at + turn * Vector3(float(bar[0]), float(bar[1]), 0.02), Vector3(float(bar[2]), float(bar[3]), 0.05), "molding", null, turn)


## Un parement mince devant un mur qui a la couleur d'une pièce alors qu'on le voit de dehors
## (au-dessus du toit d'une annexe).
func _add_cover(cover: Dictionary) -> void:
	var from := Vector2(float(cover["from"][0]), float(cover["from"][1]))
	var to := Vector2(float(cover["to"][0]), float(cover["to"][1]))
	var bottom := float(cover["bottom"])
	var tall := float(cover["top"]) - bottom
	var vertical := absf(from.x - to.x) < 0.01
	var length := from.distance_to(to)
	var middle := (from + to) * 0.5
	var at := Vector3(middle.x, bottom + tall * 0.5, middle.y) + rotation_of(String(cover["face"])) * Vector3.BACK * (HALF_WALL + 0.015)
	_builder.add_box(_builder._group(""), "Cover", at, Vector3(0.03, tall, length) if vertical else Vector3(length, tall, 0.03), "facade")
