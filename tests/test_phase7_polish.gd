extends GutTest
## Phase 7, l'habillage : lumière du jour (7.13), sons d'ambiance (7.14, 7.15), écran-titre
## (7.16), options (7.17) et accessibilité (7.18).

var _saved_settings: Dictionary


func before_each() -> void:
	_saved_settings = Settings.to_dict()


func after_each() -> void:
	Settings.from_dict(_saved_settings)


func test_the_sun_moves_from_morning_to_night() -> void:
	var morning := DayLight.sample(0.0)
	var noon := DayLight.sample(180.0)
	var sunset := DayLight.sample(620.0)
	var night := DayLight.sample(800.0)
	assert_gt(float(noon["elevation"]), float(morning["elevation"]), "le soleil monte jusqu'à midi")
	assert_gt(float(noon["energy"]), float(night["energy"]), "il fait plus clair à midi qu'à la nuit")
	assert_gt((sunset["color"] as Color).r - (sunset["color"] as Color).b, 0.4, "le soleil rougit le soir")
	assert_lt(float(morning["lamps"]), 0.5, "les lampes sont faibles le jour")
	assert_eq(float(night["lamps"]), 1.0, "les lampes éclairent pleinement la nuit")
	assert_true(DayLight.is_daytime(300.0))
	assert_false(DayLight.is_daytime(800.0))


func test_the_manor_has_its_day_light_and_ambience() -> void:
	var manor := (load("res://world/manor/manor.tscn") as PackedScene).instantiate()
	assert_true(manor.get_node_or_null(^"DayLight") is DayLight)
	assert_true(manor.get_node_or_null(^"Ambience") is Ambience)
	manor.free()


func test_ambience_levels_follow_place_and_time() -> void:
	var day_outside := Ambience.compute_levels(true, true, 0)
	var night_outside := Ambience.compute_levels(true, false, 0)
	var crowd_inside := Ambience.compute_levels(false, false, 8)
	assert_gt(float(day_outside["birds"]), Ambience.SILENT_DB, "des oiseaux le jour, dehors")
	assert_eq(float(night_outside["birds"]), Ambience.SILENT_DB, "pas d'oiseaux la nuit")
	assert_gt(float(night_outside["crickets"]), Ambience.SILENT_DB, "des grillons la nuit")
	assert_gt(float(crowd_inside["murmur"]), Ambience.SILENT_DB, "le murmure d'une foule")
	assert_eq(float(day_outside["murmur"]), Ambience.SILENT_DB, "personne autour : silence")


func test_synthesized_loops_are_loops() -> void:
	for stream: AudioStreamWAV in [AmbienceSynth.wind(), AmbienceSynth.crickets(), AmbienceSynth.swing()]:
		assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD)
		assert_gt(stream.data.size(), 1000)


func test_audio_buses_follow_the_settings() -> void:
	Settings.music_volume = 0.0
	Settings.effects_volume = 0.5
	Settings.apply()
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(AudioBuses.MUSIC)), "musique coupée")
	assert_almost_eq(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(AudioBuses.EFFECTS)), linear_to_db(0.5), 0.01)


func test_new_settings_survive_the_save() -> void:
	Settings.field_of_view = 90.0
	Settings.text_scale = 1.25
	Settings.camera_shake = false
	Settings.flashes = false
	var data := Settings.to_dict()
	Settings.from_dict({})
	Settings.field_of_view = 72.0
	Settings.camera_shake = true
	Settings.from_dict(data)
	assert_eq(Settings.field_of_view, 90.0)
	assert_eq(Settings.text_scale, 1.25)
	assert_false(Settings.camera_shake)
	assert_false(Settings.flashes)
	Settings.from_dict({"field_of_view": 500.0, "flashes": "oui"})
	assert_eq(Settings.field_of_view, 100.0, "valeur hors limites ramenée dans les bornes")
	assert_false(Settings.flashes, "valeur invalide ignorée")


func test_no_camera_shake_when_disabled() -> void:
	var player := (load("res://player/player.tscn") as PackedScene).instantiate() as Player
	add_child_autofree(player)
	Settings.camera_shake = false
	player.shake_camera(1.0)
	assert_eq(player.get(&"_shake"), 0.0, "pas de secousse")
	Settings.camera_shake = true
	player.shake_camera(1.0)
	assert_gt(player.get(&"_shake"), 0.0)


func test_options_panel_changes_the_settings() -> void:
	var panel := OptionsPanel.new()
	add_child_autofree(panel)
	panel.open()
	var slider: HSlider = panel.get(&"_sliders")["field_of_view"]
	slider.value = 85.0
	assert_eq(Settings.field_of_view, 85.0)
	var box: CheckBox = panel.get(&"_toggles")["flashes"]
	box.button_pressed = not Settings.flashes
	assert_eq(Settings.flashes, box.button_pressed)
	panel.close()
	assert_false(panel.visible)


func test_the_game_starts_on_the_title_screen() -> void:
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), LoopManager.TITLE_SCENE)
	var title := (load(LoopManager.TITLE_SCENE) as PackedScene).instantiate()
	assert_true(title is TitleScreen)
	title.free()


func test_menu_texts_are_translated() -> void:
	for key: String in ["TITLE_GAME", "TITLE_CONTINUE", "TITLE_NEW_GAME", "TITLE_NEW_GAME_CONFIRM", "TITLE_OPTIONS",
			"TITLE_QUIT", "TITLE_ENDINGS_SEEN", "PAUSE_MAIN_MENU", "OPTIONS_TITLE", "OPTIONS_FLASHES", "OPTIONS_CAMERA_SHAKE",
			"OPTIONS_TEXT_SCALE", "OPTIONS_BACK"]:
		for locale: String in ["fr", "en"]:
			var translation := TranslationServer.get_translation_object(locale)
			assert_ne(String(translation.get_message(key)), "", "%s traduit en %s" % [key, locale])


func test_credits_list_every_outside_asset() -> void:
	var text := TitleScreen.get_credits_text()
	assert_string_contains(text, "Quaternius")
	assert_string_contains(text, "Limelight")


func test_keys_can_be_changed_and_reset() -> void:
	Settings.bind_key("interact", KEY_G)
	var found := false
	for event: InputEvent in InputMap.action_get_events(&"interact"):
		if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_G:
			found = true
	assert_true(found, "E devient G")
	var data := Settings.to_dict()
	Settings.reset_key_bindings()
	for event: InputEvent in InputMap.action_get_events(&"interact"):
		if event is InputEventKey:
			assert_eq((event as InputEventKey).physical_keycode, KEY_E, "touche d'origine")
	Settings.from_dict(data)
	assert_eq(Settings.key_bindings.get("interact", 0), KEY_G, "la touche choisie est sauvegardée")
	Settings.reset_key_bindings()


func test_voice_direction_points_left_or_right() -> void:
	var camera := Camera3D.new()
	add_child_autofree(camera)
	camera.make_current()
	var subtitles := (load("res://ui/subtitles/subtitles.tscn") as PackedScene).instantiate() as Subtitles
	add_child_autofree(subtitles)
	Settings.voice_direction = true
	assert_eq(subtitles.get_direction(camera.global_position + Vector3(0, 0, -5)), 0, "devant")
	assert_eq(subtitles.get_direction(camera.global_position + Vector3(-5, 0, 0)), -1, "à gauche")
	assert_eq(subtitles.get_direction(camera.global_position + Vector3(5, 0, 1)), 1, "à droite")
	Settings.voice_direction = false
	assert_eq(subtitles.get_direction(camera.global_position + Vector3(-5, 0, 0)), 0, "option coupée")
