extends GutTest
## Le chef d'orchestre des événements, avec une présence des personnages inventée pour le test :
## « tel personnage est à tel spot de telle minute à telle minute ».

var _guard := GlobalStateGuard.new()
var _director: EventDirector
## character_id -> liste de [minute de début, minute de fin, spot].
var _presence: Dictionary[StringName, Array] = {}


func before_each() -> void:
	_guard.capture()
	WorldState.reset()
	Clock.set_minute(0)
	_presence.clear()


func after_each() -> void:
	if _director != null and is_instance_valid(_director):
		_director.free()
	_director = null
	_guard.restore()


func test_event_happens_when_everyone_is_there() -> void:
	_be_at(&"butler", 50, 120, "hall.horloge")
	_start([_event(&"winding", 60, [_participant(&"butler", "hall.horloge", EventParticipant.IfAbsent.CANCEL)], [_flag_effect(&"clock_wound")])])
	_director.process_until(59, false)
	assert_false(WorldState.has_flag(&"event.winding.done"), "pas encore l'heure")
	_director.process_until(60, true)
	assert_eq(WorldState.get_flag_minute(&"event.winding.done"), 60)
	assert_true(WorldState.is_flag_set(&"clock_wound"))
	assert_eq(WorldState.get_flag_minute(&"clock_wound"), 60, "l'effet est daté de l'événement")
	assert_eq(_director.get_status(_director.get_event(&"winding")), EventDirector.Status.DONE)


func test_absent_participant_cancels_when_the_rule_says_so() -> void:
	_be_at(&"butler", 70, 120, "hall.horloge")
	_start([_event(&"winding", 60, [_participant(&"butler", "hall.horloge", EventParticipant.IfAbsent.CANCEL)], [_flag_effect(&"clock_wound")])])
	_director.process_until(120, false)
	assert_eq(WorldState.get_flag_minute(&"event.winding.cancelled"), 60)
	assert_false(WorldState.has_flag(&"clock_wound"))
	assert_false(WorldState.has_flag(&"event.winding.done"), "annulé une fois pour toutes")


func test_absent_participant_postpones_the_event() -> void:
	_be_at(&"butler", 80, 200, "salon.cheminee")
	_be_at(&"guest", 95, 200, "salon.canape")
	var event := _event(&"tea", 90, [
		_participant(&"butler", "salon", EventParticipant.IfAbsent.POSTPONE),
		_participant(&"guest", "salon", EventParticipant.IfAbsent.POSTPONE),
	], [_flag_effect(&"tea_served")])
	event.max_delay_minutes = 20
	_start([event])
	_director.process_until(94, true)
	assert_false(WorldState.has_flag(&"event.tea.done"), "on attend l'invitée")
	assert_false(WorldState.has_flag(&"event.tea.cancelled"))
	_director.process_until(95, true)
	assert_eq(WorldState.get_flag_minute(&"event.tea.done"), 95, "elle arrive : le thé est servi")


func test_postponed_event_is_cancelled_after_the_max_delay() -> void:
	_be_at(&"butler", 80, 200, "salon.cheminee")
	var event := _event(&"tea", 90, [
		_participant(&"butler", "salon", EventParticipant.IfAbsent.POSTPONE),
		_participant(&"guest", "salon", EventParticipant.IfAbsent.POSTPONE),
	], [_flag_effect(&"tea_served")])
	event.max_delay_minutes = 20
	_start([event])
	_director.process_until(109, true)
	assert_false(WorldState.has_flag(&"event.tea.cancelled"))
	_director.process_until(130, true)
	assert_eq(WorldState.get_flag_minute(&"event.tea.cancelled"), 110)
	assert_false(WorldState.has_flag(&"tea_served"))


func test_flag_triggered_event() -> void:
	_be_at(&"guest", 0, 120, "salon.fenetre")
	var event := _event(&"spill", -1, [_participant(&"guest", "salon.fenetre", EventParticipant.IfAbsent.CANCEL)], [_flag_effect(&"dress_stained")])
	event.trigger_flag = &"glass_spilled"
	_start([event])
	_director.process_until(100, true)
	assert_eq(_director.get_status(event), EventDirector.Status.WAITING)
	WorldState.set_flag(&"glass_spilled", true, 100)
	_director.process_minute(100, true)
	assert_eq(WorldState.get_flag_minute(&"dress_stained"), 100)


func test_flag_trigger_is_checked_right_away() -> void:
	_be_at(&"guest", 0, 120, "salon.fenetre")
	var event := _event(&"spill", -1, [_participant(&"guest", "salon.fenetre", EventParticipant.IfAbsent.CANCEL)], [_flag_effect(&"dress_stained")])
	event.trigger_flag = &"glass_spilled"
	_start([event])
	Clock.set_minute(30)
	WorldState.set_flag(&"glass_spilled")
	await wait_process_frames(2)
	assert_true(WorldState.is_flag_set(&"dress_stained"), "le chef d'orchestre réagit au drapeau sans attendre la minute suivante")


func test_conditions_cancel_the_event() -> void:
	var event := _event(&"dinner", 600, [], [_flag_effect(&"dinner_served")])
	event.forbidden_flags = [&"cook_fired"]
	_start([event])
	WorldState.set_flag(&"cook_fired", true, 300)
	_director.process_until(600, false)
	assert_eq(WorldState.get_flag_minute(&"event.dinner.cancelled"), 600)


func test_time_jump_replays_every_minute() -> void:
	_be_at(&"butler", 50, 120, "hall.horloge")
	_be_at(&"guest", 100, 200, "salon.canape")
	_be_at(&"butler", 80, 200, "salon.cheminee")
	var tea := _event(&"tea", 90, [
		_participant(&"butler", "salon", EventParticipant.IfAbsent.POSTPONE),
		_participant(&"guest", "salon", EventParticipant.IfAbsent.POSTPONE),
	], [])
	tea.max_delay_minutes = 20
	_start([_event(&"winding", 60, [_participant(&"butler", "hall.horloge", EventParticipant.IfAbsent.CANCEL)], []), tea])
	Clock.set_minute(360)
	assert_eq(WorldState.get_flag_minute(&"event.winding.done"), 60)
	assert_eq(WorldState.get_flag_minute(&"event.tea.done"), 100, "même résultat qu'en vivant chaque minute")


func test_end_loop_effect_is_only_reported_in_tests() -> void:
	var effect := EndLoopEffect.new()
	effect.reason = LoopManager.EndReason.TARGET_DIED
	_start([_event(&"murder", 900, [], [effect])])
	watch_signals(_director)
	_director.process_until(900, true)
	assert_signal_emitted_with_parameters(_director, "loop_end_requested", [LoopManager.EndReason.TARGET_DIED])
	assert_false(Loop.is_ending, "allow_loop_end = false : la boucle continue")


func test_events_are_sorted_by_trigger_minute() -> void:
	_start([_event(&"late", 500, [], []), _event(&"early", 10, [], [])])
	var ids: Array[StringName] = []
	for event: WorldEvent in _director.get_events():
		ids.append(event.event_id)
	assert_eq(ids, [&"early", &"late"] as Array[StringName])


# --- Outils du test -------------------------------------------------------------

func _start(events: Array[WorldEvent]) -> void:
	_director = EventDirector.new()
	_director.events = events
	_director.allow_loop_end = false
	_director.presence_resolver = _is_present
	add_child(_director)


func _be_at(character_id: StringName, from: int, to: int, spot: String) -> void:
	if not _presence.has(character_id):
		_presence[character_id] = []
	_presence[character_id].append([from, to, spot])


func _is_present(character_id: StringName, spot_query: String, minute: int, _live: bool) -> bool:
	for slot: Array in _presence.get(character_id, []):
		if minute >= int(slot[0]) and minute < int(slot[1]) and Spot.matches(StringName(slot[2]), spot_query):
			return true
	return false


func _event(event_id: StringName, trigger: int, participants: Array[EventParticipant], effects: Array[EventEffect]) -> WorldEvent:
	var event := WorldEvent.new()
	event.event_id = event_id
	event.trigger_minute = trigger
	event.participants = participants
	event.effects = effects
	event.max_delay_minutes = 0
	return event


func _participant(character_id: StringName, spot_query: String, if_absent: EventParticipant.IfAbsent) -> EventParticipant:
	var participant := EventParticipant.new()
	participant.character_id = character_id
	participant.spot_query = spot_query
	participant.if_absent = if_absent
	return participant


func _flag_effect(flag: StringName) -> SetFlagEffect:
	var effect := SetFlagEffect.new()
	effect.flag = flag
	return effect
