extends GutTest
## Le plan du vrai manoir (world/manor/manor_plan.gd) et la maquette fabriquée à partir de lui :
## pas d'erreur dans le plan, une maquette à jour, et des chemins de marche entre les pièces.

const BUILDING_SCENE: String = "res://world/manor/building.tscn"
const NAVIGATION_MESH: String = "res://world/manor/navigation_mesh.res"
const MAIN_SCENE: String = "res://world/manor/manor.tscn"

var _guard := GlobalStateGuard.new()


func before_each() -> void:
	_guard.capture()


func after_each() -> void:
	_guard.restore()


func test_the_plan_builds_without_warnings() -> void:
	var builder := ManorBuilder.new()
	var building := builder.build(ManorPlan.get_plan())
	autofree(builder.garden.root)
	assert_eq(builder.warnings, PackedStringArray(), "le plan est cohérent")
	building.free()


func test_spot_ids_are_unique_and_named_after_a_room() -> void:
	var plan := ManorPlan.get_plan()
	var places: Dictionary[String, bool] = {}
	for room: Dictionary in plan["rooms"]:
		places[String(room["id"])] = true
	for zone: Dictionary in plan["zones"]:
		places[String(zone["id"])] = true
	var seen: Dictionary[String, bool] = {}
	for spot: Dictionary in plan["spots"]:
		var spot_id := String(spot["id"])
		assert_false(seen.has(spot_id), "spot en double : " + spot_id)
		seen[spot_id] = true
		assert_true(places.has(spot_id.get_slice(".", 0)), "pièce connue pour " + spot_id)


func test_spots_inside_rooms_are_inside_their_walls() -> void:
	var plan := ManorPlan.get_plan()
	var rooms: Dictionary[String, Dictionary] = {}
	for room: Dictionary in plan["rooms"]:
		rooms[String(room["id"])] = room
	for spot: Dictionary in plan["spots"]:
		var room_id := String(spot["id"]).get_slice(".", 0)
		if not rooms.has(room_id):
			continue
		var point := Vector2(float(spot["at"][0]), float(spot["at"][1]))
		# 30 cm de marge : l'épaisseur d'un demi-mur. Une pièce en L a plusieurs rectangles.
		var inside := false
		for rect: Rect2 in ManorBuilder.rects_of(rooms[room_id]):
			inside = inside or rect.grow(-0.3).has_point(point)
		assert_true(inside, "%s est dans sa pièce" % spot["id"])
		# Et ManorPlan.room_at le retrouve dans sa pièce, au bon étage.
		var floor_y := float(rooms[room_id].get("floor", 0.0))
		var y := float(spot["y"]) if spot.has("y") else floor_y
		assert_eq(ManorPlan.room_at(Vector3(point.x, y, point.y)), room_id, "room_at de " + String(spot["id"]))


func test_the_building_scene_is_up_to_date() -> void:
	# Si ce test échoue : relancer l'outil tools/manor/build_manor.gd après avoir changé le plan.
	var builder := ManorBuilder.new()
	var fresh := builder.build(ManorPlan.get_plan())
	add_child_autofree(fresh)
	var saved := (load(BUILDING_SCENE) as PackedScene).instantiate() as Node3D
	add_child_autofree(saved)
	var fresh_spots := _spot_positions(fresh)
	var saved_spots := _spot_positions(saved)
	assert_eq(saved_spots.size(), fresh_spots.size(), "même nombre de spots")
	for spot_id: StringName in fresh_spots:
		assert_true(saved_spots.has(spot_id), "le spot %s est dans la maquette" % spot_id)
		if saved_spots.has(spot_id):
			assert_almost_eq(saved_spots[spot_id], fresh_spots[spot_id], Vector3.ONE * 0.01, "position de " + spot_id)
	# Le parc est rangé dans sa propre scène (garden.scn), posée dans le bâtiment.
	var garden := builder.garden.root
	add_child_autofree(garden)
	assert_eq(_count_nodes(saved), _count_nodes(fresh) + _count_nodes(garden), "même nombre de nœuds")


func test_characters_can_walk_between_the_rooms() -> void:
	var mesh := load(NAVIGATION_MESH) as NavigationMesh
	assert_not_null(mesh)
	assert_gt(mesh.get_polygon_count(), 100)
	var map := NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(map, mesh.cell_size)
	NavigationServer3D.map_set_cell_height(map, mesh.cell_height)
	var region := NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(region, map)
	NavigationServer3D.region_set_navigation_mesh(region, mesh)
	NavigationServer3D.map_set_active(map, true)
	# Le serveur de navigation met la carte à jour pendant les images de physique.
	for i: int in 30:
		await wait_physics_frames(1)
		if NavigationServer3D.map_get_iteration_id(map) > 0 and not NavigationServer3D.map_get_regions(map).is_empty():
			break
	await wait_physics_frames(2)
	var spots := _plan_spots()
	var start: Vector3 = spots[&"hall.centre"]
	# Toutes les pièces et les zones du domaine (sauf l'avenue, où personne ne marche).
	for spot_id: StringName in spots:
		if String(spot_id).begins_with("avenue."):
			continue
		var target: Vector3 = spots[spot_id]
		var path := NavigationServer3D.map_get_path(map, start, target, true)
		assert_false(path.is_empty(), "chemin vers " + spot_id)
		if not path.is_empty():
			# Un personnage fait le dernier pas tout seul (jusqu'à un fauteuil, par exemple) :
			# le chemin doit finir assez près du spot, et au bon étage.
			var end := path[path.size() - 1]
			assert_lt(Vector2(end.x - target.x, end.z - target.z).length(), Npc.LAST_STEP_DISTANCE * 0.75, "on arrive près du spot " + spot_id)
			assert_lt(absf(end.y - target.y), 0.35, "au bon étage : " + spot_id)
	NavigationServer3D.free_rid(region)
	NavigationServer3D.free_rid(map)


func test_the_main_scene_starts_the_day_at_six_pm() -> void:
	var manor := (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(manor)
	await wait_process_frames(2)
	assert_eq(Clock.day_start_minute, 0, "les boucles commencent à 9h00")
	assert_gte(Clock.minute, 0)
	assert_not_null(manor.get_node_or_null(^"Player"))
	assert_not_null(manor.get_node_or_null(^"EventDirector"))


func _plan_spots() -> Dictionary[StringName, Vector3]:
	var builder := ManorBuilder.new()
	var building := builder.build(ManorPlan.get_plan())
	autofree(builder.garden.root)
	var result: Dictionary[StringName, Vector3] = {}
	for spot: Dictionary in ManorPlan.get_plan()["spots"]:
		var spot_id := String(spot["id"])
		var y := float(spot["y"]) if spot.has("y") else builder.get_floor_of(spot_id.get_slice(".", 0))
		result[StringName(spot_id)] = Vector3(float(spot["at"][0]), y, float(spot["at"][1]))
	building.free()
	return result


func _spot_positions(root: Node) -> Dictionary[StringName, Vector3]:
	var result: Dictionary[StringName, Vector3] = {}
	for node: Node in root.find_children("*", "Marker3D", true, false):
		var spot := node as Spot
		if spot != null:
			result[spot.spot_id] = spot.global_position
	return result


func _count_nodes(node: Node) -> int:
	var count := 1
	for child: Node in node.get_children():
		count += _count_nodes(child)
	return count


func test_the_ground_is_a_single_sheet() -> void:
	# En OpenGL, deux sols superposés sont éclairés deux fois par la lune : des rayures scintillent.
	# Les allées et les massifs sont donc peints dans l'image du sol (GardenBuilder), pas posés dessus.
	var building := (load(BUILDING_SCENE) as PackedScene).instantiate() as Node3D
	add_child_autofree(building)
	var sheets := 0
	for node: Node in building.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var area := mesh.global_transform * mesh.get_aabb()
		if area.size.x > 25.0 and area.size.z > 25.0 and absf(area.end.y - ManorPlan.GROUND) < 0.2:
			sheets += 1
	assert_eq(sheets, 1, "un seul sol dehors")
