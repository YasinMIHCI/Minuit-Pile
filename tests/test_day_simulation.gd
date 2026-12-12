extends GutTest
## Une journée complète du manoir simulée en quelques secondes : les trois personnages
## provisoires, la zone de marche et les événements, sans joueur.
## On fait avancer l'horloge minute par minute, à la main.

const MANOR_SCENE: String = "res://world/test_manor/test_manor.tscn"

var _guard := GlobalStateGuard.new()
var _manor: Node3D
var _director: EventDirector
var _npcs: Dictionary[StringName, Npc] = {}
var _loop_end_reasons: Array[int] = []


func before_each() -> void:
	_guard.capture()
	_loop_end_reasons.clear()


func after_each() -> void:
	_unload_manor()
	_guard.restore()


func test_a_normal_day() -> void:
	await _load_manor()
	await _live_until(60)
	assert_eq(WorldState.get_flag_minute(&"event.test_clock_winding.done"), 60, "le majordome remonte l'horloge à 10h00")
	await _live_until(120)
	var tea_minute := WorldState.get_flag_minute(&"event.test_tea_service.done")
	assert_between(tea_minute, 90, 110, "le thé est servi entre 10h30 et 10h50")
	assert_true(_npcs[&"test_guest"].is_present("salon.canape"), "l'invitée prend le thé sur le canapé")
	await _live_until(360)
	assert_true(_npcs[&"test_butler"].is_present("hall.console"), "15h : le majordome astique la console")
	assert_true(_npcs[&"test_guest"].is_present("salon.fauteuil_2"), "15h : l'invitée lit")
	assert_true(_npcs[&"test_host"].is_present("salon.fauteuil_1"), "15h : le maître fait la sieste")
	await _live_until(899)
	assert_true(_loop_end_reasons.is_empty())
	await _live_until(900)
	assert_eq(_loop_end_reasons, [LoopManager.EndReason.TARGET_DIED] as Array[int], "minuit : le meurtre termine la boucle")
	assert_false(WorldState.has_flag(&"event.test_spill_on_dress.done"), "personne n'a renversé le verre")
	assert_false(Loop.is_ending, "dans le test, la fin de boucle est seulement signalée")


func test_every_appointment_is_reached_in_time() -> void:
	await _load_manor()
	await _live_until(900)
	for npc: Npc in _npcs.values():
		var legs := npc.planner.get_legs()
		for i: int in range(legs.size() - 1):
			var leg := legs[i]
			if leg.held:
				continue
			var next_start := legs[i + 1].start_minute
			assert_true(leg.get_arrival_minute() <= next_start,
				"%s arrive à %s (%.1f) avant son rendez-vous suivant (%.1f)" % [npc.get_character_id(), leg.entry.spot_id, leg.get_arrival_minute(), next_start])


func test_jumping_to_3pm_gives_the_same_world_as_living_the_day() -> void:
	await _load_manor()
	await _live_until(360)
	var lived_flags := _flags_with_minutes()
	var lived_positions := _plan_positions(360.0)
	_unload_manor()
	WorldState.reset()
	await _load_manor()
	Clock.set_minute(360)
	await wait_process_frames(2)
	assert_eq(_flags_with_minutes(), lived_flags, "mêmes événements, aux mêmes minutes")
	var jumped_positions := _plan_positions(360.0)
	for npc_id: StringName in lived_positions:
		assert_almost_eq(jumped_positions[npc_id], lived_positions[npc_id], Vector3.ONE * 0.05, "%s au même endroit" % npc_id)
		var placed := _npcs[npc_id].global_position
		var expected := lived_positions[npc_id]
		assert_almost_eq(Vector2(placed.x, placed.z), Vector2(expected.x, expected.z), Vector2.ONE * 0.05, "%s replacé après le saut" % npc_id)


func test_spilled_glass_changes_the_guest_day() -> void:
	await _load_manor()
	await _live_until(30)
	assert_true(_npcs[&"test_guest"].is_present("salon.fenetre"), "l'invitée boit près de la fenêtre")
	WorldState.set_flag(&"salon_glass_spilled")
	await wait_process_frames(2)
	assert_eq(WorldState.get_flag_minute(&"test_guest_dress_stained"), 30, "sa robe est tachée tout de suite")
	await _live_until(60)
	assert_true(_npcs[&"test_guest"].is_present("hall.palier"), "elle est montée se changer")
	await _live_until(120)
	assert_true(WorldState.has_flag(&"event.test_tea_service.done"), "elle redescend à temps pour le thé")


func test_spilling_when_she_is_away_changes_nothing() -> void:
	await _load_manor()
	await _live_until(200)
	WorldState.set_flag(&"salon_glass_spilled")
	await wait_process_frames(2)
	assert_true(WorldState.has_flag(&"event.test_spill_on_dress.cancelled"), "elle n'est pas à la fenêtre : annulé")
	assert_false(WorldState.has_flag(&"test_guest_dress_stained"))


func test_holding_the_butler_cancels_the_tea() -> void:
	await _load_manor()
	await _live_until(75)
	await wait_physics_frames(2)
	var butler := _npcs[&"test_butler"]
	butler.hold()
	await _live_until(115)
	assert_true(butler.is_busy())
	assert_eq(WorldState.get_flag_minute(&"event.test_tea_service.cancelled"), 110, "le thé attend 20 minutes puis est annulé")
	butler.release()
	await _live_until(160)
	assert_true(_npcs[&"test_guest"].is_present("hall.escalier"), "l'invitée va se plaindre")
	assert_true(butler.is_present("hall.console"), "le majordome a repris son programme")


func test_holding_the_butler_briefly_only_postpones_the_tea() -> void:
	await _load_manor()
	await _live_until(75)
	await wait_physics_frames(2)
	var butler := _npcs[&"test_butler"]
	butler.hold()
	await _live_until(85)
	butler.release()
	await _live_until(120)
	var tea_minute := WorldState.get_flag_minute(&"event.test_tea_service.done")
	assert_between(tea_minute, 90, 110, "reporté, mais servi %s" % _flags_with_minutes())


# --- Outils du test -------------------------------------------------------------

func _load_manor() -> void:
	Clock.running = false
	Clock.set_minute(0)
	_manor = (load(MANOR_SCENE) as PackedScene).instantiate() as Node3D
	# Pas de joueur : les personnages restent en simulation « abstraite », d'après leur plan.
	_manor.get_node(^"Player").free()
	_director = _manor.get_node(^"EventDirector") as EventDirector
	_director.allow_loop_end = false
	_director.loop_end_requested.connect(func(reason: LoopManager.EndReason) -> void: _loop_end_reasons.append(reason))
	add_child(_manor)
	var navigation := _manor.get_node(^"Navigation") as ManorNavigation
	if not NavPaths.is_ready(_manor.get_world_3d()) or navigation.navigation_mesh.get_polygon_count() == 0:
		await wait_for_signal(navigation.ready_to_walk, 5.0)
	await wait_physics_frames(3)
	_npcs = Npc.get_all(get_tree())
	assert_eq(_npcs.size(), 3, "trois personnages")
	for npc: Npc in _npcs.values():
		npc.planner.invalidate()


func _unload_manor() -> void:
	if _manor != null and is_instance_valid(_manor):
		remove_child(_manor)
		_manor.free()
	_manor = null
	_director = null
	_npcs.clear()


## Vit chaque minute jusqu'à celle-ci, comme en jeu (le chef d'orchestre regarde en direct).
func _live_until(target: int) -> void:
	var seconds_per_minute := Clock.seconds_per_game_hour / float(GameClock.MINUTES_PER_HOUR)
	var steps := 0
	while Clock.minute < target:
		Clock.advance(seconds_per_minute / Clock.get_effective_scale())
		steps += 1
		if steps % 120 == 0:
			await wait_process_frames(1)
	await wait_process_frames(1)


func _flags_with_minutes() -> Dictionary:
	var result := {}
	for flag: StringName in WorldState.get_all():
		result[flag] = [WorldState.get_flag(flag), WorldState.get_flag_minute(flag)]
	return result


func _plan_positions(minute: float) -> Dictionary[StringName, Vector3]:
	var result: Dictionary[StringName, Vector3] = {}
	for npc_id: StringName in _npcs:
		result[npc_id] = _npcs[npc_id].planner.get_plan(minute).position
	return result
