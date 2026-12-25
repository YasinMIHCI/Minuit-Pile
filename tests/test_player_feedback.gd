extends GutTest
## Retours de la première vraie partie de l'utilisateur (étape 8.7 quater) : les défauts qu'il a vus ne
## doivent pas revenir.

const MANOR: String = "res://world/manor/manor.tscn"

var _guard := GlobalStateGuard.new()


func before_each() -> void:
	_guard.capture()


func after_each() -> void:
	_guard.restore()


## Arrêté en chemin pour parler, un personnage s'asseyait dans le vide puis son image glissait
## jusqu'à la chaise de sa destination, dans une autre pièce (et la caméra la suivait).
func test_nobody_leaves_their_body_when_stopped_on_the_way() -> void:
	await _load_manor()
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	var stopped := 0
	for id: StringName in Npc.get_all(get_tree()):
		var npc: Npc = Npc.get_all(get_tree())[id]
		var minute := _find_walk_to_a_seat(npc)
		if minute < 0:
			continue
		Clock.set_minute(minute)
		await wait_physics_frames(3)
		if npc.get_plan().arrived:
			continue
		# Le joueur juste devant lui, tourné vers lui : le personnage s'anime vraiment.
		var side := npc.global_position + npc.global_basis.x * 1.2
		player.teleport_to(Transform3D(Basis.looking_at(npc.global_position - side, Vector3.UP), side))
		npc.hold(player)
		await wait_physics_frames(40)
		if not npc._animated:
			npc.release()
			continue  # Un mur entre lui et le joueur ne compte pas, mais hors du champ il est figé.
		stopped += 1
		var head := npc.get_head_position()
		var offset := Vector2(head.x - npc.global_position.x, head.z - npc.global_position.z).length()
		assert_lt(offset, 0.6, "%s arrêté à %s : sa tête reste sur ses épaules" % [id, GameClock.format_time(minute)])
		if npc.animator != null:
			assert_null(npc.animator.get_seat(), "%s reste debout" % id)
		npc.release()
	assert_gt(stopped, 15, "%d personnages arrêtés en chemin vers une chaise" % stopped)


## Assis pour de vrai, il reste assis quand on lui parle.
func test_a_seated_person_stays_seated_when_talked_to() -> void:
	await _load_manor()
	Clock.set_minute(GameClock.parse_time("9:50"))
	await wait_physics_frames(3)
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	var wife: Npc = Npc.get_all(get_tree())[&"wife"]
	var side := wife.global_position + wife.global_basis.z * -1.6
	player.teleport_to(Transform3D(Basis.looking_at(wife.global_position - side, Vector3.UP), side))
	await wait_physics_frames(20)
	assert_not_null(wife.animator.get_seat(), "assise à table")
	wife.hold(player)
	await wait_physics_frames(20)
	assert_not_null(wife.animator.get_seat(), "toujours assise pendant la conversation")
	# Son programme passe à la suite (10h00, la serre) : elle ne file pas vers une autre chaise.
	Clock.set_minute(GameClock.parse_time("10:05"))
	await wait_physics_frames(20)
	var head := wife.get_head_position()
	assert_lt(Vector2(head.x - wife.global_position.x, head.z - wife.global_position.z).length(), 0.9, "elle n'a pas bougé")


## Le vrai manoir en boucle 2 (sans l'intro en taxi), vu par les yeux du joueur.
func _load_manor() -> void:
	Loop.loop_number = 2
	var manor := (load(MANOR) as PackedScene).instantiate() as Node3D
	add_child_autofree(manor)
	await wait_physics_frames(4)
	(get_tree().get_first_node_in_group(Player.GROUP) as Player).make_camera_current()


## Une minute où il est en chemin vers un spot qui a une place assise (-1 s'il n'y en a pas).
func _find_walk_to_a_seat(npc: Npc) -> int:
	for minute: int in range(20, GameClock.MIDNIGHT, 1):
		var plan := npc.planner.get_plan(minute + 0.5)
		if plan.arrived or plan.position.distance_to(plan.target_position) < 4.0:
			continue
		if NpcSeat.find_near(get_tree(), plan.target_position) != null:
			return minute
	return -1


# --- L'enquête : une rumeur n'est pas une réponse ----------------------------------------------------

## Les grandes réponses de l'enquête : aucune ne s'apprend en posant une question banale, ni avant midi.
const BIG_ANSWERS: Array[String] = ["master_turned", "horlogers_exist", "deputy_is_chief", "signal_phrase", "poison_digitalis",
	"banker_ledger", "ring_needle", "photographer_is_horloger", "backup_disc"]
## L'heure avant laquelle personne ne lâche de grande réponse à haute voix (13h30).
const FIRST_ANSWER_MINUTE: int = 270


func test_no_overheard_morning_talk_gives_a_big_answer() -> void:
	for data: Dictionary in StoryPlan.conversations():
		var id := String(data["id"])
		var start := _conversation_minute(data)
		if start < 0 or start >= FIRST_ANSWER_MINUTE:
			continue
		var text := FileAccess.get_file_as_string("res://data/conversations/manor/%s.dialogue" % id)
		for answer: String in BIG_ANSWERS:
			assert_false(_teaches(text, answer), "%s (%s) donne déjà « %s »" % [id, GameClock.format_time(start), answer])


func test_asking_about_the_husband_only_opens_a_question() -> void:
	var text := FileAccess.get_file_as_string("res://characters/wife/wife.dialogue")
	assert_false(text.contains('learn("master_turned")'), "Hélène ne sait pas ce que son mari va dire")
	assert_true(text.contains('learn("master_will_talk")'))


## Trois rumeurs concordantes : le détective conclut tout seul.
func test_rumors_add_up_to_an_answer() -> void:
	Memory.forget_all()
	var checked := 0
	for data: Dictionary in StoryPlan.story_nodes():
		if String(data["type"]) != "deduction":
			continue
		var deduction := Deduction.new()
		for clue: String in data["clues"] as Array:
			assert_not_null(MemoryLibrary.get_def(StringName(clue)), "souvenir inconnu : " + clue)
			deduction.clue_memories.append(StringName(clue))
		deduction.min_clues = int(data["min"])
		deduction.memory_id = StringName(String(data["memory"]))
		add_child_autofree(deduction)
		for index: int in deduction.min_clues:
			assert_false(Memory.knows(deduction.memory_id), "trop tôt : %s" % deduction.memory_id)
			Memory.learn(deduction.clue_memories[index])
		assert_true(Memory.knows(deduction.memory_id), "conclusion : %s" % deduction.memory_id)
		checked += 1
	assert_eq(checked, 3)
	Memory.forget_all()


## L'heure d'une conversation (celle de l'événement qui la lance), ou -1.
func _conversation_minute(data: Dictionary) -> int:
	var trigger := String(data.get("start", ""))
	for event: Dictionary in StoryPlan.events():
		if trigger == "event.%s.done" % event["id"]:
			return int(event.get("at", -1))
	return int(data.get("at", -1))


func _teaches(text: String, memory_id: String) -> bool:
	return RegEx.create_from_string('#memory=%s\\b|learn\\("%s"\\)' % [memory_id, memory_id]).search(text) != null
