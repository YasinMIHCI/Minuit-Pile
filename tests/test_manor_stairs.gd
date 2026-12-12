extends GutTest
## Les escaliers du vrai manoir (étape 7.2) : un corps de la taille du joueur (même capsule, même
## réglages de sol) monte et descend chacun d'eux en marchant tout droit. Le joueur ne sait pas
## enjamber une marche : il glisse sur la pente invisible posée sur le nez des marches.

const BUILDING_SCENE: String = "res://world/manor/building.tscn"
## La vitesse de marche du joueur (player/player.gd).
const WALK_SPEED: float = 2.6
const GRAVITY: float = 9.8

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
	_walker = CharacterBody3D.new()
	_walker.collision_layer = 2
	# Seulement le monde : les portes de la maquette ne gênent pas ces trajets.
	_walker.collision_mask = 1
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.75
	shape.shape = capsule
	shape.position.y = 0.875
	_walker.add_child(shape)
	add_child(_walker)


func after_each() -> void:
	_walker.free()
	_guard.restore()


func test_the_grand_staircase_goes_up_to_the_landing() -> void:
	await _walk(Vector3(-5.0, 0.1, 1.6), [Vector2(-5.0, -6.0)])
	assert_almost_eq(_walker.global_position.y, ManorPlan.UPPER_FLOOR, 0.05, "sur le palier")


func test_the_service_stairs_go_up_to_the_guest_corridor() -> void:
	await _walk(Vector3(17.0, 0.1, -21.3), [Vector2(17.0, -25.4), Vector2(15.0, -25.4), Vector2(15.0, -19.0)])
	assert_almost_eq(_walker.global_position.y, ManorPlan.UPPER_FLOOR, 0.05, "à l'étage")
	assert_eq(ManorPlan.room_at(_walker.global_position), "couloir_etage")


func test_the_library_passage_leads_to_the_study() -> void:
	await _walk(Vector3(-8.5, 0.1, -11.6), [Vector2(-6.75, -11.6), Vector2(-6.75, -19.4), Vector2(-8.6, -19.4)])
	assert_almost_eq(_walker.global_position.y, ManorPlan.UPPER_FLOOR, 0.05, "à l'étage")
	assert_eq(ManorPlan.room_at(_walker.global_position), "bureau")


func test_the_cellar_stairs_go_down_from_the_yard() -> void:
	await _walk(Vector3(29.0, -0.5, -9.0), [Vector2(29.0, -13.6), Vector2(26.5, -13.6)])
	assert_almost_eq(_walker.global_position.y, ManorPlan.CELLAR_FLOOR, 0.05, "à la cave")
	assert_eq(ManorPlan.room_at(_walker.global_position), "cave")


func test_the_pantry_passage_goes_down_to_the_cellar() -> void:
	await _walk(Vector3(20.7, 0.1, -10.5), [Vector2(20.7, -8.75), Vector2(27.0, -8.75), Vector2(26.2, -10.8)])
	assert_almost_eq(_walker.global_position.y, ManorPlan.CELLAR_FLOOR, 0.05, "à la cave")
	assert_eq(ManorPlan.room_at(_walker.global_position), "cave")


## Marche tout droit d'un point à l'autre (comme le joueur, avec la gravité), puis s'arrête.
func _walk(start: Vector3, waypoints: Array[Vector2]) -> void:
	_walker.global_position = start
	_walker.velocity = Vector3.ZERO
	await wait_physics_frames(2)
	for target: Vector2 in waypoints:
		var from := Vector2(_walker.global_position.x, _walker.global_position.z)
		# Deux fois le temps qu'il faut à plat, plus une seconde.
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
		var reached := Vector2(_walker.global_position.x, _walker.global_position.z)
		assert_lt(reached.distance_to(target), 0.3, "arrivé en %s (au lieu de %s)" % [target, reached])
	# Laisser retomber sur le sol.
	for i: int in 20:
		_walker.velocity = Vector3(0.0, _walker.velocity.y - GRAVITY / Engine.physics_ticks_per_second, 0.0)
		_walker.move_and_slide()
		await wait_physics_frames(1)
