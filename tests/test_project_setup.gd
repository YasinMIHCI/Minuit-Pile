extends GutTest
## Premier test automatique (étape 0.2).
## Il vérifie que le projet est bien réglé et que Dialogue Manager fonctionne.


func test_fallback_locale_is_french() -> void:
	# Le français est la langue source du jeu : c'est la langue de secours.
	var fallback: String = ProjectSettings.get_setting("internationalization/locale/fallback")
	assert_eq(fallback, "fr")


func test_renderer_is_forward_plus() -> void:
	# Le futur shader de contours a besoin de Forward+ (architecture §1).
	var renderer: String = ProjectSettings.get_setting("rendering/renderer/rendering_method")
	assert_eq(renderer, "forward_plus")


func test_dialogue_manager_singleton_is_loaded() -> void:
	# L'extension Dialogue Manager doit être chargée en singleton.
	var singleton: Node = get_tree().root.get_node_or_null("DialogueManager")
	assert_not_null(singleton, "Le singleton DialogueManager est absent.")


func test_dialogue_manager_reads_a_line() -> void:
	# On compile un mini-dialogue en mémoire et on lit sa première réplique.
	# Ces textes sont des données de test : ils ne s'affichent jamais dans le jeu.
	var source: String = "~ start\nDetective: Bonsoir.\n=> END"
	var resource: DialogueResource = DialogueManager.create_resource_from_text(source)
	var line: DialogueLine = await DialogueManager.get_next_dialogue_line(resource, "start")
	assert_not_null(line, "Aucune réplique n'a été lue.")
	if line == null:
		return
	assert_eq(line.character, "Detective")
	assert_eq(line.text, "Bonsoir.")
