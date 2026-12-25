@tool
class_name FurnitureParts
## Les meubles qui s'ouvrent : où sont leurs tiroirs et leurs portes, et comment les séparer du reste.
## Les modèles arrivent d'un seul bloc. À l'import (asset_post_import.gd), on ajoute à côté du modèle
## entier un nœud « Split », caché : le corps, percé derrière les portes, et chaque partie mobile avec
## son tiroir ou l'intérieur de son placard. Tant que tout est fermé, le jeu dessine le modèle entier
## (un seul maillage) ; à la première ouverture, il passe au modèle séparé (OpenableFurniture).
##
## Une partie (repère de Godot, le devant du meuble regarde -Z, en mètres) :
## - "name" : le nom du nœud ; "kind" : "drawer" (il coulisse) ou "door" (elle tourne) ;
## - "panel" : la façade [x0, x1, y0, y1, z0, z1], z0 étant le devant ;
## - "depth" : la profondeur du tiroir ou du placard ; "travel" : de combien le tiroir sort ;
## - "bow" : de combien la façade se bombe vers l'avant au milieu ;
## - "hinge" : -1 ou 1, le côté (en X) de la charnière ; "angle" : l'ouverture en degrés ;
## - "slab" : [z0, z1], l'épaisseur à percer derrière la porte ; "shelves" : la hauteur des étagères ;
## - "liner" : la couleur de l'intérieur ;
## - "recessed" : la partie est en retrait de la façade du meuble (les petits tiroirs d'un bureau) ;
## - "take" : la porte est peinte sur la façade, on découpe la façade pour en faire la porte.

const SPLIT_NODE: String = "Split"
const BODY_NODE: String = "Body"
## Les trouvailles d'une partie sont dans un nœud « In<Partie> » (OpenableFurniture).
const INSIDE_PREFIX: String = "In"

const DRAWER_COLOR: Color = Color(0.66, 0.47, 0.29)
const LINER_COLOR: Color = Color(0.4, 0.26, 0.17)
const DARK_LINER: Color = Color(0.2, 0.13, 0.11)
const PAINTED_LINER: Color = Color(0.78, 0.8, 0.7)
const ZINC_LINER: Color = Color(0.62, 0.68, 0.7)

## Jeu entre deux planches (m) : une partie voisine à 3 mm n'est pas prise avec la façade.
const MARGIN: float = 0.002
## Les poignées et les étiquettes, devant la façade, peuvent dépasser un peu sur les côtés.
const HANDLE_MARGIN: float = 0.014
const HANDLE_REACH: float = 0.08
const WALL: float = 0.008
## Un trou reste un peu plus petit que le joint noir autour de la porte.
const HOLE_INSET: float = 0.004

static var _specs: Dictionary[String, Array] = {}


## Les parties mobiles d'un modèle (tableau vide : le meuble ne s'ouvre pas).
static func parts_of(model_id: String) -> Array:
	if _specs.is_empty():
		_specs = _make_specs()
	return _specs.get(model_id, [])


static func model_ids() -> Array[String]:
	parts_of("")
	var ids: Array[String] = []
	ids.assign(_specs.keys())
	return ids


static func _drawer(part_name: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, depth: float, extra: Dictionary = {}) -> Dictionary:
	var part := {"name": part_name, "kind": "drawer", "panel": [x0, x1, y0, y1, z0, z1], "depth": depth, "travel": depth * 0.8}
	part.merge(extra, true)
	return part


static func _door(part_name: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, depth: float, hinge: int, slab: Array, extra: Dictionary = {}) -> Dictionary:
	var part := {"name": part_name, "kind": "door", "panel": [x0, x1, y0, y1, z0, z1], "depth": depth, "hinge": hinge, "slab": slab, "angle": 105.0}
	part.merge(extra, true)
	return part


## Les mesures viennent des modèles importés. Les tiroirs sont numérotés de haut en bas ; « Left » et
## « Right » sont la gauche et la droite de celui qui regarde le meuble (la gauche est vers +X).
static func _make_specs() -> Dictionary[String, Array]:
	var specs: Dictionary[String, Array] = {}
	specs["nightstand"] = [_drawer("Drawer", -0.191, 0.191, 0.390, 0.532, -0.196, -0.184, 0.32)]
	specs["phone_table"] = [_drawer("Drawer", -0.200, 0.200, 0.600, 0.720, -0.170, -0.160, 0.3)]
	var chest: Array = []
	for i: int in 3:
		var low := 0.606 - 0.193 * i
		chest.append(_drawer("Drawer%d" % (i + 1), -0.381, 0.381, low, low + 0.160, -0.244, -0.174, 0.38, {"bow": 0.062, "travel": 0.3}))
	specs["chest_drawers"] = chest
	specs["wardrobe"] = [
		_door("DoorLeft", 0.119, 0.551, 0.246, 1.824, -0.258, -0.240, 0.46, 1, [-0.2445, -0.236], {"shelves": [1.62]}),
		_door("DoorRight", -0.551, -0.119, 0.246, 1.824, -0.258, -0.240, 0.46, -1, [-0.2445, -0.236], {"shelves": [0.62, 0.98, 1.34, 1.62]}),
	]
	var desk: Array = [_drawer("DrawerMiddle", -0.350, 0.350, 0.609, 0.709, -0.398, -0.384, 0.42, {"travel": 0.3})]
	for side: int in [1, -1]:
		var side_name := "Left" if side > 0 else "Right"
		var x0 := 0.407 if side > 0 else -0.737
		var lows: Array[Vector2] = [Vector2(0.606, 0.702), Vector2(0.426, 0.564), Vector2(0.272, 0.410), Vector2(0.119, 0.257)]
		for i: int in lows.size():
			desk.append(_drawer("Drawer%s%d" % [side_name, i + 1], x0, x0 + 0.330, lows[i].x, lows[i].y, -0.424, -0.410, 0.42, {"travel": 0.3}))
	specs["desk_minister"] = desk
	var filing: Array = []
	for i: int in 4:
		var low := 0.946 - 0.2585 * i
		filing.append(_drawer("Drawer%d" % (i + 1), -0.202, 0.202, low, low + 0.231, -0.275, -0.257, 0.48, {"travel": 0.38}))
	specs["filing_cabinet"] = filing
	specs["writing_desk"] = [
		_drawer("Drawer", -0.441, 0.441, 0.616, 0.708, -0.273, -0.261, 0.42, {"travel": 0.28}),
		_drawer("SmallLeft1", 0.226, 0.489, 0.866, 0.958, 0.098, 0.110, 0.155, {"travel": 0.12, "recessed": true}),
		_drawer("SmallLeft2", 0.226, 0.489, 0.766, 0.858, 0.098, 0.110, 0.155, {"travel": 0.12, "recessed": true}),
		_drawer("SmallRight1", -0.489, -0.227, 0.866, 0.958, 0.098, 0.110, 0.155, {"travel": 0.12, "recessed": true}),
		_drawer("SmallRight2", -0.489, -0.227, 0.766, 0.858, 0.098, 0.110, 0.155, {"travel": 0.12, "recessed": true}),
	]
	var maps: Array = []
	for i: int in 12:
		var low := 0.750 - 0.0525 * i
		maps.append(_drawer("Drawer%d" % (i + 1), -0.623, 0.623, low, low + 0.047, -0.399, -0.383, 0.68, {"travel": 0.42}))
	specs["map_cabinet"] = maps
	var dresser: Array = []
	var bays: Array[Vector2] = [Vector2(0.305, 0.569), Vector2(0.022, 0.285), Vector2(-0.286, -0.022), Vector2(-0.569, -0.306)]
	for i: int in bays.size():
		var bay := bays[i]
		dresser.append(_drawer("Drawer%d" % (i + 1), bay.x, bay.y, 0.692, 0.838, -0.248, -0.230, 0.36, {"travel": 0.26}))
		dresser.append(_door("Door%d" % (i + 1), bay.x, bay.y, 0.157, 0.633, -0.248, -0.230, 0.38, 1 if i % 2 == 0 else -1,
			[-0.236, -0.215], {"angle": 88.0, "shelves": [0.4], "liner": PAINTED_LINER}))
	specs["dresser_kitchen"] = dresser
	specs["icebox"] = [
		_door("DoorTall", -0.376, -0.022, 0.205, 1.165, -0.261, -0.239, 0.42, -1, [-0.243, -0.223], {"shelves": [0.52, 0.84], "liner": ZINC_LINER}),
		_door("DoorTop", 0.022, 0.376, 0.715, 1.165, -0.261, -0.239, 0.42, 1, [-0.243, -0.223], {"liner": ZINC_LINER}),
		_door("DoorBottom", 0.022, 0.376, 0.205, 0.675, -0.261, -0.239, 0.42, 1, [-0.243, -0.223], {"shelves": [0.44], "liner": ZINC_LINER}),
	]
	# Le tiroir de gauche reste fermé : le chiffon posé sur l'établi pend devant.
	specs["workbench_garage"] = [_drawer("Drawer", 0.030, 0.646, 0.678, 0.824, -0.253, -0.235, 0.42, {"travel": 0.3})]
	var dressing: Array = []
	for side: int in [1, -1]:
		var side_name := "Left" if side > 0 else "Right"
		var x0 := 0.350 if side > 0 else -0.650
		for i: int in 3:
			var low := 0.470 - 0.2 * i
			dressing.append(_drawer("Drawer%s%d" % [side_name, i + 1], x0, x0 + 0.300, low, low + 0.160, -0.238, -0.228, 0.36, {"travel": 0.26}))
	specs["dressing_table"] = dressing
	var sideboard: Array = []
	var seams: Array[float] = [0.7795, 0.3898, 0.0, -0.3898, -0.7795]
	for i: int in 4:
		sideboard.append(_door("Door%d" % (i + 1), seams[i + 1] + 0.002, seams[i] - 0.002, 0.130, 0.686, -0.186, -0.184, 0.34, 1 if i < 2 else -1,
			[-0.187, -0.183], {"take": true, "shelves": [0.41], "liner": DARK_LINER, "angle": 95.0}))
	specs["sideboard_deco"] = sideboard
	return specs


## Ajoute au modèle importé son double séparé (« Split », caché).
static func add_split(scene: Node, model_id: String) -> void:
	var parts := parts_of(model_id)
	if parts.is_empty():
		return
	var whole := scene as MeshInstance3D
	if whole == null:
		var found := scene.find_children("*", "MeshInstance3D", true, false)
		if found.size() != 1:
			push_error("Meuble à séparer : un seul maillage attendu dans « %s », %d trouvés." % [model_id, found.size()])
			return
		whole = found[0] as MeshInstance3D
	var split := split_mesh(whole.mesh, parts, whole.transform if whole != scene else Transform3D.IDENTITY)
	split.visible = false
	scene.add_child(split)
	split.owner = scene
	for piece: Node in split.get_children():
		piece.owner = scene
		(piece as MeshInstance3D).cast_shadow = whole.cast_shadow


## Le corps et les parties mobiles, chacun son maillage. Une partie est placée à sa position fermée :
## l'origine d'une porte est sur sa charnière, celle d'un tiroir au milieu de sa façade.
static func split_mesh(mesh: Mesh, parts: Array, placed: Transform3D) -> Node3D:
	var root := Node3D.new()
	root.name = SPLIT_NODE
	var meshes: Array[ArrayMesh] = []
	for i: int in parts.size() + 1:
		meshes.append(ArrayMesh.new())
	for surface: int in mesh.get_surface_count():
		_split_surface(mesh, surface, parts, placed, meshes)
	for i: int in parts.size():
		_add_inside(parts[i], meshes[0], meshes[i + 1])
	for i: int in meshes.size():
		var instance := MeshInstance3D.new()
		instance.name = BODY_NODE if i == 0 else String(parts[i - 1]["name"])
		if i > 0:
			instance.position = origin_of(parts[i - 1])
		instance.mesh = meshes[i]
		root.add_child(instance)
	return root


## Le point autour duquel une partie bouge.
static func origin_of(part: Dictionary) -> Vector3:
	var p: Array = part["panel"]
	var y := (float(p[2]) + float(p[3])) * 0.5
	if part["kind"] == "door":
		return Vector3(float(p[1]) if int(part["hinge"]) > 0 else float(p[0]), y, float(p[5]))
	return Vector3((float(p[0]) + float(p[1])) * 0.5, y, float(p[5]))


## La façade d'une partie, dans le repère du meuble.
static func panel_box(part: Dictionary) -> AABB:
	var p: Array = part["panel"]
	return AABB(Vector3(p[0], p[2], p[4]), Vector3(float(p[1]) - float(p[0]), float(p[3]) - float(p[2]), float(p[5]) - float(p[4])))


## Le vide intérieur d'un tiroir ou d'un placard, meuble fermé, dans le repère du meuble.
static func inside_box(part: Dictionary) -> AABB:
	var panel := panel_box(part)
	if part["kind"] == "door":
		var slab: Array = part["slab"]
		return AABB(Vector3(panel.position.x + HOLE_INSET, panel.position.y + HOLE_INSET, slab[1]),
			Vector3(panel.size.x - HOLE_INSET * 2.0, panel.size.y - HOLE_INSET * 2.0, float(part["depth"])))
	return AABB(Vector3(panel.position.x + 0.01, panel.position.y + 0.006, panel.end.z),
		Vector3(panel.size.x - 0.02, panel.size.y * 0.82, float(part["depth"])))


## Où se rangent les choses, meuble fermé : la part du tiroir qui sort du meuble, ou l'étagère demandée
## du placard (0 : celle du bas).
static func content_box(part: Dictionary, shelf: int = 0) -> AABB:
	var inside := inside_box(part)
	if part["kind"] == "drawer":
		return AABB(inside.position + Vector3(WALL + 0.004, WALL, 0.006), Vector3(inside.size.x - (WALL + 0.004) * 2.0, inside.size.y - WALL, float(part["travel"]) - 0.02))
	var levels := shelf_levels(part)
	var index := clampi(shelf, 0, levels.size() - 1)
	var top := levels[index + 1] - 0.018 if index + 1 < levels.size() else inside.end.y
	return AABB(Vector3(inside.position.x, levels[index], inside.position.z + 0.03), Vector3(inside.size.x, top - levels[index], inside.size.z - 0.04))


## La hauteur de chaque étagère d'un placard, le fond compris, de bas en haut.
static func shelf_levels(part: Dictionary) -> Array[float]:
	var levels: Array[float] = [inside_box(part).position.y]
	for y: float in part.get("shelves", []):
		levels.append(y)
	return levels


## Où est une partie quand elle est ouverte d'une fraction amount (0 : fermée, 1 : grande ouverte).
static func place_of(part: Dictionary, amount: float) -> Transform3D:
	if part["kind"] == "door":
		return Transform3D(Basis(Vector3.UP, -deg_to_rad(float(part["angle"])) * int(part["hinge"]) * amount), origin_of(part))
	return Transform3D(Basis.IDENTITY, origin_of(part) + Vector3.FORWARD * float(part["travel"]) * amount)


# --- Le découpage ---------------------------------------------------------------------------

## Un sommet : [position, normale, uv, couleur, tangente].
static func _split_surface(mesh: Mesh, surface: int, parts: Array, placed: Transform3D, meshes: Array[ArrayMesh]) -> void:
	var arrays := mesh.surface_get_arrays(surface)
	var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT] if arrays[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(positions.size()))
	for i: int in positions.size():
		positions[i] = placed * positions[i]
		normals[i] = (placed.basis * normals[i]).normalized()
	var owners := _owners_of(positions, indices, parts)
	var tools: Array[SurfaceTool] = []
	for i: int in meshes.size():
		tools.append(null)
	for t: int in range(0, indices.size(), 3):
		var triangle: Array = []
		for j: int in 3:
			var v := indices[t + j]
			triangle.append([positions[v], normals[v], uvs[v] if not uvs.is_empty() else Vector2.ZERO, colors[v] if not colors.is_empty() else Color.WHITE,
				Vector4(tangents[v * 4], tangents[v * 4 + 1], tangents[v * 4 + 2], tangents[v * 4 + 3]) if not tangents.is_empty() else Vector4.ZERO])
		var owner := owners[indices[t]]
		var polygons: Array = [triangle]
		if owner == 0:
			for i: int in parts.size():
				var part: Dictionary = parts[i]
				if part["kind"] != "door":
					continue
				var left: Array = []
				for polygon: Array in polygons:
					var hole := _hole_of(part)
					if not _in_slab(polygon, part["slab"]) or not hole.intersects(_rect_of(polygon)):
						left.append(polygon)
						continue
					var inside := _cut_out(polygon, hole, left)
					if bool(part.get("take", false)) and inside.size() >= 3:
						_add_polygon(tools, i + 1, inside, origin_of(part), not colors.is_empty(), not tangents.is_empty())
				polygons = left
		var origin := Vector3.ZERO if owner == 0 else origin_of(parts[owner - 1])
		for polygon: Array in polygons:
			_add_polygon(tools, owner, polygon, origin, not colors.is_empty(), not tangents.is_empty())
	for i: int in meshes.size():
		if tools[i] == null:
			continue
		tools[i].index()
		tools[i].commit(meshes[i])
		meshes[i].surface_set_material(meshes[i].get_surface_count() - 1, mesh.surface_get_material(surface))


## Pour chaque sommet, la partie à laquelle il appartient (0 : le corps, 1 : la première partie…).
## On raisonne par morceau d'un seul tenant (une planche, une poignée) : un morceau n'est jamais coupé.
static func _owners_of(positions: PackedVector3Array, indices: PackedInt32Array, parts: Array) -> PackedInt32Array:
	var parent := PackedInt32Array()
	parent.resize(positions.size())
	var seen: Dictionary[Vector3i, int] = {}
	for i: int in positions.size():
		var key := Vector3i((positions[i] * 5000.0).round())
		if not seen.has(key):
			seen[key] = i
		parent[i] = seen[key]
	for t: int in range(0, indices.size(), 3):
		var first := _root_of(parent, indices[t])
		for j: int in [1, 2]:
			var other := _root_of(parent, indices[t + j])
			if other != first:
				parent[other] = first
	var boxes: Dictionary[int, AABB] = {}
	for v: int in indices:
		var root := _root_of(parent, v)
		boxes[root] = boxes[root].expand(positions[v]) if boxes.has(root) else AABB(positions[v], Vector3.ZERO)
	var part_of_root: Dictionary[int, int] = {}
	for root: int in boxes:
		part_of_root[root] = 0
		for i: int in parts.size():
			if _belongs(boxes[root], parts[i]):
				part_of_root[root] = i + 1
				break
	var owners := PackedInt32Array()
	owners.resize(positions.size())
	for v: int in indices:
		owners[v] = part_of_root[_root_of(parent, v)]
	return owners


static func _root_of(parent: PackedInt32Array, index: int) -> int:
	while parent[index] != index:
		index = parent[index]
	return index


static func _belongs(box: AABB, part: Dictionary) -> bool:
	var panel := panel_box(part)
	if bool(part.get("take", false)):
		# La façade est découpée : seules les poignées, posées devant, sont des morceaux à part.
		return box.position.z < panel.position.z - 0.005 and box.end.z < panel.end.z + 0.002 \
			and box.position.x > panel.position.x and box.end.x < panel.end.x and box.position.y > panel.position.y and box.end.y < panel.end.y
	if box.position.z < panel.position.z - HANDLE_REACH or box.end.z > panel.end.z + MARGIN:
		return false
	# Les poignées et les étiquettes sont devant la façade ; le reste doit y tenir exactement.
	var margin := HANDLE_MARGIN if box.end.z <= panel.position.z + 0.004 else MARGIN
	return box.position.x >= panel.position.x - margin and box.end.x <= panel.end.x + margin \
		and box.position.y >= panel.position.y - margin and box.end.y <= panel.end.y + margin


## Le trou à percer dans la façade, derrière (ou à la place de) la porte.
static func _hole_of(part: Dictionary) -> Rect2:
	var panel := panel_box(part)
	var inset := 0.0 if bool(part.get("take", false)) else HOLE_INSET
	return Rect2(panel.position.x + inset, panel.position.y + inset, panel.size.x - inset * 2.0, panel.size.y - inset * 2.0)


static func _in_slab(polygon: Array, slab: Array) -> bool:
	for vertex: Array in polygon:
		var z := (vertex[0] as Vector3).z
		if z < float(slab[0]) or z > float(slab[1]):
			return false
	return true


static func _rect_of(polygon: Array) -> Rect2:
	var rect := Rect2()
	for i: int in polygon.size():
		var p := (polygon[i] as Array)[0] as Vector3
		rect = Rect2(p.x, p.y, 0.0, 0.0) if i == 0 else rect.expand(Vector2(p.x, p.y))
	return rect


## Retire du polygone ce qui est dans le trou : les morceaux du dehors vont dans outside, et le
## morceau du dedans est rendu.
static func _cut_out(polygon: Array, hole: Rect2, outside: Array) -> Array:
	var inside := polygon
	for side: Array in [[0, hole.position.x, 1.0], [0, hole.end.x, -1.0], [1, hole.position.y, 1.0], [1, hole.end.y, -1.0]]:
		var kept: Array = []
		var dropped: Array = []
		for i: int in inside.size():
			var a: Array = inside[i]
			var b: Array = inside[(i + 1) % inside.size()]
			var da := ((a[0] as Vector3)[int(side[0])] - float(side[1])) * float(side[2])
			var db := ((b[0] as Vector3)[int(side[0])] - float(side[1])) * float(side[2])
			(kept if da >= 0.0 else dropped).append(a)
			if (da > 0.0 and db < 0.0) or (da < 0.0 and db > 0.0):
				var middle := _between(a, b, da / (da - db))
				kept.append(middle)
				dropped.append(middle)
		if dropped.size() >= 3:
			outside.append(dropped)
		inside = kept
		if inside.size() < 3:
			return []
	return inside


static func _between(a: Array, b: Array, weight: float) -> Array:
	return [(a[0] as Vector3).lerp(b[0], weight), (a[1] as Vector3).lerp(b[1], weight).normalized(), (a[2] as Vector2).lerp(b[2], weight),
		(a[3] as Color).lerp(b[3], weight), (a[4] as Vector4).lerp(b[4], weight)]


static func _add_polygon(tools: Array[SurfaceTool], index: int, polygon: Array, origin: Vector3, with_colors: bool, with_tangents: bool) -> void:
	if tools[index] == null:
		tools[index] = SurfaceTool.new()
		tools[index].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool := tools[index]
	for i: int in range(1, polygon.size() - 1):
		for vertex: Array in [polygon[0], polygon[i], polygon[i + 1]]:
			tool.set_normal(vertex[1])
			tool.set_uv(vertex[2])
			if with_colors:
				tool.set_color(vertex[3])
			if with_tangents:
				var tangent: Vector4 = vertex[4]
				tool.set_tangent(Plane(tangent.x, tangent.y, tangent.z, tangent.w))
			tool.add_vertex((vertex[0] as Vector3) - origin)


# --- L'intérieur ----------------------------------------------------------------------------

## Le casier d'un tiroir (il bouge avec lui) ou l'intérieur d'un placard (il reste avec le corps).
static func _add_inside(part: Dictionary, body: ArrayMesh, moving: ArrayMesh) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var origin := origin_of(part)
	var inside := inside_box(part)
	if part["kind"] == "drawer":
		_drawer_case(tool, inside, float(part.get("bow", 0.0)), origin)
		_commit(tool, moving, DRAWER_COLOR)
		return
	var liner: Color = part.get("liner", LINER_COLOR)
	_box(tool, inside, true)
	for y: float in part.get("shelves", []):
		_box(tool, AABB(Vector3(inside.position.x, y - 0.018, inside.position.z + 0.03), Vector3(inside.size.x, 0.018, inside.size.z - 0.03)))
	_commit(tool, body, liner)
	if bool(part.get("take", false)):
		# La porte découpée n'est qu'une feuille : on lui donne une épaisseur.
		var panel := panel_box(part)
		var back := SurfaceTool.new()
		back.begin(Mesh.PRIMITIVE_TRIANGLES)
		_box(back, AABB(Vector3(panel.position.x, panel.position.y, panel.end.z), Vector3(panel.size.x, panel.size.y, 0.016)).abs(), false, -origin)
		_commit(back, moving, liner)


static func _commit(tool: SurfaceTool, mesh: ArrayMesh, color: Color) -> void:
	tool.index()
	tool.commit(mesh)
	mesh.surface_set_material(mesh.get_surface_count() - 1, ToonMaterial.make(color))


## Un tiroir sans façade : le fond, les deux côtés et l'arrière. Si la façade est bombée, le fond suit
## son arrondi.
static func _drawer_case(tool: SurfaceTool, inside: AABB, bow: float, origin: Vector3) -> void:
	var p := inside.position
	var s := inside.size
	_box(tool, AABB(p, Vector3(s.x, WALL, s.z)), false, -origin)
	for x: float in [p.x, p.x + s.x - WALL]:
		_box(tool, AABB(Vector3(x, p.y, p.z), Vector3(WALL, s.y, s.z)), false, -origin)
	_box(tool, AABB(Vector3(p.x, p.y, p.z + s.z - WALL), Vector3(s.x, s.y, WALL)), false, -origin)
	if bow <= 0.0:
		return
	var steps := 8
	for i: int in steps:
		var a := float(i) / steps * 2.0 - 1.0
		var b := float(i + 1) / steps * 2.0 - 1.0
		var middle := p.x + s.x * 0.5
		var points: Array[Vector3] = [
			Vector3(middle + a * s.x * 0.5, p.y + WALL, p.z), Vector3(middle + b * s.x * 0.5, p.y + WALL, p.z),
			Vector3(middle + b * s.x * 0.5, p.y + WALL, p.z - bow * (1.0 - b * b)), Vector3(middle + a * s.x * 0.5, p.y + WALL, p.z - bow * (1.0 - a * a))]
		for j: int in [0, 2, 1, 0, 3, 2]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(points[j] - origin)


## Une boîte aux faces planes ; inward : on la voit de l'intérieur, et le devant (-Z) est ouvert.
static func _box(tool: SurfaceTool, box: AABB, inward: bool = false, offset: Vector3 = Vector3.ZERO) -> void:
	for axis: int in 3:
		for side: int in [0, 1]:
			if inward and axis == 2 and side == 0:
				continue
			var normal := Vector3.ZERO
			normal[axis] = 1.0 if side == 1 else -1.0
			var u := (axis + 1) % 3
			var v := (axis + 2) % 3
			var corners: Array[Vector3] = []
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var point := box.position
				point[axis] += box.size[axis] * side
				point[u] += box.size[u] * corner.x
				point[v] += box.size[v] * corner.y
				corners.append(point + offset)
			var facing := -normal if inward else normal
			# Godot : la face avant tourne dans le sens des aiguilles d'une montre.
			var order: Array[int] = [0, 1, 2, 0, 2, 3]
			if (side == 1) != inward:
				order = [0, 2, 1, 0, 3, 2]
			for j: int in order:
				tool.set_normal(facing)
				tool.add_vertex(corners[j])
