extends GutTest
## Le modèle de l'outil « Chronologie » : la journée calculée sans lancer le jeu.

var _model: TimelineModel


func before_all() -> void:
	_model = TimelineModel.new()
	# La maquette de test : ses personnages et événements de démonstration.
	_model.scene_path = "res://world/test_manor/test_manor.tscn"
	_model.load_project()


func before_each() -> void:
	_model.player_flags.clear()
	_model.simulate()


func test_reads_the_game_data() -> void:
	assert_eq(_model.characters.size(), 3)
	assert_gt(_model.events.size(), 3)
	assert_true(_model.spots.has(&"salon.fauteuil_2"))
	# Le salon est décalé de 11,4 m dans le manoir : la position est bien globale.
	assert_almost_eq(_model.spots[&"salon.fauteuil_2"].origin, Vector3(14.4, 0, 1.3), Vector3.ONE * 0.01)


func test_each_character_has_a_full_day() -> void:
	for def: CharacterDef in _model.characters:
		var bars := _model.get_bars(def.character_id)
		assert_gt(bars.size(), 3, "%s a plusieurs rendez-vous" % def.character_id)
		assert_eq(bars[0].start, 0.0, "commence à 9h00")
		assert_eq(bars.back().end, float(GameClock.END_MINUTE), "finit à minuit")
		for bar: TimelineModel.Bar in bars:
			assert_true(bar.start <= bar.arrival and bar.arrival <= bar.end)


func test_normal_day_events() -> void:
	var marks := _marks_by_id()
	assert_true(marks[&"test_clock_winding"].done)
	assert_eq(marks[&"test_clock_winding"].minute, 60)
	assert_true(marks[&"test_tea_service"].done)
	assert_false(marks[&"test_spill_on_dress"].done, "personne n'a renversé le verre")
	assert_eq(marks[&"test_spill_on_dress"].trigger, -1)
	assert_true(marks[&"midnight_murder"].done)
	assert_eq(_model.loop_end_minute, GameClock.MIDNIGHT)


func test_player_flags_are_the_actions_only_the_player_can_do() -> void:
	var names := _model.get_player_flag_names()
	assert_has(names, &"salon_glass_spilled")
	assert_does_not_have(names, &"test_guest_dress_stained", "posé par un événement")
	assert_does_not_have(names, &"event.test_tea_service.done", "résultat d'un événement")


func test_spilling_the_glass_in_the_tool() -> void:
	_model.player_flags[&"salon_glass_spilled"] = 30
	_model.simulate()
	assert_eq(_model.flags.get_flag_minute(&"test_guest_dress_stained"), 30)
	var activities: Array[StringName] = []
	for bar: TimelineModel.Bar in _model.get_bars(&"test_guest"):
		activities.append(bar.activity)
	assert_has(activities, &"change_dress", "la variante apparaît dans la journée de l'invitée")


func test_same_rule_as_the_game() -> void:
	# Le thé : même minute que dans la simulation du jeu, à quelques minutes près (trajets en ligne droite).
	var tea := _marks_by_id()[&"test_tea_service"]
	assert_between(tea.minute, 90, 110)


func test_tool_texts_are_translated() -> void:
	for key: String in ["TIMELINE_TITLE", "TIMELINE_RELOAD", "TIMELINE_LEGEND", "TIMELINE_BAR_TIP", "TIMELINE_SUMMARY"]:
		assert_ne(ToolText.text(key), key, key)
	assert_eq(ToolText.text("NO_SUCH_KEY"), "NO_SUCH_KEY")


func test_panel_builds_without_errors() -> void:
	var panel := TimelinePanel.new()
	add_child_autofree(panel)
	await wait_process_frames(2)
	assert_gt(panel.get_child_count(), 2)


func _marks_by_id() -> Dictionary[StringName, TimelineModel.EventMark]:
	var result: Dictionary[StringName, TimelineModel.EventMark] = {}
	for mark: TimelineModel.EventMark in _model.get_event_marks():
		result[mark.event.event_id] = mark
	return result
