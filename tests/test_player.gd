extends GutTest
## Le joueur dans une petite salle de test : il tombe au sol, marche, s'accroupit, s'assoit.

const PLAYER_SCENE: PackedScene = preload("res://player/player.tscn")

var _guard := GlobalStateGuard.new()
var _world: Node3D
var _player: Player


func before_each() -> void:
	_guard.capture()
	_world = Node3D.new()
	add_child_autofree(_world)
	# Un sol de 20 m sur 20 m.
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20.0, 0.2, 20.0)
	shape.shape = box
	shape.position = Vector3(0.0, -0.1, 0.0)
	floor_body.add_child(shape)
	_world.add_child(floor_body)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3(0.0, 0.05, 0.0)
	_world.add_child(_player)
	await wait_physics_frames(10)


func after_each() -> void:
	for action: StringName in [&"move_forward", &"crouch", &"sprint"]:
		Input.action_release(action)
	_guard.restore()


func test_player_stands_on_the_floor() -> void:
	assert_true(_player.is_on_floor())
	assert_almost_eq(_player.global_position.y, 0.0, 0.05)
	assert_eq(_player.state, Player.State.FREE)
	assert_true(_player.is_in_group(Player.GROUP))


func test_walking_forward_goes_toward_minus_z() -> void:
	var start := _player.global_position
	Input.action_press(&"move_forward")
	await wait_seconds(0.5)
	Input.action_release(&"move_forward")
	var moved := _player.global_position - start
	assert_lt(moved.z, -0.5, "le joueur avance")
	assert_almost_eq(moved.x, 0.0, 0.05, "sans dériver sur le côté")


func test_sprint_is_faster_than_walking() -> void:
	Input.action_press(&"move_forward")
	await wait_seconds(0.6)
	var walk_speed := Vector2(_player.velocity.x, _player.velocity.z).length()
	Input.action_press(&"sprint")
	await wait_seconds(0.6)
	var sprint_speed := Vector2(_player.velocity.x, _player.velocity.z).length()
	assert_almost_eq(walk_speed, _player.walk_speed, 0.2)
	assert_gt(sprint_speed, walk_speed + 1.0)


func test_crouch_lowers_the_eyes() -> void:
	var standing_eyes := _player.get_eye_height()
	Input.action_press(&"crouch")
	await wait_seconds(0.5)
	assert_true(_player.is_crouching())
	assert_lt(_player.get_eye_height(), standing_eyes - 0.4)
	Input.action_release(&"crouch")
	await wait_seconds(0.5)
	assert_false(_player.is_crouching())
	assert_almost_eq(_player.get_eye_height(), standing_eyes, 0.02)


func test_cannot_stand_up_under_a_low_ceiling() -> void:
	Input.action_press(&"crouch")
	await wait_seconds(0.5)
	# Un plafond à 1,3 m au-dessus du joueur accroupi.
	var ceiling := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 0.2, 4.0)
	shape.shape = box
	ceiling.add_child(shape)
	ceiling.position = _player.global_position + Vector3(0.0, 1.4, 0.0)
	_world.add_child(ceiling)
	Input.action_release(&"crouch")
	await wait_seconds(0.4)
	assert_true(_player.is_crouching(), "le joueur reste accroupi sous le plafond")


func test_sit_and_stand_up() -> void:
	var marker := Marker3D.new()
	marker.position = Vector3(2.0, 1.1, 0.0)
	_world.add_child(marker)
	var area := Interactable.new()
	var seat := Seat.new()
	seat.seat_point = marker
	area.add_child(seat)
	_world.add_child(area)
	var start := _player.global_position

	_player.sit(seat)
	assert_eq(_player.state, Player.State.SEATED)
	await wait_seconds(0.7)
	assert_almost_eq(_player.global_position.x, 2.0, 0.05, "le joueur est dans le fauteuil")

	_player.stand_up()
	await wait_seconds(0.8)
	assert_eq(_player.state, Player.State.FREE)
	assert_almost_eq(_player.global_position.distance_to(start), 0.0, 0.1, "il revient où il était")


func test_camera_shake_fades_out() -> void:
	# Un coup de feu tout près secoue l'image (étape 6.4) ; la secousse s'éteint toute seule.
	var camera := _player.get_node(^"Head/Camera3D") as Camera3D
	_player.shake_camera(0.05)
	await wait_process_frames(3)
	assert_true(absf(camera.h_offset) <= 0.05 and absf(camera.v_offset) <= 0.05, "une petite secousse")
	await wait_seconds(1.6)
	assert_eq(camera.h_offset, 0.0, "l'image ne tremble plus")
	assert_eq(camera.v_offset, 0.0)
