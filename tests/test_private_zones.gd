extends GutTest
## Zones privées, couverture grillée et passages secrets (étape 3.7), dans le vrai manoir.

const MANOR_SCENE: String = "res://world/test_manor/test_manor.tscn"
## Juste derrière le bureau du maître, devant le tiroir (coordonnées du bureau).
const DRAWER_STANDING_POINT: Vector3 = Vector3(1.1, 0, -1.35)

var _guard := GlobalStateGuard.new()
var _manor: Node3D
var _player: Player


func before_each() -> void:
	_guard.capture()
	WorldState.reset()
	Memory.forget_all()
	TranslationServer.set_locale("fr")


func after_each() -> void:
	if _manor != null and is_instance_valid(_manor):
		remove_child(_manor)
		_manor.free()
	_manor = null
	_player = null
	_guard.restore()


func test_secret_passages_appear_only_once_you_know_about_them() -> void:
	await _load_manor()
	var panel := _manor.get_node(^"Hall/SecretPanel") as Door
	var bookcase := _manor.get_node(^"Bureau/BookcaseDoor") as Door
	for door: Door in [panel, bookcase]:
		var interactable := door.get_node(^"Hinge/Panel/Interactable") as Interactable
		assert_false(interactable.is_available(), "%s : invisible tant qu'on ne sait pas" % door.door_id)
		assert_false(door.opens_for_npcs, "les personnages ne l'ouvrent pas en passant")
	Memory.learn(&"secret_passage_hall")
	for door: Door in [panel, bookcase]:
		assert_true((door.get_node(^"Hinge/Panel/Interactable") as Interactable).is_available(), "%s : on sait où pousser" % door.door_id)
		assert_true(door.toggle_open())
	WorldState.reset()
	assert_false(panel.is_open(), "nouvelle boucle : refermé")


func test_searching_the_drawer_alone_finds_the_letter() -> void:
	await _load_manor()
	await _live_until(200)
	_stand_in_study(DRAWER_STANDING_POINT)
	await wait_physics_frames(2)
	var drawer := _manor.get_node(^"Bureau/Desk/Drawer/Searchable") as Searchable
	assert_eq(drawer.search(), Searchable.Result.FOUND, "13h20 : personne dans le bureau")
	assert_true(Memory.knows(&"host_letter"))
	assert_true(Loop.dry_run_reasons.is_empty())
	assert_eq(drawer.search(), Searchable.Result.NOTHING_MORE)
	assert_eq(_player.get_hud().get_message(), tr("SEARCH_NOTHING_MORE"))


func test_searching_under_the_hosts_eyes_blows_the_cover() -> void:
	await _load_manor()
	await _live_until(286)
	await wait_physics_frames(40)
	_stand_in_study(DRAWER_STANDING_POINT + Vector3(0, 0, 0.9))
	await wait_physics_frames(2)
	var drawer := _manor.get_node(^"Bureau/Desk/Drawer/Searchable") as Searchable
	assert_eq(drawer.search(), Searchable.Result.CAUGHT, "le maître est à son bureau")
	assert_eq(Loop.dry_run_reasons, [LoopManager.EndReason.COVER_BLOWN] as Array[int])
	assert_false(Memory.knows(&"host_letter"), "pris avant d'avoir pu lire")


func test_a_guard_shows_you_back_to_the_drawing_room() -> void:
	await _load_manor()
	await _live_until(300)
	await wait_physics_frames(40)
	var zone := _manor.get_node(^"Bureau/PrivateZone") as PrivateZone
	_stand_in_study(Vector3(0.3, 0, 1.0))
	var escorted_by: Array[StringName] = []
	zone.escorted.connect(func(guard: Npc) -> void: escorted_by.append(guard.get_character_id()))
	Clock.running = true
	await wait_physics_frames(3)
	assert_not_null(zone.get_player_inside(), "le joueur est dans le bureau")
	assert_false(zone.get_guards_seeing_player().is_empty(), "le maître et le majordome le voient")
	await wait_physics_frames(90)
	Clock.running = false
	assert_eq(escorted_by.size(), 1, "raccompagné une fois")
	assert_null(zone.get_player_inside(), "il n'est plus dans le bureau")
	var centre := Spot.find_in_tree(get_tree(), "salon.centre").global_position
	assert_almost_eq(Vector2(_player.global_position.x, _player.global_position.z), Vector2(centre.x, centre.z), Vector2.ONE * 0.5, "ramené au salon")
	assert_gte(Clock.minute, 310, "il a perdu dix minutes")
	assert_true(Loop.dry_run_reasons.is_empty(), "ce n'est pas grave : la boucle continue")


func test_nobody_minds_an_empty_study() -> void:
	await _load_manor()
	await _live_until(200)
	var zone := _manor.get_node(^"Bureau/PrivateZone") as PrivateZone
	_stand_in_study(Vector3(0.3, 0, 1.0))
	var escorts: Array[Npc] = []
	zone.escorted.connect(func(guard: Npc) -> void: escorts.append(guard))
	Clock.running = true
	await wait_physics_frames(90)
	Clock.running = false
	assert_not_null(zone.get_player_inside())
	assert_true(escorts.is_empty(), "personne ne l'a vu")


# --- Outils du test -------------------------------------------------------------

func _load_manor() -> void:
	Clock.running = false
	Clock.set_minute(0)
	_manor = (load(MANOR_SCENE) as PackedScene).instantiate() as Node3D
	(_manor.get_node(^"EventDirector") as EventDirector).allow_loop_end = false
	add_child(_manor)
	_player = _manor.get_node(^"Player") as Player
	var navigation := _manor.get_node(^"Navigation") as ManorNavigation
	if not NavPaths.is_ready(_manor.get_world_3d()) or navigation.navigation_mesh.get_polygon_count() == 0:
		await wait_for_signal(navigation.ready_to_walk, 5.0)
	await wait_physics_frames(3)
	for npc: Npc in Npc.get_all(get_tree()).values():
		npc.planner.invalidate()


## Place le joueur dans le bureau (coordonnées de la pièce), tourné vers le tiroir (nord).
func _stand_in_study(local_point: Vector3) -> void:
	var study := _manor.get_node(^"Bureau") as Node3D
	_player.teleport_to(Transform3D(Basis.IDENTITY, study.to_global(local_point)))


func _live_until(target: int) -> void:
	var seconds_per_minute := Clock.seconds_per_game_hour / float(GameClock.MINUTES_PER_HOUR)
	var steps := 0
	while Clock.minute < target:
		Clock.advance(seconds_per_minute / Clock.get_effective_scale())
		steps += 1
		if steps % 60 == 0:
			await wait_process_frames(1)
	await wait_process_frames(1)
