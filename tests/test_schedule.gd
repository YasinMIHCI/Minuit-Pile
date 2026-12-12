extends GutTest
## Les emplois du temps : quelle entrée est active, les variantes, l'itinéraire de la journée.

var _flags: FlagSet
var _schedule: Schedule


func before_each() -> void:
	_flags = FlagSet.new()
	_schedule = Schedule.new()
	_schedule.entries = [
		_entry(0, "hall.entree", "greet"),
		_entry(60, "salon.fenetre", "drink"),
		_entry(60, "hall.palier", "change_dress", [&"dress_stained"]),
		_entry(120, "salon.canape", "tea", [], [&"tea_cancelled"]),
		_entry(120, "hall.console", "complain", [&"tea_cancelled"]),
		_entry(300, "salon.fauteuil_2", "read"),
	]


func test_active_entry_follows_the_hours() -> void:
	assert_eq(_schedule.get_active_entry(0, _flags).activity, &"greet")
	assert_eq(_schedule.get_active_entry(59, _flags).activity, &"greet")
	assert_eq(_schedule.get_active_entry(60, _flags).activity, &"drink")
	assert_eq(_schedule.get_active_entry(200, _flags).activity, &"tea")
	assert_eq(_schedule.get_active_entry(900, _flags).activity, &"read")


func test_variant_wins_when_its_flag_is_set() -> void:
	_flags.set_flag(&"dress_stained", true, 10)
	assert_eq(_schedule.get_active_entry(60, _flags).activity, &"change_dress", "à égalité, la variante plus bas dans la liste gagne")
	_flags.set_flag(&"tea_cancelled", true, 100)
	assert_eq(_schedule.get_active_entry(130, _flags).activity, &"complain")


func test_variant_starts_at_the_flag_minute() -> void:
	# La robe est tachée à 10h30 (minute 90) : la variante de 10h00 ne compte qu'à partir de là.
	_flags.set_flag(&"dress_stained", true, 90)
	assert_eq(_schedule.get_active_entry(80, _flags).activity, &"drink", "avant la tache")
	assert_eq(_schedule.get_active_entry(90, _flags).activity, &"change_dress", "dès la tache")


func test_before_the_first_entry_uses_the_first_normal_entry() -> void:
	var late := Schedule.new()
	late.entries = [_entry(30, "salon.centre", "dance"), _entry(10, "hall.palier", "hide", [&"x"])]
	assert_eq(late.get_active_entry(0, _flags).activity, &"dance")


func test_itinerary_lists_each_change_once() -> void:
	_flags.set_flag(&"dress_stained", true, 90)
	var steps := _schedule.build_itinerary(400, _flags)
	var summary: Array[String] = []
	for step: ScheduleStep in steps:
		summary.append("%d:%s" % [step.start_minute, step.entry.activity])
	assert_eq(summary, ["0:greet", "60:drink", "90:change_dress", "120:tea", "300:read"] as Array[String])


func test_itinerary_stops_at_the_given_minute() -> void:
	var steps := _schedule.build_itinerary(100, _flags)
	assert_eq(steps.size(), 2)
	assert_eq(steps.back().entry.activity, &"drink")


func test_change_minutes_include_flag_minutes() -> void:
	_flags.set_flag(&"dress_stained", true, 90)
	_flags.set_flag(&"unrelated", true, 95)
	var minutes := _schedule.get_change_minutes(900, _flags)
	assert_has(minutes, 90)
	assert_does_not_have(minutes, 95, "un drapeau qui ne concerne pas l'emploi du temps ne compte pas")
	assert_eq(minutes, [0, 60, 90, 120, 300] as Array[int])


func test_condition_flags() -> void:
	var flags := _schedule.get_condition_flags()
	assert_eq(flags.size(), 2)
	assert_has(flags, &"dress_stained")
	assert_has(flags, &"tea_cancelled")


func _entry(start: int, spot: String, activity: String, required: Array[StringName] = [], forbidden: Array[StringName] = []) -> ScheduleEntry:
	var entry := ScheduleEntry.new()
	entry.start_minute = start
	entry.spot_id = StringName(spot)
	entry.activity = StringName(activity)
	entry.required_flags = required
	entry.forbidden_flags = forbidden
	return entry
