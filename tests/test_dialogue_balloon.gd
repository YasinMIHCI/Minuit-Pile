extends GutTest
## La bulle de dialogue : lignes, réponses, conditions, souvenirs appris et « Parler de… ».
## On fabrique de petits dialogues à partir de texte, sans passer par un personnage.

const BALLOON_SCENE: PackedScene = preload("res://ui/dialogue/dialogue_balloon.tscn")

var _guard := GlobalStateGuard.new()
var _balloon: DialogueBalloon


func before_each() -> void:
	_guard.capture()
	Memory.forget_all()
	WorldState.reset()
	_balloon = BALLOON_SCENE.instantiate() as DialogueBalloon
	add_child_autofree(_balloon)


func after_each() -> void:
	_balloon.close()
	_guard.restore()


func test_lines_then_choices_then_end() -> void:
	var resource := _make("""~ start
test_butler: Bonjour.
test_butler: Que puis-je pour vous ?
- Rien
	test_butler: Bien.
- Le thé
	test_butler: À dix heures et demie.
=> END
""")
	_balloon.open(resource, "start")
	await _wait_line()
	assert_true(_balloon.is_open())
	assert_eq(_balloon.get_current_line().text, "Bonjour.")
	assert_eq(_balloon.get_choice_texts().size(), 0, "pas de choix sur une simple ligne")
	await _next()
	assert_eq(_balloon.get_current_line().text, "Que puis-je pour vous ?")
	assert_eq(_balloon.get_choice_texts(), PackedStringArray(["Rien", "Le thé"]))
	watch_signals(_balloon)
	await _next(1)
	assert_eq(_balloon.get_current_line().text, "À dix heures et demie.")
	await _next()
	assert_false(_balloon.is_open(), "la fin du dialogue ferme la bulle")
	assert_signal_emitted(_balloon, "finished")


func test_speaker_name_comes_from_the_character_sheet() -> void:
	_balloon.open(_make("~ start\ntest_butler: Monsieur.\n=> END\n"), "start")
	await _wait_line()
	var name_label := _balloon.get_node("%NameLabel") as Label
	assert_eq(name_label.text, tr("NPC_TEST_BUTLER").to_upper())


func test_conditions_and_mutations_use_the_context() -> void:
	var resource := _make("""~ start
test_guest: Alors ?
- Visible seulement si le verre est renversé [if flag("salon_glass_spilled") /]
	test_guest: Ma robe !
- Apprendre
	do learn("tea_at_1030")
	test_guest: Le thé est à dix heures et demie.
=> END
""")
	_balloon.open(resource, "start")
	await _wait_line()
	assert_eq(_balloon.get_choice_texts(), PackedStringArray(["Apprendre"]))
	await _next(0)
	assert_true(Memory.knows(&"tea_at_1030"), "la réponse apprend un souvenir")
	_balloon.close()
	WorldState.set_flag(&"salon_glass_spilled")
	_balloon.open(resource, "start")
	await _wait_line()
	assert_eq(_balloon.get_choice_texts().size(), 2, "la condition laisse passer la réponse")


func test_topics_appear_only_with_a_known_memory() -> void:
	var resource := _make("""~ start
test_host: Oui ?
- Parler de… [#topics]
	=> start
- Au revoir
=> END

~ topic_key_on_mantel
test_host: Ma clé ? Elle est là où elle doit être.
=> start
""")
	_balloon.open(resource, "start")
	await _wait_line()
	assert_eq(_balloon.get_choice_texts(), PackedStringArray(["Au revoir"]), "aucun sujet connu : pas de « Parler de… »")
	_balloon.close()

	Memory.learn(&"key_on_mantel")
	_balloon.open(resource, "start")
	await _wait_line()
	assert_eq(_balloon.get_choice_texts().size(), 2)
	assert_eq(_balloon.get_available_topics(), [&"key_on_mantel"] as Array[StringName])
	_balloon.advance(0)
	var topics := _balloon.get_choice_texts()
	assert_eq(topics.size(), 2, "un sujet et « Revenir »")
	assert_eq(topics[0], MemoryLibrary.get_title(&"key_on_mantel"))
	assert_eq(topics[1], tr("DIALOGUE_BACK"))
	await _next(0)
	assert_eq(_balloon.get_current_line().text, "Ma clé ? Elle est là où elle doit être.")
	await _next()
	assert_eq(_balloon.get_current_line().text, "Oui ?", "après le sujet, on revient au menu")


func test_back_returns_to_the_line_choices() -> void:
	Memory.learn(&"key_on_mantel")
	var resource := _make("""~ start
test_host: Oui ?
- Parler de… [#topics]
	=> start
- Au revoir
=> END

~ topic_key_on_mantel
test_host: Ma clé.
=> start
""")
	_balloon.open(resource, "start")
	await _wait_line()
	_balloon.advance(0)
	_balloon.advance(1)
	assert_eq(_balloon.get_choice_texts().size(), 2)
	assert_eq(_balloon.get_current_line().text, "Oui ?")


func test_the_real_character_dialogues_compile() -> void:
	for id: StringName in CharacterLibrary.get_ids():
		var def := CharacterLibrary.get_def(id)
		assert_not_null(def.dialogue, "%s a un dialogue" % id)
		if def.dialogue == null:
			continue
		assert_true(def.dialogue.cues.has(def.dialogue_cue), "%s : repère « %s »" % [id, def.dialogue_cue])
		# Chaque sujet de conversation correspond à un vrai souvenir.
		for cue: String in def.dialogue.get_cues():
			if cue.begins_with(DialogueBalloon.TOPIC_CUE_PREFIX):
				var memory_id := StringName(cue.trim_prefix(DialogueBalloon.TOPIC_CUE_PREFIX))
				assert_true(MemoryLibrary.has_def(memory_id), "%s : le sujet %s est un souvenir" % [id, memory_id])


# --- Outils du test -------------------------------------------------------------

func _make(text: String) -> DialogueResource:
	return DialogueManager.create_resource_from_text(text) as DialogueResource


## Attend que la bulle affiche une ligne (ou se ferme).
func _wait_line() -> void:
	for i: int in 20:
		if _balloon.get_current_line() != null or not _balloon.is_open():
			return
		await wait_process_frames(1)


## Passe à la suite (ou choisit une réponse) et attend la ligne suivante.
func _next(choice: int = -1) -> void:
	var before := _balloon.get_current_line()
	if _balloon.is_typing():
		_balloon.advance()
	_balloon.advance(choice)
	for i: int in 20:
		if not _balloon.is_open() or _balloon.get_current_line() != before:
			return
		await wait_process_frames(1)
