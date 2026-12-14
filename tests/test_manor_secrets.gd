extends GutTest
## Les passages secrets et les zones privées du vrai manoir (étape 7.3).
## Un passage n'apparaît qu'une fois qu'on connaît son existence ; les personnages n'y marchent
## pas ; l'étage a ses pièces privées (le bureau du maître, les chambres).

const BUILDING_SCENE: String = "res://world/manor/building.tscn"
const NAVIGATION_MESH: String = "res://world/manor/navigation_mesh.res"
const BUTLER_DIALOGUE: String = "res://characters/butler/butler.dialogue"
## La vitesse de marche du joueur (player/player.gd).
const WALK_SPEED: float = 2.6
const GRAVITY: float = 9.8
## Couches physiques : le monde (1) et les portes (32), comme pour le joueur.
const WORLD_AND_DOORS: int = 1 | 32
## Les portes secrètes, et le souvenir qui les fait voir.
const SECRET_DOORS: Dictionary[StringName, StringName] = {
	&"DoorPassageBibliotheque": &"passage_library_study",
	&"DoorPassageBureau": &"passage_library_study",
	&"DoorPassageOffice": &"passage_cellar_office",
	&"DoorPassageCave": &"passage_cellar_office",
}
## Les pièces de l'étage où le détective n'a rien à faire, et qui l'en fait sortir.
const UPSTAIRS_PRIVATE_ROOMS: Dictionary[StringName, Array] = {
	&"bureau": [&"master"],
	&"chambre_maitre": [&"master"],
	&"chambre_madame": [&"wife"],
	&"chambre_julien": [&"heir"],
	&"chambre_depute": [&"deputy"],
	&"chambre_diplomate": [&"diplomat"],
	&"chambre_banquier": [&"banker"],
	&"chambre_journaliste": [&"journalist"],
	&"chambre_photographe": [&"photographer"],
}

var _guard := GlobalStateGuard.new()
var _building: Node3D
var _walker: CharacterBody3D


func before_all() -> void:
	_building = (load(BUILDING_SCENE) as PackedScene).instantiate() as Node3D
	add_child(_building)


func after_all() -> void:
	_building.free()


func before_each() -> void:
	_guard.capture()
	WorldState.reset()
	Memory.forget_all()
	TranslationServer.set_locale("fr")
	_walker = null


func after_each() -> void:
	if _walker != null:
		_walker.free()
	WorldState.reset()
	_guard.restore()


func test_a_secret_door_appears_only_once_you_know_about_it() -> void:
	for door_name: StringName in SECRET_DOORS:
		var door := _door(door_name)
		assert_not_null(door, "%s existe" % door_name)
		if door == null:
			return
		assert_false(_target(door).is_available(), "%s : rien à viser tant qu'on ne sait pas" % door_name)
		assert_false(door.opens_for_npcs, "%s : les personnages ne l'ouvrent pas en passant" % door_name)
		assert_eq(door.required_memory, SECRET_DOORS[door_name])
	Memory.learn(&"passage_library_study")
	assert_true(_target(_door(&"DoorPassageBibliotheque")).is_available(), "on sait où pousser, en bas")
	assert_true(_target(_door(&"DoorPassageBureau")).is_available(), "et en haut")
	assert_false(_target(_door(&"DoorPassageOffice")).is_available(), "l'autre passage reste caché")
	Memory.learn(&"passage_cellar_office")
	assert_true(_target(_door(&"DoorPassageOffice")).is_available())
	assert_true(_target(_door(&"DoorPassageCave")).is_available())
	var door := _door(&"DoorPassageOffice")
	assert_true(door.toggle_open())
	assert_true(door.is_open())
	WorldState.reset()
	assert_false(door.is_open(), "nouvelle boucle : refermé")


func test_each_secret_door_opens_on_the_right_side() -> void:
	# Les rayonnages pivotent vers la pièce (vers -X) ; les panneaux, vers le passage (vers +Z).
	var expected := {
		&"DoorPassageBibliotheque": Vector3.LEFT,
		&"DoorPassageBureau": Vector3.LEFT,
		&"DoorPassageOffice": Vector3.BACK,
		&"DoorPassageCave": Vector3.BACK,
	}
	for door_name: StringName in expected:
		var door := _door(door_name)
		WorldState.set_flag(door.get_open_flag(), true)
	await wait_physics_frames(45)
	for door_name: StringName in expected:
		var door := _door(door_name)
		var panel := door.get_node(^"Hinge/Panel") as Node3D
		var side := (panel.global_position - door.global_position).dot(expected[door_name] as Vector3)
		assert_gt(side, 0.3, "%s s'ouvre du bon côté" % door_name)


func test_the_bookcases_show_their_shelves_on_the_room_side() -> void:
	# Le rayonnage regarde la bibliothèque (et le bureau), à l'ouest du passage : ses livres
	# (côté +Z de la scène) doivent pointer vers -X.
	for door_name: StringName in [&"DoorPassageBibliotheque", &"DoorPassageBureau"]:
		var facing := _door(door_name).global_basis.z
		assert_almost_eq(facing.x, -1.0, 0.01, "%s : les livres côté pièce" % door_name)


func test_the_old_plan_of_the_manor_shows_both_passages() -> void:
	var old_plan := _building.find_child("OldPlan", true, false)
	assert_not_null(old_plan, "le vieux plan des Aubiers est dans le manoir")
	if old_plan == null:
		return
	assert_eq(ManorPlan.room_at((old_plan as Node3D).global_position), "bibliotheque")
	var readable := old_plan.find_child("Readable", true, false)
	readable.call(&"learn_memories")
	assert_true(Memory.knows(&"passage_library_study"))
	assert_true(Memory.knows(&"passage_cellar_office"))


func test_bastide_lets_slip_how_the_master_goes_up_to_his_study() -> void:
	var resource := load(BUTLER_DIALOGUE) as DialogueResource
	var context: Array = [DialogueContext.new(&"butler")]
	var line := await DialogueManager.get_next_dialogue_line(resource, "topic_person_master", context)
	var steps := 0
	while line != null and not Memory.knows(&"passage_library_study") and steps < 5:
		line = await DialogueManager.get_next_dialogue_line(resource, line.next_id, context)
		steps += 1
	assert_true(Memory.knows(&"passage_library_study"), "« c'est par là qu'il monte à son bureau »")


func test_the_library_passage_is_closed_until_you_open_its_bookcases() -> void:
	_make_walker()
	var start := Vector3(-9.0, 0.1, -11.6)
	var stopped := await _walk(start, Vector2(-6.75, -11.6))
	assert_lt(stopped.x, -7.8, "le rayonnage fermé arrête le joueur")
	# On recule avant d'ouvrir : le rayonnage pivote vers la bibliothèque.
	_walker.global_position = start
	WorldState.set_flag(&"door.passage_bibliotheque.open", true)
	await wait_physics_frames(45)
	assert_lt((await _walk(start, Vector2(-6.75, -11.6))).distance_to(Vector2(-6.75, -11.6)), 0.3, "ouvert, on entre")
	assert_lt((await _walk(_walker.global_position, Vector2(-6.75, -19.3))).distance_to(Vector2(-6.75, -19.3)), 0.3, "en haut des marches")
	stopped = await _walk(_walker.global_position, Vector2(-8.6, -19.3))
	assert_gt(stopped.x, -7.2, "le rayonnage du bureau est fermé")
	WorldState.set_flag(&"door.passage_bureau.open", true)
	await wait_physics_frames(45)
	await _walk(_walker.global_position, Vector2(-8.6, -19.3))
	assert_eq(ManorPlan.room_at(_walker.global_position), "bureau")


func test_the_pantry_passage_is_closed_until_you_push_its_panels() -> void:
	_make_walker()
	var start := Vector3(20.7, 0.1, -10.5)
	var stopped := await _walk(start, Vector2(20.7, -8.75))
	assert_lt(stopped.y, -9.8, "le panneau fermé arrête le joueur")
	WorldState.set_flag(&"door.passage_office.open", true)
	await wait_physics_frames(45)
	assert_lt((await _walk(_walker.global_position, Vector2(20.7, -8.75))).distance_to(Vector2(20.7, -8.75)), 0.3, "le panneau s'est ouvert vers le passage")
	await _walk(_walker.global_position, Vector2(27.0, -8.75))
	stopped = await _walk(_walker.global_position, Vector2(26.1, -10.8))
	assert_gt(stopped.y, -9.4, "le panneau de la cave est fermé")
	# On l'ouvre depuis la cave : il pivote vers le passage, loin de nous.
	var cave_side := Vector3(26.1, ManorPlan.CELLAR_FLOOR + 0.1, -11.0)
	_walker.global_position = cave_side
	WorldState.set_flag(&"door.passage_cave.open", true)
	await wait_physics_frames(45)
	assert_lt((await _walk(cave_side, Vector2(26.1, -8.75))).distance_to(Vector2(26.1, -8.75)), 0.3, "ouvert, on passe")
	await _walk(_walker.global_position, Vector2(26.1, -10.8))
	assert_eq(ManorPlan.room_at(_walker.global_position), "cave")


func test_characters_never_walk_into_a_secret_passage() -> void:
	var mesh := load(NAVIGATION_MESH) as NavigationMesh
	var areas := ManorBuilder.closed_areas(ManorPlan.get_plan())
	assert_eq(areas.size(), 2, "les deux passages")
	var inside := 0
	for vertex: Vector3 in mesh.get_vertices():
		for area: AABB in areas:
			if area.grow(-0.1).has_point(vertex):
				inside += 1
	assert_eq(inside, 0, "aucun bout de la zone de marche dans un passage secret")
	# La zone de marche va toujours dans les pièces voisines.
	for check: Array in [["bibliotheque", 0.0], ["office", 0.0], ["bureau", ManorPlan.UPPER_FLOOR], ["cave", ManorPlan.CELLAR_FLOOR]]:
		var found := false
		for vertex: Vector3 in mesh.get_vertices():
			if absf(vertex.y - float(check[1])) < 0.3 and ManorPlan.room_at(vertex + Vector3.UP * 0.1) == String(check[0]):
				found = true
				break
		assert_true(found, "les personnages marchent encore dans : %s" % check[0])


func test_the_upstairs_rooms_are_private() -> void:
	var zones := {}
	for node: Node in get_tree().get_nodes_in_group(PrivateZone.GROUP):
		var zone := node as PrivateZone
		if zone != null and _building.is_ancestor_of(zone):
			zones[zone.zone_id] = zone
	for room_id: StringName in UPSTAIRS_PRIVATE_ROOMS:
		assert_true(zones.has(room_id), "%s est une pièce privée" % room_id)
		if not zones.has(room_id):
			continue
		var zone := zones[room_id] as PrivateZone
		for owner_id: StringName in UPSTAIRS_PRIVATE_ROOMS[room_id]:
			assert_has(zone.owners, owner_id, "%s : %s ne veut pas du détective ici" % [room_id, owner_id])
		# La zone ne descend pas dans la pièce du dessous (la bibliothèque, sous le bureau).
		for child: Node in zone.get_children():
			var shape := child as CollisionShape3D
			if shape != null:
				var bottom := shape.global_position.y - (shape.shape as BoxShape3D).size.y * 0.5
				assert_gt(bottom, ManorPlan.UPPER_FLOOR - 0.05, "%s : seulement à l'étage" % room_id)


func test_every_private_zone_sends_you_to_a_real_spot_and_says_where() -> void:
	var count := 0
	for node: Node in get_tree().get_nodes_in_group(PrivateZone.GROUP):
		var zone := node as PrivateZone
		if zone == null or not _building.is_ancestor_of(zone):
			continue
		count += 1
		var spot := Spot.find_in_tree(get_tree(), String(zone.escort_spot))
		assert_not_null(spot, "%s : on est raccompagné à %s" % [zone.zone_id, zone.escort_spot])
		assert_ne(tr(zone.escort_message_key), zone.escort_message_key, "%s : message traduit" % zone.zone_id)
		if spot == null:
			continue
		var place := ManorPlan.room_at(spot.global_position)
		var key_by_place := {"salon": "ESCORTED_BY", "hall": "ESCORTED_TO_HALL"}
		var expected := String(key_by_place.get(place, "ESCORTED_TO_CORRIDOR"))
		assert_eq(zone.escort_message_key, expected, "%s : le message dit où l'on est ramené (%s)" % [zone.zone_id, place])
	assert_gt(count, 10, "toutes les zones privées")


# --- Aides ---------------------------------------------------------------------------

func _door(door_name: StringName) -> Door:
	return _building.find_child(String(door_name), true, false) as Door


func _target(door: Door) -> Interactable:
	return door.get_node(^"Hinge/Panel/Interactable") as Interactable


## Un corps de la taille du joueur, arrêté par les murs et les portes fermées.
func _make_walker() -> void:
	_walker = CharacterBody3D.new()
	_walker.collision_layer = 2
	_walker.collision_mask = WORLD_AND_DOORS
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.75
	shape.shape = capsule
	shape.position.y = 0.875
	_walker.add_child(shape)
	add_child(_walker)


## Marche tout droit vers target (comme le joueur, avec la gravité) et renvoie où l'on s'est
## arrêté (x, z) : sur target, ou contre ce qui barrait le chemin.
func _walk(start: Vector3, target: Vector2) -> Vector2:
	_walker.global_position = start
	_walker.velocity = Vector3.ZERO
	await wait_physics_frames(2)
	var from := Vector2(start.x, start.z)
	var frames := int((from.distance_to(target) / WALK_SPEED * 2.0 + 1.0) * Engine.physics_ticks_per_second)
	for i: int in frames:
		var here := Vector2(_walker.global_position.x, _walker.global_position.z)
		if here.distance_to(target) < 0.15:
			break
		var direction := (target - here).normalized()
		var fall := _walker.velocity.y
		if not _walker.is_on_floor():
			fall -= GRAVITY / Engine.physics_ticks_per_second
		_walker.velocity = Vector3(direction.x * WALK_SPEED, fall, direction.y * WALK_SPEED)
		_walker.move_and_slide()
		await wait_physics_frames(1)
	# Laisser retomber sur le sol.
	for i: int in 20:
		_walker.velocity = Vector3(0.0, _walker.velocity.y - GRAVITY / Engine.physics_ticks_per_second, 0.0)
		_walker.move_and_slide()
		await wait_physics_frames(1)
	return Vector2(_walker.global_position.x, _walker.global_position.z)
