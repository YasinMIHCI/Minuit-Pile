extends GutTest
## Le confort et la vie du jeu (étape 8.7 bis) : caméra, viseur, sons et mouvements de l'interface,
## feu et bougies, tension avant minuit, nom des pièces, bilan entre deux boucles.

const BUILDING_SCENE: String = "res://world/manor/building.tscn"
const PLAYER_SCENE: String = "res://player/player.tscn"


func test_the_camera_stands_still_when_asked() -> void:
	var saved := Settings.camera_motion
	Settings.camera_motion = 0.0
	var player := (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	add_child_autofree(player)
	# Il n'y a pas de sol ici : sans ça, il tomberait.
	player.set_physics_process(false)
	await wait_process_frames(2)
	var camera := player.get_viewport().get_camera_3d()
	assert_not_null(camera)
	var feel := player.find_children("*", "CameraFeel", true, false)
	assert_eq(feel.size(), 1, "le joueur a son mouvement de caméra")
	(feel[0] as CameraFeel).hold()
	(feel[0] as CameraFeel).bump(3.0)
	await wait_process_frames(4)
	assert_almost_eq(camera.position.y, 0.0, 0.0001, "option à zéro : ni choc, ni balancement")
	assert_almost_eq(camera.rotation.z, 0.0, 0.0001, "ni roulis")
	Settings.camera_motion = saved


func test_the_camera_option_is_saved() -> void:
	var saved := Settings.to_dict()
	Settings.camera_motion = 0.4
	var data := Settings.to_dict()
	Settings.camera_motion = 1.0
	Settings.from_dict(data)
	assert_almost_eq(Settings.camera_motion, 0.4, 0.001)
	Settings.from_dict(saved)


func test_occlusion_work_does_not_grow_with_the_processor() -> void:
	for threads: int in [2, 4, 8, 12, 20, 32]:
		var rays := GraphicsQuality.occlusion_rays_per_thread(threads)
		assert_between(rays, 64, 512, "%d cœurs" % threads)
	assert_lt(GraphicsQuality.occlusion_rays_per_thread(20) * 20, 512 * 20, "un gros processeur ne calcule plus une image géante")


func test_every_room_can_be_named() -> void:
	for data: Dictionary in ManorPlan._rooms():
		var key := "ROOM_" + String(data["id"]).to_upper()
		assert_ne(tr(key), key, "%s a un nom traduit" % data["id"])


func test_a_room_is_named_only_once() -> void:
	var saved := RoomTitle.seen.duplicate()
	RoomTitle.seen.clear()
	var title := RoomTitle.new()
	add_child_autofree(title)
	title.show_room("salon")
	assert_eq(title.get_shown(), tr("ROOM_SALON").to_upper())
	assert_true(RoomTitle.seen.has("salon"), "on ne le dira plus")
	RoomTitle.seen.assign(saved)


func test_tension_rises_only_before_midnight() -> void:
	assert_eq(TensionOverlay.tension_at(0.0), 0.0, "le matin, rien")
	assert_eq(TensionOverlay.tension_at(870.0), 0.0, "à 23h30, rien encore")
	assert_gt(TensionOverlay.tension_at(895.0), TensionOverlay.tension_at(888.0), "ça monte")
	assert_almost_eq(TensionOverlay.tension_at(900.0), 1.0, 0.001, "au plus fort à minuit")
	assert_eq(TensionOverlay.tension_at(905.0), 0.0, "puis retombe")


func test_the_recap_lists_memories_and_an_open_question() -> void:
	var learned: Array[StringName] = [&"mystery_why_collapse", &"married_june_12"]
	var data := LoopRecap.build(3, learned, learned)
	assert_eq(Array(data["lines"]), [MemoryLibrary.get_title(&"married_june_12")], "les questions ne sont pas des réponses")
	assert_eq(data["lead"], MemoryLibrary.get_title(&"mystery_why_collapse"), "la question à creuser")
	assert_true((data["solved"] as PackedStringArray).is_empty())
	assert_true(LoopRecap.has_content(data))
	var none: Array[StringName] = []
	assert_false(LoopRecap.has_content(LoopRecap.build(1, none, none)), "rien appris, rien à dire")


func test_the_recap_says_when_a_mystery_is_cleared_up() -> void:
	var learned: Array[StringName] = [&"poison_digitalis"]
	var known: Array[StringName] = [&"mystery_why_collapse", &"poison_digitalis"]
	var data := LoopRecap.build(4, learned, known)
	assert_eq(Array(data["solved"]), [MemoryLibrary.get_title(&"mystery_why_collapse")])
	assert_eq(data["lead"], "", "plus de question ouverte")


func test_the_note_tells_a_cleared_up_mystery_only_once() -> void:
	var known: Array[StringName] = [&"mystery_why_collapse", &"poison_digitalis"]
	assert_eq(MemoryNote.get_solved_mystery(&"poison_digitalis", known), MemoryLibrary.get_title(&"mystery_why_collapse"))
	known.append(&"ring_needle")
	assert_eq(MemoryNote.get_solved_mystery(&"ring_needle", known), "", "il l'était déjà")
	var alone: Array[StringName] = [&"poison_digitalis"]
	assert_eq(MemoryNote.get_solved_mystery(&"poison_digitalis", alone), "", "la question n'était pas posée")


func test_buttons_answer_to_the_player() -> void:
	var button := Button.new()
	button.text = "?"
	add_child_autofree(button)
	button.pressed.emit()
	assert_eq(UiFeel.last_sound, &"click")
	await wait_seconds(0.1)
	button.grab_focus()
	assert_eq(UiFeel.last_sound, &"hover")
	await wait_seconds(0.2)
	assert_gt(button.scale.x, 1.0, "un léger agrandissement")
	button.release_focus()
	await wait_seconds(0.2)
	assert_almost_eq(button.scale.x, 1.0, 0.001, "puis il reprend sa taille")


func test_made_up_sounds_are_audible_and_loop_cleanly() -> void:
	for stream: AudioStreamWAV in [SfxSynth.ui_hover(), SfxSynth.ui_click(), SfxSynth.pen_scratch(), SfxSynth.memory_chime(),
			SfxSynth.solve_chime(), SfxSynth.heartbeat(), SfxSynth.fire_crackle(), SfxSynth.water_fall()]:
		var loudest := 0
		for i: int in range(0, stream.data.size() - 1, 2):
			loudest = maxi(loudest, absi(stream.data.decode_s16(i)))
		assert_between(loudest, 3000, 32767, "ni muet, ni saturé")
	assert_eq(SfxSynth.fire_crackle().loop_mode, AudioStreamWAV.LOOP_FORWARD)
	var water := SfxSynth.water_fall()
	var jump := absi(water.data.decode_s16(0) - water.data.decode_s16(water.data.size() - 2))
	assert_lt(jump, 16000, "la fin rejoint le début")


func test_the_manor_is_alive() -> void:
	var building := autofree((load(BUILDING_SCENE) as PackedScene).instantiate()) as Node3D
	var count: Dictionary[int, int] = {}
	for node: Node in building.find_children("*", "LivingEffect", true, false):
		var kind := int((node as LivingEffect).kind)
		count[kind] = count.get(kind, 0) + 1
	assert_eq(count.get(LivingEffect.Kind.FIRE, 0), 2, "deux cheminées allumées")
	assert_gt(count.get(LivingEffect.Kind.CANDLES, 0), 1, "des bougies")
	assert_eq(count.get(LivingEffect.Kind.STEAM, 0), 1, "le fourneau fume")
	assert_gt(count.get(LivingEffect.Kind.MOTHS, 0), 3, "les lampadaires attirent les papillons")
	assert_eq(count.get(LivingEffect.Kind.FOUNTAIN, 0), 1, "la fontaine coule")


func test_candles_and_moths_wait_for_the_evening() -> void:
	assert_true(LivingEffect.is_lit(LivingEffect.Kind.FIRE, 60), "le feu brûle toute la journée")
	assert_false(LivingEffect.is_lit(LivingEffect.Kind.CANDLES, 300), "pas de bougie à 14h")
	assert_true(LivingEffect.is_lit(LivingEffect.Kind.CANDLES, 720), "à 21h, si")
	assert_false(LivingEffect.is_lit(LivingEffect.Kind.MOTHS, 300))
	assert_true(LivingEffect.is_lit(LivingEffect.Kind.MOTHS, 800))


func test_daylight_leaves_the_fire_alone() -> void:
	var root := Node3D.new()
	var fire := LivingEffect.new()
	fire.kind = LivingEffect.Kind.FIRE
	root.add_child(fire)
	add_child_autofree(root)
	var lights := root.find_children("*", "OmniLight3D", true, false)
	assert_eq(lights.size(), 1)
	assert_true(lights[0].is_in_group(LivingEffect.LIVING_LIGHTS), "DayLight ne la règle pas")


func test_the_title_watch_never_reaches_midnight() -> void:
	var rest := TitleBackdrop.minute_angle(30.0)
	assert_almost_eq(rest, TAU * 59.0 / 60.0, 0.0001)
	for step: int in 120:
		assert_lt(TitleBackdrop.minute_angle(60.0 + step * 0.05), TAU, "elle frémit sans jamais y arriver")


func test_a_taken_object_flies_to_the_pocket() -> void:
	var camera := Camera3D.new()
	add_child_autofree(camera)
	var visual := MeshInstance3D.new()
	visual.mesh = BoxMesh.new()
	visual.position = Vector3(0.0, 0.0, -2.0)
	add_child_autofree(visual)
	var copy := PickupFlight.play(visual, camera)
	assert_not_null(copy)
	assert_eq(copy.get_child_count(), 1, "une copie du dessin, rien d'autre")
	await wait_seconds(PickupFlight.FLIGHT_TIME + 0.2)
	assert_false(is_instance_valid(copy), "arrivée, elle disparaît")
	assert_null(PickupFlight.play(null, camera), "un objet sans dessin ne vole pas")


func test_letterbox_slides_in_and_out() -> void:
	var bars := Letterbox.new()
	add_child_autofree(bars)
	bars.set_shown(true)
	await wait_seconds(Letterbox.SLIDE_TIME + 0.1)
	assert_true(bars.visible)
	assert_almost_eq((bars.get_child(0) as ColorRect).position.y, 0.0, 0.5, "la bande du haut est entrée")
	bars.set_shown(false)
	await wait_seconds(Letterbox.SLIDE_TIME + 0.1)
	assert_false(bars.visible)
