class_name ManorBuilder
extends RefCounted
## Fabrique la maquette en blocs du manoir à partir de son plan (ManorPlan, world/manor/manor_plan.gd).
## L'outil tools/manor/build_manor.gd l'enregistre dans world/manor/building.tscn.
##
## Les murs se calculent tout seuls : le plan est posé sur une grille de 50 cm, et un mur est
## construit partout où deux cases voisines n'appartiennent pas à la même pièce (ou à une pièce
## et à l'extérieur). Chaque mur a deux « peaux », une de chaque côté, avec la couleur de la pièce
## (ou de la façade), et une seule collision. Les ouvertures (portes, arches, fenêtres) y sont
## découpées.
##
## Conventions : x vers l'est, z vers le sud, y vers le haut. Un meuble « regarde » vers -Z
## (comme les spots) ; « face » donne la direction : "N" (-Z), "S" (+Z), "E" (+X), "W" (-X),
## ou un point [x, z] à regarder.

const CELL: float = 0.5
const INTERIOR_THICKNESS: float = 0.3
const EXTERIOR_THICKNESS: float = 0.4
const OUTSIDE: int = -1
## Épaisseur des plafonds et des planchers d'étage.
const SLAB: float = 0.2
const MATERIALS_DIR: String = "res://world/materials"
const DOOR_SCENE: String = "res://world/props/door.tscn"
## Scripts chargés à la demande (pas de preload : ils utilisent des singletons comme Clock,
## qui n'existent pas encore quand l'outil se compile).
const SPOT_SCRIPT_PATH: String = "res://systems/schedule/spot.gd"
const PRIVATE_ZONE_SCRIPT_PATH: String = "res://systems/stealth/private_zone.gd"
## Couleur des lampes du soir.
const LAMP_COLOR: Color = Color(1.0, 0.82, 0.6)

## Problèmes trouvés pendant la construction (ouverture hors d'un mur, spot dans une pièce inconnue…).
var warnings: PackedStringArray = []

var _plan: Dictionary = {}
var _rooms: Array[Dictionary] = []
var _room_index: Dictionary[String, int] = {}
var _zones: Dictionary[String, Dictionary] = {}
var _materials: Dictionary[String, Material] = {}
var _meshes: Dictionary[String, Mesh] = {}
var _shapes: Dictionary[String, Shape3D] = {}
var _root: Node3D
var _groups: Dictionary[String, Node3D] = {}
var _bodies: Dictionary[String, StaticBody3D] = {}
var _names: Dictionary[String, int] = {}


## Construit le manoir. plan : le dictionnaire renvoyé par ManorPlan.get_plan().
func build(plan: Dictionary) -> Node3D:
	_plan = plan
	_root = Node3D.new()
	_root.name = &"Building"
	_root.add_to_group(&"navigation_source", true)
	_read_rooms()
	_build_ground()
	_build_room_slabs()
	_build_walls()
	for platform: Dictionary in _list("platforms"):
		_build_platform(platform)
	for flight: Dictionary in _list("stairs"):
		_build_stairs(flight)
	for spot: Dictionary in _list("spots"):
		_build_spot(spot)
	for prop: Dictionary in _list("props"):
		_build_prop(prop)
	_build_lights()
	_build_ambient_probes()
	for zone: Dictionary in _list("private_zones"):
		_build_private_zone(zone)
	_set_owners(_root)
	return _root


# --- Lecture du plan ---------------------------------------------------------------

func _list(key: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item: Variant in _plan.get(key, []):
		if item is Dictionary:
			result.append(item as Dictionary)
	return result


func _read_rooms() -> void:
	for room: Dictionary in _list("rooms"):
		_room_index[String(room["id"])] = _rooms.size()
		_rooms.append(room)
	for zone: Dictionary in _list("zones"):
		_zones[String(zone["id"])] = zone


## Le rectangle [x0, z0, x1, z1] d'une pièce ou d'une zone.
static func rect_of(data: Dictionary) -> Rect2:
	var r: Array = data["rect"]
	var x0 := float(r[0])
	var z0 := float(r[1])
	return Rect2(x0, z0, float(r[2]) - x0, float(r[3]) - z0)


## Tous les rectangles d'une pièce : le principal, plus ceux de « more » (pièce en L, en T…).
static func rects_of(data: Dictionary) -> Array[Rect2]:
	var result: Array[Rect2] = [rect_of(data)]
	for extra: Variant in data.get("more", []):
		var r: Array = extra
		result.append(Rect2(float(r[0]), float(r[1]), float(r[2]) - float(r[0]), float(r[3]) - float(r[1])))
	return result


## Les niveaux du plan (cave, rez-de-chaussée, étage) : les murs se calculent niveau par niveau.
## Sans niveaux dans le plan, un seul niveau qui contient tout.
func _levels() -> Array[Dictionary]:
	var result := _list("levels")
	if result.is_empty():
		result.append({"id": "tout", "low": -1000.0, "high": 1000.0, "exterior": "down"})
	return result


## Vrai si la pièce (son sol et son plafond) occupe une partie de ce niveau.
func _room_in_level(index: int, level: Dictionary) -> bool:
	var low := maxf(_room_floor(index), float(level["low"]))
	var high := minf(_room_floor(index) + _room_height(index), float(level["high"]))
	return high - low > 0.05


## Le niveau qui contient cette hauteur (le bas d'une ouverture, par exemple).
func _level_at(y: float) -> Dictionary:
	for level: Dictionary in _levels():
		if y + 0.01 >= float(level["low"]) and y + 0.01 < float(level["high"]):
			return level
	return _levels()[0]


## Le niveau du sol d'une pièce ou d'une zone (« hall », « cour »…).
func get_floor_of(room_id: String) -> float:
	if _room_index.has(room_id):
		return float(_rooms[_room_index[room_id]].get("floor", 0.0))
	if _zones.has(room_id):
		return float(_zones[room_id].get("floor", 0.0))
	return 0.0


func _room_height(index: int) -> float:
	return float(_rooms[index].get("height", 4.5)) if index != OUTSIDE else 0.0


func _room_floor(index: int) -> float:
	return float(_rooms[index].get("floor", 0.0)) if index != OUTSIDE else 0.0


## Le groupe (nœud) d'une pièce, où l'on range ses murs, meubles, spots et lumières.
func _group(room_id: String) -> Node3D:
	var key := room_id if not room_id.is_empty() else "exterieur"
	if _groups.has(key):
		return _groups[key]
	var node := Node3D.new()
	node.name = StringName(key.to_pascal_case())
	_root.add_child(node)
	_groups[key] = node
	return node


## Le corps physique (couche « monde ») d'une pièce : toutes ses collisions y sont rangées.
func _body(room_id: String) -> StaticBody3D:
	var key := room_id if not room_id.is_empty() else "exterieur"
	if _bodies.has(key):
		return _bodies[key]
	var body := StaticBody3D.new()
	body.name = &"Structure"
	body.collision_layer = 1
	body.collision_mask = 0
	_group(room_id).add_child(body)
	_bodies[key] = body
	return body


func _unique_name(parent: Node, base: String) -> StringName:
	var key := "%s/%s" % [parent.get_instance_id(), base]
	var count: int = _names.get(key, 0)
	_names[key] = count + 1
	return StringName(base if count == 0 else "%s%d" % [base, count + 1])


# --- Matériaux et formes partagés ----------------------------------------------------

func material(material_name: String) -> Material:
	if material_name.is_empty():
		return null
	if _materials.has(material_name):
		return _materials[material_name]
	var path := MATERIALS_DIR.path_join(material_name + ".tres")
	var loaded: Material = null
	if ResourceLoader.exists(path):
		loaded = load(path) as Material
	else:
		warnings.append("Matériau inconnu : %s" % material_name)
	_materials[material_name] = loaded
	return loaded


func _box_mesh(size: Vector3, material_name: String) -> BoxMesh:
	var key := "box:%s:%s" % [_size_key(size), material_name]
	if not _meshes.has(key):
		var mesh := BoxMesh.new()
		mesh.size = size
		mesh.material = material(material_name)
		_meshes[key] = mesh
	return _meshes[key] as BoxMesh


func _cylinder_mesh(top: float, bottom: float, height: float, material_name: String, sides: int) -> CylinderMesh:
	var key := "cyl:%s:%s:%s:%s:%d" % [snappedf(top, 0.001), snappedf(bottom, 0.001), snappedf(height, 0.001), material_name, sides]
	if not _meshes.has(key):
		var mesh := CylinderMesh.new()
		mesh.top_radius = top
		mesh.bottom_radius = bottom
		mesh.height = height
		mesh.radial_segments = sides
		mesh.rings = 1
		mesh.material = material(material_name)
		_meshes[key] = mesh
	return _meshes[key] as CylinderMesh


func _sphere_mesh(radius: float, material_name: String) -> SphereMesh:
	var key := "sphere:%s:%s" % [snappedf(radius, 0.001), material_name]
	if not _meshes.has(key):
		var mesh := SphereMesh.new()
		mesh.radius = radius
		mesh.height = radius * 2.0
		mesh.radial_segments = 12
		mesh.rings = 6
		mesh.material = material(material_name)
		_meshes[key] = mesh
	return _meshes[key] as SphereMesh


func _box_shape(size: Vector3) -> BoxShape3D:
	var key := "box:" + _size_key(size)
	if not _shapes.has(key):
		var shape := BoxShape3D.new()
		shape.size = size
		_shapes[key] = shape
	return _shapes[key] as BoxShape3D


func _cylinder_shape(radius: float, height: float) -> CylinderShape3D:
	var key := "cyl:%s:%s" % [snappedf(radius, 0.001), snappedf(height, 0.001)]
	if not _shapes.has(key):
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		_shapes[key] = shape
	return _shapes[key] as CylinderShape3D


static func _size_key(size: Vector3) -> String:
	return "%s,%s,%s" % [snappedf(size.x, 0.001), snappedf(size.y, 0.001), snappedf(size.z, 0.001)]


# --- Briques de base -----------------------------------------------------------------

## Ajoute une boîte visible (et sa collision dans body, si body n'est pas null).
func add_box(parent: Node3D, base_name: String, center: Vector3, size: Vector3, material_name: String, body: StaticBody3D = null, rotation: Basis = Basis.IDENTITY) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = _unique_name(parent, base_name)
	mesh.mesh = _box_mesh(size, material_name)
	mesh.transform = Transform3D(rotation, center)
	if material_name in ["glass", "window_night", "water"]:
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	if body != null:
		add_collision(body, base_name, center, size, rotation)
	return mesh


## Ajoute seulement une collision (boîte) dans un corps physique, en coordonnées du corps.
func add_collision(body: StaticBody3D, base_name: String, center: Vector3, size: Vector3, rotation: Basis = Basis.IDENTITY) -> void:
	var collision := CollisionShape3D.new()
	collision.name = _unique_name(body, base_name + "Col")
	collision.shape = _box_shape(size)
	collision.transform = Transform3D(rotation, center)
	body.add_child(collision)


func add_cylinder(parent: Node3D, base_name: String, center: Vector3, top_radius: float, bottom_radius: float, height: float, material_name: String, sides: int = 12) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = _unique_name(parent, base_name)
	mesh.mesh = _cylinder_mesh(top_radius, bottom_radius, height, material_name, sides)
	mesh.position = center
	parent.add_child(mesh)
	return mesh


func add_sphere(parent: Node3D, base_name: String, center: Vector3, radius: float, material_name: String) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = _unique_name(parent, base_name)
	mesh.mesh = _sphere_mesh(radius, material_name)
	mesh.position = center
	parent.add_child(mesh)
	return mesh


## Rotation (en degrés autour de Y) pour qu'un objet qui regarde vers -Z regarde dans cette direction.
## face : "N", "S", "E", "W", un nombre (degrés), ou un point [x, z] à regarder depuis from.
static func yaw_for(face: Variant, from: Vector2 = Vector2.ZERO) -> float:
	if face is float or face is int:
		return float(face)
	if face is Array and (face as Array).size() == 2:
		var target := Vector2(float(face[0]), float(face[1]))
		var direction := target - from
		if direction.length() < 0.001:
			return 0.0
		return rad_to_deg(atan2(-direction.x, -direction.y))
	match String(face):
		"N":
			return 0.0
		"S":
			return 180.0
		"E":
			return -90.0
		"W":
			return 90.0
	return 0.0


# --- Sol, planchers et plafonds ------------------------------------------------------

func _build_ground() -> void:
	var ground: Dictionary = _plan.get("ground", {})
	if ground.is_empty():
		return
	var rect := rect_of(ground)
	var top := float(ground.get("top", -0.6))
	var depth := 1.0
	var body := _body("")
	# Le sol est troué au-dessus des pièces enterrées (la cave, sa descente).
	var holes: Array[Rect2] = []
	for room: Dictionary in _rooms:
		if float(room.get("floor", 0.0)) < top - 0.5:
			holes.append_array(rects_of(room))
	for piece: Rect2 in subtract_rects(rect, holes):
		add_box(_group(""), "Ground", Vector3(piece.get_center().x, top - depth * 0.5, piece.get_center().y), Vector3(piece.size.x, depth, piece.size.y), String(ground.get("mat", "grass")), body)
	# Les surfaces (gravier, allées…) : juste au-dessus du sol, sans collision.
	for surface: Dictionary in _list("surfaces"):
		var area := rect_of(surface)
		var y := top + 0.01 + float(surface.get("raise", 0.0))
		add_box(_group(String(surface.get("room", ""))), "Surface", Vector3(area.get_center().x, y, area.get_center().y), Vector3(area.size.x, 0.02, area.size.y), String(surface.get("mat", "gravel")))


## Un rectangle moins des trous : une liste de rectangles qui ne se chevauchent pas.
static func subtract_rects(rect: Rect2, holes: Array[Rect2]) -> Array[Rect2]:
	var pieces: Array[Rect2] = [rect]
	for hole: Rect2 in holes:
		var next: Array[Rect2] = []
		for piece: Rect2 in pieces:
			var cut := piece.intersection(hole)
			if cut.get_area() < 0.0001:
				next.append(piece)
				continue
			# Jusqu'à quatre morceaux autour du trou : bandes nord et sud, puis ouest et est.
			if cut.position.y > piece.position.y:
				next.append(Rect2(piece.position.x, piece.position.y, piece.size.x, cut.position.y - piece.position.y))
			if cut.end.y < piece.end.y:
				next.append(Rect2(piece.position.x, cut.end.y, piece.size.x, piece.end.y - cut.end.y))
			if cut.position.x > piece.position.x:
				next.append(Rect2(piece.position.x, cut.position.y, cut.position.x - piece.position.x, cut.size.y))
			if cut.end.x < piece.end.x:
				next.append(Rect2(cut.end.x, cut.position.y, piece.end.x - cut.end.x, cut.size.y))
		pieces = next
	return pieces


func _build_room_slabs() -> void:
	var ground_top := float((_plan.get("ground", {}) as Dictionary).get("top", -0.6))
	# L'étage : le plafond d'une pièce du rez-de-chaussée (4,3 → 4,4) et le plancher de la pièce
	# du dessus (4,4 → 4,5) ne se touchent pas (pas deux faces au même endroit).
	var upper := float(_plan.get("upper_floor", 1000.0))
	for room: Dictionary in _rooms:
		var room_id := String(room["id"])
		var floor_y := float(room.get("floor", 0.0))
		var bottom := floor_y - SLAB
		if absf(floor_y - upper) < 0.01:
			bottom = upper - SLAB * 0.5
		elif floor_y > ground_top - 0.3:
			bottom = minf(float(room.get("slab_bottom", ground_top)), floor_y - SLAB)
		var top := floor_y + float(room.get("height", 4.5))
		var ceiling_thickness := SLAB
		if top < upper and top + SLAB > upper - SLAB * 0.5:
			ceiling_thickness = upper - SLAB * 0.5 - top
		var group := _group(room_id)
		var body := _body(room_id)
		var ceiling := String(room.get("ceiling_mat", "ceiling"))
		var roof := String(room.get("roof_mat", ""))
		for rect: Rect2 in rects_of(room):
			var center := rect.get_center()
			add_box(group, "Floor", Vector3(center.x, (floor_y + bottom) * 0.5, center.y), Vector3(rect.size.x, floor_y - bottom, rect.size.y), String(room.get("floor_mat", "parquet")), body)
			if ceiling.is_empty():
				continue
			add_box(group, "Ceiling", Vector3(center.x, top + ceiling_thickness * 0.5, center.y), Vector3(rect.size.x, ceiling_thickness, rect.size.y), ceiling, body)
			if not roof.is_empty():
				add_box(group, "Roof", Vector3(center.x, top + SLAB + 0.05, center.y), Vector3(rect.size.x + 0.6, 0.1, rect.size.y + 0.6), roof)
	# Les zones extérieures surélevées (la terrasse) : un plateau plein.
	for zone: Dictionary in _list("zones"):
		if not zone.has("slab_bottom"):
			continue
		var rect := rect_of(zone)
		var floor_y := float(zone.get("floor", 0.0))
		var bottom := float(zone["slab_bottom"])
		var zone_id := String(zone["id"])
		add_box(_group(zone_id), "Floor", Vector3(rect.get_center().x, (floor_y + bottom) * 0.5, rect.get_center().y), Vector3(rect.size.x, floor_y - bottom, rect.size.y), String(zone.get("floor_mat", "stone")), _body(zone_id))


# --- Murs --------------------------------------------------------------------------------

## Une portion de frontière entre deux pièces : sur une ligne (x constant ou z constant),
## de start à end, avec la pièce « avant » (côté des coordonnées plus petites) et « après ».
class WallRun:
	var vertical: bool  ## Vrai : la ligne est à x constant (le mur va du nord au sud).
	var line: float
	var start: float
	var end: float
	var before: int
	var after: int
	var level: Dictionary  ## Le niveau du mur (cave, rez-de-chaussée, étage).
	var holes: Array[Dictionary] = []


func _build_walls() -> void:
	var runs: Array[WallRun] = []
	for level: Dictionary in _levels():
		runs.append_array(_find_runs(level))
	_attach_openings(runs)
	for run: WallRun in runs:
		_build_run(run)


## Les frontières entre pièces d'un niveau (seules les pièces qui occupent ce niveau comptent).
func _find_runs(level: Dictionary) -> Array[WallRun]:
	var cells: Dictionary[Vector2i, int] = {}
	var min_cell := Vector2i(1 << 20, 1 << 20)
	var max_cell := Vector2i(-(1 << 20), -(1 << 20))
	for index: int in _rooms.size():
		if not _room_in_level(index, level):
			continue
		for rect: Rect2 in rects_of(_rooms[index]):
			var c0 := Vector2i(roundi(rect.position.x / CELL), roundi(rect.position.y / CELL))
			var c1 := Vector2i(roundi(rect.end.x / CELL), roundi(rect.end.y / CELL))
			for ix: int in range(c0.x, c1.x):
				for iz: int in range(c0.y, c1.y):
					var cell := Vector2i(ix, iz)
					if cells.has(cell) and cells[cell] != index:
						warnings.append("Pièces superposées en %s (%s) : %s et %s" % [cell, level["id"], _rooms[cells[cell]]["id"], _rooms[index]["id"]])
					cells[cell] = index
			min_cell = Vector2i(mini(min_cell.x, c0.x), mini(min_cell.y, c0.y))
			max_cell = Vector2i(maxi(max_cell.x, c1.x), maxi(max_cell.y, c1.y))
	var runs: Array[WallRun] = []
	if cells.is_empty():
		return runs
	# Frontières à x constant (entre la case ix-1 et la case ix).
	for ix: int in range(min_cell.x, max_cell.x + 1):
		var current: WallRun = null
		for iz: int in range(min_cell.y, max_cell.y + 1):
			var a: int = cells.get(Vector2i(ix - 1, iz), OUTSIDE)
			var b: int = cells.get(Vector2i(ix, iz), OUTSIDE)
			if a == b:
				current = null
				continue
			if current != null and current.before == a and current.after == b:
				current.end = (iz + 1) * CELL
				continue
			current = WallRun.new()
			current.vertical = true
			current.line = ix * CELL
			current.start = iz * CELL
			current.end = (iz + 1) * CELL
			current.before = a
			current.after = b
			current.level = level
			runs.append(current)
	# Frontières à z constant (entre la case iz-1 et la case iz).
	for iz: int in range(min_cell.y, max_cell.y + 1):
		var current: WallRun = null
		for ix: int in range(min_cell.x, max_cell.x + 1):
			var a: int = cells.get(Vector2i(ix, iz - 1), OUTSIDE)
			var b: int = cells.get(Vector2i(ix, iz), OUTSIDE)
			if a == b:
				current = null
				continue
			if current != null and current.before == a and current.after == b:
				current.end = (ix + 1) * CELL
				continue
			current = WallRun.new()
			current.vertical = false
			current.line = iz * CELL
			current.start = ix * CELL
			current.end = (ix + 1) * CELL
			current.before = a
			current.after = b
			current.level = level
			runs.append(current)
	return runs


## Le bas d'une ouverture : le sol de la première pièce nommée, plus son appui (« sill »).
func _opening_bottom(opening: Dictionary) -> float:
	var base := 1000.0
	for room_id: Variant in opening.get("rooms", []):
		if _room_index.has(String(room_id)):
			base = float(_rooms[_room_index[String(room_id)]].get("floor", 0.0))
			break
	if base > 999.0:
		base = 0.0
	return base + float(opening.get("sill", 0.0))


## Range chaque ouverture du plan dans le mur qui la porte.
func _attach_openings(runs: Array[WallRun]) -> void:
	for opening: Dictionary in _list("openings"):
		var at: Array = opening["at"]
		var point := Vector2(float(at[0]), float(at[1]))
		var sill := _opening_bottom(opening)
		var level := _level_at(sill)
		var found: WallRun = null
		for run: WallRun in runs:
			if run.level != level:
				continue
			var on_line := point.x if run.vertical else point.y
			var along := point.y if run.vertical else point.x
			if absf(on_line - run.line) < 0.01 and along > run.start - 0.001 and along < run.end + 0.001:
				found = run
				break
		if found == null:
			warnings.append("Ouverture hors d'un mur : %s en %s (%s)" % [opening.get("rooms", []), point, level["id"]])
			continue
		var along_point := point.y if found.vertical else point.x
		var width := float(opening.get("width", 1.5))
		var hole := {
			"a": along_point - width * 0.5,
			"b": along_point + width * 0.5,
			"y0": sill,
			"y1": sill + float(opening.get("height", 2.6)),
			"data": opening,
		}
		found.holes.append(hole)


func _build_run(run: WallRun) -> void:
	var exterior := run.before == OUTSIDE or run.after == OUTSIDE
	var thickness := EXTERIOR_THICKNESS if exterior else INTERIOR_THICKNESS
	var level := run.level
	var base := INF
	var top := -INF
	for index: int in [run.before, run.after]:
		if index == OUTSIDE:
			continue
		# Chaque pièce compte pour la partie de sa hauteur qui est dans ce niveau.
		base = minf(base, maxf(_room_floor(index), float(level["low"])))
		top = maxf(top, minf(_room_floor(index) + _room_height(index), float(level["high"])))
	# Le mur extérieur rejoint le niveau voisin : la façade descend jusqu'au sol du jardin (ou au
	# plancher de l'étage), le mur de la cave monte jusqu'au sol du jardin.
	if exterior:
		match String(level.get("exterior", "")):
			"down":
				base = minf(base, float(level["low"]))
			"up":
				top = maxf(top, float(level["high"]))
	# Le mur dépasse d'une demi-épaisseur à chaque bout pour fermer les angles.
	var start := run.start - thickness * 0.5
	var end := run.end + thickness * 0.5
	var cuts: Array[float] = [start, end]
	for hole: Dictionary in run.holes:
		cuts.append(clampf(float(hole["a"]), start, end))
		cuts.append(clampf(float(hole["b"]), start, end))
	cuts.sort()
	var owner_index := run.before if run.before != OUTSIDE else run.after
	var owner_id := String(_rooms[owner_index]["id"])
	var group := _group(owner_id)
	var body := _body(owner_id)
	for i: int in range(cuts.size() - 1):
		var p := cuts[i]
		var q := cuts[i + 1]
		if q - p < 0.005:
			continue
		var middle := (p + q) * 0.5
		var solid: Array[Vector2] = [Vector2(base, top)]
		for hole: Dictionary in run.holes:
			if float(hole["a"]) <= middle and middle <= float(hole["b"]):
				solid = _subtract(solid, float(hole["y0"]), float(hole["y1"]))
		for interval: Vector2 in solid:
			if interval.y - interval.x < 0.005:
				continue
			_add_wall_piece(run, group, body, p, q, interval.x, interval.y, thickness)
	for hole: Dictionary in run.holes:
		_dress_opening(run, hole, thickness)


## Retire l'intervalle [y0, y1] d'une liste d'intervalles pleins.
static func _subtract(intervals: Array[Vector2], y0: float, y1: float) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for interval: Vector2 in intervals:
		if y1 <= interval.x or y0 >= interval.y:
			result.append(interval)
			continue
		if y0 > interval.x:
			result.append(Vector2(interval.x, y0))
		if y1 < interval.y:
			result.append(Vector2(y1, interval.y))
	return result


## Un morceau de mur : deux peaux (une par côté) et une collision.
func _add_wall_piece(run: WallRun, group: Node3D, body: StaticBody3D, p: float, q: float, y0: float, y1: float, thickness: float) -> void:
	var length := q - p
	var height := y1 - y0
	var middle := (p + q) * 0.5
	var y := (y0 + y1) * 0.5
	var sides: Array[int] = [run.before, run.after]
	for side: int in 2:
		var index: int = sides[side]
		var offset := (-0.25 if side == 0 else 0.25) * thickness
		var material_name := _wall_material(index, run.before if side == 1 else run.after)
		var center: Vector3
		var size: Vector3
		if run.vertical:
			center = Vector3(run.line + offset, y, middle)
			size = Vector3(thickness * 0.5, height, length)
		else:
			center = Vector3(middle, y, run.line + offset)
			size = Vector3(length, height, thickness * 0.5)
		add_box(group, "Wall", center, size, material_name)
	var full_center := Vector3(run.line, y, middle) if run.vertical else Vector3(middle, y, run.line)
	var full_size := Vector3(thickness, height, length) if run.vertical else Vector3(length, height, thickness)
	add_collision(body, "Wall", full_center, full_size)


## La couleur d'une peau de mur : celle de la pièce de ce côté, ou la façade à l'extérieur.
## Les murs de verre (la serre) restent en verre des deux côtés.
func _wall_material(index: int, other: int) -> String:
	if index != OUTSIDE and bool(_rooms[index].get("glass_walls", false)):
		return "glass"
	if index == OUTSIDE and other != OUTSIDE:
		if bool(_rooms[other].get("glass_walls", false)):
			return "glass"
		return String(_rooms[other].get("facade_mat", "facade"))
	if index == OUTSIDE:
		return "facade"
	return String(_rooms[index].get("wall_mat", "wall_cream"))


## Habille une ouverture : vitre et appui pour une fenêtre, cadre et porte pour une porte.
func _dress_opening(run: WallRun, hole: Dictionary, thickness: float) -> void:
	var data: Dictionary = hole["data"]
	var kind := String(data.get("kind", "arch"))
	var a := float(hole["a"])
	var b := float(hole["b"])
	var y0 := float(hole["y0"])
	var y1 := float(hole["y1"])
	var middle := (a + b) * 0.5
	var owner_index := run.before if run.before != OUTSIDE else run.after
	var room_id := String(_rooms[owner_index]["id"])
	var group := _group(room_id)
	if kind == "window":
		var pane := Vector3(thickness * 0.15, y1 - y0, b - a) if run.vertical else Vector3(b - a, y1 - y0, thickness * 0.15)
		var pane_center := Vector3(run.line, (y0 + y1) * 0.5, middle) if run.vertical else Vector3(middle, (y0 + y1) * 0.5, run.line)
		add_box(group, "Window", pane_center, pane, "window_night")
		var bar := Vector3(thickness * 0.3, y1 - y0, 0.06) if run.vertical else Vector3(0.06, y1 - y0, thickness * 0.3)
		add_box(group, "WindowBar", pane_center, bar, "wood_dark")
		var sill_size := Vector3(thickness + 0.1, 0.06, b - a + 0.1) if run.vertical else Vector3(b - a + 0.1, 0.06, thickness + 0.1)
		add_box(group, "WindowSill", Vector3(pane_center.x, y0 - 0.03, pane_center.z), sill_size, "stone")
		return
	if kind in ["door", "french"] or bool(data.get("frame", false)):
		var frame_material := String(data.get("frame_mat", "wood_dark"))
		var depth := thickness + 0.06
		for edge: float in [a - 0.05, b + 0.05]:
			var post := Vector3(depth, y1 - y0, 0.1) if run.vertical else Vector3(0.1, y1 - y0, depth)
			var post_center := Vector3(run.line, (y0 + y1) * 0.5, edge) if run.vertical else Vector3(edge, (y0 + y1) * 0.5, run.line)
			add_box(group, "Frame", post_center, post, frame_material)
		var lintel := Vector3(depth, 0.1, b - a + 0.2) if run.vertical else Vector3(b - a + 0.2, 0.1, depth)
		var lintel_center := Vector3(run.line, y1 + 0.05, middle) if run.vertical else Vector3(middle, y1 + 0.05, run.line)
		add_box(group, "Frame", lintel_center, lintel, frame_material)
	if kind == "french":
		# Porte-fenêtre ouverte : deux battants vitrés plaqués contre l'embrasure.
		for side: float in [-1.0, 1.0]:
			var leaf := Vector3(0.5, y1 - y0 - 0.1, 0.04) if run.vertical else Vector3(0.04, y1 - y0 - 0.1, 0.5)
			var edge := (a + 0.05) if side < 0.0 else (b - 0.05)
			var leaf_center := Vector3(run.line - 0.3 * side, (y0 + y1) * 0.5, edge) if run.vertical else Vector3(edge, (y0 + y1) * 0.5, run.line - 0.3 * side)
			add_box(group, "FrenchLeaf", leaf_center, leaf, "window_night")
	var door: Dictionary = data.get("door", {})
	if kind == "door" and not door.is_empty():
		_place_door(run, room_id, door, middle, y0)


func _place_door(run: WallRun, room_id: String, door: Dictionary, middle: float, y0: float) -> void:
	var scene := load(String(door.get("scene", DOOR_SCENE))) as PackedScene
	var instance := scene.instantiate() as Node3D
	instance.name = StringName("Door" + String(door.get("id", "x")).to_pascal_case())
	instance.position = Vector3(run.line, y0, middle) if run.vertical else Vector3(middle, y0, run.line)
	instance.rotation_degrees.y = 90.0 if run.vertical else 0.0
	instance.set(&"door_id", StringName(String(door.get("id", ""))))
	instance.set(&"starts_open", bool(door.get("open", false)))
	instance.set(&"starts_locked", bool(door.get("locked", false)))
	instance.set(&"key_item", StringName(String(door.get("key", ""))))
	instance.set(&"inside_room", String(door.get("inside_room", "")))
	instance.set(&"inside_spot", StringName(String(door.get("inside_spot", ""))))
	instance.set(&"swing_direction", float(door.get("swing", 1.0)))
	_group(room_id).add_child(instance)


# --- Plateformes et escaliers -----------------------------------------------------

## Un plateau (palier, galerie, terrasse, estrade) avec ses balustrades.
func _build_platform(platform: Dictionary) -> void:
	var room_id := String(platform.get("room", ""))
	var rect := rect_of(platform)
	var top := float(platform["top"])
	var bottom := float(platform.get("bottom", top - SLAB))
	var group := _group(room_id)
	var body := _body(room_id)
	var center := rect.get_center()
	add_box(group, String(platform.get("name", "Platform")), Vector3(center.x, (top + bottom) * 0.5, center.y), Vector3(rect.size.x, top - bottom, rect.size.y), String(platform.get("mat", "parquet")), body)
	for rail: Variant in platform.get("rails", []):
		var points: Array = rail
		_build_rail(group, body, Vector2(float(points[0]), float(points[1])), Vector2(float(points[2]), float(points[3])), top, String(platform.get("rail_mat", "wood_dark")))


## Une balustrade droite de from à to (à hauteur d'appui), posée sur un sol à la hauteur y.
func _build_rail(group: Node3D, body: StaticBody3D, from: Vector2, to: Vector2, y: float, material_name: String) -> void:
	var length := from.distance_to(to)
	if length < 0.01:
		return
	var middle := (from + to) * 0.5
	var along_x := absf(to.x - from.x) >= absf(to.y - from.y)
	var rail_size := Vector3(length, 0.08, 0.1) if along_x else Vector3(0.1, 0.08, length)
	add_box(group, "Rail", Vector3(middle.x, y + 0.98, middle.y), rail_size, material_name)
	var low_size := Vector3(length, 0.06, 0.06) if along_x else Vector3(0.06, 0.06, length)
	add_box(group, "RailLow", Vector3(middle.x, y + 0.12, middle.y), low_size, material_name)
	var posts := maxi(2, ceili(length / 0.6) + 1)
	for i: int in posts:
		var t := float(i) / float(posts - 1)
		var point := from.lerp(to, t)
		add_box(group, "Baluster", Vector3(point.x, y + 0.5, point.y), Vector3(0.07, 0.9, 0.07), material_name)
	var col_size := Vector3(length, 1.0, 0.12) if along_x else Vector3(0.12, 1.0, length)
	add_collision(body, "Rail", Vector3(middle.x, y + 0.5, middle.y), col_size)


## Un escalier droit : marches pleines jusqu'au sol, et une rampe du côté ouvert.
## from : le côté du bas ("N", "S", "E", "W").
func _build_stairs(flight: Dictionary) -> void:
	var room_id := String(flight.get("room", ""))
	var rect := rect_of(flight)
	var bottom := float(flight.get("bottom", 0.0))
	var top := float(flight["top"])
	var rise := top - bottom
	var steps := maxi(1, int(flight.get("steps", ceili(rise / 0.225))))
	var step_height := rise / steps
	var from := String(flight.get("from", "S"))
	var group := _group(room_id)
	var body := _body(room_id)
	var material_name := String(flight.get("mat", "wood_dark"))
	var floor_y := float(flight.get("floor", bottom))
	var horizontal := from in ["E", "W"]
	var run_length := rect.size.x if horizontal else rect.size.y
	var tread := run_length / steps
	for i: int in steps:
		var step_top := bottom + step_height * (i + 1)
		# Distance depuis le bord du bas jusqu'au début de cette marche.
		var d0 := tread * i
		var d1 := tread * (i + 1)
		var center: Vector3
		var size: Vector3
		match from:
			"S":
				center = Vector3(rect.get_center().x, (step_top + floor_y) * 0.5, rect.end.y - (d0 + d1) * 0.5)
				size = Vector3(rect.size.x, step_top - floor_y, tread)
			"N":
				center = Vector3(rect.get_center().x, (step_top + floor_y) * 0.5, rect.position.y + (d0 + d1) * 0.5)
				size = Vector3(rect.size.x, step_top - floor_y, tread)
			"E":
				center = Vector3(rect.end.x - (d0 + d1) * 0.5, (step_top + floor_y) * 0.5, rect.get_center().y)
				size = Vector3(tread, step_top - floor_y, rect.size.y)
			_:
				center = Vector3(rect.position.x + (d0 + d1) * 0.5, (step_top + floor_y) * 0.5, rect.get_center().y)
				size = Vector3(tread, step_top - floor_y, rect.size.y)
		add_box(group, "Step", center, size, material_name, body)
	_add_stair_ramp(body, rect, from, bottom, top, tread, step_height)
	for side: Variant in flight.get("rails", []):
		_build_sloped_rail(group, body, rect, from, String(side), bottom, top, String(flight.get("rail_mat", "wood_dark")))


## Une pente invisible posée sur le nez des marches : on monte l'escalier en glissant dessus,
## au lieu de buter contre chaque marche (le joueur ne sait pas enjamber une marche).
## Elle part du sol, une marche avant le bas de l'escalier, et arrive en haut au début de la
## dernière marche. Sa pente est celle de l'escalier (moins de 45° : le sol reste « marchable »).
func _add_stair_ramp(body: StaticBody3D, rect: Rect2, from: String, bottom: float, top: float, tread: float, step_height: float) -> void:
	var horizontal := from in ["E", "W"]
	var run_length := rect.size.x if horizontal else rect.size.y
	var width := rect.size.y if horizontal else rect.size.x
	# Un point à la distance d du bord du bas, au milieu de la largeur.
	var point := func(d: float) -> Vector2:
		match from:
			"S":
				return Vector2(rect.get_center().x, rect.end.y - d)
			"N":
				return Vector2(rect.get_center().x, rect.position.y + d)
			"E":
				return Vector2(rect.end.x - d, rect.get_center().y)
		return Vector2(rect.position.x + d, rect.get_center().y)
	var p0: Vector2 = point.call(-tread)
	var p1: Vector2 = point.call(run_length - tread)
	var a := Vector3(p0.x, bottom, p0.y)
	var b := Vector3(p1.x, top, p1.y)
	if is_zero_approx(step_height):
		return
	var basis := Basis.looking_at((b - a).normalized(), Vector3.UP)
	var thickness := 0.3
	var center := (a + b) * 0.5 - basis.y * thickness * 0.5
	add_collision(body, "StairRamp", center, Vector3(width, thickness, a.distance_to(b)), basis)


## Une rampe inclinée le long d'un côté de l'escalier.
func _build_sloped_rail(group: Node3D, body: StaticBody3D, rect: Rect2, from: String, side: String, bottom: float, top: float, material_name: String) -> void:
	var start: Vector2
	var end: Vector2
	match side:
		"E":
			start = Vector2(rect.end.x, rect.end.y if from == "S" else rect.position.y)
			end = Vector2(rect.end.x, rect.position.y if from == "S" else rect.end.y)
		"W":
			start = Vector2(rect.position.x, rect.end.y if from == "S" else rect.position.y)
			end = Vector2(rect.position.x, rect.position.y if from == "S" else rect.end.y)
		"N":
			start = Vector2(rect.end.x if from == "E" else rect.position.x, rect.position.y)
			end = Vector2(rect.position.x if from == "E" else rect.end.x, rect.position.y)
		_:
			start = Vector2(rect.end.x if from == "E" else rect.position.x, rect.end.y)
			end = Vector2(rect.position.x if from == "E" else rect.end.x, rect.end.y)
	var a := Vector3(start.x, bottom + 0.95, start.y)
	var b := Vector3(end.x, top + 0.95, end.y)
	var length := a.distance_to(b)
	var direction := (b - a).normalized()
	var basis := Basis.looking_at(direction, Vector3.UP)
	add_box(group, "StairRail", (a + b) * 0.5, Vector3(0.1, 0.08, length), material_name, null, basis)
	var posts := maxi(2, ceili(length / 0.7))
	for i: int in posts + 1:
		var t := float(i) / float(posts)
		var point := a.lerp(b, t)
		add_box(group, "StairBaluster", point - Vector3(0, 0.47, 0), Vector3(0.06, 0.94, 0.06), material_name)
	add_collision(body, "StairRail", (a + b) * 0.5 - Vector3(0, 0.45, 0), Vector3(0.12, 1.0, length), basis)


# --- Spots, meubles, lumières, zones privées -----------------------------------------

func _build_spot(data: Dictionary) -> void:
	var spot_id := String(data["id"])
	var room_id := spot_id.get_slice(".", 0)
	if not _room_index.has(room_id) and not _zones.has(room_id):
		warnings.append("Spot dans une pièce inconnue : %s" % spot_id)
	var at: Array = data["at"]
	var position := Vector2(float(at[0]), float(at[1]))
	var y := float(data["y"]) if data.has("y") else get_floor_of(room_id)
	var spot := Marker3D.new()
	spot.set_script(load(SPOT_SCRIPT_PATH))
	spot.name = StringName(spot_id.get_slice(".", 1).to_pascal_case())
	spot.set(&"spot_id", StringName(spot_id))
	spot.position = Vector3(position.x, y, position.y)
	spot.rotation_degrees.y = yaw_for(data.get("face", "N"), position)
	var spots_parent := _sub_group(room_id, "Spots")
	spots_parent.add_child(spot)


func _sub_group(room_id: String, sub_name: String) -> Node3D:
	var group := _group(room_id)
	var existing := group.get_node_or_null(NodePath(sub_name)) as Node3D
	if existing != null:
		return existing
	var node := Node3D.new()
	node.name = StringName(sub_name)
	group.add_child(node)
	return node


func _build_prop(data: Dictionary) -> void:
	var room_id := String(data.get("room", ""))
	var at: Array = data["at"]
	var position := Vector2(float(at[0]), float(at[1]))
	var y := float(data["y"]) if data.has("y") else get_floor_of(room_id)
	var yaw := yaw_for(data.get("face", 0.0), position)
	var node: Node3D = null
	if data.has("scene"):
		var scene := load(String(data["scene"])) as PackedScene
		if scene == null:
			warnings.append("Scène introuvable : %s" % data["scene"])
			return
		node = scene.instantiate() as Node3D
		for property: Variant in (data.get("set", {}) as Dictionary):
			node.set(StringName(String(property)), (data["set"] as Dictionary)[property])
	elif data.has("story"):
		node = StoryProps.make(self, String(data["story"]), data.get("params", {}) as Dictionary)
		if node == null:
			warnings.append("Objet d'histoire inconnu : %s" % data["story"])
			return
	else:
		node = BlockProps.make(self, String(data["block"]), data.get("params", {}) as Dictionary)
		if node == null:
			warnings.append("Meuble inconnu : %s" % data["block"])
			return
	var parent := _sub_group(room_id, "Props")
	var base_name := String(data.get("block", data.get("story", "")))
	if data.has("scene"):
		base_name = String(data["scene"]).get_file().get_basename()
	node.name = _unique_name(parent, String(data.get("name", base_name.to_pascal_case())))
	node.position = Vector3(position.x, y, position.y)
	node.rotation_degrees.y = yaw
	parent.add_child(node)


func _build_lights() -> void:
	for light: Dictionary in _list("lights"):
		var room_id := String(light.get("room", ""))
		var at: Array = light["at"]
		var omni := OmniLight3D.new()
		var parent := _sub_group(room_id, "Lights")
		omni.name = _unique_name(parent, "Lamp")
		omni.position = Vector3(float(at[0]), float(light.get("y", get_floor_of(room_id) + 3.2)), float(at[1]))
		omni.light_color = Color(light.get("color", LAMP_COLOR))
		omni.light_energy = float(light.get("energy", 1.6))
		omni.omni_range = float(light.get("range", 9.0))
		# Atténuation faible : la flaque de lumière couvre la pièce et s'arrête net au bord (style BD).
		omni.omni_attenuation = float(light.get("decay", 0.35))
		omni.shadow_enabled = bool(light.get("shadow", false))
		omni.shadow_blur = 2.0
		parent.add_child(omni)
		if bool(light.get("fixture", true)):
			# Le lustre ou la lampe qu'on voit : un petit globe qui brille.
			var fixture := add_sphere(parent, "Globe", omni.position, float(light.get("globe", 0.18)), "lamp_glow")
			fixture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Une sonde par pièce : elle donne à l'intérieur une lumière d'ambiance chaude (les coins
## sans lampe restent lisibles), alors que dehors la nuit reste bleue.
func _build_ambient_probes() -> void:
	for room: Dictionary in _rooms:
		if not bool(room.get("probe", true)):
			continue
		var floor_y := float(room.get("floor", 0.0))
		var height := float(room.get("height", 4.5))
		for rect: Rect2 in rects_of(room):
			var probe := ReflectionProbe.new()
			# La sonde déborde de 5 cm de la pièce : ses murs, son sol et son plafond sont bien dedans,
			# mais pas la face extérieure des murs (dehors, la nuit reste bleue).
			probe.position = Vector3(rect.get_center().x, floor_y + height * 0.5 + 0.025, rect.get_center().y)
			probe.size = Vector3(rect.size.x + 0.1, height + 0.25, rect.size.y + 0.1)
			probe.interior = true
			probe.update_mode = ReflectionProbe.UPDATE_ONCE
			probe.intensity = 0.0
			probe.blend_distance = 0.1
			probe.ambient_mode = ReflectionProbe.AMBIENT_COLOR
			probe.ambient_color = Color(room.get("ambient", Color(0.62, 0.5, 0.38)))
			probe.ambient_color_energy = float(room.get("ambient_energy", 0.4))
			var parent := _group(String(room["id"]))
			probe.name = _unique_name(parent, "AmbientProbe")
			parent.add_child(probe)


func _build_private_zone(data: Dictionary) -> void:
	var room_id := String(data["room"])
	if not _room_index.has(room_id):
		warnings.append("Zone privée dans une pièce inconnue : %s" % room_id)
		return
	var room := _rooms[_room_index[room_id]]
	var zone := Area3D.new()
	zone.set_script(load(PRIVATE_ZONE_SCRIPT_PATH))
	zone.name = &"PrivateZone"
	zone.set(&"zone_id", StringName(room_id))
	var owners: Array[StringName] = []
	for owner_id: Variant in data.get("owners", []):
		owners.append(StringName(String(owner_id)))
	zone.set(&"owners", owners)
	zone.set(&"escort_spot", StringName(String(data.get("escort", "salon.centre"))))
	var floor_y := float(room.get("floor", 0.0))
	var height := float(room.get("height", 4.5))
	var main := rect_of(room)
	zone.position = Vector3(main.get_center().x, floor_y + height * 0.5, main.get_center().y)
	# Une forme par rectangle de la pièce.
	for rect: Rect2 in rects_of(room):
		var collision := CollisionShape3D.new()
		collision.name = _unique_name(zone, "Shape")
		collision.shape = _box_shape(Vector3(rect.size.x - 0.4, height, rect.size.y - 0.4))
		collision.position = Vector3(rect.get_center().x - main.get_center().x, 0.0, rect.get_center().y - main.get_center().y)
		zone.add_child(collision)
	_group(room_id).add_child(zone)


# --- Fin -----------------------------------------------------------------------------------

## Tous les nœuds créés appartiennent à la scène (pour qu'ils soient enregistrés), sauf
## l'intérieur des scènes instanciées (portes, meubles), qui reste dans leur propre fichier.
func _set_owners(node: Node) -> void:
	for child: Node in node.get_children():
		child.owner = _root
		if child.scene_file_path.is_empty():
			_set_owners(child)
