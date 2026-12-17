extends GutTest
## Les succès (étape 8.5) : ils suivent la partie, restent dans la sauvegarde, et le jeu marche
## sans Steam.

var _guard := GlobalStateGuard.new()


func before_each() -> void:
	_guard.capture()
	Achievements.unlocked_ids.clear()
	Save.endings_seen.clear()
	Memory.forget_all()
	Loop.loop_number = 1


func after_each() -> void:
	_guard.restore()


func test_there_is_one_achievement_per_ending_and_a_few_more() -> void:
	var ids := AchievementTracker.get_all_ids()
	assert_eq(ids.size(), EndingRules.ENDINGS.size() + 6)
	assert_true(ids.has("ENDING_MINUIT_PILE"))
	for api_name: String in ids:
		assert_true(api_name == api_name.to_upper() and not api_name.contains(" "), "%s : nom d'API Steam valide" % api_name)
	# Le document pour Steamworks les cite tous.
	var doc := FileAccess.get_file_as_string("res://docs/steam/succes.md")
	for api_name: String in ids:
		assert_string_contains(doc, "`%s`" % api_name)


func test_achievements_follow_the_game() -> void:
	watch_signals(Achievements)
	Loop.loop_number = 2
	Achievements.check_all()
	assert_true(Achievements.is_unlocked(AchievementTracker.FIRST_REWIND), "deuxième boucle")
	assert_false(Achievements.is_unlocked(AchievementTracker.LOOP_20))
	Memory.learn(&"passage_library_study")
	assert_false(Achievements.is_unlocked(AchievementTracker.SECRET_PASSAGES), "un seul passage")
	Memory.learn(&"passage_cellar_office")
	assert_true(Achievements.is_unlocked(AchievementTracker.SECRET_PASSAGES), "les deux passages (débloqué au souvenir appris)")
	Save.record_ending(&"fuite")
	assert_true(Achievements.is_unlocked("ENDING_FUITE"), "une fin vue")
	assert_signal_emitted_with_parameters(Achievements, "unlocked", ["ENDING_FUITE"])
	assert_false(Achievements.unlock("ENDING_FUITE"), "pas deux fois")
	assert_false(Achievements.unlock("N_EXISTE_PAS"), "nom inconnu refusé")


func test_all_endings_does_not_need_the_taxi() -> void:
	for ending_id: StringName in EndingRules.ENDINGS:
		if ending_id != &"taxi":
			Save.endings_seen.append(String(ending_id))
	Achievements.check_all()
	assert_true(Achievements.is_unlocked(AchievementTracker.ALL_ENDINGS))
	assert_false(Achievements.is_unlocked("ENDING_TAXI"))


func test_half_the_memories() -> void:
	var ids: Array[StringName] = []
	for memory_id: StringName in MemoryLibrary.get_all():
		if not String(memory_id).begins_with("test_"):
			ids.append(memory_id)
	for i: int in ids.size() / 2 - 1:
		Memory.learn(ids[i])
	assert_false(Achievements.is_unlocked(AchievementTracker.HALF_MEMORIES))
	Memory.learn(ids[ids.size() / 2 - 1])
	Memory.learn(ids[ids.size() / 2])
	assert_true(Achievements.is_unlocked(AchievementTracker.HALF_MEMORIES))


func test_achievements_are_saved_and_survive_a_new_game() -> void:
	Achievements.unlock(AchievementTracker.VICTOR_REMEMBERS)
	var data := Save.build_data(Memory, Loop, Settings)
	assert_eq(data["achievements"], [AchievementTracker.VICTOR_REMEMBERS])
	Achievements.unlocked_ids.clear()
	Save.apply_data(data, Memory, Loop, Settings)
	assert_true(Achievements.is_unlocked(AchievementTracker.VICTOR_REMEMBERS), "relu")
	Save.delete_save()
	assert_true(Achievements.is_unlocked(AchievementTracker.VICTOR_REMEMBERS), "une nouvelle partie ne les efface pas")
	Achievements.load_save_data(["ENDING_FUITE", "INVENTÉ", 3])
	assert_eq(Achievements.unlocked_ids, ["ENDING_FUITE"], "sauvegarde abîmée : on garde ce qui est valide")


func test_the_game_works_without_steam() -> void:
	assert_false(Achievements.steam.available, "pas de GodotSteam dans le projet : Steam absent")
	Achievements.steam.set_achievement("ENDING_FUITE")
	Achievements.steam.store()
	Achievements.steam.poll()
	assert_true(true, "aucune erreur sans Steam")
