extends GutTest
## Les premiers pas (étape 8.4) : conseils sur les commandes montrés une seule fois, pause quand
## on change de fenêtre, dossier de sauvegarde propre au jeu.

const PAUSE_MENU_SCENE: PackedScene = preload("res://ui/pause_menu.tscn")

var _saved: Dictionary


func before_each() -> void:
	_saved = Settings.to_dict()
	Settings.hints_seen.clear()
	Settings.show_hints = true


func after_each() -> void:
	Gamepad.using_gamepad = false
	get_tree().paused = false
	Settings.from_dict(_saved)


func test_hint_texts_follow_the_device() -> void:
	var keyboard := TutorialHints.get_hint_text(TutorialHints.MOVE)
	assert_string_contains(keyboard, InputLabels.get_action_label(&"move_forward"))
	assert_string_contains(keyboard, tr("HINT_MOUSE"))
	Gamepad.using_gamepad = true
	var pad := TutorialHints.get_hint_text(TutorialHints.MOVE)
	assert_string_contains(pad, tr("HINT_LEFT_STICK"))
	assert_string_contains(TutorialHints.get_hint_text(TutorialHints.NOTEBOOK), "View")
	for hint: String in [TutorialHints.MOVE, TutorialHints.INTERACT, TutorialHints.SPRINT, TutorialHints.WATCH, TutorialHints.NOTEBOOK]:
		assert_false(TutorialHints.get_hint_text(hint).contains("%"), "%s : toutes les touches sont remplies" % hint)


func test_a_hint_is_shown_only_once() -> void:
	var hints := TutorialHints.new()
	add_child_autofree(hints)
	hints.request(TutorialHints.WATCH)
	hints._show(hints._queue.pop_front())
	assert_eq(hints.get_current_hint(), TutorialHints.WATCH)
	assert_string_contains(hints._label.text, InputLabels.get_action_label(&"toggle_watch"))
	hints._finish_current()
	assert_true(Settings.hints_seen.has(TutorialHints.WATCH), "noté comme vu (gardé avec la sauvegarde)")
	assert_eq(hints.get_current_hint(), "")
	hints.request(TutorialHints.WATCH)
	assert_true(hints._queue.is_empty(), "un conseil déjà vu ne revient pas")
	var data := Settings.to_dict()
	Settings.hints_seen.clear()
	Settings.from_dict(data)
	assert_true(Settings.hints_seen.has(TutorialHints.WATCH), "relu depuis la sauvegarde")


func test_hints_can_be_turned_off() -> void:
	var hints := TutorialHints.new()
	add_child_autofree(hints)
	Settings.show_hints = false
	hints.request(TutorialHints.MOVE)
	assert_true(hints._queue.is_empty())


func test_without_a_player_nothing_is_shown() -> void:
	var hints := TutorialHints.new()
	add_child_autofree(hints)
	hints.request(TutorialHints.MOVE)
	await wait_process_frames(3)
	assert_eq(hints.get_current_hint(), "", "pas de joueur libre de ses mouvements : on attend")


func test_losing_focus_pauses_the_game() -> void:
	var menu := PAUSE_MENU_SCENE.instantiate() as PauseMenu
	add_child_autofree(menu)
	Settings.pause_on_focus_loss = false
	menu.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_false(menu.visible, "réglage coupé : rien")
	Settings.pause_on_focus_loss = true
	menu.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_true(menu.visible, "le menu pause s'ouvre")
	assert_true(get_tree().paused)
	menu.resume()


func test_the_game_has_its_own_save_folder() -> void:
	assert_true(bool(ProjectSettings.get_setting("application/config/use_custom_user_dir")))
	assert_eq(str(ProjectSettings.get_setting("application/config/custom_user_dir_name")), "MinuitPile")
	assert_true(OS.get_user_data_dir().ends_with("MinuitPile"))
	assert_true(FileAccess.file_exists("res://icon.ico"), "l'icône de l'exe")
	assert_true(ResourceLoader.exists(str(ProjectSettings.get_setting("application/boot_splash/image"))), "l'écran de démarrage")
	assert_ne(TitleScreen.get_version(), "0.0.1")
	var licenses := TitleScreen.get_licenses_text()
	assert_string_contains(licenses, "Godot Engine")
	assert_string_contains(licenses, "Nathan Hoad", "la licence de Dialogue Manager")
