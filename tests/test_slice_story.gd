extends GutTest
## L'histoire de la tranche verticale, simulée sans lancer le jeu (même règle que le jeu :
## NpcPlanner et WorldEvent.decide, via le modèle de l'outil « Chronologie »).
## Chaque test coche ce que le joueur a fait, à quelle minute, et regarde comment finit la soirée.

const SHOT_MINUTE: int = 900
const COLLAPSE_MINUTE: int = 903
const SLICE_END_MINUTE: int = 904

var _model: TimelineModel


func before_all() -> void:
	_model = TimelineModel.new()
	_model.load_project()


func before_each() -> void:
	_model.player_flags.clear()


func test_reads_the_real_manor() -> void:
	assert_eq(_model.day_start_minute, 540, "la soirée commence à 18h00")
	assert_eq(_model.characters.size(), 9)
	assert_gt(_model.events.size(), 15)


func test_without_the_detective_the_singer_shoots_at_midnight() -> void:
	_model.simulate()
	assert_true(_done(&"mic_test"), "l'essai du micro")
	assert_true(_done(&"fountain_talk"), "l'italien à la fontaine")
	assert_true(_done(&"photographer_phone"), "le coup de téléphone de Victor")
	assert_true(_done(&"library_handover"), "le dossier remis à Simone")
	assert_true(_done(&"dossier_hidden"), "le dossier caché au vestiaire")
	assert_false(_done(&"journalist_killed"), "Victor ne sait rien du dossier")
	assert_true(_done(&"master_takes_speech"), "le maître reprend son discours")
	assert_true(_done(&"singer_takes_revolver"), "Lucia reprend son arme")
	assert_true(_done(&"ring_needle"), "l'aiguille pique à 23h40")
	assert_true(_done(&"midnight_shot"), "le coup de feu")
	assert_eq(_model.loop_end_minute, SHOT_MINUTE)


func test_taking_the_revolver_stops_the_shot_but_not_the_poison() -> void:
	_model.player_flags[&"pocket.revolver"] = 800
	_model.simulate()
	assert_false(_done(&"singer_takes_revolver"))
	assert_true(_done(&"singer_finds_nothing"), "Lucia trouve la caisse vide")
	assert_false(_done(&"midnight_shot"))
	assert_true(_done(&"master_speech"), "le maître commence son discours")
	assert_true(_done(&"backup_disc"), "le disque de secours passe à la radio")
	assert_true(_done(&"poison_collapse"), "il s'effondre à 0h03")
	assert_eq(_model.loop_end_minute, COLLAPSE_MINUTE)


func test_convincing_lucia_also_stops_the_shot() -> void:
	_model.player_flags[&"singer_convinced"] = 850
	_model.simulate()
	assert_false(_done(&"singer_takes_revolver"))
	assert_false(_done(&"midnight_shot"))
	assert_eq(_model.loop_end_minute, COLLAPSE_MINUTE)


func test_convincing_lucia_in_the_gallery_stops_the_shot() -> void:
	# Elle est déjà armée (23h31) : convaincue à 23h50, elle ne tire pas.
	_model.player_flags[&"singer_convinced"] = 890
	_model.simulate()
	assert_true(_done(&"singer_takes_revolver"))
	assert_false(_done(&"midnight_shot"))


func test_telling_victor_about_the_revolver_makes_him_take_it() -> void:
	_model.player_flags[&"photographer.knows_singer"] = 0
	_model.simulate()
	assert_true(_done(&"photographer_takes_revolver"), "Victor passe à l'horloge avant elle")
	assert_true(_done(&"singer_finds_nothing_2"))
	assert_false(_done(&"midnight_shot"))
	assert_eq(_model.loop_end_minute, COLLAPSE_MINUTE)


func test_disarming_the_needle_and_taking_the_revolver_reaches_the_slice_end() -> void:
	_model.player_flags[&"pocket.revolver"] = 800
	_model.player_flags[&"ring_needle_disarmed"] = 860
	_model.simulate()
	assert_false(_done(&"ring_needle"), "plus d'aiguille à 23h40")
	assert_false(_done(&"poison_collapse"))
	assert_true(_done(&"backup_disc"), "le signal passe quand même : à suivre")
	assert_true(_done(&"slice_end"))
	assert_eq(_model.loop_end_minute, SLICE_END_MINUTE)


func test_disarming_after_the_prick_is_too_late() -> void:
	_model.player_flags[&"pocket.revolver"] = 800
	_model.player_flags[&"ring_needle_disarmed"] = 885
	_model.simulate()
	assert_true(_done(&"ring_needle"))
	assert_eq(_model.loop_end_minute, COLLAPSE_MINUTE)


func test_telling_victor_about_the_file_gets_simone_killed() -> void:
	_model.player_flags[&"photographer.knows_dossier"] = 0
	_model.simulate()
	assert_true(_done(&"journalist_lure"), "Victor attire Simone au salon")
	assert_true(_done(&"journalist_killed"), "et la tue à la chambre noire")
	assert_true(_model.flags.is_flag_set(&"journalist_dead"))
	var dead_bar_found := false
	for bar: TimelineModel.Bar in _model.get_bars(&"journalist"):
		if bar.activity == &"dead":
			dead_bar_found = true
			assert_eq(bar.spot_id, &"chambre_noire.cuves")
	assert_true(dead_bar_found, "son corps reste à la chambre noire")


func test_taking_the_speech_draft_cancels_the_mutter() -> void:
	_model.player_flags[&"pocket.speech_draft"] = 700
	_model.simulate()
	assert_true(_model.flags.is_flag_set(&"event.master_takes_speech.cancelled"))


func test_loop_two_victor_waits_at_the_gate() -> void:
	_model.player_flags[&"photographer.relives"] = 0
	_model.simulate()
	var bars := _model.get_bars(&"photographer")
	assert_eq(bars[0].spot_id, &"cour.grille_2", "dès la boucle 2, il attend à la grille")
	assert_true(_done(&"photographer_phone"), "il a le temps d'aller téléphoner")
	assert_false(_done(&"photographer_phone_again"), "sans avoir vu le coup de feu, il dit la même chose")


func test_from_loop_two_victor_burns_his_papers() -> void:
	# Boucle 1 : il prend des photos à la fenêtre du salon. Dès la boucle 2 : il brûle ses papiers.
	_model.simulate()
	assert_false(_done(&"photographer_burns_papers"), "boucle 1 : rien à effacer")
	assert_false(_model.flags.is_flag_set(&"darkroom_papers_burned"))
	_model.player_flags[&"photographer.relives"] = 0
	_model.simulate()
	assert_true(_done(&"photographer_burns_papers"), "il efface ses traces")
	assert_true(_model.flags.is_flag_set(&"darkroom_papers_burned"), "le croquis part au feu")
	var after_fire := false
	for bar: TimelineModel.Bar in _model.get_bars(&"photographer"):
		if bar.spot_id == &"cuisine.fourneau":
			assert_lt(bar.end, 660, "puis il retourne à ses photos")
			after_fire = true
	assert_true(after_fire, "on le voit au fourneau")


func test_victor_who_saw_the_shot_talks_too_much_on_the_phone() -> void:
	_model.player_flags[&"photographer.relives"] = 0
	_model.player_flags[&"photographer.saw_shot"] = 0
	_model.simulate()
	assert_true(_done(&"photographer_phone_again"), "il parle de l'Italienne au téléphone")
	assert_false(_done(&"photographer_phone"), "un seul coup de téléphone")


func test_the_player_flags_of_the_slice() -> void:
	var names := _model.get_player_flag_names()
	for flag: StringName in [&"pocket.revolver", &"singer_convinced", &"ring_needle_disarmed", &"photographer.knows_dossier", &"photographer.knows_singer"]:
		assert_has(names, flag, "%s : une action du joueur" % flag)


func test_never_two_characters_on_the_same_spot() -> void:
	# Dans chaque histoire possible de la soirée, deux personnages ne se tiennent jamais
	# au même spot en même temps (ils se chevaucheraient).
	var scenarios: Array[Dictionary] = [
		{},
		{&"pocket.revolver": 800},
		{&"pocket.revolver": 800, &"ring_needle_disarmed": 860},
		{&"photographer.knows_dossier": 0},
		{&"photographer.knows_singer": 0},
		{&"singer_convinced": 850},
		{&"photographer.relives": 0},
		{&"photographer.relives": 0, &"photographer.saw_shot": 0, &"photographer.knows_singer": 0},
	]
	for scenario: Dictionary in scenarios:
		_model.player_flags.clear()
		for flag: StringName in scenario:
			_model.player_flags[flag] = scenario[flag]
		_model.simulate()
		var stays: Array[Array] = []
		for def: CharacterDef in _model.characters:
			for bar: TimelineModel.Bar in _model.get_bars(def.character_id):
				if bar.end > bar.arrival:
					stays.append([def.character_id, bar.spot_id, bar.arrival, bar.end])
		for i: int in stays.size():
			for j: int in range(i + 1, stays.size()):
				var a := stays[i]
				var b := stays[j]
				if a[0] == b[0] or a[1] != b[1]:
					continue
				var overlap := float(a[2]) < float(b[3]) and float(b[2]) < float(a[3])
				assert_false(overlap, "%s et %s ensemble à %s (%s, %s)" % [a[0], b[0], a[1], GameClock.format_time(int(maxf(a[2], b[2]))), scenario])


func _done(event_id: StringName) -> bool:
	return _model.flags.has_flag(StringName("event.%s.done" % event_id))
