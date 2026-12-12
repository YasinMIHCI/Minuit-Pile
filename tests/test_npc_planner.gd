extends GutTest
## Le planificateur : où est un personnage à une minute donnée, calculé à partir de
## (heure, drapeaux). Les chemins sont ici des lignes droites (pas de zone de marche).

const SPOTS: Dictionary[StringName, Vector3] = {
	&"hall.a": Vector3(0, 0, 0),
	&"hall.b": Vector3(26, 0, 0),  # 26 m : 10 minutes de marche à 2,6 m/min.
	&"salon.c": Vector3(26, 0, 13),
}

var _flags: FlagSet
var _def: CharacterDef
var _planner: NpcPlanner


func before_each() -> void:
	_flags = FlagSet.new()
	_def = CharacterDef.new()
	_def.character_id = &"tester"
	_def.walk_speed = 2.6
	_def.schedule = Schedule.new()
	_def.schedule.entries = [_entry(0, "hall.a"), _entry(60, "hall.b"), _entry(200, "salon.c", [&"go_to_salon"])]
	_planner = NpcPlanner.new(_def, _flags, _resolve_spot, Callable())


func test_starts_the_day_at_its_first_spot() -> void:
	var plan := _planner.get_plan(0.0)
	assert_eq(plan.get_spot_id(), &"hall.a")
	assert_true(plan.arrived)
	assert_almost_eq(plan.position, Vector3.ZERO, Vector3.ONE * 0.001)


func test_walks_at_its_speed() -> void:
	var halfway := _planner.get_plan(65.0)
	assert_eq(halfway.get_spot_id(), &"hall.b")
	assert_false(halfway.arrived, "en chemin")
	assert_almost_eq(halfway.position.x, 13.0, 0.01, "à mi-chemin après 5 minutes")
	assert_almost_eq(halfway.forward, Vector3(1, 0, 0), Vector3.ONE * 0.01, "il regarde où il va")
	assert_true(_planner.get_plan(70.05).arrived, "arrivé après 10 minutes")
	assert_almost_eq(_planner.get_plan(300.0).position, SPOTS[&"hall.b"], Vector3.ONE * 0.001)


func test_presence_by_spot_or_room() -> void:
	assert_true(_planner.is_at("hall.a", 30.0))
	assert_true(_planner.is_at("hall", 30.0), "la pièce entière")
	assert_false(_planner.is_at("salon", 30.0))
	assert_false(_planner.is_at("hall.b", 65.0), "pas encore arrivé")
	assert_true(_planner.is_at("hall.b", 75.0))


func test_variant_waits_for_its_hour() -> void:
	# Drapeau posé à 11h00 (minute 120), variante prévue à 12h20 (minute 200) : elle attend son heure.
	_flags.set_flag(&"go_to_salon", true, 120)
	assert_eq(_planner.get_plan(199.0).get_spot_id(), &"hall.b")
	assert_eq(_planner.get_plan(201.0).get_spot_id(), &"salon.c")


func test_variant_starts_where_he_was() -> void:
	# Drapeau posé à 12h40 (minute 220), après l'heure de la variante : il part de hall.b à ce moment-là.
	_flags.set_flag(&"go_to_salon", true, 220)
	assert_eq(_planner.get_plan(219.0).get_spot_id(), &"hall.b", "avant le drapeau")
	var plan := _planner.get_plan(222.5)
	assert_eq(plan.get_spot_id(), &"salon.c", "la variante commence à la minute du drapeau")
	assert_almost_eq(plan.position, Vector3(26, 0, 6.5), Vector3.ONE * 0.01, "6,5 m en 2 minutes et demie")
	assert_true(_planner.get_plan(225.05).arrived)


func test_same_answer_whatever_the_order_of_questions() -> void:
	# Pas d'état caché : demander 15h puis 10h donne la même chose que 10h tout court.
	var late := _planner.get_plan(360.0).position
	var early := _planner.get_plan(65.0).position
	var fresh := NpcPlanner.new(_def, _flags, _resolve_spot, Callable())
	assert_almost_eq(fresh.get_plan(65.0).position, early, Vector3.ONE * 0.001)
	assert_almost_eq(fresh.get_plan(360.0).position, late, Vector3.ONE * 0.001)


func test_held_then_released_hurries_to_its_spot() -> void:
	# Retenu à 9h64 (minute 64) à 10,4 m du départ, relâché à 74.
	_flags.set_flag(_def.get_held_flag(), Vector3(10.4, 0, 0), 64)
	var held := _planner.get_plan(70.0)
	assert_true(held.held)
	assert_false(held.arrived)
	assert_almost_eq(held.position, Vector3(10.4, 0, 0), Vector3.ONE * 0.001, "il ne bouge plus")
	assert_false(_planner.is_at("hall.b", 200.0), "toujours retenu : jamais arrivé")
	assert_true(_planner.is_held_now())
	_flags.set_flag(_def.get_released_flag(), Vector3(10.4, 0, 0), 74)
	assert_false(_planner.is_held_now())
	# Reste 15,6 m à 3,9 m/min (pressé) : 4 minutes.
	assert_almost_eq(_planner.get_plan(76.0).position.x, 10.4 + 7.8, 0.01)
	assert_false(_planner.get_plan(77.0).arrived)
	assert_true(_planner.get_plan(78.05).arrived)


func test_hold_during_a_change_of_program() -> void:
	# Retenu juste avant 10h00 : à 10h00 il reste sur place, il ne part qu'une fois relâché.
	_flags.set_flag(_def.get_held_flag(), Vector3.ZERO, 50)
	assert_almost_eq(_planner.get_plan(65.0).position, Vector3.ZERO, Vector3.ONE * 0.001)
	_flags.set_flag(_def.get_released_flag(), Vector3.ZERO, 80)
	var plan := _planner.get_plan(81.0)
	assert_eq(plan.get_spot_id(), &"hall.b")
	assert_almost_eq(plan.position.x, 3.9, 0.01, "il se dépêche vers son nouveau spot")


func test_locked_in_waits_then_hurries_back_to_its_program() -> void:
	# Enfermé à 100 (il est arrivé à hall.b) : il va attendre à hall.a, quoi que dise son programme.
	_flags.set_flag(_def.get_locked_flag(), &"hall.a", 100)
	_flags.set_flag(&"go_to_salon", true, 150)
	assert_true(_planner.is_locked_now())
	var waiting := _planner.get_plan(112.0)
	assert_eq(waiting.get_spot_id(), &"hall.a")
	assert_eq(waiting.get_activity(), NpcPlanner.LOCKED_ACTIVITY)
	assert_true(waiting.arrived, "26 m en 10 minutes : il est arrivé à la porte")
	assert_eq(_planner.get_plan(205.0).get_spot_id(), &"hall.a", "à 12h25 il devrait aller au salon, mais il est enfermé")
	# Libéré à 220 : il file vers son spot du moment (salon.c, 29 m), en se dépêchant.
	_flags.set_flag(_def.get_freed_flag(), SPOTS[&"hall.a"], 220)
	assert_false(_planner.is_locked_now())
	var freed := _planner.get_plan(221.0)
	assert_eq(freed.get_spot_id(), &"salon.c")
	assert_false(_planner.get_plan(225.0).arrived)
	assert_true(_planner.get_plan(228.0).arrived, "29 m à 3,9 m/min : moins de 8 minutes")


func test_unknown_spot_does_not_crash() -> void:
	_def.schedule.entries = [_entry(0, "hall.a"), _entry(10, "cave.nowhere")]
	_planner.invalidate()
	var plan := _planner.get_plan(20.0)
	assert_eq(plan.get_spot_id(), &"cave.nowhere")
	assert_almost_eq(plan.position, Vector3.ZERO, Vector3.ONE * 0.001, "il reste où il était")


func test_cache_follows_the_flags() -> void:
	var before := _planner.get_plan(250.0).get_spot_id()
	_flags.set_flag(&"go_to_salon", true, 220)
	assert_eq(before, &"hall.b")
	assert_eq(_planner.get_plan(250.0).get_spot_id(), &"salon.c", "le plan suit le nouveau drapeau")


func _resolve_spot(spot_id: StringName) -> Variant:
	if SPOTS.has(spot_id):
		return Transform3D(Basis.IDENTITY, SPOTS[spot_id])
	return null


func _entry(start: int, spot: String, required: Array[StringName] = []) -> ScheduleEntry:
	var entry := ScheduleEntry.new()
	entry.start_minute = start
	entry.spot_id = StringName(spot)
	entry.activity = &"idle"
	entry.required_flags = required
	return entry
