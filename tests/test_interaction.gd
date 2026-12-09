extends GutTest
## Les composants d'interaction : Interactable + Examinable / Seat, et le rayon qui vise.


## Un faux joueur qui note ce qu'on lui demande de faire.
class FakeOwner:
	extends Node
	var examined: Array[Node] = []
	var seats: Array[Node] = []

	func examine(examinable: Node) -> void:
		examined.append(examinable)

	func sit(seat: Node) -> void:
		seats.append(seat)


var _guard := GlobalStateGuard.new()
var _owner: FakeOwner


func before_each() -> void:
	_guard.capture()
	_owner = FakeOwner.new()
	add_child_autofree(_owner)


func after_each() -> void:
	_guard.restore()


func _make_interactable(parent: Node3D) -> Interactable:
	var area := Interactable.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 0.5, 0.5)
	shape.shape = box
	area.add_child(shape)
	parent.add_child(area)
	return area


func test_interactable_sits_on_the_interaction_layer() -> void:
	var root := Node3D.new()
	add_child_autofree(root)
	var area := _make_interactable(root)
	assert_eq(area.collision_layer, Interactable.INTERACTION_LAYER)
	assert_false(area.monitoring)


func test_examinable_calls_examine_and_learns_its_memory() -> void:
	var root := Node3D.new()
	var area := Interactable.new()
	var examinable := Examinable.new()
	examinable.memory_id = &"test_interaction_memory"
	area.add_child(examinable)
	root.add_child(area)
	add_child_autofree(root)

	area.interact(_owner)
	assert_eq(_owner.examined, [examinable] as Array[Node])
	assert_true(Memory.knows(&"test_interaction_memory"))


func test_disabled_interactable_does_nothing() -> void:
	var root := Node3D.new()
	var area := Interactable.new()
	var examinable := Examinable.new()
	area.add_child(examinable)
	root.add_child(area)
	add_child_autofree(root)

	area.enabled = false
	assert_false(area.is_available())
	area.interact(_owner)
	assert_eq(_owner.examined.size(), 0)


func test_seat_calls_sit_and_gives_its_point() -> void:
	var root := Node3D.new()
	var marker := Marker3D.new()
	marker.position = Vector3(1.0, 1.1, 2.0)
	root.add_child(marker)
	var area := Interactable.new()
	area.action_key = "ACTION_SIT"
	var seat := Seat.new()
	seat.seat_point = marker
	area.add_child(seat)
	root.add_child(area)
	add_child_autofree(root)

	area.interact(_owner)
	assert_eq(_owner.seats, [seat] as Array[Node])
	assert_eq(seat.get_seat_transform().origin, Vector3(1.0, 1.1, 2.0))


func test_prompt_text_names_the_key_and_the_action() -> void:
	TranslationServer.set_locale("fr")
	var root := Node3D.new()
	add_child_autofree(root)
	var area := _make_interactable(root)
	area.action_key = "ACTION_SIT"
	var prompt := area.get_prompt_text()
	assert_string_contains(prompt, "S'asseoir")
	assert_string_contains(prompt, InputLabels.get_action_label(&"interact"))


func test_interactor_finds_the_target_in_front() -> void:
	var root := Node3D.new()
	add_child_autofree(root)
	var area := _make_interactable(root)
	area.position = Vector3(0.0, 0.0, -1.5)
	var interactor := Interactor.new()
	interactor.target_position = Vector3(0.0, 0.0, -2.2)
	interactor.collision_mask = 5
	interactor.collide_with_areas = true
	root.add_child(interactor)
	watch_signals(interactor)

	await wait_physics_frames(3)
	assert_eq(interactor.target, area)
	assert_signal_emitted_with_parameters(interactor, "target_changed", [area])

	# Hors de portée : plus de cible.
	area.position = Vector3(0.0, 0.0, -5.0)
	await wait_physics_frames(3)
	assert_null(interactor.target)


func test_inactive_interactor_has_no_target() -> void:
	var root := Node3D.new()
	add_child_autofree(root)
	var area := _make_interactable(root)
	area.position = Vector3(0.0, 0.0, -1.5)
	var interactor := Interactor.new()
	interactor.target_position = Vector3(0.0, 0.0, -2.2)
	interactor.collision_mask = 5
	interactor.collide_with_areas = true
	interactor.active = false
	root.add_child(interactor)
	await wait_physics_frames(3)
	assert_null(interactor.target)
	assert_false(interactor.try_interact(_owner))
