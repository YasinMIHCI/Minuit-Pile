extends GutTest
## Les conversations entre personnages qu'on peut surprendre (étape 3.2) :
## lecture du fichier, minutage d'après les drapeaux, texte étouffé, ce qu'on entend
## dans le manoir (clair, derrière une porte, rien) et écoute à la porte du bureau.

const MANOR_SCENE: String = "res://world/test_manor/test_manor.tscn"
const TEA_GOSSIP: String = "res://data/conversations/test_tea_gossip.tres"
const STUDY_SECRET: String = "res://data/conversations/test_study_secret.tres"

var _guard := GlobalStateGuard.new()
var _manor: Node3D


func before_each() -> void:
	_guard.capture()


func after_each() -> void:
	if _manor != null and is_instance_valid(_manor):
		remove_child(_manor)
		_manor.free()
	_manor = null
	_guard.restore()


# --- Le fichier et le minutage -------------------------------------------------------

func test_lines_are_read_from_the_dialogue_file() -> void:
	var conversation := load(TEA_GOSSIP) as Conversation
	var lines := conversation.get_lines()
	assert_eq(lines.size(), 6, "six répliques")
	assert_eq(conversation.get_speakers(), [&"test_guest", &"test_butler"] as Array[StringName])
	assert_eq(lines[3].memory_id, &"key_on_mantel", "la 4e réplique apprend où est la clé")
	var previous_end := -1.0
	for line: ConversationLine in lines:
		assert_between(line.duration, Conversation.MIN_MINUTES, Conversation.MAX_MINUTES)
		assert_gt(line.offset, previous_end, "les répliques se suivent sans se chevaucher")
		previous_end = line.offset + line.duration
		assert_false(line.get_text().is_empty())
		assert_false(line.get_text().contains("CONV_"), "le texte, pas la clé de traduction")
	assert_almost_eq(conversation.get_duration(), previous_end, 0.001)


func test_timing_comes_from_the_start_flag() -> void:
	var conversation := load(TEA_GOSSIP) as Conversation
	var flags := FlagSet.new()
	assert_eq(conversation.get_start_minute(flags), -1, "pas de drapeau : pas commencée")
	assert_eq(conversation.get_line_index_at(flags, 100.0), -1)
	flags.set_flag(&"event.test_tea_service.done", true, 100)
	assert_eq(conversation.get_line_index_at(flags, 99.5), -1, "avant le départ")
	assert_eq(conversation.get_line_index_at(flags, 100.0), 0, "première réplique au départ")
	var last := conversation.get_lines().back() as ConversationLine
	assert_eq(conversation.get_line_index_at(flags, 100.0 + last.offset + 0.1), 5, "on peut arriver au milieu")
	assert_eq(conversation.get_line_index_at(flags, 100.0 + conversation.get_duration() + 0.1), -1, "finie")
	# Interrompue : elle s'arrête à la minute du drapeau.
	flags.set_flag(conversation.get_interrupted_flag(), true, 103)
	assert_eq(conversation.get_end_minute(flags), 103.0)
	assert_eq(conversation.get_line_index_at(flags, 104.0), -1, "plus rien après l'interruption")


func test_muffled_text_keeps_bold_words_and_never_changes() -> void:
	var text := "Je n'oserais pas. Même si monsieur laisse la clé sur le [b]manteau de la cheminée[/b]… [#memory=key_on_mantel]"
	var once := Muffle.muffle(text, "tea:4")
	assert_eq(Muffle.muffle(text, "tea:4"), once, "toujours le même résultat pour la même réplique")
	assert_true(once.contains("[b]manteau de la cheminée[/b]"), "les mots importants restent lisibles")
	assert_true(once.contains(Muffle.HIDDEN), "une partie des mots manque")
	assert_false(once.contains("#memory"), "les marqueurs ne s'affichent pas")
	assert_false(once.contains("… …"), "les trous voisins sont fusionnés")
	var not_understood := Muffle.muffle(text, "tea:4", false)
	assert_false(not_understood.contains("cheminée"), "sans accès à la pièce, même les mots importants manquent")
	assert_eq(Muffle.muffle(text, "tea:4", false), not_understood)


# --- Dans le manoir ----------------------------------------------------------------

func test_what_you_hear_depends_on_walls_and_doors() -> void:
	await _load_manor(false)
	var world := _manor.get_world_3d()
	var outside_door := _ear(&"salon.porte_bureau")
	var at_desk := _mouth(&"bureau.bureau")
	assert_eq(ConversationDirector.compute_hearing(world, outside_door, at_desk), ConversationDirector.Hearing.MUFFLED,
		"derrière la porte fermée du bureau : étouffé")
	assert_eq(ConversationDirector.compute_hearing(world, _ear(&"salon.canape"), _mouth(&"salon.cheminee")), ConversationDirector.Hearing.CLEAR,
		"dans la même pièce : clair")
	assert_eq(ConversationDirector.compute_hearing(world, _ear(&"salon.centre"), at_desk), ConversationDirector.Hearing.NONE,
		"à travers un mur : rien")
	assert_eq(ConversationDirector.compute_hearing(world, _ear(&"hall.accueil"), at_desk), ConversationDirector.Hearing.NONE,
		"trop loin : rien")
	# On ouvre la porte (on fait comme si on avait la clé) : on entend clairement.
	WorldState.set_flag(&"door.bureau.locked", false)
	WorldState.set_flag(&"door.bureau.open", true)
	await wait_physics_frames(40)
	assert_eq(ConversationDirector.compute_hearing(world, outside_door, at_desk), ConversationDirector.Hearing.CLEAR,
		"porte ouverte : clair")


func test_holding_a_speaker_interrupts_the_conversation() -> void:
	await _load_manor(false)
	var director := _manor.get_node(^"ConversationDirector") as ConversationDirector
	var tea := director.get_conversation(&"test_tea_gossip")
	await _live_until(95)
	assert_true(WorldState.has_flag(&"event.test_tea_service.done"), "le thé est servi")
	assert_gt(tea.get_line_index_at(WorldState.flags, Clock.get_precise_minute()), -1, "ils parlent")
	(Npc.get_all(get_tree())[&"test_butler"] as Npc).hold()
	await wait_process_frames(2)
	assert_eq(WorldState.get_flag_minute(tea.get_interrupted_flag()), 95, "interrompue à 10h35")
	await _live_until(100)
	assert_eq(tea.get_line_index_at(WorldState.flags, Clock.get_precise_minute()), -1, "plus personne ne parle")


func test_listening_at_the_locked_study_door_without_the_key() -> void:
	var heard := await _listen_at_study_door(false)
	assert_true(heard.size() >= 4, "on a entendu des voix (%d répliques)" % heard.size())
	assert_false(heard.has(true), "rien de compris : la porte est verrouillée et on n'a pas la clé")
	assert_false(Memory.knows(&"secret_passage_hall"), "pas d'accès à la pièce : pas de souvenir")


func test_listening_at_the_study_door_with_the_key() -> void:
	var heard := await _listen_at_study_door(true)
	assert_true(heard.size() >= 4, "on a entendu la conversation (%d répliques)" % heard.size())
	assert_false(heard.has(false), "avec la clé en poche, on saisit l'essentiel")
	assert_true(Memory.knows(&"secret_passage_hall"), "les mots en gras suffisent : on apprend le passage secret")


## Écoute la réunion du bureau depuis la porte (fermée, verrouillée). Renvoie, pour chaque
## réplique entendue, si on l'a comprise. Toutes doivent être étouffées.
func _listen_at_study_door(with_key: bool) -> Array[bool]:
	await _load_manor(true)
	var player := _manor.get_node(^"Player") as Player
	var understood: Array[bool] = []
	var director := _manor.get_node(^"ConversationDirector") as ConversationDirector
	director.line_heard.connect(func(_c: Conversation, _i: int, muffled: bool, got_it: bool) -> void:
		assert_true(muffled, "la porte est fermée : tout est étouffé")
		understood.append(got_it))
	# Loin du bureau pendant que tout le monde s'y rend.
	await _live_until(298)
	assert_false(Memory.knows(&"secret_passage_hall"))
	if with_key:
		Pocket.add_item(&"study_key")
	player.global_position = Spot.find_in_tree(get_tree(), "salon.porte_bureau").global_position
	await wait_physics_frames(3)
	# À vitesse normale, réplique par réplique.
	Clock.running = true
	for minute: int in range(299, 320):
		Clock.set_minute(minute)
		await wait_process_frames(2)
	Clock.running = false
	assert_true(WorldState.has_flag(&"event.test_study_meeting.done"), "la réunion a eu lieu")
	assert_true(WorldState.get_flag(&"door.bureau.locked", true), "la porte est restée verrouillée")
	return understood


func test_you_miss_the_conversation_from_the_hall() -> void:
	await _load_manor(true)
	await _live_until(330)
	assert_true(WorldState.has_flag(&"event.test_study_meeting.done"))
	assert_false(Memory.knows(&"secret_passage_hall"), "le joueur était dans le hall : il n'a rien entendu")


# --- Outils du test -------------------------------------------------------------

func _load_manor(with_player: bool) -> void:
	Clock.running = false
	Clock.set_minute(0)
	Memory.forget_all()
	_manor = (load(MANOR_SCENE) as PackedScene).instantiate() as Node3D
	if not with_player:
		_manor.get_node(^"Player").free()
	var events := _manor.get_node(^"EventDirector") as EventDirector
	events.allow_loop_end = false
	add_child(_manor)
	var navigation := _manor.get_node(^"Navigation") as ManorNavigation
	if not NavPaths.is_ready(_manor.get_world_3d()) or navigation.navigation_mesh.get_polygon_count() == 0:
		await wait_for_signal(navigation.ready_to_walk, 5.0)
	await wait_physics_frames(3)
	for npc: Npc in Npc.get_all(get_tree()).values():
		npc.planner.invalidate()


## Vit chaque minute jusqu'à celle-ci, comme en jeu (horloge arrêtée : personne n'écoute).
func _live_until(target: int) -> void:
	var seconds_per_minute := Clock.seconds_per_game_hour / float(GameClock.MINUTES_PER_HOUR)
	var steps := 0
	while Clock.minute < target:
		Clock.advance(seconds_per_minute / Clock.get_effective_scale())
		steps += 1
		if steps % 60 == 0:
			await wait_process_frames(1)
	await wait_process_frames(1)


func _ear(spot_id: StringName) -> Vector3:
	return Spot.find_in_tree(get_tree(), spot_id).global_position + Vector3.UP * 1.6


func _mouth(spot_id: StringName) -> Vector3:
	return Spot.find_in_tree(get_tree(), spot_id).global_position + Vector3.UP * ConversationDirector.MOUTH_HEIGHT
