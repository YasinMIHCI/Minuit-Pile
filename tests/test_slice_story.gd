extends GutTest
## L'histoire de la tranche verticale, simulée sans lancer le jeu (même règle que le jeu :
## NpcPlanner et WorldEvent.decide, via le modèle de l'outil « Chronologie »).
## Chaque test coche ce que le joueur a fait, à quelle minute, et regarde comment finit la soirée.

const SHOT_MINUTE: int = 900
const COLLAPSE_MINUTE: int = 903
const DAY_END_MINUTE: int = 915

var _model: TimelineModel


func before_all() -> void:
	_model = TimelineModel.new()
	_model.load_project()


func before_each() -> void:
	_model.player_flags.clear()


func test_reads_the_real_manor() -> void:
	assert_eq(_model.day_start_minute, 0, "la journée commence à 9h00")
	assert_eq(_model.characters.size(), 31, "les dix principaux et les figurants")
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


func test_disarming_the_needle_and_taking_the_revolver_reaches_the_end_of_the_day() -> void:
	_model.player_flags[&"pocket.revolver"] = 800
	_model.player_flags[&"ring_needle_disarmed"] = 860
	_model.simulate()
	assert_false(_done(&"ring_needle"), "plus d'aiguille à 23h40")
	assert_false(_done(&"poison_collapse"))
	assert_true(_done(&"backup_disc"), "le signal passe quand même")
	assert_eq(_model.loop_end_minute, DAY_END_MINUTE, "le maître est vivant à minuit et quart")
	assert_eq(_model.ending_id, &"coupable", "mais le disque a diffusé le signal")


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
		{&"pocket.ledger": 700, &"door.cave.unlocked": 600, &"wife_knows_plot": 800, &"heir_refuses": 800},
		{&"event.clock_winding.cancelled": 70, &"photographer.knows_accusation": 0, &"doctor_stays": 600},
		{&"singer_convinced": 850, &"singer_targets_photographer": 851, &"ring_needle_disarmed": 860},
	]
	for scenario: Dictionary in scenarios:
		_model.player_flags.clear()
		for flag: StringName in scenario:
			_model.player_flags[flag] = scenario[flag]
		_model.simulate()
		var stays: Array[Array] = []
		for def: CharacterDef in _model.characters:
			for bar: TimelineModel.Bar in _model.get_bars(def.character_id):
				# Ceux qui ne sont pas au manoir attendent tous au bout de l'avenue, cachés.
				if bar.end > bar.arrival and bar.activity != &"away":
					stays.append([def.character_id, bar.spot_id, bar.arrival, bar.end])
		for i: int in stays.size():
			for j: int in range(i + 1, stays.size()):
				var a := stays[i]
				var b := stays[j]
				if a[0] == b[0] or a[1] != b[1]:
					continue
				var overlap := float(a[2]) < float(b[3]) and float(b[2]) < float(a[3])
				assert_false(overlap, "%s et %s ensemble à %s (%s, %s)" % [a[0], b[0], a[1], GameClock.format_time(int(maxf(a[2], b[2]))), scenario])


# --- Phase 7 : la journée entière, les autres victimes et les fins -----------------------------

func test_the_day_starts_at_nine_with_the_household() -> void:
	_model.simulate()
	assert_true(_done(&"breakfast_talk"), "le petit-déjeuner à 9h20")
	assert_true(_done(&"clock_winding"), "Bastide remonte l'horloge à 10h")
	assert_true(_done(&"deputy_master_study"), "le député chez le maître à 11h")
	assert_true(_done(&"deputy_banker_smoking_room"), "le fumoir à 14h")
	assert_true(_done(&"photographer_all_set"), "« Tout est en place »")
	assert_true(_done(&"telegram_delivered"), "le télégramme du député")
	assert_true(_done(&"revolver_hidden"), "Lucia cache son revolver à 14h45")
	assert_true(_done(&"ledger_stored"), "le banquier range son registre")
	assert_true(_done(&"diplomat_phone"))
	assert_true(_done(&"wife_deputy_kiosk"))
	assert_true(_done(&"master_valet_ring"))
	assert_true(_done(&"telegram_burnt"), "le télégramme brûlé à 18h15")
	assert_true(_done(&"deputy_technician_disc"))
	assert_true(_done(&"phone_line_cut"), "Morel coupe la ligne à 22h40")
	assert_false(_done(&"banker_suicide"), "le registre est toujours là")
	assert_false(_done(&"italian_song"), "la cave est restée fermée")


func test_every_scheduled_event_happens_in_a_quiet_day() -> void:
	# Sans le joueur, chaque événement sans condition a lieu (personne n'est en retard).
	_model.simulate()
	for event: WorldEvent in _model.events:
		if event.trigger_minute < 0 or not event.required_flags.is_empty() or not event.forbidden_flags.is_empty():
			continue
		if event.participants.is_empty():
			continue
		assert_true(_done(event.event_id), "%s a lieu à l'heure" % event.event_id)


func test_stealing_the_ledger_gets_the_banker_killed() -> void:
	_model.player_flags[&"pocket.ledger"] = 700
	_model.simulate()
	assert_true(_done(&"banker_suicide"), "Morel le pend à 21h30")
	assert_true(_model.flags.is_flag_set(&"banker_dead"))


func test_an_open_cellar_gets_lucia_recognised_and_killed() -> void:
	_model.player_flags[&"door.cave.unlocked"] = 600
	_model.simulate()
	assert_true(_done(&"pianist_drinks"), "Lulu boit à la cave")
	assert_true(_done(&"italian_song"), "la chanson italienne à 22h30")
	assert_true(_done(&"diplomat_warns_deputy"))
	assert_true(_done(&"singer_killed"), "Morel étrangle Lucia à la fontaine")
	assert_false(_done(&"midnight_shot"), "personne ne tire à minuit")
	assert_eq(_model.loop_end_minute, COLLAPSE_MINUTE, "mais le poison tue quand même")


func test_warning_helene_gets_her_killed() -> void:
	_model.player_flags[&"wife_knows_plot"] = 800
	_model.simulate()
	assert_true(_done(&"wife_killed"))


func test_julien_refusing_to_read_gets_him_pushed_unless_protected() -> void:
	_model.player_flags[&"heir_refuses"] = 800
	_model.simulate()
	assert_true(_done(&"heir_pushed"), "le député le pousse de la galerie")
	_model.player_flags[&"heir_protected"] = 801
	_model.simulate()
	assert_false(_done(&"heir_pushed"), "il reste près de son père")


func test_holding_bastide_at_ten_makes_him_fall_at_night() -> void:
	_model.player_flags[&"event.clock_winding.cancelled"] = 70
	_model.simulate()
	assert_true(_done(&"clock_winding_late"))
	assert_true(_model.flags.is_flag_set(&"butler_dead"))


func test_ending_la_voix_de_la_france() -> void:
	_model.player_flags[&"pocket.revolver"] = 800
	_model.player_flags[&"ring_needle_disarmed"] = 860
	_model.player_flags[&"pocket.backup_disc"] = 870
	_model.simulate()
	assert_true(_done(&"jeannot_reconnects"), "Jeannot rebranche le micro du maître")
	assert_false(_done(&"backup_disc"))
	assert_eq(_model.loop_end_minute, DAY_END_MINUTE)
	assert_eq(_model.ending_id, &"voix_de_la_france")


func test_ending_minuit_pile_when_the_ring_is_removed() -> void:
	_model.player_flags[&"ring_needle_disarmed"] = 860
	_model.player_flags[&"ring_removed"] = 860
	_model.player_flags[&"beacon_link_broken"] = 860
	_model.simulate()
	assert_true(_done(&"midnight_shot"))
	assert_false(_done(&"shot_rewind"), "le lien est rompu : pas de retour en arrière")
	assert_true(_done(&"definitive_death"))
	assert_eq(_model.ending_id, &"minuit_pile")
	assert_eq(_model.loop_end_minute, SHOT_MINUTE)


func test_ending_massacre() -> void:
	_model.player_flags[&"cellar_rigged"] = 850
	_model.player_flags[&"beacon_link_broken"] = 860
	_model.simulate()
	assert_true(_done(&"cellar_explosion"))
	assert_false(_done(&"midnight_shot"), "la cave saute avant la balle")
	assert_eq(_model.ending_id, &"massacre")


func test_the_explosion_without_breaking_the_link_rewinds_the_day() -> void:
	_model.player_flags[&"cellar_rigged"] = 850
	_model.simulate()
	assert_true(_done(&"explosion_rewind"))
	assert_eq(_model.ending_id, &"")


func test_ending_sacrifice() -> void:
	_model.player_flags[&"ring_needle_disarmed"] = 860
	_model.player_flags[&"watch_given_ally"] = 870
	_model.player_flags[&"beacon_link_broken"] = 870
	_model.player_flags[&"detective_shields_master"] = 898
	_model.simulate()
	assert_true(_done(&"sacrifice_shot"))
	assert_false(_done(&"midnight_shot"))
	assert_true(_done(&"master_speech"), "le maître parle")
	assert_eq(_model.ending_id, &"sacrifice")
	assert_eq(_model.loop_end_minute, DAY_END_MINUTE)


func test_shielding_the_master_with_the_watch_on_rewinds() -> void:
	_model.player_flags[&"detective_shields_master"] = 898
	_model.simulate()
	assert_true(_done(&"detective_shot_rewind"))
	assert_eq(_model.loop_end_minute, SHOT_MINUTE)


func test_ending_oeil_pour_oeil() -> void:
	_model.player_flags[&"singer_convinced"] = 850
	_model.player_flags[&"singer_targets_photographer"] = 851
	_model.player_flags[&"ring_needle_disarmed"] = 860
	_model.simulate()
	assert_true(_done(&"singer_takes_revolver_for_victor"))
	assert_true(_done(&"photographer_shot"))
	assert_false(_done(&"midnight_shot"))
	assert_eq(_model.ending_id, &"oeil_pour_oeil")


func test_ending_rules_for_the_dialogue_endings() -> void:
	# Le Pacte et la Fuite se décident dans un dialogue ; EndingRules donne la même réponse.
	var flags := FlagSet.new()
	flags.set_flag(&"pact_accepted", true, 800)
	flags.set_flag(&"watch_given", true, 800)
	assert_eq(EndingRules.pick(flags), &"pacte")
	flags = FlagSet.new()
	flags.set_flag(&"detective_left", true, 800)
	flags.set_flag(&"beacon_link_broken", true, 800)
	flags.set_flag(&"fled_with_simone", true, 800)
	assert_eq(EndingRules.pick(flags), &"fuite")
	assert_has(EndingRules.epilogue_keys(&"fuite", flags), "EPILOGUE_FLED_WITH_SIMONE")
	flags = FlagSet.new()
	flags.set_flag(&"master_dead", true, 900)
	assert_eq(EndingRules.pick(flags), &"", "le maître mort sans lien rompu : on recommence")


func test_every_ending_has_its_texts() -> void:
	TranslationServer.set_locale("fr")
	for ending: StringName in EndingRules.ENDINGS:
		var key := "ENDING_%s_TITLE" % String(ending).to_upper()
		assert_ne(tr(key), key, "%s a un titre" % ending)
	for victim: String in ["EPILOGUE_VICTOR_FREE", "EPILOGUE_SIMONE_DEAD", "EPILOGUE_LUCIA_DEAD"]:
		assert_ne(tr(victim), victim)


func _done(event_id: StringName) -> bool:
	return _model.flags.has_flag(StringName("event.%s.done" % event_id))
