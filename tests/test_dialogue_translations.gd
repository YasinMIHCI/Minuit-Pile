extends GutTest
## Traductions des dialogues (étape 3.8) : chaque réplique a un identifiant [ID:…], le tableau
## dialogue.csv est à jour (le français est celui des fichiers .dialogue) et a son anglais,
## les dialogues et conversations s'affichent en anglais, et la langue se choisit en jeu.

const BUTLER_DIALOGUE: String = "res://characters/test_butler/test_butler.dialogue"
const PAUSE_MENU_SCENE: String = "res://ui/pause_menu.tscn"

var _guard := GlobalStateGuard.new()
var _settings_locale: String


func before_each() -> void:
	_guard.capture()
	_settings_locale = Settings.locale


func after_each() -> void:
	Settings.locale = _settings_locale
	Settings.apply()
	get_tree().paused = false
	_guard.restore()


func test_every_line_has_an_id() -> void:
	var lines := DialogueCsv.collect_lines()
	assert_gt(lines.size(), 40, "les dialogues sont lus")
	for line: Dictionary in lines:
		assert_true(line[&"has_id"], "%s : réplique sans [ID:…] : %s" % [line[&"file"], line[&"text"]])


func test_the_table_matches_the_dialogue_files() -> void:
	var rows := DialogueCsv.read_csv()
	var used := {}
	for line: Dictionary in DialogueCsv.collect_lines():
		var id := String(line[&"id"])
		used[id] = true
		assert_true(rows.has(id), "%s absent de dialogue.csv (lancer tools/sync_dialogue_translations.gd)" % id)
		if rows.has(id):
			assert_eq(rows[id][&"fr"], line[&"text"], "%s : le français du tableau n'est plus celui du dialogue" % id)
			assert_false(String(rows[id][&"en"]).is_empty(), "%s : anglais manquant" % id)
	for id: String in rows:
		assert_true(used.has(id), "%s : ligne du tableau qui n'existe plus dans les dialogues" % id)


func test_dialogues_and_conversations_speak_english() -> void:
	TranslationServer.set_locale("en")
	var line := await DialogueManager.get_next_dialogue_line(load(BUTLER_DIALOGUE), "start", [DialogueContext.new(&"test_butler")])
	assert_eq(line.text, "What may I do for you, sir?")
	assert_eq(line.responses[0].text, "Make small talk about the weather")
	var conversation := load("res://data/conversations/test_tea_gossip.tres") as Conversation
	assert_eq(conversation.get_lines()[3].get_text(), "I wouldn't dare. Even though the master leaves the key on the [b]mantelpiece[/b]…")
	TranslationServer.set_locale("fr")
	assert_eq(conversation.get_lines()[0].get_text(), "Votre thé est parfait, comme toujours. Monsieur ne nous rejoint pas ?")


func test_language_is_chosen_in_the_pause_menu() -> void:
	Settings.locale = "fr"
	Settings.apply()
	var menu := (load(PAUSE_MENU_SCENE) as PackedScene).instantiate() as PauseMenu
	add_child_autofree(menu)
	await wait_process_frames(1)
	assert_eq(menu.get_language_text(), "Langue : Français")
	menu.next_language()
	assert_eq(Settings.locale, "en")
	assert_eq(TranslationServer.get_locale(), "en")
	assert_eq(menu.get_language_text(), "Language: English")
	assert_eq(tr("NOTEBOOK_TITLE"), "Case notebook", "tout le jeu change de langue")
	menu.next_language()
	assert_eq(Settings.locale, "fr", "et on revient au français")
