extends GutTest
## Les options d'affichage (étape 8.2) : synchronisation verticale, limite d'images par seconde,
## luminosité, taille de la fenêtre.

var _saved: Dictionary


func before_each() -> void:
	_saved = Settings.to_dict()


func after_each() -> void:
	Settings.from_dict(_saved)
	Engine.max_fps = Settings.max_fps


func test_display_settings_are_saved_and_checked() -> void:
	Settings.from_dict({"vsync": false, "max_fps": 60, "brightness": 1.2, "window_size": [1600, 900]})
	assert_false(Settings.vsync)
	assert_eq(Settings.max_fps, 60)
	assert_eq(Engine.max_fps, 60, "la limite est appliquée")
	assert_almost_eq(Settings.brightness, 1.2, 0.001)
	assert_eq(Settings.window_size, Vector2i(1600, 900))
	var saved := Settings.to_dict()
	assert_eq(saved["window_size"], [1600, 900])
	Settings.from_dict({"max_fps": 77, "brightness": 9.0, "window_size": [10, 10]})
	assert_eq(Settings.max_fps, 0, "une limite inconnue : pas de limite")
	assert_almost_eq(Settings.brightness, 1.5, 0.001, "luminosité bornée")
	assert_eq(Settings.window_size, Vector2i(640, 360), "fenêtre pas trop petite")


func test_brightness_reaches_the_scene() -> void:
	var scene := Node3D.new()
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	scene.add_child(world)
	add_child_autofree(scene)
	Settings.brightness = 1.3
	Settings.apply_brightness(scene)
	assert_true(world.environment.adjustment_enabled)
	assert_almost_eq(world.environment.adjustment_brightness, 1.3, 0.001)
	Settings.brightness = 1.0
	Settings.apply_brightness(scene)
	assert_false(world.environment.adjustment_enabled, "luminosité normale : pas de réglage d'image")


func test_window_sizes_fit_the_screen() -> void:
	var sizes := GameSettings.get_window_sizes()
	assert_false(sizes.is_empty())
	for size: Vector2i in sizes:
		assert_true(size.x <= 1920 and size.y <= 1080, "sans écran, on suppose 1920 × 1080")
	assert_true(sizes.has(Vector2i(1280, 800)), "la taille de l'écran du Steam Deck")


func test_options_panel_cycles_the_choices() -> void:
	var panel := OptionsPanel.new()
	add_child_autofree(panel)
	panel.open()
	Settings.max_fps = 0
	panel._next_max_fps()
	assert_eq(Settings.max_fps, GameSettings.FPS_CHOICES[1], "choix suivant")
	Settings.max_fps = GameSettings.FPS_CHOICES[-1]
	panel._next_max_fps()
	assert_eq(Settings.max_fps, 0, "après le dernier, on revient à « sans limite »")
	Settings.window_size = Vector2i(1280, 720)
	panel._next_window_size()
	assert_eq(Settings.window_size, Vector2i(1280, 800))
	assert_true(panel._fps_button.text.length() > 0)
