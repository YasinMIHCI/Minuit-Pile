class_name ManorNavigation
extends NavigationRegion3D
## La zone où les personnages peuvent marcher.
## - Si la ressource navigation_mesh contient déjà des polygones (zone précalculée par l'outil
##   tools/manor/build_manor.gd pour le vrai manoir), on l'utilise telle quelle.
## - Sinon (manoir de test), on la calcule au lancement à partir des pièces : les nœuds du groupe
##   « navigation_source » (sols, murs, escalier, meubles fixes). On lit nous-mêmes les formes de
##   collision (murs en CSG, meubles) : c'est rapide et ça évite de relire les maillages depuis la
##   carte graphique. Le calcul est gardé en mémoire : au retour à 9h, la scène rechargée le
##   réutilise tout de suite.

## Émis quand la zone de marche est prête.
signal ready_to_walk

## Seuls les objets de cette couche physique (« world ») comptent comme sol ou obstacle.
const WORLD_LAYER: int = 1

static var _cache: Dictionary[String, NavigationMesh] = {}


func _ready() -> void:
	if navigation_mesh != null and navigation_mesh.get_polygon_count() > 0:
		ready_to_walk.emit.call_deferred()
		return
	var key := _get_cache_key()
	if _cache.has(key):
		navigation_mesh = _cache[key]
		ready_to_walk.emit.call_deferred()
		return
	# Les murs en CSG se construisent à la fin de l'image : on attend ce moment pour calculer.
	_bake.call_deferred()


## Oublie les zones calculées (après une modification des pièces, dans les tests).
static func clear_cache() -> void:
	_cache.clear()


## Les réglages communs des zones de marche (doivent correspondre à ceux du projet).
static func make_navigation_mesh() -> NavigationMesh:
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = WORLD_LAYER
	mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	mesh.geometry_source_group_name = &"navigation_source"
	mesh.cell_size = 0.1
	mesh.cell_height = 0.05
	mesh.agent_height = 1.7
	mesh.agent_radius = 0.3
	mesh.agent_max_climb = 0.25
	return mesh


## Calcule une zone de marche à partir d'un nœud (et de ses enfants) déjà dans l'arbre.
## closed_areas : des volumes retirés de la zone, au plus juste (les passages secrets).
static func bake_from(root: Node, mesh: NavigationMesh, closed_areas: Array[AABB] = []) -> void:
	var source := NavigationMeshSourceGeometryData3D.new()
	collect(root, source)
	for area: AABB in closed_areas:
		var outline := PackedVector3Array([
			Vector3(area.position.x, 0.0, area.position.z),
			Vector3(area.end.x, 0.0, area.position.z),
			Vector3(area.end.x, 0.0, area.end.z),
			Vector3(area.position.x, 0.0, area.end.z),
		])
		source.add_projected_obstruction(outline, area.position.y, area.size.y, true)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)


func _bake() -> void:
	if not is_inside_tree():
		return
	var source := NavigationMeshSourceGeometryData3D.new()
	for node: Node in get_tree().get_nodes_in_group(navigation_mesh.geometry_source_group_name):
		collect(node, source)
	NavigationServer3D.bake_from_source_geometry_data(navigation_mesh, source)
	# On réaffecte la ressource pour que le serveur de navigation prenne le nouveau maillage.
	var baked := navigation_mesh
	navigation_mesh = null
	navigation_mesh = baked
	_cache[_get_cache_key()] = baked
	ready_to_walk.emit()


## Parcourt un nœud et ses enfants, et ajoute leurs formes de collision fixes.
static func collect(node: Node, source: NavigationMeshSourceGeometryData3D) -> void:
	var csg := node as CSGShape3D
	if csg != null and csg.is_root_shape():
		if csg.use_collision and (csg.collision_layer & WORLD_LAYER) != 0:
			var shape := csg.bake_collision_shape()
			if shape != null:
				source.add_faces(shape.get_faces(), csg.global_transform)
		return  # Les enfants d'un CSG font partie de sa forme.
	var body := node as StaticBody3D
	if body != null and (body.collision_layer & WORLD_LAYER) != 0:
		for child: Node in body.get_children():
			var collision := child as CollisionShape3D
			if collision != null and not collision.disabled and collision.shape != null:
				_add_shape(collision.shape, collision.global_transform, source)
	for child: Node in node.get_children():
		collect(child, source)


static func _add_shape(shape: Shape3D, xform: Transform3D, source: NavigationMeshSourceGeometryData3D) -> void:
	var mesh: PrimitiveMesh = null
	if shape is BoxShape3D:
		var box := BoxMesh.new()
		box.size = (shape as BoxShape3D).size
		mesh = box
	elif shape is CylinderShape3D:
		var cylinder_shape := shape as CylinderShape3D
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = cylinder_shape.radius
		cylinder.bottom_radius = cylinder_shape.radius
		cylinder.height = cylinder_shape.height
		cylinder.radial_segments = 16
		cylinder.rings = 1
		mesh = cylinder
	elif shape is SphereShape3D:
		var sphere := SphereMesh.new()
		sphere.radius = (shape as SphereShape3D).radius
		sphere.height = sphere.radius * 2.0
		mesh = sphere
	elif shape is CapsuleShape3D:
		var capsule_shape := shape as CapsuleShape3D
		var capsule := CapsuleMesh.new()
		capsule.radius = capsule_shape.radius
		capsule.height = capsule_shape.height
		mesh = capsule
	elif shape is ConcavePolygonShape3D:
		source.add_faces((shape as ConcavePolygonShape3D).get_faces(), xform)
		return
	else:
		push_warning("ManorNavigation : forme de collision non gérée (%s)" % shape.get_class())
		return
	source.add_mesh_array(mesh.get_mesh_arrays(), xform)


func _get_cache_key() -> String:
	var root := owner if owner != null else get_parent()
	return root.scene_file_path if root != null and not root.scene_file_path.is_empty() else String(get_path())
