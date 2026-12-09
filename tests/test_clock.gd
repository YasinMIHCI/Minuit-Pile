extends GutTest
## L'horloge du jeu : avancée du temps, attente accélérée, lecture et écriture des heures.
## On teste une horloge neuve, hors de l'arbre, pour ne pas toucher au singleton Clock.

var _clock: GameClock
var _locale: String


func before_each() -> void:
	_clock = GameClock.new()
	autofree(_clock)
	watch_signals(_clock)
	_locale = TranslationServer.get_locale()


func after_each() -> void:
	TranslationServer.set_locale(_locale)


func test_two_real_seconds_make_one_game_minute() -> void:
	_clock.advance(2.0)
	assert_eq(_clock.minute, 1)
	assert_signal_emitted_with_parameters(_clock, "minute_passed", [1])


func test_small_steps_add_up() -> void:
	for i: int in 4:
		_clock.advance(0.5)
	assert_eq(_clock.minute, 1)


func test_one_game_hour_takes_two_real_minutes() -> void:
	_clock.advance(120.0)
	assert_eq(_clock.minute, 60)
	assert_signal_emit_count(_clock, "minute_passed", 60)
	assert_signal_emit_count(_clock, "hour_passed", 1)
	assert_signal_emitted_with_parameters(_clock, "hour_passed", [10])


func test_precise_minute_has_the_fraction() -> void:
	_clock.advance(1.0)
	assert_almost_eq(_clock.get_precise_minute(), 0.5, 0.0001)


func test_day_ends_once_at_midnight() -> void:
	_clock.advance(100000.0)
	assert_eq(_clock.minute, GameClock.END_MINUTE)
	assert_signal_emit_count(_clock, "day_ended", 1)
	assert_signal_emit_count(_clock, "hour_passed", 15)
	assert_signal_emitted_with_parameters(_clock, "hour_passed", [24])
	_clock.advance(100.0)
	assert_eq(_clock.minute, GameClock.END_MINUTE, "le temps s'arrête à minuit")
	assert_signal_emit_count(_clock, "day_ended", 1)


func test_speed_multiplier() -> void:
	_clock.speed_multiplier = 20.0
	_clock.advance(2.0)
	assert_eq(_clock.minute, 20)


func test_wait_speeds_up_time_then_stops_at_target() -> void:
	assert_true(_clock.wait_until(60))
	assert_true(_clock.is_waiting())
	assert_eq(_clock.get_effective_scale(), 30.0)
	assert_signal_emitted_with_parameters(_clock, "wait_started", [60])
	_clock.advance(4.0)
	assert_eq(_clock.minute, 60)
	assert_false(_clock.is_waiting())
	assert_signal_emitted_with_parameters(_clock, "wait_ended", [true])
	# Ensuite le temps repart à vitesse normale.
	_clock.advance(4.0)
	assert_eq(_clock.minute, 62)


func test_wait_does_not_overshoot_the_target() -> void:
	_clock.wait_until(30)
	_clock.advance(10.0)
	assert_eq(_clock.minute, 30)


func test_wait_refused_for_a_time_already_passed() -> void:
	_clock.set_minute(100)
	assert_false(_clock.wait_until(50))
	assert_false(_clock.wait_until(100))
	assert_false(_clock.is_waiting())


func test_wait_target_is_capped_at_midnight() -> void:
	_clock.wait_until(5000)
	assert_eq(_clock.get_wait_target(), GameClock.END_MINUTE)


func test_cancel_wait() -> void:
	_clock.wait_until(60)
	_clock.cancel_wait()
	assert_false(_clock.is_waiting())
	assert_signal_emitted_with_parameters(_clock, "wait_ended", [false])
	assert_eq(_clock.get_effective_scale(), 1.0)


func test_set_minute_jumps_and_cancels_the_wait() -> void:
	_clock.wait_until(60)
	_clock.set_minute(330)
	assert_eq(_clock.minute, 330)
	assert_false(_clock.is_waiting())
	assert_signal_emitted_with_parameters(_clock, "time_jumped", [330])
	assert_signal_not_emitted(_clock, "minute_passed")


func test_set_minute_to_midnight_ends_the_day() -> void:
	_clock.set_minute(GameClock.END_MINUTE)
	assert_signal_emit_count(_clock, "day_ended", 1)


func test_reset_goes_back_to_nine() -> void:
	_clock.advance(30.0)
	_clock.wait_until(500)
	_clock.reset()
	assert_eq(_clock.minute, 0)
	assert_eq(_clock.get_precise_minute(), 0.0)
	assert_false(_clock.is_waiting())


func test_get_hour() -> void:
	assert_eq(GameClock.get_hour(0), 9)
	assert_eq(GameClock.get_hour(59), 9)
	assert_eq(GameClock.get_hour(60), 10)
	assert_eq(GameClock.get_hour(330), 14)
	assert_eq(GameClock.get_hour(900), 24)


func test_format_time_in_french() -> void:
	TranslationServer.set_locale("fr")
	assert_eq(GameClock.format_time(0), "9h00")
	assert_eq(GameClock.format_time(330), "14h30")
	assert_eq(GameClock.format_time(899), "23h59")
	assert_eq(GameClock.format_time(900), "Minuit")


func test_format_time_in_english() -> void:
	TranslationServer.set_locale("en")
	assert_eq(GameClock.format_time(0), "9:00")
	assert_eq(GameClock.format_time(330), "14:30")
	assert_eq(GameClock.format_time(900), "Midnight")


func test_parse_time_accepts_common_forms() -> void:
	assert_eq(GameClock.parse_time("14:30"), 330)
	assert_eq(GameClock.parse_time("14h30"), 330)
	assert_eq(GameClock.parse_time("14H30"), 330)
	assert_eq(GameClock.parse_time(" 14 "), 300)
	assert_eq(GameClock.parse_time("23h"), 840)
	assert_eq(GameClock.parse_time("9"), 0)
	assert_eq(GameClock.parse_time("0:00"), 900)
	assert_eq(GameClock.parse_time("24:00"), 900)


func test_parse_time_rejects_bad_input() -> void:
	assert_eq(GameClock.parse_time(""), -1)
	assert_eq(GameClock.parse_time("abc"), -1)
	assert_eq(GameClock.parse_time("8:59"), -1, "avant 9h00")
	assert_eq(GameClock.parse_time("14:75"), -1)
	assert_eq(GameClock.parse_time("24:30"), -1, "après minuit")
	assert_eq(GameClock.parse_time("1:2:3"), -1)
