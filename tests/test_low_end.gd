extends GutTest
## Jouable sur les petits PC : la lumière d'ambiance des pièces sans sondes de reflets (AmbientZone),
## l'ombre de la lune coupée dedans aux qualités basses (IndoorSunGate), la qualité automatique
## (QualityWatch), le mode compatibilité OpenGL (RendererChoice), les textures compressées des
## personnages et les voix préparées au chargement (VoiceSynth).

const BUILDING_SCENE: String = "res://world/manor/building.tscn"
const NPC_SCENE: String = "res://npc/npc.tscn"
const BUTLER: String = "res://characters/test_butler/test_butler.tres"
const CHARACTERS_DIR: String = "res://assets/models/characters/"
const SHADERS_DIR: String = "res://shaders/"
const TEST_DIR: String = "user://test_low_end/"
const TEST_RENDERER: String = TEST_DIR + "renderer.cfg"
const TEST_MARKER: String = TEST_DIR + "starting.lock"


func before_each() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEST_DIR))


func after_each() -> void:
	for path: String in [TEST_RENDERER, TEST_MARKER]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	RendererChoice.switched_after_crash = false
	GraphicsQuality.apply(get_tree(), Settings.quality)


# --- Lumière d'ambiance des pièces ------------------------------------------------

func test_rooms_are_painted_into_the_ambient_image() -> void:
	var color := Color(1.0, 0.5, 0.25)
	var hall := _zone(Vector3(0.0, 2.0, 0.0), Vector3(4.0, 4.4, 4.0), color, 0.5)
	var bedroom := _zone(Vector3(10.0, 6.6, 0.0), Vector3(4.0, 4.4, 4.0), Color.WHITE, 1.0)
	var baked := AmbientZone.bake([hall, bedroom] as Array[AmbientZone])
	var images: Array[Image] = baked["images"]
	assert_eq(images.size(), AmbientZone.LEVEL_COUNT, "une couche par niveau : cave, rez-de-chaussée, étage")
	assert_not_null(baked["texture"], "une image pour les shaders")
	var grid: Vector4 = baked["grid"]
	var hall_cell := _cell(grid, Vector3(0.0, 0.0, 0.0))
	var bedroom_cell := _cell(grid, Vector3(10.0, 0.0, 0.0))
	var hall_pixel := images[1].get_pixelv(hall_cell)
	assert_almost_eq(hall_pixel.a, 1.0, 0.01, "le hall est « dedans » au rez-de-chaussée")
	assert_almost_eq(hall_pixel.r, color.srgb_to_linear().r * 0.5, 0.01, "avec sa couleur (linéaire) fois sa force")
	assert_almost_eq(hall_pixel.b, color.srgb_to_linear().b * 0.5, 0.01)
	assert_eq(images[2].get_pixelv(hall_cell).a, 0.0, "le hall ne déborde pas à l'étage")
	assert_eq(images[0].get_pixelv(hall_cell).a, 0.0, "ni dans la cave")
	assert_eq(images[2].get_pixelv(bedroom_cell).a, 1.0, "la chambre est à l'étage")
	assert_eq(images[1].get_pixelv(bedroom_cell).a, 0.0, "et pas en dessous")
	assert_eq(images[1].get_pixelv(_cell(grid, Vector3(5.0, 0.0, 0.0))).a, 0.0, "entre les deux : dehors")
	assert_eq(AmbientZone.level_at(-2.0), 0, "cave")
	assert_eq(AmbientZone.level_at(1.0), 1, "rez-de-chaussée")
	assert_eq(AmbientZone.level_at(6.0), 2, "étage")
	assert_eq(AmbientZone.bake([] as Array[AmbientZone])["grid"], Vector4.ZERO, "sans pièce : partout dehors")
	hall.free()
	bedroom.free()


func test_the_manor_has_ambient_rooms_instead_of_reflection_probes() -> void:
	var building := (load(BUILDING_SCENE) as PackedScene).instantiate()
	assert_eq(building.find_children("*", "ReflectionProbe", true, false).size(), 0,
		"plus de sondes de reflets (500 Mo de mémoire vidéo)")
	var zones := 0
	for node: Node in building.find_children("*", "Node3D", true, false):
		if node is AmbientZone:
			zones += 1
	assert_gt(zones, 30, "une zone d'ambiance par pièce")
	building.free()


func test_the_moon_shadow_is_cut_indoors_at_low_quality() -> void:
	var zone := _zone(Vector3(300.0, 2.0, 0.0), Vector3(6.0, 4.0, 6.0), Color.WHITE, 1.0)
	add_child_autofree(zone)
	var camera := Camera3D.new()
	add_child_autofree(camera)
	camera.make_current()
	camera.global_position = Vector3(300.0, 2.0, 0.0)
	AmbientZone.apply(get_tree())
	assert_true(AmbientZone.contains(camera.global_position), "la caméra est dans la pièce")
	var moon := DirectionalLight3D.new()
	moon.shadow_enabled = true
	add_child_autofree(moon)

	GraphicsQuality.current = GraphicsQuality.get_level(GraphicsQuality.LOW)
	IndoorSunGate.attach(moon)
	assert_false(moon.shadow_enabled, "basse qualité, à l'intérieur : pas d'ombre de la lune")
	camera.global_position = Vector3(320.0, 2.0, 0.0)
	(moon.get_node(NodePath(String(IndoorSunGate.NODE_NAME))) as IndoorSunGate).refresh()
	assert_true(moon.shadow_enabled, "dehors, l'ombre revient")
	camera.global_position = Vector3(300.0, 2.0, 0.0)
	GraphicsQuality.current = GraphicsQuality.get_level(GraphicsQuality.HIGH)
	IndoorSunGate.attach(moon)
	assert_true(moon.shadow_enabled, "haute qualité : la lune éclaire et fait de l'ombre partout")
	assert_eq(moon.get_children().size(), 1, "un seul gardien par lumière")


# --- Qualité automatique -------------------------------------------------------

func test_quality_watch_ignores_lone_hitches() -> void:
	assert_false(QualityWatch.is_too_slow(_frames(16.0, 100), 0), "60 images par seconde : tout va bien")
	assert_true(QualityWatch.is_too_slow(_frames(50.0, 100), 0), "20 images par seconde : ça rame")
	var hitches := _frames(16.0, 90)
	hitches.append_array(_frames(200.0, 10))
	assert_false(QualityWatch.is_too_slow(hitches, 0), "quelques à-coups isolés ne comptent pas")
	assert_false(QualityWatch.is_too_slow(_frames(30.0, 100), 30), "limité à 30 images par seconde : c'est voulu")
	assert_true(QualityWatch.is_too_slow(_frames(45.0, 100), 30), "mais 22 images par seconde, ça rame")
	assert_false(QualityWatch.is_too_slow(PackedFloat32Array(), 0), "rien mesuré : rien à dire")


func test_a_quality_chosen_with_three_levels_is_kept() -> void:
	var saved := Settings.to_dict()
	Settings.from_dict({"quality": 2, "quality_chosen": true})
	assert_eq(Settings.quality, GraphicsQuality.HIGH, "l'ancienne « haute » (2 sur 0-2) reste haute")
	Settings.from_dict({"quality": 2, "quality_chosen": true, "quality_levels": 4})
	assert_eq(Settings.quality, GraphicsQuality.MEDIUM, "avec 4 niveaux, 2 = moyenne")
	Settings.from_dict({"quality_cap": GraphicsQuality.LOW})
	assert_eq(Settings.quality, mini(GraphicsQuality.default_level(), GraphicsQuality.LOW),
		"qualité automatique : jamais au-dessus du plafond posé quand le jeu ramait")
	Settings.from_dict(saved)


# --- Mode compatibilité (OpenGL) -------------------------------------------------

func test_the_compatibility_choice_is_read_by_godot_at_the_next_launch() -> void:
	assert_eq(ProjectSettings.get_setting("application/config/project_settings_override"), RendererChoice.OVERRIDE_PATH,
		"Godot lit ce fichier avant de démarrer")
	assert_false(RendererChoice.is_compatibility_chosen(TEST_RENDERER))
	RendererChoice.choose_compatibility(true, TEST_RENDERER)
	assert_true(RendererChoice.is_compatibility_chosen(TEST_RENDERER))
	var config := ConfigFile.new()
	assert_eq(config.load(TEST_RENDERER), OK)
	assert_eq(config.get_value("rendering", "renderer/rendering_method"), "gl_compatibility",
		"le réglage de Godot pour le moteur de rendu")
	RendererChoice.choose_compatibility(false, TEST_RENDERER)
	assert_false(FileAccess.file_exists(TEST_RENDERER), "retour à Vulkan : le fichier disparaît")
	assert_false(RendererChoice.guard_enabled(), "le filet de sécurité ne joue jamais pendant les tests")


func test_the_options_offer_automatic_quality_and_compatibility_mode() -> void:
	var panel := OptionsPanel.new()
	add_child_autofree(panel)
	panel.open()
	assert_true(panel._toggles.has("auto_quality"), "case « Qualité automatique »")
	assert_true(panel._toggles.has("compatibility_mode"), "case « Mode compatibilité OpenGL »")
	# (On ne la coche pas ici : le fichier irait dans le vrai dossier de sauvegarde.)
	assert_eq(panel._toggles["compatibility_mode"].button_pressed, Settings.compatibility_mode)
	assert_eq(panel._sliders["quality"].max_value, float(GraphicsQuality.HIGH), "4 niveaux de qualité")


func test_a_crash_during_startup_switches_to_compatibility() -> void:
	assert_false(RendererChoice.check_boot(false, TEST_MARKER, TEST_RENDERER), "premier lancement : rien à faire")
	assert_true(FileAccess.file_exists(TEST_MARKER), "le témoin « démarrage en cours » est posé")
	RendererChoice.boot_succeeded(TEST_MARKER)
	assert_false(FileAccess.file_exists(TEST_MARKER), "démarrage réussi : le témoin s'en va")
	assert_false(RendererChoice.check_boot(false, TEST_MARKER, TEST_RENDERER), "lancement suivant normal")
	assert_false(RendererChoice.is_compatibility_chosen(TEST_RENDERER))

	# Le jeu plante : le témoin reste. Au lancement suivant, on bascule et on relance.
	assert_true(RendererChoice.check_boot(false, TEST_MARKER, TEST_RENDERER), "on relance en mode compatibilité")
	assert_true(RendererChoice.is_compatibility_chosen(TEST_RENDERER))
	assert_false(RendererChoice.switched_after_crash, "ce lancement-là s'arrête tout de suite")
	# Le jeu relancé tourne en OpenGL : il ne rebascule pas, et le dira au joueur (une fois).
	assert_false(RendererChoice.check_boot(true, TEST_MARKER, TEST_RENDERER))
	assert_true(RendererChoice.switched_after_crash, "message à montrer")
	assert_true(RendererChoice.is_compatibility_chosen(TEST_RENDERER), "le choix reste")
	RendererChoice.switched_after_crash = false
	assert_false(RendererChoice.check_boot(true, TEST_MARKER, TEST_RENDERER))
	assert_false(RendererChoice.switched_after_crash, "le message n'est dit qu'une fois")


func test_shaders_work_without_vulkan() -> void:
	# Les normales de la scène n'existent qu'avec Forward+ : sans garde, le shader ne se compile
	# pas en OpenGL et un grand rectangle noir couvre l'écran.
	var checked := 0
	for file: String in DirAccess.get_files_at(SHADERS_DIR):
		if not (file.ends_with(".gdshader") or file.ends_with(".gdshaderinc")):
			continue
		var guards: Array[bool] = []
		for line: String in FileAccess.get_file_as_string(SHADERS_DIR + file).split("\n"):
			var code := line.strip_edges()
			if code.begins_with("#if"):
				guards.append(code.contains("RENDERER_FORWARD_PLUS"))
			elif code.begins_with("#else") and not guards.is_empty():
				guards[guards.size() - 1] = false
			elif code.begins_with("#endif") and not guards.is_empty():
				guards.pop_back()
			elif code.contains("hint_normal_roughness_texture") and not code.begins_with("//"):
				checked += 1
				assert_true(guards.has(true), "%s : les normales seulement avec Forward+" % file)
	assert_gt(checked, 0, "le contour encré lit bien les normales (avec Forward+)")


# --- Mémoire vidéo et à-coups ------------------------------------------------------

func test_character_textures_are_compressed_for_the_graphics_card() -> void:
	var imports := _find_files(CHARACTERS_DIR, [".jpg.import", ".png.import"])
	assert_gt(imports.size(), 50, "les textures des personnages")
	for path: String in imports:
		var config := ConfigFile.new()
		config.load(path)
		assert_eq(int(config.get_value("params", "compress/mode", 0)), 2,
			"%s : compressée (VRAM), 4 à 6 fois moins de mémoire vidéo" % path.get_file())


func test_a_character_prepares_its_voice_before_speaking() -> void:
	var babble := VoiceSynth.create_babble(1.37)
	assert_same(VoiceSynth.create_babble(1.37), babble, "calculée une seule fois")
	assert_eq(babble.data.size(), int(VoiceSynth.LOOP_SECONDS * VoiceSynth.MIX_RATE) * 2, "16 bits, mono")
	var npc := (load(NPC_SCENE) as PackedScene).instantiate() as Npc
	npc.character = (load(BUTLER) as CharacterDef).duplicate() as CharacterDef
	npc.character.model = null
	npc.character.voice_pitch = 1.93
	assert_false(VoiceSynth._cache.has("%.2f" % 1.93))
	add_child_autofree(npc)
	assert_true(VoiceSynth._cache.has("%.2f" % 1.93), "sa voix est prête dès son arrivée (pas d'arrêt de l'image quand il parle)")


func _zone(center: Vector3, size: Vector3, color: Color, energy: float) -> AmbientZone:
	var zone := AmbientZone.new()
	zone.position = center
	zone.size = size
	zone.color = color
	zone.energy = energy
	return zone


func _cell(grid: Vector4, point: Vector3) -> Vector2i:
	return Vector2i(int((point.x - grid.x) / grid.z), int((point.z - grid.y) / grid.z))


func _frames(milliseconds: float, count: int) -> PackedFloat32Array:
	var frames := PackedFloat32Array()
	for i: int in count:
		frames.append(milliseconds)
	return frames


func _find_files(directory: String, endings: Array[String]) -> Array[String]:
	var found: Array[String] = []
	for file: String in DirAccess.get_files_at(directory):
		for ending: String in endings:
			if file.ends_with(ending):
				found.append(directory + file)
	for sub: String in DirAccess.get_directories_at(directory):
		found.append_array(_find_files(directory + sub + "/", endings))
	return found
