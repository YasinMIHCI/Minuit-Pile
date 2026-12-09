extends GutTest
## Le son de cloche fabriqué par le code, et la grande horloge du hall.

var _guard := GlobalStateGuard.new()


func before_each() -> void:
	_guard.capture()


func after_each() -> void:
	_guard.restore()


func test_bell_sound_format() -> void:
	var stream := BellSynth.create_strike(220.0, 1.0)
	assert_not_null(stream)
	assert_eq(stream.format, AudioStreamWAV.FORMAT_16_BITS)
	assert_eq(stream.mix_rate, BellSynth.MIX_RATE)
	assert_false(stream.stereo)
	assert_eq(stream.data.size(), BellSynth.MIX_RATE * 2, "1 seconde en 16 bits mono")


func test_bell_sound_is_cached() -> void:
	assert_same(BellSynth.create_strike(330.0, 1.0), BellSynth.create_strike(330.0, 1.0))


func test_bell_sound_is_loud_but_not_clipping() -> void:
	var data := BellSynth.create_strike(220.0, 1.0).data
	var peak := 0
	for i: int in range(0, data.size(), 2):
		peak = maxi(peak, absi(data.decode_s16(i)))
	assert_gt(peak, 20000)
	assert_lt(peak, 32767)


func test_strikes_for_each_hour() -> void:
	assert_eq(GrandClock.strikes_for_hour(10), 10)
	assert_eq(GrandClock.strikes_for_hour(12), 12, "midi")
	assert_eq(GrandClock.strikes_for_hour(13), 1)
	assert_eq(GrandClock.strikes_for_hour(21), 9)
	assert_eq(GrandClock.strikes_for_hour(24), 12, "minuit")


func test_grand_clock_rings_the_hour() -> void:
	var clock := (load("res://world/props/grand_clock.tscn") as PackedScene).instantiate() as GrandClock
	add_child_autofree(clock)
	await wait_process_frames(1)
	Clock.hour_passed.emit(15)
	# Le premier coup part tout de suite : il en reste deux.
	assert_eq(clock.get_strikes_left(), 2)


func test_grand_clock_rings_once_while_waiting() -> void:
	var clock := (load("res://world/props/grand_clock.tscn") as PackedScene).instantiate() as GrandClock
	add_child_autofree(clock)
	await wait_process_frames(1)
	Clock.wait_until(Clock.minute + 120)
	Clock.hour_passed.emit(15)
	assert_eq(clock.get_strikes_left(), 0)


func test_grand_clock_hands_follow_the_time() -> void:
	var clock := (load("res://world/props/grand_clock.tscn") as PackedScene).instantiate() as GrandClock
	add_child_autofree(clock)
	Clock.set_minute(195)  # 12h15
	await wait_process_frames(2)
	var minute_pivot := clock.get_node("Visual/MinutePivot") as Node3D
	var hour_pivot := clock.get_node("Visual/HourPivot") as Node3D
	assert_almost_eq(minute_pivot.rotation.z, -PI / 2.0, 0.01, "aiguille des minutes sur le 3")
	assert_almost_eq(wrapf(hour_pivot.rotation.z, -PI, PI), -TAU / 48.0, 0.01, "aiguille des heures juste après 12")
