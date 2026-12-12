extends GutTest
## Le carnet du détective (étape 3.4) : il se remplit tout seul avec les souvenirs,
## range les lieux par heure, sait quels mystères sont résolus, et met le jeu en pause.

const NOTEBOOK_SCENE: String = "res://ui/notebook/notebook.tscn"

var _guard := GlobalStateGuard.new()


func before_each() -> void:
	_guard.capture()
	TranslationServer.set_locale("fr")
	Memory.forget_all()


func after_each() -> void:
	get_tree().paused = false
	_guard.restore()


func test_people_tab_lists_what_we_know_about_each_person() -> void:
	assert_eq(NotebookModel.get_people(Memory.get_known_ids()).size(), 0, "rien appris : personne")
	Memory.learn(&"person_test_butler")
	Memory.learn(&"tea_at_1030")
	var people := NotebookModel.get_people(Memory.get_known_ids())
	var ids: Array[StringName] = []
	for person: Dictionary in people:
		ids.append(person[&"character_id"])
	assert_eq(ids, [&"test_butler", &"test_guest"] as Array[StringName], "le thé concerne aussi l'invitée")
	var butler := people[0]
	assert_eq((butler[&"memories"] as Array).size(), 2)
	assert_true(butler[&"more_to_find"], "il reste des choses à apprendre sur le majordome")


func test_places_tab_follows_the_day() -> void:
	Memory.learn(&"key_on_mantel")
	Memory.learn(&"study_meeting")
	Memory.learn(&"tea_at_1030")
	Memory.learn(&"test_invitation")
	var order: Array[StringName] = []
	for def: MemoryDef in NotebookModel.get_places(Memory.get_known_ids()):
		order.append(def.memory_id)
	assert_eq(order, [&"test_invitation", &"tea_at_1030", &"study_meeting", &"key_on_mantel"] as Array[StringName],
		"9h00, 10h30, 14h00, puis ce qui n'a pas d'heure")
	assert_eq(NotebookModel.describe_place_time(MemoryLibrary.get_def(&"tea_at_1030")), "10h30 · Salon", "l'heure à la française, puis la pièce")


func test_a_mystery_is_solved_by_its_answer() -> void:
	Memory.learn(&"mystery_study_secret")
	var mysteries := NotebookModel.get_mysteries(Memory.get_known_ids())
	assert_eq(mysteries.size(), 1)
	assert_true((mysteries[0][&"solved_by"] as Array).is_empty(), "pas encore résolu")
	Memory.learn(&"secret_passage_hall")
	mysteries = NotebookModel.get_mysteries(Memory.get_known_ids())
	assert_eq((mysteries[0][&"solved_by"] as Array).size(), 1, "le passage secret répond au mystère")


func test_notebook_opens_pauses_and_shows_the_pages() -> void:
	var notebook := (load(NOTEBOOK_SCENE) as PackedScene).instantiate() as Notebook
	add_child_autofree(notebook)
	await wait_process_frames(1)
	assert_false(notebook.is_open())
	notebook.open()
	assert_true(notebook.is_open())
	assert_true(get_tree().paused, "le temps s'arrête pendant qu'on lit")
	assert_string_contains(notebook.get_page_text(), tr("NOTEBOOK_EMPTY"))
	Memory.learn(&"tea_at_1030")
	assert_string_contains(notebook.get_page_text(), tr("NPC_TEST_BUTLER").to_upper(), "la page se met à jour toute seule")
	notebook.set_tab(NotebookModel.Tab.PLACES)
	assert_string_contains(notebook.get_page_text(), MemoryLibrary.get_title(&"tea_at_1030"))
	notebook.set_tab(NotebookModel.Tab.MYSTERIES)
	assert_string_contains(notebook.get_page_text(), tr("NOTEBOOK_EMPTY"))
	Memory.learn(&"mystery_midnight_announcement")
	assert_string_contains(notebook.get_page_text(), tr("NOTEBOOK_UNSOLVED"))
	notebook.close()
	assert_false(notebook.is_open())
	assert_false(get_tree().paused)


func test_notebook_cannot_open_during_pause() -> void:
	var notebook := (load(NOTEBOOK_SCENE) as PackedScene).instantiate() as Notebook
	add_child_autofree(notebook)
	await wait_process_frames(1)
	get_tree().paused = true
	assert_false(notebook.can_open(), "le menu pause est déjà ouvert")
