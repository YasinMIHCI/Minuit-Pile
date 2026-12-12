extends GutTest
## Les actions qui changent la journée (étape 3.6) : la poche, prendre et voler un objet,
## ouvrir et verrouiller une porte, enfermer des personnages.

const MANOR_SCENE: String = "res://world/test_manor/test_manor.tscn"
const DOOR_SCENE: String = "res://world/props/door.tscn"

var _guard := GlobalStateGuard.new()
var _manor: Node3D


func before_each() -> void:
	_guard.capture()
	WorldState.reset()
	TranslationServer.set_locale("fr")


func after_each() -> void:
	if _manor != null and is_instance_valid(_manor):
		remove_child(_manor)
		_manor.free()
	_manor = null
	_guard.restore()


# --- La poche ------------------------------------------------------------------------

func test_pocket_holds_a_few_items_and_empties_with_the_loop() -> void:
	assert_true(Pocket.get_items().is_empty())
	assert_true(Pocket.add_item(&"study_key"))
	assert_false(Pocket.add_item(&"study_key"), "pas deux fois le même objet")
	assert_eq(Pocket.CAPACITY, 5, "la poche contient 5 objets (décision du 2026-12-10)")
	# On remplit la poche jusqu'au bout : la clé, puis des objets de test.
	var expected: Array[StringName] = [&"study_key"]
	var filler: Array[StringName] = [&"letter", &"glove", &"cigar", &"matches"]
	for item_id: StringName in filler:
		assert_false(Pocket.is_full())
		assert_true(Pocket.add_item(item_id))
		expected.append(item_id)
	assert_true(Pocket.is_full())
	assert_false(Pocket.add_item(&"umbrella"), "la poche est pleine (%d objets)" % Pocket.CAPACITY)
	assert_eq(Pocket.get_items(), expected, "dans l'ordre où on les a pris")
	assert_true(Pocket.remove_item(&"letter"))
	assert_false(Pocket.has_item(&"letter"))
	assert_eq(Pocket.get_items().size(), Pocket.CAPACITY - 1)
	WorldState.reset()
	assert_true(Pocket.get_items().is_empty(), "nouvelle boucle : poche vide")


func test_every_item_has_a_translated_sheet() -> void:
	var items := ItemLibrary.get_all()
	assert_true(items.has(&"study_key"))
	for item_id: StringName in items:
		var def := items[item_id]
		assert_ne(def.get_display_name(), def.name_key, "%s : nom traduit" % item_id)
		if def.owner_id != &"":
			assert_not_null(CharacterLibrary.get_def(def.owner_id), "%s : propriétaire inconnu" % item_id)


# --- Les portes ----------------------------------------------------------------------

func test_a_door_opens_closes_and_locks_with_its_key() -> void:
	var door := (load(DOOR_SCENE) as PackedScene).instantiate() as Door
	door.door_id = &"test"
	door.starts_locked = true
	door.key_item = &"study_key"
	add_child_autofree(door)
	await wait_physics_frames(1)
	var interactable := door.get_node(^"Hinge/Panel/Interactable") as Interactable
	assert_true(door.is_locked())
	assert_false(door.toggle_open(), "verrouillée : elle ne s'ouvre pas")
	assert_eq(interactable.action_key, "ACTION_LOCKED")
	assert_eq(interactable.alt_action_key, "", "sans la clé, pas de F")
	assert_false(door.toggle_lock(), "il faut la clé")

	Pocket.add_item(&"study_key")
	await wait_physics_frames(1)
	assert_eq(interactable.alt_action_key, "ACTION_UNLOCK")
	assert_true(door.toggle_lock())
	assert_false(door.is_locked())
	assert_true(door.toggle_open())
	assert_true(door.is_open())
	assert_true(WorldState.is_flag_set(&"door.test.open"), "l'état est dans les drapeaux")
	await wait_physics_frames(40)
	assert_true(door.is_swung_open(), "le battant a tourné")
	assert_eq(interactable.action_key, "ACTION_CLOSE")

	assert_true(door.toggle_lock(), "verrouiller une porte ouverte la referme d'abord")
	assert_false(door.is_open())
	assert_true(door.is_locked())
	WorldState.reset()
	assert_true(door.is_locked(), "nouvelle boucle : comme au début")
	assert_false(door.is_open())


func test_a_character_opens_a_door_only_on_its_own_floor() -> void:
	# Le manoir a des étages : un invité du salon n'ouvre pas la chambre juste au-dessus de lui.
	var world := Node3D.new()
	add_child_autofree(world)
	var door := (load(DOOR_SCENE) as PackedScene).instantiate() as Door
	door.door_id = &"upstairs"
	world.add_child(door)
	door.global_position = Vector3(0.0, ManorPlan.UPPER_FLOOR, 0.0)
	var npc := (load("res://npc/npc.tscn") as PackedScene).instantiate() as Npc
	npc.character = (load("res://characters/test_butler/test_butler.tres") as CharacterDef).duplicate() as CharacterDef
	npc.character.model = null
	world.add_child(npc)
	await wait_physics_frames(1)
	npc.global_position = Vector3(0.6, 0.0, 0.6)
	assert_false(door._npc_nearby(), "un étage plus bas : la porte reste fermée")
	npc.global_position = Vector3(0.6, ManorPlan.UPPER_FLOOR, 0.6)
	assert_true(door._npc_nearby(), "au même étage : elle s'ouvre devant lui")


# --- Prendre et voler -----------------------------------------------------------------

func test_taking_the_key_under_the_butlers_eyes_blows_the_cover() -> void:
	await _load_manor(true)
	await _live_until(85)
	await wait_physics_frames(40)
	var player := _manor.get_node(^"Player") as Player
	player.teleport_to(Spot.find_in_tree(get_tree(), "salon.centre").global_transform)
	await wait_physics_frames(2)
	var butler := Npc.get_all(get_tree())[&"test_butler"] as Npc
	assert_true(Witnesses.can_see(butler, player.get_eye_position()), "le majordome, à la cheminée, regarde le salon")
	var pickup := _manor.get_node(^"Salon/StudyKey/Interactable/Pickup") as Pickup
	assert_eq(pickup.take(), Pickup.Result.CAUGHT)
	assert_eq(Loop.dry_run_reasons, [LoopManager.EndReason.COVER_BLOWN] as Array[int], "couverture grillée : fin de boucle")
	assert_false(Pocket.has_item(&"study_key"))
	assert_string_contains(player.get_hud().get_message(), tr("NPC_TEST_BUTLER"), "on sait qui nous a vus")


func test_taking_the_key_when_nobody_watches() -> void:
	await _load_manor(true)
	await _live_until(200)
	await wait_physics_frames(40)
	var player := _manor.get_node(^"Player") as Player
	player.teleport_to(Spot.find_in_tree(get_tree(), "salon.cheminee").global_transform)
	await wait_physics_frames(2)
	assert_true(Witnesses.who_sees_player(get_tree()).is_empty(), "13h20 : tout le monde déjeune dans le hall")
	var pickup := _manor.get_node(^"Salon/StudyKey/Interactable/Pickup") as Pickup
	var visual := _manor.get_node(^"Salon/StudyKey/Visual") as Node3D
	assert_eq(pickup.take(), Pickup.Result.TAKEN)
	assert_true(Pocket.has_item(&"study_key"))
	assert_false(visual.visible, "la clé a disparu du manteau")
	assert_true(Loop.dry_run_reasons.is_empty())
	assert_string_contains(player.get_hud().get_pocket_text(), tr("ITEM_STUDY_KEY"))
	assert_eq(pickup.take(), Pickup.Result.ALREADY_TAKEN)
	WorldState.reset()
	assert_true(visual.visible, "nouvelle boucle : la clé est revenue")
	assert_eq(player.get_hud().get_pocket_text(), "")


# --- Enfermer --------------------------------------------------------------------------

func test_locking_the_study_keeps_the_host_and_butler_inside() -> void:
	await _load_manor(false)
	Pocket.add_item(&"study_key")
	await _live_until(310)
	assert_true(WorldState.has_flag(&"event.test_study_meeting.done"), "la réunion a commencé")
	var door := _manor.get_node(^"Salon/BureauDoor") as Door
	var npcs := Npc.get_all(get_tree())
	assert_true(door.toggle_lock(), "on déverrouille…")
	assert_true(door.toggle_lock(), "… puis on verrouille sur eux")
	assert_true(npcs[&"test_host"].is_locked_in())
	assert_true(npcs[&"test_butler"].is_locked_in())
	assert_false(npcs[&"test_guest"].is_locked_in(), "l'invitée n'est pas dans le bureau")
	await _live_until(360)
	assert_true(npcs[&"test_host"].is_present("bureau.porte"), "15h : le maître attend derrière la porte")
	assert_true(npcs[&"test_butler"].is_present("bureau.porte"))
	assert_false(npcs[&"test_host"].is_present("salon.fauteuil_1"), "pas de sieste")
	assert_true(door.toggle_lock(), "on rouvre")
	assert_false(npcs[&"test_host"].is_locked_in())
	await _live_until(400)
	assert_true(npcs[&"test_host"].is_present("salon.fauteuil_1"), "il reprend son programme")
	assert_true(npcs[&"test_butler"].is_present("hall.console"))


# --- Outils du test -------------------------------------------------------------

func _load_manor(with_player: bool) -> void:
	Clock.running = false
	Clock.set_minute(0)
	_manor = (load(MANOR_SCENE) as PackedScene).instantiate() as Node3D
	if not with_player:
		_manor.get_node(^"Player").free()
	(_manor.get_node(^"EventDirector") as EventDirector).allow_loop_end = false
	add_child(_manor)
	var navigation := _manor.get_node(^"Navigation") as ManorNavigation
	if not NavPaths.is_ready(_manor.get_world_3d()) or navigation.navigation_mesh.get_polygon_count() == 0:
		await wait_for_signal(navigation.ready_to_walk, 5.0)
	await wait_physics_frames(3)
	for npc: Npc in Npc.get_all(get_tree()).values():
		npc.planner.invalidate()


func _live_until(target: int) -> void:
	var seconds_per_minute := Clock.seconds_per_game_hour / float(GameClock.MINUTES_PER_HOUR)
	var steps := 0
	while Clock.minute < target:
		Clock.advance(seconds_per_minute / Clock.get_effective_scale())
		steps += 1
		if steps % 60 == 0:
			await wait_process_frames(1)
	await wait_process_frames(1)
