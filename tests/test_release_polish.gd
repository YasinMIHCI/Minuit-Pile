extends GutTest
## Les finitions avant la sortie (étape 8.6) : écran de chargement, avertissement du premier
## lancement, galerie des fins, liste des commandes, langue du système, plein écran au clavier.

const TITLE_SCENE: PackedScene = preload("res://ui/title_screen.tscn")
const PAUSE_MENU_SCENE: PackedScene = preload("res://ui/pause_menu.tscn")

var _guard := GlobalStateGuard.new()
var _saved: Dictionary


func before_each() -> void:
	_guard.capture()
	_saved = Settings.to_dict()


func after_each() -> void:
	get_tree().paused = false
	Settings.from_dict(_saved)
	_guard.restore()


func test_the_loading_screen_loads_in_the_background() -> void:
	var path := "res://ui/pause_menu.tscn"
	Loop.kept_scenes.erase(path)
	var screen := LoadingScreen.create(path)
	screen.switch_scene = false
	add_child_autofree(screen)
	watch_signals(screen)
	for i: int in 300:
		if Loop.kept_scenes.has(path):
			break
		await wait_process_frames(1)
	assert_signal_emitted(screen, "loaded")
	assert_true(Loop.kept_scenes.has(path), "la scène chargée est gardée (retours à 9h00 rapides)")
	assert_string_contains(screen._label.text, "%", "le pourcentage s'affiche")
	assert_true(LoadingScreen.TIP_KEYS.has(screen._tip.text), "un conseil")
	Loop.kept_scenes.erase(path)


func test_first_launch_shows_the_warning_once() -> void:
	Settings.warning_seen = false
	Settings.flashes = true
	Settings.camera_shake = true
	var title := TITLE_SCENE.instantiate() as TitleScreen
	add_child_autofree(title)
	await wait_process_frames(1)
	assert_not_null(title._warning, "l'avertissement est là")
	assert_false(title._column.visible, "le menu attend")
	title._close_warning(true)
	assert_true(Settings.warning_seen)
	assert_false(Settings.flashes, "flashs coupés")
	assert_false(Settings.camera_shake, "secousses coupées")
	assert_true(title._column.visible)
	var again := TITLE_SCENE.instantiate() as TitleScreen
	add_child_autofree(again)
	await wait_process_frames(1)
	assert_null(again._warning, "pas deux fois")


func test_the_endings_gallery_hides_unseen_endings() -> void:
	Save.endings_seen.clear()
	Save.endings_seen.append("fuite")
	var text := TitleScreen.get_endings_text()
	assert_string_contains(text, tr("ENDING_FUITE_TITLE"))
	assert_false(text.contains(tr("ENDING_MASSACRE_TITLE")), "une fin pas vue reste cachée")
	assert_string_contains(text, tr("TITLE_ENDING_UNKNOWN"))


func test_the_controls_list_shows_keyboard_and_gamepad() -> void:
	var menu := PAUSE_MENU_SCENE.instantiate() as PauseMenu
	add_child_autofree(menu)
	menu.open()
	menu.open_controls()
	await wait_process_frames(2)
	var texts := PackedStringArray()
	for label: Node in menu._controls._grid.get_children():
		texts.append((label as Label).text)
	assert_eq(texts.size(), (ControlsPanel.ROWS.size() + 1) * 3, "une ligne par action, trois colonnes")
	assert_true(texts.has(InputLabels.get_action_label(&"interact", true)), "la touche du clavier")
	assert_true(texts.has("A"), "le bouton de la manette")
	for text: String in texts:
		assert_false(text.contains("%") or text == "?", "rien d'oublié : " + text)
	menu._controls.close()
	assert_true((menu.get_node("%Box") as Control).visible, "retour au menu pause")
	menu.resume()


func test_language_and_fullscreen_shortcut() -> void:
	assert_eq(GameSettings.default_locale(), "fr", "sans écran (tests) : la langue source")
	assert_true(GameSettings.SUPPORTED_LOCALES.has(GameSettings.default_locale()))
	Settings.fullscreen = false
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.alt_pressed = true
	key.pressed = true
	Settings._input(key)
	assert_true(Settings.fullscreen, "Alt+Entrée : plein écran")
	key.keycode = KEY_F11
	Settings._input(key)
	assert_false(Settings.fullscreen, "F11 : retour en fenêtre")
