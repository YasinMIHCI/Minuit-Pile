extends GutTest
## Le carnet (étape 8.7 quater) : le schéma de l'enquête (fiches et flèches), la frise de la journée, et la
## page à l'écran. Tout se calcule à partir des souvenirs connus.


## Les souvenirs du premier manoir de test : ils n'existent pas dans la vraie partie.
const MAQUETTE: Array[StringName] = [&"study_meeting", &"tea_at_1030", &"mystery_study_secret", &"host_letter",
	&"key_on_mantel", &"secret_passage_hall"]


func before_each() -> void:
	Memory.forget_all()


func after_each() -> void:
	Memory.forget_all()
	get_tree().paused = false


func _shown(known: Array[StringName], id: String) -> Dictionary:
	for card: Dictionary in NotebookCards.build(known)["cards"]:
		if String(card["id"]) == id:
			return card
	return {}


func test_every_memory_is_on_exactly_one_card() -> void:
	var count: Dictionary[StringName, int] = {}
	for card: Dictionary in NotebookCards.get_cards():
		for fact: StringName in card["facts"]:
			assert_not_null(MemoryLibrary.get_def(fact), "%s : souvenir inconnu %s" % [card["id"], fact])
			count[fact] = count.get(fact, 0) + 1
	for memory_id: StringName in MemoryLibrary.get_all():
		if not String(memory_id).contains("test_") and not MAQUETTE.has(memory_id):
			assert_eq(count.get(memory_id, 0), 1, "fiches qui contiennent %s" % memory_id)


func test_links_point_to_real_cards_and_memories() -> void:
	var ids := PackedStringArray()
	for card: Dictionary in NotebookCards.get_cards():
		assert_false(ids.has(String(card["id"])), "fiche en double : %s" % card["id"])
		ids.append(String(card["id"]))
		assert_true(NotebookCards.COLORS.has(String(card["group"])), "couleur de %s" % card["id"])
		for answer: StringName in card["solved_by"]:
			assert_not_null(MemoryLibrary.get_def(answer), "réponse de %s : %s" % [card["id"], answer])
	for link: Dictionary in NotebookCards.get_links():
		assert_true(ids.has(String(link["from"])) and ids.has(String(link["to"])), "%s -> %s" % [link["from"], link["to"]])
		assert_false((link["by"] as Array).is_empty())
		for memory_id: StringName in link["by"]:
			assert_not_null(MemoryLibrary.get_def(memory_id), "flèche %s -> %s : %s" % [link["from"], link["to"], memory_id])


func test_cards_have_a_picture_a_title_and_their_own_place() -> void:
	var cards := NotebookCards.get_cards()
	for index: int in cards.size():
		var card := cards[index]
		var id := String(card["id"])
		assert_not_null(NotebookCards.get_picture(id), "image de la fiche %s" % id)
		var title := NotebookCards.get_title(card)
		assert_false(title.is_empty() or title.begins_with("CARD_"), "titre de la fiche %s : %s" % [id, title])
		var size := NotebookCards.size_of(card)
		var place := Rect2((card["at"] as Vector2) - size * 0.5, size).grow(8.0)
		for other: Dictionary in cards.slice(index + 1):
			var other_size := NotebookCards.size_of(other)
			assert_false(place.intersects(Rect2((other["at"] as Vector2) - other_size * 0.5, other_size)), "%s et %s se chevauchent" % [id, other["id"]])


func test_a_card_goes_from_unknown_to_rumor_to_known() -> void:
	assert_eq((NotebookCards.build([])["cards"] as Array).size(), 0, "rien appris, rien au schéma")
	# La mission parle du maître, de l'annonce et de la chevalière : des pistes, pas des réponses.
	var known: Array[StringName] = [&"mission_briefing"]
	assert_eq(int(_shown(known, "mission")["state"]), NotebookCards.State.KNOWN)
	assert_eq(int(_shown(known, "announcement")["state"]), NotebookCards.State.RUMOR)
	assert_eq(_shown(known, "collapse"), {}, "on ne sait encore rien du poison")
	known.append(&"mystery_midnight_announcement")
	var card := _shown(known, "announcement")
	assert_eq(int(card["state"]), NotebookCards.State.KNOWN)
	assert_true(bool(card["open"]), "la question reste ouverte")
	assert_gt(int(card["missing"]), 0)
	known.append(&"master_turned")
	assert_false(bool(_shown(known, "announcement")["open"]), "la réponse est trouvée")


func test_the_first_minutes_give_a_small_board() -> void:
	# Demande du joueur : pas un mur de texte. Au début, une poignée de fiches.
	var known: Array[StringName] = [&"mission_briefing", &"ring_from_photographer", &"person_photographer", &"person_butler"]
	assert_between((NotebookCards.build(known)["cards"] as Array).size(), 4, 10)


func test_the_day_lists_timed_memories_in_order() -> void:
	var known: Array[StringName] = [&"midnight_broadcast", &"journalist_lured", &"mission_briefing", &"mystery_who_shoots", &"person_butler"]
	var ids: Array[StringName] = []
	for def: MemoryDef in NotebookModel.get_places(known):
		ids.append(def.memory_id)
	assert_eq(ids, [&"mission_briefing", &"journalist_lured", &"midnight_broadcast"] as Array[StringName])
	assert_eq(MemoryLibrary.get_def(&"mission_briefing").minute, 0, "la mission se donne à 9h")


func test_mysteries_show_what_solves_them() -> void:
	var known: Array[StringName] = [&"mystery_who_shoots", &"singer_plan"]
	var mysteries := NotebookModel.get_mysteries(known)
	var found := false
	for mystery: Dictionary in mysteries:
		if (mystery[&"def"] as MemoryDef).memory_id == &"mystery_who_shoots":
			found = true
			assert_eq((mystery[&"solved_by"] as Array).size(), 1)
	assert_true(found)


func test_notebook_opens_on_what_is_new() -> void:
	var notebook := (load("res://ui/notebook/notebook.tscn") as PackedScene).instantiate() as Notebook
	add_child_autofree(notebook)
	notebook.open()
	assert_true(notebook.is_open())
	assert_true(get_tree().paused, "le jeu est en pause pendant la lecture")
	assert_string_contains(notebook.get_page_text(), tr("NOTEBOOK_EMPTY"))
	notebook.close()
	Memory.learn(&"mission_briefing")
	Memory.learn(&"ring_from_photographer")
	notebook.open()
	await wait_process_frames(2)
	var text := notebook.get_page_text()
	assert_string_contains(text, tr("CARD_RING").to_upper())
	assert_string_contains(text, tr("CARD_ANNOUNCEMENT").to_upper() + " ?", "une piste a un point d'interrogation")
	assert_string_contains(text, MemoryLibrary.get_def(&"ring_from_photographer").get_text(), "la fiche du dernier souvenir est ouverte")
	assert_false(text.contains(MemoryLibrary.get_def(&"mission_briefing").get_text()), "le texte des autres fiches reste caché")
	notebook.close()
	assert_false(notebook.is_open())
	assert_false(get_tree().paused)


func test_moving_with_the_arrows_goes_to_the_neighbour() -> void:
	var notebook := (load("res://ui/notebook/notebook.tscn") as PackedScene).instantiate() as Notebook
	add_child_autofree(notebook)
	Memory.learn(&"mission_briefing")
	notebook.open()
	await wait_process_frames(2)
	var board := notebook.find_child("Board", true, false) as NotebookBoard
	board.select("mission")
	board.move_selection(Vector2.UP)
	assert_eq(board.selection, "announcement")
	board.move_selection(Vector2.DOWN)
	assert_eq(board.selection, "mission")
	board.move_selection(Vector2.LEFT)
	assert_eq(board.selection, "ring" if not board.get_card("ring").is_empty() else "mission")
	notebook.set_tab(Notebook.Tab.DAY)
	assert_string_contains(notebook.get_page_text(), MemoryLibrary.get_title(&"mission_briefing"))
	notebook.close()
