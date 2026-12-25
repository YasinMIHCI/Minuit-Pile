class_name GardenBuilder
extends RefCounted
## Fabrique le parc à partir de GardenPlan : l'image du sol (gravier, terre, feuilles mortes), les
## bordures de buis (avec leur collision) et toutes les plantes, rangées par espèce et par coin du
## domaine (GardenPlants). Le hasard part toujours de la même graine : on obtient toujours le même parc.
##
## Les plantes vont dans leur propre scène (world/manor/garden.scn, un fichier binaire) : des milliers de
## places écrites en texte pèseraient plusieurs mégaoctets.

const MASK_PATH: String = "res://world/manor/ground_mask.res"
const SCENE_PATH: String = "res://world/manor/garden.scn"
## Lu pendant l'exécution : il parle aux singletons du jeu, que l'outil n'a pas au démarrage.
const PLANTS_SCRIPT: String = "res://world/props/garden_plants.gd"
## Points par mètre de l'image du sol, et distance au bord codée (la même que dans world/materials/ground.tres).
const MASK_DENSITY: float = 4.0
const MASK_REACH: float = 1.0

const EDGE_HEIGHT: float = 0.36
const EDGE_WIDTH: float = 0.3
## La collision d'une bordure est plus haute qu'elle : ni le joueur ni les personnages ne montent dessus.
const EDGE_COLLISION: float = 0.8

## Espèce : [côté d'un coin (m), portée (m), remplissage, sans encre, ombre].
const KINDS: Dictionary[String, Array] = {
	"grass_tuft": [12.0, 26.0, true, true, false],
	"grass_tall": [16.0, 48.0, true, true, false],
	"leaf_scatter": [16.0, 30.0, true, true, false],
	"leaf_pile": [32.0, 70.0, false, false, true],
	"flower_mum": [14.0, 48.0, false, true, false],
	"flower_aster": [14.0, 48.0, false, true, false],
	"rose_bush": [18.0, 60.0, false, false, true],
	"climbing_roses": [32.0, 60.0, false, false, true],
	"fern": [18.0, 45.0, true, true, false],
	"shrub_round": [24.0, 80.0, false, false, true],
	"shrub_wild": [24.0, 90.0, false, false, true],
	"hedge_sprig": [20.0, 32.0, true, true, false],
	"creeper": [24.0, 0.0, false, false, false],
	"tree_oak": [32.0, 0.0, false, false, true],
	"tree_linden": [32.0, 0.0, false, false, true],
	"tree_birch": [32.0, 0.0, false, false, true],
	"tree_pine": [32.0, 0.0, false, false, true],
}

var root: Node3D
var _b: ManorBuilder
var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _ground: Rect2
var _top: float
var _size: Vector2i
var _gravel: PackedFloat32Array
var _soil: PackedFloat32Array
var _litter: PackedFloat32Array
## Ce qu'on ne plante pas : les bâtiments, la terrasse, les haies, les objets.
var _blocked: Array[Rect2] = []
var _spots: Array[Vector2] = []
var _trees: Array[Vector2] = []
var _shrubs: Array[Vector2] = []
## Les plantes en cours : « espèce|coin » → liste de 16 nombres par plante.
var _plants: Dictionary[String, Array] = {}


## Construit le parc. body : la collision du dehors ; edges : où ranger les bordures de buis.
func build(b: ManorBuilder, plan: Dictionary, body: StaticBody3D, edges: Node3D) -> void:
	_b = b
	_rng.seed = 19371113
	_noise.seed = 1937
	_noise.frequency = 0.09
	root = Node3D.new()
	root.name = &"Garden"
	_ground = ManorBuilder.rect_of(plan["ground"] as Dictionary)
	_top = float((plan["ground"] as Dictionary)["top"])
	_read_obstacles(plan)
	_paint_paths()
	for tree: Array in GardenPlan.trees():
		_add_tree(body, String(tree[0]), Vector2(tree[1], tree[2]), float(tree[3]), tree[4] as Color)
	for grove: Array in GardenPlan.groves():
		_grow_grove(body, Rect2(grove[0], grove[1], grove[2] - grove[0], grove[3] - grove[1]), int(grove[4]))
	for bed: Dictionary in GardenPlan.beds():
		if bool(bed.get("edge", false)):
			_edge(bed, body, edges)
		_plant_bed(bed)
	for pile: Array in GardenPlan.leaf_piles():
		var at := Vector2(pile[0], pile[1])
		_add("leaf_pile", _on_ground(at), _rng.randf() * TAU, float(pile[2]), GardenPlan.AMBER)
		_stain(at, 2.2, 0.75)
	for wall: Array in GardenPlan.creepers():
		_climb(wall)
	_dress_hedges(plan)
	_dress_arch()
	_sow_leaves()
	_sow_grass()
	_save_mask()
	_finish()
	# Chacun gardait l'autre en mémoire.
	_b = null


# --- Le terrain ------------------------------------------------------------------------------

func _read_obstacles(plan: Dictionary) -> void:
	for room: Dictionary in plan["rooms"]:
		if float(room.get("floor", 0.0)) > -1.0 and float(room.get("floor", 0.0)) < 1.0:
			for area: Rect2 in ManorBuilder.rects_of(room):
				_blocked.append(area.grow(0.25))
		elif String(room["id"]) == "descente_cave":
			_blocked.append(ManorBuilder.rect_of(room).grow(0.3))
	for zone: Dictionary in plan["zones"]:
		if float(zone["floor"]) > _top + 0.2:
			_blocked.append(ManorBuilder.rect_of(zone).grow(0.3))
	# Le perron et les marches de la terrasse.
	_blocked.append(Rect2(-3.3, 4.0, 6.6, 2.4))
	_blocked.append(Rect2(-3.0, -27.6, 6.0, 1.8))
	for prop: Dictionary in plan["props"]:
		var at := Vector2(prop["at"][0], prop["at"][1]) if prop.has("at") else Vector2.INF
		if at == Vector2.INF or not String(prop.get("room", "")) in ["", "cour", "jardin", "avenue"]:
			continue
		var kind := String(prop.get("block", ""))
		var size := Vector2(0.9, 0.9)
		if kind in ["hedge", "wall_block"]:
			var values: Array = (prop["params"] as Dictionary)["size"]
			size = Vector2(float(values[0]), float(values[2])) + Vector2.ONE * 0.1
		elif kind in ["car", "van"]:
			size = Vector2(2.4, 5.4)
		elif kind == "fountain" or kind == "gazebo":
			size = Vector2(7.6, 7.6)
		elif kind == "bench":
			size = Vector2(1.6, 1.6)
		elif kind in ["croquet_hoop", "rose_arch", "gate"]:
			continue
		_blocked.append(Rect2(at - size * 0.5, size))
	for spot: Dictionary in plan["spots"]:
		if String(spot["id"]).get_slice(".", 0) in ["cour", "jardin", "avenue"]:
			_spots.append(Vector2(spot["at"][0], spot["at"][1]))


func _paint_paths() -> void:
	_size = Vector2i((_ground.size * MASK_DENSITY).ceil())
	for field: int in 3:
		var values := PackedFloat32Array()
		values.resize(_size.x * _size.y)
		values.fill(0.05 if field == 2 else -MASK_REACH)
		match field:
			0: _gravel = values
			1: _soil = values
			2: _litter = values
	for surface: Dictionary in GardenPlan.surfaces():
		if surface.has("line"):
			# Morceau par morceau : une allée entière couvrirait tout le jardin.
			var points := GardenPlan.curve(surface)
			for i: int in points.size() - 1:
				var half := float(surface["width"]) * 0.5
				var piece := Rect2(points[i], Vector2.ZERO).expand(points[i + 1]).grow(half)
				_paint(_gravel, piece, func(p: Vector2) -> float: return half - p.distance_to(Geometry2D.get_closest_point_to_segment(p, points[i], points[i + 1])))
		else:
			_paint(_gravel, GardenPlan.bounds(surface), func(p: Vector2) -> float: return GardenPlan.inside(surface, p))
	for bed: Dictionary in GardenPlan.beds():
		_paint(_soil, GardenPlan.bounds(bed), func(p: Vector2) -> float: return GardenPlan.inside(bed, p))
	# Au pied des haies, l'herbe laisse place à la terre.
	for area: Rect2 in _blocked:
		if minf(area.size.x, area.size.y) < 1.2 and maxf(area.size.x, area.size.y) > 4.0:
			var shape := {"rect": [area.position.x - 0.15, area.position.y - 0.15, area.end.x + 0.15, area.end.y + 0.15]}
			_paint(_soil, GardenPlan.bounds(shape), func(p: Vector2) -> float: return GardenPlan.inside(shape, p))


func _paint(field: PackedFloat32Array, area: Rect2, distance: Callable) -> void:
	var from := Vector2i(((area.position - _ground.position - Vector2.ONE * MASK_REACH) * MASK_DENSITY).floor()).clamp(Vector2i.ZERO, _size - Vector2i.ONE)
	var to := Vector2i(((area.end - _ground.position + Vector2.ONE * MASK_REACH) * MASK_DENSITY).ceil()).clamp(Vector2i.ZERO, _size - Vector2i.ONE)
	for y: int in range(from.y, to.y + 1):
		for x: int in range(from.x, to.x + 1):
			var index := y * _size.x + x
			field[index] = maxf(field[index], distance.call(_ground.position + (Vector2(x, y) + Vector2.ONE * 0.5) / MASK_DENSITY))


## Un rond de feuilles mortes, plus épais au centre.
func _stain(at: Vector2, radius: float, strength: float) -> void:
	_paint(_litter, Rect2(at, Vector2.ZERO).grow(radius), func(p: Vector2) -> float: return strength * (1.0 - smoothstep(0.35, 1.0, p.distance_to(at) / radius)))


func _read(field: PackedFloat32Array, p: Vector2) -> float:
	var cell := Vector2i(((p - _ground.position) * MASK_DENSITY).floor()).clamp(Vector2i.ZERO, _size - Vector2i.ONE)
	return field[cell.y * _size.x + cell.x]


func _save_mask() -> void:
	var bytes := PackedByteArray()
	bytes.resize(_size.x * _size.y * 4)
	# Les taches de la pelouse : des formes molles de quelques mètres.
	var meadow := FastNoiseLite.new()
	meadow.seed = 13
	meadow.frequency = 0.045 / MASK_DENSITY * 2.4
	meadow.fractal_octaves = 3
	meadow.domain_warp_enabled = true
	meadow.domain_warp_amplitude = 10.0
	for i: int in _size.x * _size.y:
		bytes[i * 4] = roundi(clampf(_gravel[i] / MASK_REACH * 0.5 + 0.5, 0.0, 1.0) * 255.0)
		bytes[i * 4 + 1] = roundi(clampf(_soil[i] / MASK_REACH * 0.5 + 0.5, 0.0, 1.0) * 255.0)
		bytes[i * 4 + 2] = roundi(clampf(_litter[i], 0.0, 1.0) * 255.0)
		bytes[i * 4 + 3] = roundi(clampf(0.5 + 0.75 * meadow.get_noise_2d(i % _size.x, i / _size.x), 0.0, 1.0) * 255.0)
	var texture := ImageTexture.create_from_image(Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_RGBA8, bytes))
	var error := ResourceSaver.save(texture, MASK_PATH, ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		_b.warnings.append("Image du sol non enregistrée : %s" % error_string(error))


# --- Les plantes -----------------------------------------------------------------------------

func _on_ground(p: Vector2) -> Vector3:
	return Vector3(p.x, _top, p.y)


## Ajoute une plante. tint : la teinte des morceaux teintés (feuillage, pétales).
func _add(plant_id: String, at: Vector3, yaw: float, size: float, tint: Color, stretch: float = 1.0) -> void:
	var side := float(KINDS[plant_id][0])
	var key := "%s|%d|%d" % [plant_id, floori(at.x / side), floori(at.z / side)]
	if not _plants.has(key):
		_plants[key] = []
	var basis := Basis(Vector3.UP, yaw).scaled_local(Vector3(size, size * stretch, size))
	var light := tint.srgb_to_linear()
	_plants[key].append([
		basis.x.x, basis.y.x, basis.z.x, at.x, basis.x.y, basis.y.y, basis.z.y, at.y, basis.x.z, basis.y.z, basis.z.z, at.z,
		light.r, light.g, light.b, 1.0])


## Une teinte un peu différente pour chaque exemplaire.
func _vary(color: Color, amount: float = 0.05) -> Color:
	return Color.from_hsv(fposmod(color.h + _rng.randf_range(-amount, amount) * 0.4, 1.0), clampf(color.s + _rng.randf_range(-amount, amount), 0.0, 1.0),
		clampf(color.v * (1.0 + _rng.randf_range(-amount, amount) * 1.6), 0.0, 1.0))


func _is_blocked(p: Vector2, margin: float = 0.0) -> bool:
	for area: Rect2 in _blocked:
		if area.grow(margin).has_point(p):
			return true
	return false


static func _is_near(p: Vector2, others: Array[Vector2], distance: float) -> bool:
	for other: Vector2 in others:
		if other.distance_squared_to(p) < distance * distance:
			return true
	return false


func _add_tree(body: StaticBody3D, plant_id: String, at: Vector2, size: float, tint: Color) -> void:
	_trees.append(at)
	_add(plant_id, _on_ground(at), _rng.randf() * TAU, size, _vary(tint))
	var shape := CylinderShape3D.new()
	shape.radius = 0.32 * size
	shape.height = 3.0
	var collision := CollisionShape3D.new()
	collision.name = StringName("Tree%dCol" % _trees.size())
	collision.shape = shape
	collision.position = _on_ground(at) + Vector3.UP * 1.5
	body.add_child(collision)
	if plant_id == "tree_pine":
		return
	_stain(at, 4.6 * size, 0.62)
	for i: int in 9:
		var p := at + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.5, 3.8) * size
		_add("leaf_scatter", _on_ground(p), _rng.randf() * TAU, _rng.randf_range(0.8, 1.2), _vary(tint, 0.1))
	for i: int in 4:
		var p := at + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.4, 0.9) * size
		if _read(_gravel, p) < -0.1:
			_add("grass_tall" if i > 0 else "fern", _on_ground(p), _rng.randf() * TAU, _rng.randf_range(0.6, 0.95), Color.WHITE)


## Une lisière : des arbres, des arbustes et des fougères, là où il y a la place.
func _grow_grove(body: StaticBody3D, area: Rect2, count: int) -> void:
	var species: Array[Array] = [["tree_oak", GardenPlan.RUST], ["tree_pine", Color.WHITE], ["tree_birch", GardenPlan.GOLD], ["tree_oak", GardenPlan.AMBER], ["tree_pine", Color.WHITE], ["tree_linden", GardenPlan.OLIVE], ["tree_oak", GardenPlan.WINE]]
	var planted := 0
	for attempt: int in count * 40:
		if planted >= count:
			break
		var p := area.position + Vector2(_rng.randf(), _rng.randf()) * area.size
		if _is_blocked(p, 1.0) or _is_near(p, _trees, 5.2) or _read(_gravel, p) > -0.95 or _is_near(p, _spots, 3.0):
			continue
		var pick: Array = species[_rng.randi() % species.size()]
		_add_tree(body, String(pick[0]), p, _rng.randf_range(0.95, 1.3), pick[1] as Color)
		planted += 1
	for attempt: int in roundi(area.get_area() * 0.35):
		var p := area.position + Vector2(_rng.randf(), _rng.randf()) * area.size
		if _is_blocked(p, 0.5) or _is_near(p, _trees, 1.1) or _is_near(p, _shrubs, 1.5) or _read(_gravel, p) > -0.7 or _read(_soil, p) > -0.2 or _is_near(p, _spots, 2.0):
			continue
		if _rng.randf() < 0.42:
			_add("fern", _on_ground(p), _rng.randf() * TAU, _rng.randf_range(0.8, 1.3), Color.WHITE)
		else:
			_shrubs.append(p)
			_add("shrub_wild", _on_ground(p), _rng.randf() * TAU, _rng.randf_range(0.85, 1.45), _vary([GardenPlan.OLIVE, GardenPlan.RUST, GardenPlan.AMBER, GardenPlan.WINE][_rng.randi() % 4], 0.08))
		_stain(p, 1.4, 0.4)


func _plant_bed(bed: Dictionary) -> void:
	var area := GardenPlan.bounds(bed)
	var style := String(bed["style"])
	var colors: Array = bed["colors"]
	var margin := 0.42 if bool(bed.get("edge", false)) else 0.24
	var big: Array[Vector2] = []
	# D'abord les grandes plantes, espacées ; puis les fleurs autour.
	var big_kind := {"border": "shrub", "wild": "shrub", "roses": "rose_bush", "round": "center", "parterre": "ball"}[style] as String
	var gap := {"border": 1.9, "wild": 2.0, "roses": 1.05, "round": 9.0, "parterre": 2.6}[style] as float
	var steps := area.size / 0.35
	for y: int in ceili(steps.y):
		for x: int in ceili(steps.x):
			var p := area.position + (Vector2(x, y) + Vector2(_rng.randf(), _rng.randf())) * 0.35
			if GardenPlan.inside(bed, p) < margin + 0.12 or _is_near(p, big, gap):
				continue
			if big_kind == "center":
				p = area.get_center()
			big.append(p)
			var yaw := _rng.randf() * TAU
			match big_kind:
				"rose_bush":
					_add("rose_bush", _on_ground(p), yaw, _rng.randf_range(0.95, 1.2), _vary(colors[0] as Color, 0.06))
				"center":
					_add("shrub_round", _on_ground(p), yaw, 1.15, Color.WHITE)
				"ball":
					_add("shrub_round", _on_ground(p), yaw, _rng.randf_range(0.6, 0.72), Color.WHITE)
				_:
					if _rng.randf() < 0.45:
						_add("shrub_round", _on_ground(p), yaw, _rng.randf_range(0.7, 0.95), Color.WHITE)
					else:
						_add("shrub_wild", _on_ground(p), yaw, _rng.randf_range(0.7, 0.95), _vary([GardenPlan.RUST, GardenPlan.OLIVE, GardenPlan.WINE][_rng.randi() % 3], 0.06))
	var step := 0.46 if style != "roses" else 0.6
	for y: int in ceili(area.size.y / step):
		for x: int in ceili(area.size.x / step):
			var p := area.position + (Vector2(x, y) + Vector2(0.5 + _rng.randf_range(-0.22, 0.22), 0.5 + _rng.randf_range(-0.22, 0.22))) * step
			var depth := GardenPlan.inside(bed, p)
			if depth < margin or _is_near(p, big, 0.5 if big_kind != "center" else 0.75):
				continue
			if style == "wild" and _rng.randf() < 0.45:
				continue
			if style == "roses":
				# Un tapis bas au pied des rosiers.
				_add("flower_mum", _on_ground(p), _rng.randf() * TAU, _rng.randf_range(0.55, 0.7), _vary(Color("f0e8ee"), 0.03))
				continue
			# Les couleurs vont par taches, comme dans un vrai massif ; le rond a des couronnes.
			var tone := absf(_noise.get_noise_2d(p.x * 6.0, p.y * 6.0)) * 7.0
			if style == "round":
				tone = depth * 1.9
			var tint := _vary(colors[int(tone) % colors.size()] as Color, 0.05)
			var tall := style == "wild" or (style == "border" and depth > 0.5 and _rng.randf() < 0.6) or (style == "parterre" and int(tone) % 4 == 2)
			_add("flower_aster" if tall else "flower_mum", _on_ground(p), _rng.randf() * TAU, _rng.randf_range(0.85, 1.12), tint)


## Une bordure de buis taillé autour d'un massif.
func _edge(bed: Dictionary, body: StaticBody3D, edges: Node3D) -> void:
	var outline := PackedVector2Array()
	var inset := EDGE_WIDTH * 0.5
	if bed.has("rect"):
		var area := GardenPlan.bounds(bed).grow(-inset)
		outline = PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)])
	elif bed.has("disc"):
		var d: Array = bed["disc"]
		for i: int in 14:
			outline.append(Vector2(d[0], d[1]) + Vector2.from_angle(TAU * i / 14.0) * (float(d[2]) - inset))
	else:
		var a: Array = bed["arc"]
		var center := Vector2(a[0], a[1])
		var steps := 7
		for row: Array in [[float(a[3]) - inset, 0, steps + 1, 1], [float(a[2]) + inset, steps, -1, -1]]:
			for i: int in range(row[1], row[2], row[3]):
				var turn := inset / float(row[0])
				outline.append(center + Vector2.from_angle(lerpf(deg_to_rad(a[4]) + turn, deg_to_rad(a[5]) - turn, float(i) / steps)) * float(row[0]))
	for i: int in outline.size():
		var from := outline[i]
		var to := outline[(i + 1) % outline.size()]
		var middle := (from + to) * 0.5
		var length := from.distance_to(to) + EDGE_WIDTH * 0.96
		var turned := Basis(Vector3.UP, -(to - from).angle())
		_b.add_box(edges, "BoxEdge", _on_ground(middle) + Vector3.UP * EDGE_HEIGHT * 0.5, Vector3(length, EDGE_HEIGHT, EDGE_WIDTH), "hedge", null, turned)
		_b.add_collision(body, "BoxEdge", _on_ground(middle) + Vector3.UP * EDGE_COLLISION * 0.5, Vector3(length, EDGE_COLLISION, EDGE_WIDTH), turned)
		for k: int in ceili(length / 0.6):
			var p := from.lerp(to, (k + 0.5) / ceili(length / 0.6))
			_add("hedge_sprig", _on_ground(p) + Vector3.UP * EDGE_HEIGHT, -(to - from).angle(), 0.95, Color.WHITE, 0.8)


## Des feuilles qui dépassent des haies taillées : leur arête n'est plus un trait de règle.
func _dress_hedges(plan: Dictionary) -> void:
	for prop: Dictionary in plan["props"]:
		if String(prop.get("block", "")) != "hedge":
			continue
		var values: Array = (prop["params"] as Dictionary)["size"]
		var size := Vector3(float(values[0]), float(values[1]), float(values[2]))
		var center := Vector2(prop["at"][0], prop["at"][1])
		var along := Vector2.RIGHT if size.x > size.z else Vector2.DOWN
		var across := Vector2(along.y, along.x)
		var length := maxf(size.x, size.z)
		var thick := minf(size.x, size.z)
		for side: float in [-1.0, 1.0]:
			for i: int in ceili(length / 0.62):
				var p := center + along * ((i + 0.5) * 0.62 - length * 0.5) + across * side * (thick * 0.5 - 0.03)
				_add("hedge_sprig", _on_ground(p) + Vector3.UP * size.y, -along.angle() + _rng.randf_range(-0.08, 0.08), _rng.randf_range(0.9, 1.2), Color.WHITE)


## La vigne vierge : des plaques qui se chevauchent, plus rares vers le haut.
func _climb(wall: Array) -> void:
	var yaw := deg_to_rad(float(wall[2]))
	var side := Basis(Vector3.UP, yaw).x
	var width := float(wall[3])
	var height := float(wall[4])
	var base := _on_ground(Vector2(wall[0], wall[1]))
	for i: int in ceili(width * height / 0.62):
		var up := _rng.randf()
		var x := _rng.randf_range(-0.5, 0.5) * width * (1.0 - 0.45 * up)
		_add("creeper", base + side * x + Vector3.UP * (0.35 + up * (height - 0.45)), yaw, _rng.randf_range(0.65, 0.95), _vary([GardenPlan.WINE, GardenPlan.RUST, Color("a83a24")][_rng.randi() % 3], 0.07))


## Les rosiers de l'arche de la roseraie (le modèle rose_arch, tourné vers l'est).
func _dress_arch() -> void:
	for prop: Dictionary in GardenPlan.props():
		if String(prop["block"]) != "rose_arch":
			continue
		var base := _on_ground(Vector2(prop["at"][0], prop["at"][1]))
		for side: float in [-1.0, 1.0]:
			for i: int in 3:
				_add("climbing_roses", base + Vector3(0, 0.45 + 0.72 * i, side * 1.22), PI * 0.5 + _rng.randf_range(-0.3, 0.3), 0.85, _vary(GardenPlan.ROSES[0]))
		for i: int in 5:
			var turn := PI * (0.14 + 0.18 * i)
			_add("climbing_roses", base + Vector3(0, 1.95 + 1.15 * sin(turn) * 0.55, 1.2 * cos(turn)), PI * 0.5 + _rng.randf_range(-0.4, 0.4), 0.62, _vary(GardenPlan.ROSES[0]))


## Des feuilles poussées par le vent sur les pelouses et les allées.
func _sow_leaves() -> void:
	for i: int in 420:
		var p := _ground.position + Vector2(_rng.randf(), _rng.randf()) * _ground.size
		if (p.y > 44.0 and absf(p.x) > 6.0) or _is_blocked(p, 0.3) or _read(_soil, p) > -0.1:
			continue
		_add("leaf_scatter", _on_ground(p), _rng.randf() * TAU, _rng.randf_range(0.7, 1.2), _vary([GardenPlan.AMBER, GardenPlan.RUST, GardenPlan.GOLD][_rng.randi() % 3], 0.1))


## L'herbe : partout sur les pelouses, plus drue au bord des allées et par taches.
func _sow_grass() -> void:
	const STEP: float = 0.5
	for y: int in floori(_ground.size.y / STEP):
		for x: int in floori(_ground.size.x / STEP):
			var p := _ground.position + (Vector2(x, y) + Vector2(_rng.randf(), _rng.randf())) * STEP
			if p.y > 44.0 and absf(p.x) > 6.4:
				continue
			var gravel := _read(_gravel, p)
			if gravel > -0.06 or _read(_soil, p) > -0.04:
				continue
			var tufts := _noise.get_noise_2d(p.x, p.y)
			var edge := 1.0 - smoothstep(0.1, 0.8, -gravel)
			if _rng.randf() > 0.24 + 0.62 * edge + 0.75 * maxf(tufts, 0.0) or _is_blocked(p):
				continue
			var dry := 0.5 + 0.5 * _noise.get_noise_2d(p.x * 0.4 + 90.0, p.y * 0.4)
			_add("grass_tuft", _on_ground(p), _rng.randf() * TAU, _rng.randf_range(0.7, 1.25), Color(0.86, 0.95, 0.72).lerp(Color(1.0, 0.94, 0.66), dry), _rng.randf_range(0.8, 1.25))
			if tufts > 0.34 and edge <= 0.0 and _rng.randf() < 0.05 and absf(p.x) > 24.0 and not _is_near(p, _spots, 1.5):
				_add("grass_tall", _on_ground(p), _rng.randf() * TAU, _rng.randf_range(0.7, 1.05), Color.WHITE)


# --- La scène --------------------------------------------------------------------------------

func _finish() -> void:
	for key: String in _plants:
		var plant_id := key.get_slice("|", 0)
		var kind: Array = KINDS[plant_id]
		var rows: Array = _plants[key]
		# Mélangées : n'en dessiner que le début en enlève un peu partout.
		for i: int in range(rows.size() - 1, 0, -1):
			var j := _rng.randi_range(0, i)
			var swap: Array = rows[i]
			rows[i] = rows[j]
			rows[j] = swap
		var buffer := PackedFloat32Array()
		for row: Array in rows:
			buffer.append_array(PackedFloat32Array(row))
		var node := MultiMeshInstance3D.new()
		node.name = StringName(key.replace("|", "_").replace("-", "m").to_pascal_case())
		node.set_script(load(PLANTS_SCRIPT))
		node.set(&"plant_id", plant_id)
		node.set(&"buffer", buffer)
		node.set(&"reach", float(kind[1]))
		node.set(&"filler", bool(kind[2]))
		node.set(&"low", bool(kind[3]))
		node.set(&"shades", bool(kind[4]))
		root.add_child(node)
		node.owner = root


## Combien de plantes de chaque espèce (affiché par build_manor.gd).
func describe() -> String:
	var counts: Dictionary[String, int] = {}
	for key: String in _plants:
		var plant_id := key.get_slice("|", 0)
		counts[plant_id] = int(counts.get(plant_id, 0)) + _plants[key].size()
	return ", ".join(counts.keys().map(func(id: String) -> String: return "%s %d" % [id, counts[id]]))
