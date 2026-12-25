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
##
## Étape 7.12 : les murs sont habillés (plinthes, cimaises, corniches à gradins, chambranles Art
## déco, fenêtres à petits bois, rideaux) ; ces milliers de petites boîtes sont fusionnées en un
## maillage par pièce et par matière (_trim). Les lampes ont un vrai luminaire (lustre, suspension,
## lampadaire, lampe de bureau…) au lieu d'un simple globe.

const CELL: float = 0.5
const INTERIOR_THICKNESS: float = 0.3
const EXTERIOR_THICKNESS: float = 0.4
const OUTSIDE: int = -1
## Épaisseur des plafonds et des planchers d'étage.
const SLAB: float = 0.2
## Ce qui manque à un mur pour atteindre la face du mur voisin, dans un angle (voir _build_run).
const CORNER_GAP: float = 0.002
const MATERIALS_DIR: String = "res://world/materials"
const DOOR_SCENE: String = "res://world/props/door.tscn"
## Scripts chargés à la demande (pas de preload : ils utilisent des singletons comme Clock,
## qui n'existent pas encore quand l'outil se compile).
const SPOT_SCRIPT_PATH: String = "res://systems/schedule/spot.gd"
const PRIVATE_ZONE_SCRIPT_PATH: String = "res://systems/stealth/private_zone.gd"
## Couleur des lampes du soir.
const LAMP_COLOR: Color = Color(1.0, 0.82, 0.6)

## Les murs sans moulures (cave, chambre noire, verre) ; le plâtre (pièces de service) n'a qu'une plinthe.
const BARE_WALLS: Array[String] = ["cellar", "darkroom", "stone", "glass"]
const SERVICE_WALLS: Array[String] = ["plaster"]
## Les pièces à cimaise (une baguette à hauteur d'appui).
const RAIL_WALLS: Array[String] = ["wall_dining", "wall_salon", "wall_smoke", "wall_cream", "wall_loge"]
## La couleur des rideaux selon le papier peint (les autres pièces habillées : rouge).
const CURTAINS: Dictionary[String, String] = {
	"wall_salon": "curtain_green", "wall_library": "curtain_green",
	"wall_ball": "curtain_gold", "wall_dining": "curtain_gold",
}
## Les luminaires (assets/models/props/light_*), et la hauteur de leur attache au-dessus de l'ampoule.
const FIXTURE_TOPS: Dictionary[String, float] = {
	"light_chandelier": 0.46, "light_pendant": 0.4, "light_enamel": 0.4,
}
## Au-delà de cette longueur de tige, on ne suspend pas le luminaire au plafond : il reste un globe.
const MAX_ROD: float = 2.2

## Les radiateurs, sous les fenêtres des pièces habillées (étape 8.7) : modèle, échelle (1,24 m de
## large, un peu moins que la fenêtre) et profondeur.
const RADIATOR_MODEL: String = "radiator_cast_iron"
const RADIATOR_SCALE: float = 0.93
const RADIATOR_DEPTH: float = 0.2
const RADIATOR_WIDTH: float = 1.24
## Les appliques : modèle, demi-profondeur, hauteur de leur bas au-dessus du sol.
const SCONCE_MODEL: String = "light_wall_sconce"
const SCONCE_HALF_DEPTH: float = 0.095
const SCONCE_HEIGHT: float = 1.75
const SCONCE_TOP: float = 2.25

## La demi-taille (largeur, profondeur) des meubles sans « size » dans le plan, pour savoir quel
## morceau de mur ils cachent (les autres : 90 x 70 cm).
const PROP_HALF_SIZES: Dictionary[String, Vector2] = {
	"fireplace": Vector2(1.05, 0.3), "wardrobe": Vector2(0.75, 0.3), "sideboard": Vector2(0.95, 0.25),
	"bed": Vector2(0.9, 1.05), "piano": Vector2(0.8, 1.0), "dressing_table": Vector2(0.65, 0.3),
	"console": Vector2(0.6, 0.21), "side_chair": Vector2(0.23, 0.26), "fern": Vector2(0.36, 0.36),
	"tall_vase": Vector2(0.35, 0.18), "pedestal": Vector2(0.3, 0.2), "hall_bench": Vector2(0.74, 0.24),
	"umbrella_stand": Vector2(0.18, 0.15), "display_cabinet": Vector2(0.55, 0.22), "pilaster": Vector2(0.25, 0.1),
	"tall_mirror": Vector2(0.6, 0.1), "serving_trolley": Vector2(0.43, 0.25), "champagne_buffet": Vector2(1.1, 0.45),
	"desk_minister": Vector2(0.9, 0.45), "filing_cabinet": Vector2(0.31, 0.3), "map_cabinet": Vector2(0.78, 0.43),
	"globe_stand": Vector2(0.39, 0.39), "library_ladder": Vector2(0.33, 0.32), "ashtray_stand": Vector2(0.16, 0.16),
	"humidor_cabinet": Vector2(0.27, 0.21), "bar_cart": Vector2(0.41, 0.24), "nightstand": Vector2(0.26, 0.21),
	"chest_drawers": Vector2(0.49, 0.29), "writing_desk": Vector2(0.55, 0.3), "bergere": Vector2(0.39, 0.42),
	"trunk": Vector2(0.55, 0.31), "washbasin": Vector2(0.31, 0.23), "toilet": Vector2(0.31, 0.33), "towel_rail": Vector2(0.3, 0.17),
	"dresser": Vector2(0.72, 0.28), "icebox": Vector2(0.45, 0.29), "pantry_shelves": Vector2(0.59, 0.23),
	"kitchen_sink": Vector2(0.62, 0.3), "kitchen_table": Vector2(0.72, 0.36), "vegetable_crate": Vector2(0.39, 0.21),
	"wine_barrel": Vector2(0.41, 0.54), "equipment_rack": Vector2(0.32, 0.27), "microphone": Vector2(0.17, 0.17),
	"plant_table": Vector2(0.65, 0.3), "wicker_table": Vector2(0.36, 0.36), "wicker_armchair": Vector2(0.4, 0.42),
	"citrus_planter": Vector2(0.52, 0.52), "garage_workbench": Vector2(0.81, 0.39), "tire_stack": Vector2(0.38, 0.37),
}

## Dans une pièce, tout modèle posé au moins deux fois est dessiné d'un seul coup (_share_copies).
## Dehors, où l'on voit loin, seulement ceux-ci : ils sont serrés les uns contre les autres.
const REPEATED_OUTDOORS: Array[String] = ["balustrade"]

## Problèmes trouvés pendant la construction (ouverture hors d'un mur, spot dans une pièce inconnue…).
var warnings: PackedStringArray = []
## Le parc, si le plan en demande un (GardenBuilder.root est la scène de ses plantes).
var garden: GardenBuilder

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
## Les cases de chaque niveau (id du niveau → {case → pièce}), pour savoir où une pièce continue.
var _level_cells: Dictionary[String, Dictionary] = {}
## Les dés de pierre déjà posés au bout des balustrades (deux balustrades partagent un angle).
var _rail_ends: Dictionary[Vector2, bool] = {}
## Les moulures en cours, par « pièce|matière ».
var _trims: Dictionary[String, SurfaceTool] = {}
var _trim_meshes: Dictionary[String, BoxMesh] = {}
## Tous les murs, pour y accrocher le décor une fois les meubles posés (_build_wall_decor).
var _runs: Array[WallRun] = []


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
	_build_garden()
	_build_wall_decor()
	if _plan.has("facade"):
		FacadeBuilder.new().build(self, _plan["facade"])
	_build_lights()
	_build_trims()
	_build_occluders()
	_share_copies()
	_merge_static_meshes(_root)
	_build_ambient_zones()
	_assign_shadow_layers()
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


## Le parc (GardenPlan) : ses bordures et ses troncs entrent dans la collision du dehors ; ses plantes
## ont leur propre scène, que build_manor.gd enregistre puis pose dans le bâtiment.
func _build_garden() -> void:
	if not bool(_plan.get("garden", false)):
		return
	garden = GardenBuilder.new()
	garden.build(self, _plan, _body(""), _sub_group("", "BoxEdges"))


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
				# « overhang » : de combien le toit dépasse des murs (peu, s'il touche une autre pièce).
				var overhang := float(room.get("overhang", 0.3)) * 2.0
				add_box(group, "Roof", Vector3(center.x, top + SLAB + 0.05, center.y), Vector3(rect.size.x + overhang, 0.1, rect.size.y + overhang), roof)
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
	## Vrai si un autre mur continue sur la même ligne à ce bout (les pièces changent d'un côté).
	var joined_start: bool = false
	var joined_end: bool = false
	## Vrai si une cloison (mur intérieur, plus mince) part de ce bout, à angle droit.
	var thin_start: bool = false
	var thin_end: bool = false


func _build_walls() -> void:
	var runs: Array[WallRun] = []
	for level: Dictionary in _levels():
		var level_runs := _find_runs(level)
		_mark_joins(level_runs)
		runs.append_array(level_runs)
	_attach_openings(runs)
	for run: WallRun in runs:
		_build_run(run)
	_runs = runs


## Repère les murs qui se continuent bout à bout sur la même ligne. On ne les prolonge pas l'un
## dans l'autre à leur jonction : leurs peaux, souvent de couleurs différentes, se superposeraient
## (un trait de la mauvaise couleur dans l'angle). Le mur perpendiculaire de la jonction la ferme.
## Un mur extérieur qui bute sur une cloison n'est prolongé que de l'épaisseur de celle-ci : sinon
## son bout ressort de l'autre côté, dans la pièce voisine.
static func _mark_joins(runs: Array[WallRun]) -> void:
	var starts := {}
	var ends := {}
	var thin := {}
	for run: WallRun in runs:
		starts[_join_key(run, run.start)] = true
		ends[_join_key(run, run.end)] = true
		if run.before != OUTSIDE and run.after != OUTSIDE:
			for at: float in [run.start, run.end]:
				var key := _join_key(run, at)
				thin[Vector3i(1 - key.x, key.z, key.y)] = true
	for run: WallRun in runs:
		run.joined_start = ends.has(_join_key(run, run.start))
		run.joined_end = starts.has(_join_key(run, run.end))
		run.thin_start = thin.has(_join_key(run, run.start))
		run.thin_end = thin.has(_join_key(run, run.end))


static func _join_key(run: WallRun, at: float) -> Vector3i:
	return Vector3i(1 if run.vertical else 0, roundi(run.line / CELL), roundi(at / CELL))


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
	_level_cells[String(level["id"])] = cells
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
	# Le mur dépasse d'une demi-épaisseur à chaque bout pour fermer les angles, moins 2 mm : son
	# bout reste caché derrière la face du mur voisin. Sinon les deux faces, souvent de couleurs
	# différentes, se superposent et l'angle montre une bande de la mauvaise couleur.
	# Pas de dépassement là où un autre mur continue sur la même ligne (voir _mark_joins).
	var start := run.start - (0.0 if run.joined_start else (INTERIOR_THICKNESS if run.thin_start else thickness) * 0.5 - CORNER_GAP)
	var end := run.end + (0.0 if run.joined_end else (INTERIOR_THICKNESS if run.thin_end else thickness) * 0.5 - CORNER_GAP)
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
	_build_run_trims(run, thickness)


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
		_dress_window(run, hole, thickness, room_id)
		return
	# Les portes ont un chambranle, sauf les portes secrètes (« frame »: false) ; les arcades, si on le demande.
	if bool(data.get("frame", kind in ["door", "french"])):
		_dress_door_frame(run, hole, thickness, room_id, String(data.get("frame_mat", "wood_dark")))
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


## Une boîte « le long du mur » : along (position sur le mur), y, offset (perpendiculaire au mur,
## depuis sa ligne médiane) ; size_along, height, depth.
func _wall_box(room_id: String, material_name: String, run: WallRun, along: float, y: float, offset: float, size_along: float, height: float, depth: float) -> void:
	if size_along <= 0.001 or height <= 0.001:
		return
	if run.vertical:
		_trim(room_id, material_name, Vector3(run.line + offset, y, along), Vector3(depth, height, size_along))
	else:
		_trim(room_id, material_name, Vector3(along, y, run.line + offset), Vector3(size_along, height, depth))


## Le plafond le plus bas des pièces de part et d'autre d'un mur.
func _lowest_ceiling(run: WallRun) -> float:
	var result := INF
	for index: int in [run.before, run.after]:
		if index != OUTSIDE:
			result = minf(result, _room_floor(index) + _room_height(index))
	return result


## De combien le bois d'un chambranle dépasse dans l'ouverture (m).
const FRAME_REVEAL: float = 0.012


## Le chambranle Art déco d'une porte : montants sur des socles, linteau et couronnement à gradins.
func _dress_door_frame(run: WallRun, hole: Dictionary, thickness: float, room_id: String, frame_material: String) -> void:
	var a := float(hole["a"])
	var b := float(hole["b"])
	var y0 := float(hole["y0"])
	var y1 := float(hole["y1"])
	var middle := (a + b) * 0.5
	var depth := thickness + 0.06
	# Le bois avance de FRAME_REVEAL dans l'ouverture : au ras du mur, le bois et la pierre seraient au
	# même endroit et clignoteraient l'un dans l'autre (de grands triangles sombres).
	for side: float in [-1.0, 1.0]:
		var edge := (a if side < 0.0 else b) + side * (0.1 - FRAME_REVEAL) * 0.5
		_wall_box(room_id, frame_material, run, edge, (y0 + y1) * 0.5, 0.0, 0.1 + FRAME_REVEAL, y1 - y0, depth)
		_wall_box(room_id, frame_material, run, edge, y0 + 0.11, 0.0, 0.14 + FRAME_REVEAL, 0.22, depth + 0.03)
	_wall_box(room_id, frame_material, run, middle, y1 + (0.12 - FRAME_REVEAL) * 0.5, 0.0, b - a + 0.2, 0.12 + FRAME_REVEAL, depth)
	# Le couronnement, s'il y a la place sous le plafond.
	if y1 + 0.28 < _lowest_ceiling(run):
		_wall_box(room_id, frame_material, run, middle, y1 + 0.145, 0.0, b - a + 0.34, 0.05, depth + 0.04)
		_wall_box(room_id, frame_material, run, middle, y1 + 0.205, 0.0, (b - a) * 0.45, 0.07, depth)


## Une fenêtre : cadre, meneaux, imposte à petits bois, appui de pierre ; des rideaux du côté de la
## pièce si elle donne dehors.
func _dress_window(run: WallRun, hole: Dictionary, thickness: float, room_id: String) -> void:
	var a := float(hole["a"])
	var b := float(hole["b"])
	var y0 := float(hole["y0"])
	var y1 := float(hole["y1"])
	var width := b - a
	var frame := 0.07
	var frame_depth := thickness * 0.45
	var wood := "molding"
	_wall_box(room_id, wood, run, a + frame * 0.5, (y0 + y1) * 0.5, 0.0, frame, y1 - y0, frame_depth)
	_wall_box(room_id, wood, run, b - frame * 0.5, (y0 + y1) * 0.5, 0.0, frame, y1 - y0, frame_depth)
	_wall_box(room_id, wood, run, (a + b) * 0.5, y1 - frame * 0.5, 0.0, width, frame, frame_depth)
	_wall_box(room_id, wood, run, (a + b) * 0.5, y0 + frame * 0.5, 0.0, width, frame, frame_depth)
	# Les meneaux, l'imposte (le haut de la fenêtre) et ses petits bois.
	var panes := 2 if width <= 1.6 else 3
	var transom := y0 + (y1 - y0) * 0.72
	_wall_box(room_id, wood, run, (a + b) * 0.5, transom, 0.0, width, 0.05, frame_depth * 0.8)
	for i: int in range(1, panes):
		_wall_box(room_id, wood, run, a + width * i / panes, (y0 + y1) * 0.5, 0.0, 0.05, y1 - y0, frame_depth * 0.8)
	for i: int in panes:
		_wall_box(room_id, wood, run, a + width * (i + 0.5) / panes, (transom + y1) * 0.5, 0.0, 0.025, y1 - transom, frame_depth * 0.6)
	_wall_box(room_id, "stone", run, (a + b) * 0.5, y0 - 0.03, 0.0, width + 0.1, 0.06, thickness + 0.1)
	_add_curtains(run, hole, thickness)


## Les rideaux et leur lambrequin, côté pièce, pour une fenêtre qui donne dehors.
func _add_curtains(run: WallRun, hole: Dictionary, thickness: float) -> void:
	if (run.before == OUTSIDE) == (run.after == OUTSIDE):
		return
	var index := run.before if run.after == OUTSIDE else run.after
	var wall := String(_rooms[index].get("wall_mat", "wall_cream"))
	if wall in BARE_WALLS or wall in SERVICE_WALLS or bool(_rooms[index].get("secret", false)) or bool(_rooms[index].get("glass_walls", false)):
		return
	var fabric := String(CURTAINS.get(wall, "curtain_red"))
	var room_id := String(_rooms[index]["id"])
	var a := float(hole["a"])
	var b := float(hole["b"])
	var y0 := float(hole["y0"])
	var y1 := float(hole["y1"])
	var floor_y := _room_floor(index)
	var ceiling := floor_y + _room_height(index)
	# La place libre de part et d'autre (sans déborder sur une autre ouverture ni dans un angle).
	var left_limit := run.start + thickness * 0.5 + 0.05
	var right_limit := run.end - thickness * 0.5 - 0.05
	for other: Dictionary in run.holes:
		if other == hole:
			continue
		if float(other["b"]) <= a:
			left_limit = maxf(left_limit, float(other["b"]) + 0.15)
		elif float(other["a"]) >= b:
			right_limit = minf(right_limit, float(other["a"]) - 0.15)
	var left := minf(0.42, a + 0.08 - left_limit)
	var right := minf(0.42, right_limit - (b - 0.08))
	var direction := -1.0 if index == run.before else 1.0
	var face := direction * thickness * 0.5
	var top := minf(y1 + 0.32, ceiling - 0.24)
	var bottom := floor_y + 0.02 if y0 - floor_y < 1.2 else y0 - 0.15
	var panel_height := top - 0.1 - bottom
	if panel_height < 0.5:
		return
	if left >= 0.2:
		_wall_box(room_id, fabric, run, a + 0.08 - left * 0.5, bottom + panel_height * 0.5, face + direction * 0.09, left, panel_height, 0.06)
	if right >= 0.2:
		_wall_box(room_id, fabric, run, b - 0.08 + right * 0.5, bottom + panel_height * 0.5, face + direction * 0.09, right, panel_height, 0.06)
	var p0 := a + 0.08 - maxf(left, 0.0) if left >= 0.2 else a - 0.06
	var p1 := b - 0.08 + maxf(right, 0.0) if right >= 0.2 else b + 0.06
	_wall_box(room_id, fabric, run, (p0 + p1) * 0.5, top - 0.12, face + direction * 0.075, p1 - p0 + 0.04, 0.24, 0.15)


# --- Moulures --------------------------------------------------------------------------

## Ajoute une boîte aux moulures d'une pièce (fusionnées à la fin par _build_trims).
func _trim(room_id: String, material_name: String, center: Vector3, size: Vector3) -> void:
	var key := room_id + "|" + material_name
	var tool: SurfaceTool = _trims.get(key)
	if tool == null:
		tool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_trims[key] = tool
	var size_key := _size_key(size)
	var box: BoxMesh = _trim_meshes.get(size_key)
	if box == null:
		box = BoxMesh.new()
		box.size = size
		_trim_meshes[size_key] = box
	tool.append_from(box, 0, Transform3D(Basis.IDENTITY, center))


# --- Optimisation : occulteurs et fusion des maillages -----------------------------------

## Les morceaux dont le nom commence ainsi cachent ce qu'il y a derrière eux (murs, sols, plafonds).
const OCCLUDER_PARTS: Array[String] = ["Wall", "Floor", "Ceiling", "Roof"]
## Les matières qu'on voit à travers : elles ne cachent rien et ne sont pas fusionnées.
const SEE_THROUGH_MATERIALS: Array[String] = ["glass", "window_night", "water"]


## Un occulteur par pièce (OccluderInstance3D) fait des murs, des sols et des plafonds : Godot
## ne dessine pas ce qu'ils cachent (une pièce derrière un mur, l'étage au-dessus du plafond).
## Il faut « rendering/occlusion_culling/use_occlusion_culling » dans project.godot.
func _build_occluders() -> void:
	var see_through: Array[Material] = []
	for material_name: String in SEE_THROUGH_MATERIALS:
		var found := material(material_name)
		if found != null:
			see_through.append(found)
	for group: Node3D in _groups.values():
		var vertices := PackedVector3Array()
		var indices := PackedInt32Array()
		for child: Node in group.get_children():
			var mesh_instance := child as MeshInstance3D
			if mesh_instance == null or not mesh_instance.visible or not (mesh_instance.mesh is BoxMesh):
				continue
			if not OCCLUDER_PARTS.any(func(part: String) -> bool: return String(child.name).begins_with(part)):
				continue
			var box := mesh_instance.mesh as BoxMesh
			if see_through.has(box.material):
				continue
			_add_occluder_box(vertices, indices, mesh_instance.transform, box.size)
		if vertices.is_empty():
			continue
		var occluder := ArrayOccluder3D.new()
		occluder.set_arrays(vertices, indices)
		var instance := OccluderInstance3D.new()
		instance.name = _unique_name(group, "Occluder")
		instance.occluder = occluder
		group.add_child(instance)


## Les 12 triangles d'une boîte, ajoutés aux tableaux d'un occulteur.
static func _add_occluder_box(vertices: PackedVector3Array, indices: PackedInt32Array, transform: Transform3D, size: Vector3) -> void:
	var start := vertices.size()
	var half := size * 0.5
	for corner: int in 8:
		var local := Vector3(half.x if corner & 1 else -half.x, half.y if corner & 2 else -half.y, half.z if corner & 4 else -half.z)
		vertices.append(transform * local)
	# Les six faces (deux triangles chacune) : -x, +x, -y, +y, -z, +z.
	for face: Array in [[0, 4, 6, 2], [1, 3, 7, 5], [0, 1, 5, 4], [2, 6, 7, 3], [0, 2, 3, 1], [4, 5, 7, 6]]:
		indices.append_array(PackedInt32Array([start + face[0], start + face[1], start + face[2], start + face[0], start + face[2], start + face[3]]))


## Fusionne, dans chaque nœud fabriqué ici, ses morceaux en blocs de même matière en un seul
## maillage par matière : beaucoup moins d'objets à dessiner (un mur fait de 30 morceaux devient
## un objet). Ne touche pas aux scènes posées (portes, fauteuils, modèles), aux morceaux qui ont
## des enfants ou un script, aux morceaux cachés ni aux matières transparentes.
func _merge_static_meshes(node: Node) -> void:
	for child: Node in node.get_children():
		if child.owner == null and child.scene_file_path.is_empty() and not (child is MeshInstance3D):
			_merge_static_meshes(child)
	if node is Node3D:
		_merge_children(node as Node3D)


func _merge_children(parent: Node3D) -> void:
	var see_through: Array[Material] = []
	for material_name: String in SEE_THROUGH_MATERIALS:
		var found := material(material_name)
		if found != null:
			see_through.append(found)
	var buckets: Dictionary[String, Array] = {}
	for child: Node in parent.get_children():
		var mesh_instance := child as MeshInstance3D
		if mesh_instance == null or mesh_instance.owner != null or not mesh_instance.scene_file_path.is_empty():
			continue
		if mesh_instance.get_child_count() > 0 or mesh_instance.get_script() != null or not mesh_instance.visible:
			continue
		if mesh_instance.mesh == null or mesh_instance.mesh.get_surface_count() != 1 or mesh_instance.material_override != null:
			continue
		if String(mesh_instance.name).begins_with("Trims"):
			continue
		var surface_material := mesh_instance.mesh.surface_get_material(0)
		if surface_material == null or see_through.has(surface_material):
			continue
		var key := "%d|%d" % [surface_material.get_instance_id(), mesh_instance.cast_shadow]
		if not buckets.has(key):
			buckets[key] = []
		buckets[key].append(mesh_instance)
	for key: String in buckets:
		var parts: Array = buckets[key]
		if parts.size() < 2:
			continue
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part: MeshInstance3D in parts:
			tool.append_from(part.mesh, 0, part.transform)
		var first := parts[0] as MeshInstance3D
		var merged_material := first.mesh.surface_get_material(0)
		var mesh := tool.commit()
		mesh.surface_set_material(0, merged_material)
		var merged := MeshInstance3D.new()
		merged.name = _unique_name(parent, "Merged" + _material_label(merged_material))
		merged.mesh = mesh
		merged.cast_shadow = first.cast_shadow
		for part: MeshInstance3D in parts:
			parent.remove_child(part)
			part.free()
		parent.add_child(merged)


## Le nom court d'une matière (« wall_salon » → « WallSalon »), pour nommer les maillages fusionnés.
func _material_label(used: Material) -> String:
	for material_name: String in _materials:
		if _materials[material_name] == used:
			return material_name.to_pascal_case()
	return "Mesh"


## Un seul maillage par pièce et par matière, sans ombre (des baguettes de quelques centimètres).
func _build_trims() -> void:
	var keys := _trims.keys()
	keys.sort()
	for key: String in keys:
		var parts := key.split("|")
		var mesh := _trims[key].commit()
		mesh.surface_set_material(0, material(parts[1]))
		var parent := _group(parts[0])
		var instance := MeshInstance3D.new()
		instance.name = _unique_name(parent, "Trims" + parts[1].to_pascal_case())
		instance.mesh = mesh
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(instance)
	_trims.clear()


## La pièce de la case juste à côté d'un mur, du côté side (0 : avant, 1 : après), à la
## position along sur sa ligne.
func _cell_owner(run: WallRun, side: int, along: float) -> int:
	var cells: Dictionary = _level_cells.get(String(run.level["id"]), {})
	var offset := (-0.5 if side == 0 else 0.5) * CELL
	var x := run.line + offset if run.vertical else along
	var z := along if run.vertical else run.line + offset
	return int(cells.get(Vector2i(floori(x / CELL), floori(z / CELL)), OUTSIDE))


## Où s'arrête une moulure au bout d'un mur. Si la pièce continue au-delà du bout sans qu'un mur
## continue sur la même ligne (le mur tourne : angle rentrant), elle déborde pour rejoindre la
## moulure du mur suivant ; sinon elle s'arrête au bout, cachée dans le mur qui ferme la pièce.
func _trim_end(run: WallRun, side: int, at_start: bool, thickness: float, depth: float) -> float:
	var index := run.before if side == 0 else run.after
	var at := run.start if at_start else run.end
	var outward := -1.0 if at_start else 1.0
	if _cell_owner(run, side, at + outward * CELL * 0.5) != index:
		return at
	if (run.joined_start if at_start else run.joined_end):
		return at
	return at + outward * (thickness * 0.5 + depth)


## Les moulures d'un mur, de chaque côté qui donne sur une pièce habillée : la plinthe, la cimaise
## et la corniche à deux gradins, interrompues par les ouvertures.
func _build_run_trims(run: WallRun, thickness: float) -> void:
	for side: int in 2:
		var index := run.before if side == 0 else run.after
		if index == OUTSIDE or bool(_rooms[index].get("secret", false)) or bool(_rooms[index].get("glass_walls", false)):
			continue
		if not bool(_rooms[index].get("trims", true)):
			continue
		var wall := String(_rooms[index].get("wall_mat", "wall_cream"))
		if wall in BARE_WALLS:
			continue
		var floor_y := _room_floor(index)
		var ceiling := floor_y + _room_height(index)
		var low := float(run.level["low"])
		var high := float(run.level["high"])
		var room_id := String(_rooms[index]["id"])
		var direction := -1.0 if side == 0 else 1.0
		var face := direction * thickness * 0.5
		# [bas, haut, profondeur, matière]
		var strips: Array[Array] = []
		if floor_y >= low - 0.01 and floor_y < high - 0.01:
			strips.append([floor_y, floor_y + 0.16, 0.025, "wood_dark"])
			if wall in RAIL_WALLS:
				strips.append([floor_y + 0.92, floor_y + 0.98, 0.03, "wood_dark"])
		if not wall in SERVICE_WALLS and ceiling > low + 0.01 and ceiling <= high + 0.01:
			strips.append([ceiling - 0.2, ceiling - 0.12, 0.025, "molding"])
			strips.append([ceiling - 0.12, ceiling, 0.055, "molding"])
		for strip: Array in strips:
			var y0 := float(strip[0])
			var y1 := float(strip[1])
			var depth := float(strip[2])
			var spans: Array[Vector2] = [Vector2(_trim_end(run, side, true, thickness, depth), _trim_end(run, side, false, thickness, depth))]
			for hole: Dictionary in run.holes:
				if float(hole["y1"]) <= y0 or float(hole["y0"]) >= y1:
					continue
				var data: Dictionary = hole["data"]
				var kind := String(data.get("kind", "arch"))
				var pad := 0.1 if bool(data.get("frame", kind in ["door", "french"])) else 0.0
				spans = _subtract(spans, float(hole["a"]) - pad, float(hole["b"]) + pad)
			for span: Vector2 in spans:
				if span.y - span.x < 0.02:
					continue
				_wall_box(room_id, String(strip[3]), run, (span.x + span.y) * 0.5, (y0 + y1) * 0.5, face + direction * depth * 0.5, span.y - span.x, y1 - y0, depth)


## Les volumes où les personnages ne marchent jamais : les pièces « secret » du plan (les passages
## secrets). On les retire de leur zone de marche ; seul le joueur y passe.
static func closed_areas(plan: Dictionary) -> Array[AABB]:
	var areas: Array[AABB] = []
	for room: Dictionary in plan.get("rooms", []):
		if not bool(room.get("secret", false)):
			continue
		var floor_y := float(room.get("floor", 0.0))
		var height := float(room.get("height", 4.5))
		for rect: Rect2 in rects_of(room):
			areas.append(AABB(Vector3(rect.position.x, floor_y - 0.3, rect.position.y), Vector3(rect.size.x, height + 0.3, rect.size.y)))
	return areas


func _place_door(run: WallRun, room_id: String, door: Dictionary, middle: float, y0: float) -> void:
	var scene := load(String(door.get("scene", DOOR_SCENE))) as PackedScene
	var instance := scene.instantiate() as Node3D
	instance.name = StringName("Door" + String(door.get("id", "x")).to_pascal_case())
	instance.position = Vector3(run.line, y0, middle) if run.vertical else Vector3(middle, y0, run.line)
	# « flip » : la porte présente son autre face (un rayonnage qui doit se voir côté bibliothèque).
	instance.rotation_degrees.y = (90.0 if run.vertical else 0.0) + (180.0 if bool(door.get("flip", false)) else 0.0)
	instance.set(&"door_id", StringName(String(door.get("id", ""))))
	instance.set(&"starts_open", bool(door.get("open", false)))
	instance.set(&"starts_locked", bool(door.get("locked", false)))
	instance.set(&"key_item", StringName(String(door.get("key", ""))))
	instance.set(&"inside_room", String(door.get("inside_room", "")))
	instance.set(&"inside_spot", StringName(String(door.get("inside_spot", ""))))
	if door.has("swing"):
		instance.set(&"swing_direction", float(door["swing"]))
	# Une porte secrète : invisible tant qu'on ne connaît pas son souvenir, et les personnages
	# ne l'ouvrent pas en passant.
	if door.has("memory"):
		instance.set(&"required_memory", StringName(String(door["memory"])))
		instance.set(&"opens_for_npcs", false)
	if door.has("panel_mat"):
		instance.set(&"panel_material", material(String(door["panel_mat"])))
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
		var from := Vector2(float(points[0]), float(points[1]))
		var to := Vector2(float(points[2]), float(points[3]))
		if platform.has("rail_model"):
			_build_model_rail(room_id, body, from, to, top, String(platform["rail_model"]))
		else:
			_build_rail(group, body, from, to, top, String(platform.get("rail_mat", "wood_dark")))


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


## Une balustrade faite d'un vrai modèle de 2 m répété (à peine étiré pour tomber juste), entre deux
## dés de pierre.
func _build_model_rail(room_id: String, body: StaticBody3D, from: Vector2, to: Vector2, y: float, model_id: String) -> void:
	const PIECE: float = 2.0
	const END_WIDTH: float = 0.36
	var direction := (to - from).normalized()
	for point: Vector2 in [from, to]:
		if _rail_ends.has(point):
			continue
		_rail_ends[point] = true
		var group := _group(room_id)
		add_box(group, "RailBase", Vector3(point.x, y + 0.07, point.y), Vector3(END_WIDTH + 0.08, 0.14, END_WIDTH + 0.08), "stone")
		add_box(group, "RailEnd", Vector3(point.x, y + 0.5, point.y), Vector3(END_WIDTH, 0.94, END_WIDTH), "stone")
		add_box(group, "RailCap", Vector3(point.x, y + 1.02, point.y), Vector3(END_WIDTH + 0.1, 0.1, END_WIDTH + 0.1), "stone")
		add_collision(body, "RailEnd", Vector3(point.x, y + 0.53, point.y), Vector3(END_WIDTH, 1.06, END_WIDTH))
	var length := from.distance_to(to) - END_WIDTH
	var count := maxi(1, roundi(length / PIECE))
	var yaw := 0.0 if absf(direction.x) > absf(direction.y) else 90.0
	for i: int in count:
		var at := from + direction * (END_WIDTH * 0.5 + length * (float(i) + 0.5) / float(count))
		var piece := add_model(_sub_group(room_id, "Props"), "Balustrade", model_id, Vector3(at.x, y, at.y))
		if piece == null:
			return
		piece.rotation_degrees.y = yaw
		piece.scale.x = length / (PIECE * float(count))
	var middle := (from + to) * 0.5
	var size := Vector3(length, 1.0, 0.24) if yaw == 0.0 else Vector3(0.24, 1.0, length)
	add_collision(body, "Rail", Vector3(middle.x, y + 0.5, middle.y), size)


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
	var openings := node.get_node_or_null(NodePath(OpeningProps.NODE_NAME))
	if openings != null:
		openings.set(&"flag_prefix", "open.%s.%s" % [room_id, node.name])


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
		_add_fixture(light, room_id, parent, omni.position)


## Note, sur les meubles de chaque pièce, les lumières pour lesquelles ils font de l'ombre, et sur
## chaque lustre à ombre les meubles qu'il doit regarder (voir ShadowLayers).
func _assign_shadow_layers() -> void:
	var layers: Dictionary[String, int] = {}
	# Dehors, et dans les pièces qui ont une fenêtre ou une porte sur le dehors : la lune et le soleil.
	for opening: Dictionary in _list("openings"):
		var rooms: Array = opening.get("rooms", [])
		if rooms.any(func(id: Variant) -> bool: return not _room_index.has(String(id))):
			for id: Variant in rooms:
				layers[String(id)] = ShadowLayers.SUNLIT
	# Chaque lustre à ombre : sa pièce, et celles qui s'ouvrent dessus.
	var lamp_index := 0
	for light: Dictionary in _list("lights"):
		if not bool(light.get("shadow", false)):
			continue
		var room_id := String(light.get("room", ""))
		var bit := ShadowLayers.lamp_layer(lamp_index)
		lamp_index += 1
		if bit == 0:
			warnings.append("Trop de lustres à ombre : %s regarde tout" % room_id)
			continue
		layers[room_id] = layers.get(room_id, 0) | bit
		for opening: Dictionary in _list("openings"):
			var rooms: Array = opening.get("rooms", [])
			if rooms.has(room_id) and String(opening.get("kind", "")) != "window":
				for id: Variant in rooms:
					layers[String(id)] = layers.get(String(id), 0) | bit
		for node: Node in _sub_group(room_id, "Lights").get_children():
			var omni := node as OmniLight3D
			if omni != null and omni.shadow_enabled:
				omni.shadow_caster_mask = ShadowLayers.EVERYTHING | bit
	for group_id: String in _groups:
		var props := _groups[group_id].get_node_or_null(^"Props")
		if props == null:
			continue
		var wanted := int(layers.get(group_id, 0)) if _room_index.has(group_id) else (int(layers.get(group_id, 0)) | ShadowLayers.SUNLIT)
		props.set_meta(ShadowLayers.META, wanted if wanted != 0 else ShadowLayers.NONE)


## Le luminaire qu'on voit autour d'une lampe. « fixture » : false (aucun), ou le nom d'un
## luminaire ("chandelier", "pendant", "enamel", "floor_lamp", "desk_lamp", "bulb") ; sans
## réglage, il se choisit selon la hauteur de la lampe et la pièce.
func _add_fixture(light: Dictionary, room_id: String, parent: Node3D, bulb: Vector3) -> void:
	var setting: Variant = light.get("fixture", true)
	if setting is bool and not bool(setting):
		return
	var globe := float(light.get("globe", 0.18))
	var index: int = _room_index.get(room_id, OUTSIDE)
	var floor_y := _room_floor(index) if index != OUTSIDE else get_floor_of(room_id)
	var ceiling := floor_y + _room_height(index) if index != OUTSIDE else INF
	var wall := String(_rooms[index].get("wall_mat", "wall_cream")) if index != OUTSIDE else ""
	var service := wall in SERVICE_WALLS or wall == "darkroom"
	var bare := wall == "cellar" or (index != OUTSIDE and bool(_rooms[index].get("secret", false)))
	var kind := String(setting) if setting is String else ""
	if kind.is_empty():
		var height := bulb.y - floor_y
		if bare:
			kind = "bulb"
		elif height >= 2.4:
			kind = "enamel" if service else ("chandelier" if globe >= 0.25 else "pendant")
		elif height >= 1.2:
			kind = "bulb" if service else "floor_lamp"
		else:
			kind = "bulb" if service else "desk_lamp"
	var scale := 1.0
	match kind:
		"chandelier":
			scale = clampf(globe / 0.3, 1.0, 1.7)
		"pendant":
			scale = clampf(globe / 0.15, 0.8, 1.3)
		"floor_lamp":
			scale = clampf((bulb.y - floor_y) / 1.55, 0.8, 1.2)
	var model_id := "light_" + kind
	# Suspendu au plafond par une tige (sauf si le plafond est trop loin : il reste un globe).
	if FIXTURE_TOPS.has(model_id) or kind == "bulb":
		var top: float = bulb.y + (float(FIXTURE_TOPS.get(model_id, 0.0)) * scale if kind != "bulb" else globe)
		var rod := ceiling - top
		if rod > MAX_ROD:
			kind = "bulb"
			model_id = "light_bulb"
		elif rod > 0.02:
			var rod_material := "brass" if kind in ["chandelier", "pendant"] else "ink"
			_trim(room_id, rod_material, Vector3(bulb.x, top + rod * 0.5, bulb.z), Vector3(0.02, rod, 0.02))
	if kind == "bulb":
		var sphere := add_sphere(parent, "Globe", bulb, minf(globe, 0.12), "lamp_glow")
		sphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	var at := bulb
	if kind == "floor_lamp":
		at = Vector3(bulb.x, floor_y, bulb.z)
	var fixture := add_model(parent, model_id.substr(6).to_pascal_case(), model_id, at, scale)
	if fixture == null:
		var sphere := add_sphere(parent, "Globe", bulb, globe, "lamp_glow")
		sphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Pose un modèle de assets/models/props (null s'il n'existe pas), avec un nom unique dans parent.
func add_model(parent: Node3D, base_name: String, model_id: String, at: Vector3, scale: float = 1.0) -> Node3D:
	var path := BlockProps.MODEL_PATH % [model_id, model_id]
	if not ResourceLoader.exists(path):
		warnings.append("Modèle introuvable : %s" % path)
		return null
	var instance := (load(path) as PackedScene).instantiate() as Node3D
	instance.name = _unique_name(parent, base_name)
	instance.position = at
	instance.scale = Vector3.ONE * scale
	parent.add_child(instance)
	return instance


## Une zone d'ambiance par pièce (AmbientZone) : elle donne à l'intérieur une lumière d'ambiance
## chaude (les coins sans lampe restent lisibles), alors que dehors la nuit reste bleue.
## (Avant : une sonde de reflet par pièce, environ 500 Mo de mémoire vidéo pour les 37.)
func _build_ambient_zones() -> void:
	for room: Dictionary in _rooms:
		if not bool(room.get("probe", true)):
			continue
		var floor_y := float(room.get("floor", 0.0))
		var height := float(room.get("height", 4.5))
		for rect: Rect2 in rects_of(room):
			var zone := AmbientZone.new()
			# La zone déborde de 5 cm de la pièce : ses murs, son sol et son plafond sont bien dedans,
			# mais pas la face extérieure des murs (dehors, la nuit reste bleue).
			zone.position = Vector3(rect.get_center().x, floor_y + height * 0.5 + 0.025, rect.get_center().y)
			zone.size = Vector3(rect.size.x + 0.1, height + 0.25, rect.size.y + 0.1)
			zone.color = Color(room.get("ambient", Color(0.62, 0.5, 0.38)))
			zone.energy = float(room.get("ambient_energy", 0.4))
			var parent := _group(String(room["id"]))
			zone.name = _unique_name(parent, "AmbientZone")
			parent.add_child(zone)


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
	zone.set(&"escort_message_key", String(data.get("message", "ESCORTED_BY")))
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


# --- Décor des murs (étape 8.7) --------------------------------------------------------

## Les radiateurs sous les fenêtres et les appliques entre les ouvertures. Ils se placent tout
## seuls, là où ni une ouverture, ni un rideau, ni un meuble, ni un escalier ne gêne : quand le
## plan change, ils suivent. « sconces » dans le plan : {pièce: [écart en mètres, nombre maximum]}.
func _build_wall_decor() -> void:
	var sconces: Dictionary = _plan.get("sconces", {})
	var counts: Dictionary[String, int] = {}
	for run: WallRun in _runs:
		for side: int in 2:
			var index := run.before if side == 0 else run.after
			if index == OUTSIDE or not _is_dressed(index):
				continue
			if _room_floor(index) < float(run.level["low"]) - 0.01 or _room_floor(index) > float(run.level["high"]):
				continue
			var room_id := String(_rooms[index]["id"])
			if run.before == OUTSIDE or run.after == OUTSIDE:
				_add_radiators(run, side, index)
			if sconces.has(room_id):
				var setting: Array = sconces[room_id]
				_add_sconces(run, side, index, float(setting[0]), int(setting[1]), counts)


## Vrai pour une pièce à papier peint (ni cave, ni service, ni serre, ni passage secret).
func _is_dressed(index: int) -> bool:
	var room := _rooms[index]
	var wall := String(room.get("wall_mat", "wall_cream"))
	return not (wall in BARE_WALLS or wall in SERVICE_WALLS or bool(room.get("secret", false)) or bool(room.get("glass_walls", false)))


func _add_radiators(run: WallRun, side: int, index: int) -> void:
	var blocked := _blocked_spans(run, side, index, 0.0)
	for hole: Dictionary in run.holes:
		var sill := float(hole["y0"]) - _room_floor(index)
		if String((hole["data"] as Dictionary).get("kind", "")) != "window" or sill < 0.85 or sill > 1.2:
			continue
		var middle := (float(hole["a"]) + float(hole["b"])) * 0.5
		var half := RADIATOR_WIDTH * 0.5
		if float(hole["b"]) - float(hole["a"]) < RADIATOR_WIDTH:
			continue
		if blocked.any(func(span: Vector2) -> bool: return span.x < middle + half and span.y > middle - half):
			continue
		_hang(run, side, index, "Radiator", RADIATOR_MODEL, middle, 0.0, RADIATOR_DEPTH * 0.5 + 0.01, RADIATOR_SCALE)


func _add_sconces(run: WallRun, side: int, index: int, spacing: float, maximum: int, counts: Dictionary[String, int]) -> void:
	var room_id := String(_rooms[index]["id"])
	var thickness := EXTERIOR_THICKNESS if run.before == OUTSIDE or run.after == OUTSIDE else INTERIOR_THICKNESS
	var floor_y := _room_floor(index)
	var free: Array[Vector2] = [Vector2(run.start + thickness * 0.5 + 0.35, run.end - thickness * 0.5 - 0.35)]
	for hole: Dictionary in run.holes:
		if float(hole["y0"]) < floor_y + SCONCE_TOP and float(hole["y1"]) > floor_y + SCONCE_HEIGHT:
			# Un rideau dépasse de la fenêtre, un chambranle de la porte.
			free = _subtract(free, float(hole["a"]) - 0.6, float(hole["b"]) + 0.6)
	for span: Vector2 in _blocked_spans(run, side, index, 0.3):
		free = _subtract(free, span.x, span.y)
	for span: Vector2 in free:
		var length := span.y - span.x
		if length < 0.1:
			continue
		var number := maxi(1, roundi(length / spacing))
		for i: int in number:
			if counts.get(room_id, 0) >= maximum:
				return
			counts[room_id] = counts.get(room_id, 0) + 1
			_hang(run, side, index, "Sconce", SCONCE_MODEL, span.x + length * (i + 0.5) / number, SCONCE_HEIGHT, SCONCE_HALF_DEPTH, 1.0)


## Les morceaux du mur cachés par un meuble, un objet accroché ou un escalier (plus une marge).
func _blocked_spans(run: WallRun, side: int, index: int, margin: float) -> Array[Vector2]:
	var result: Array[Vector2] = []
	var direction := -1.0 if side == 0 else 1.0
	var room_id := String(_rooms[index]["id"])
	for prop: Dictionary in _list("props"):
		if String(prop.get("room", "")) != room_id or String(prop.get("block", "")) == "rug":
			continue
		var params: Dictionary = prop.get("params", {})
		var half := Vector2(0.45, 0.35)
		if params.get("size") is Array:
			half = Vector2(float(params["size"][0]), float(params["size"][2])) * 0.5
		elif PROP_HALF_SIZES.has(String(prop.get("block", ""))):
			half = PROP_HALF_SIZES[String(prop["block"])]
		# Le meuble tourné vers l'est ou l'ouest a sa largeur le long de z.
		var at := Vector2(float(prop["at"][0]), float(prop["at"][1]))
		if absf(sin(deg_to_rad(yaw_for(prop.get("face", 0.0), at)))) > 0.7:
			half = Vector2(half.y, half.x)
		var along := at.y if run.vertical else at.x
		var away := ((at.x if run.vertical else at.y) - run.line) * direction
		var half_along := half.y if run.vertical else half.x
		var half_away := half.x if run.vertical else half.y
		if away - half_away < 0.55 and away > 0.0:
			result.append(Vector2(along - half_along - margin, along + half_along + margin))
	for flight: Dictionary in _list("stairs"):
		if String(flight.get("room", "")) != room_id:
			continue
		var rect := rect_of(flight).grow(0.1)
		var near := (rect.position.x <= run.line and rect.end.x >= run.line) if run.vertical else (rect.position.y <= run.line and rect.end.y >= run.line)
		if near:
			result.append(Vector2(rect.position.y, rect.end.y) if run.vertical else Vector2(rect.position.x, rect.end.x))
	return result


## Accroche un modèle (son devant vers la pièce) contre un mur, sans collision.
func _hang(run: WallRun, side: int, index: int, base_name: String, model_id: String, along: float, height: float, half_depth: float, scale: float) -> void:
	var thickness := EXTERIOR_THICKNESS if run.before == OUTSIDE or run.after == OUTSIDE else INTERIOR_THICKNESS
	var direction := -1.0 if side == 0 else 1.0
	var offset := direction * (thickness * 0.5 + half_depth)
	var y := _room_floor(index) + height
	var at := Vector3(run.line + offset, y, along) if run.vertical else Vector3(along, y, run.line + offset)
	var instance := add_model(_sub_group(String(_rooms[index]["id"]), "Props"), base_name, model_id, at, scale)
	if instance == null:
		return
	# Un modèle regarde vers -Z.
	if run.vertical:
		instance.rotation_degrees.y = -90.0 * direction
	else:
		instance.rotation_degrees.y = 180.0 if direction > 0.0 else 0.0


## Les modèles répétés dans une même pièce deviennent un seul ModelCopies. Un meuble solide garde sa
## collision et ses places assises, seul son dessin est partagé.
func _share_copies() -> void:
	var outdoors: Dictionary[String, bool] = {"": true}
	for zone: Dictionary in _list("zones"):
		outdoors[String(zone["id"])] = true
	var single: Dictionary[String, bool] = {}
	for room_id: String in _groups:
		var props := _groups[room_id].get_node_or_null(^"Props") as Node3D
		if props == null:
			continue
		var found: Dictionary[String, Array] = {}
		for child: Node in props.get_children():
			var shape := _shared_shape(child)
			if shape == null:
				continue
			var path := shape.scene_file_path
			var model_id := path.get_file().get_basename()
			if path != BlockProps.MODEL_PATH % [model_id, model_id]:
				continue
			if outdoors.has(room_id) and not REPEATED_OUTDOORS.has(model_id):
				continue
			if not single.has(model_id):
				var source := ModelCopies.source_of(model_id)
				single[model_id] = source != null
				if source != null:
					source.free()
			if not single[model_id]:
				continue
			if not found.has(model_id):
				found[model_id] = []
			found[model_id].append(shape)
		for model_id: String in found:
			if found[model_id].size() < 2:
				continue
			var copies := ModelCopies.new()
			copies.model_id = model_id
			copies.name = _unique_name(props, model_id.to_pascal_case() + "Copies")
			for shape: Node3D in found[model_id]:
				var place := shape.transform
				# Le nœud à retirer : le dessin, et le meuble entier s'il n'a pas de collision.
				var removed := shape
				var parent := shape.get_parent() as Node3D
				while parent != props:
					place = parent.transform * place
					if removed == shape and not parent.get_parent() is CollisionObject3D and not parent is CollisionObject3D:
						removed = parent
					parent = parent.get_parent() as Node3D
				copies.places.append(place)
				removed.get_parent().remove_child(removed)
				removed.free()
			props.add_child(copies)


## Le modèle d'un meuble, s'il n'est fait que de lui : une applique, un objet posé (BlockProps._decor)
## ou le « Visual » d'un meuble solide. Null si le meuble a d'autres morceaux.
static func _shared_shape(prop: Node) -> Node3D:
	if prop.get_script() != null:
		return null
	if not prop.scene_file_path.is_empty():
		return prop as Node3D
	var holder := prop.get_node_or_null(^"Visual") if prop is CollisionObject3D else prop
	if holder == null or holder.get_child_count() != 1 or holder.get_child(0).get_child_count() > 1:
		return null
	return holder.get_child(0) as Node3D


# --- Fin -----------------------------------------------------------------------------------

## Tous les nœuds créés appartiennent à la scène (pour qu'ils soient enregistrés), sauf
## l'intérieur des scènes instanciées (portes, meubles), qui reste dans leur propre fichier.
func _set_owners(node: Node) -> void:
	for child: Node in node.get_children():
		child.owner = _root
		if child.scene_file_path.is_empty():
			_set_owners(child)
