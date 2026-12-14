extends GutTest
## La musique jouée dans le monde (étape 7.15) : orchestre, gramophone, TSF, jazz de la régie.

var _guard := GlobalStateGuard.new()


func before_each() -> void:
	_guard.capture()


func after_each() -> void:
	_guard.restore()


func test_the_playlist_position_follows_the_elapsed_time() -> void:
	var lengths := PackedFloat32Array([10.0, 20.0, 5.0])
	assert_eq(WorldMusic.locate(lengths, 0.0), Vector2(0, 0.0), "au début : le premier morceau")
	assert_eq(WorldMusic.locate(lengths, 12.0), Vector2(1, 2.0), "12 s : 2 s dans le deuxième")
	assert_eq(WorldMusic.locate(lengths, 31.0), Vector2(2, 1.0), "31 s : le troisième")
	assert_eq(WorldMusic.locate(lengths, 36.0), Vector2(0, 1.0), "la liste tourne en boucle")
	assert_eq(WorldMusic.locate(lengths, -5.0), Vector2(0, 0.0), "avant le début : le premier morceau")
	assert_eq(WorldMusic.locate(PackedFloat32Array(), 12.0), Vector2(0, 0.0), "sans morceau : rien")


func test_every_preset_has_its_recordings() -> void:
	for preset: StringName in WorldMusic.PRESETS:
		var tracks: Array = WorldMusic.PRESETS[preset]["tracks"]
		assert_gt(tracks.size(), 0, "%s a des morceaux" % preset)
		for track: String in tracks:
			var path := WorldMusic.MUSIC_DIR + track + ".ogg"
			assert_true(ResourceLoader.exists(path), "%s : le morceau %s existe" % [preset, path])
			var stream := load(path) as AudioStream
			assert_gt(stream.get_length() if stream != null else 0.0, 20.0, "%s dure plus de 20 s" % track)


func test_the_band_starts_with_hot_swing() -> void:
	var tracks: Array = WorldMusic.PRESETS[&"band"]["tracks"]
	assert_eq(String(tracks[0]), "band_hot_swing", "quand l'orchestre commence, on reconnaît l'heure")
	assert_eq(WorldMusic.PRESETS[&"band"]["follow"], &"pianist")


func test_the_gramophone_plays_in_the_afternoon_only() -> void:
	var music := _make(&"gramophone")
	assert_eq(music.compute_session_start(400.0), 330.0, "à 15h40, la séance a commencé à 14h30")
	assert_eq(music.compute_session_start(200.0), -1.0, "le matin : silence")
	assert_eq(music.compute_session_start(700.0), -1.0, "le soir : silence (l'orchestre a pris le relais)")
	assert_eq(music.get_track_count(), 3)


func test_the_broadcast_jazz_needs_the_stolen_disc() -> void:
	var music := _make(&"broadcast_jazz")
	assert_eq(music.compute_session_start(905.0), -1.0, "sans l'échange du disque : pas de jazz")
	WorldState.set_flag(&"event.jeannot_reconnects.done", true, 903)
	assert_eq(music.compute_session_start(905.0), 903.0, "le jazz part quand Jeannot rebranche le micro")
	assert_eq(music.compute_session_start(500.0), -1.0, "hors de sa plage : silence")


func test_the_manor_has_its_music_sources() -> void:
	var building := (load("res://world/manor/building.tscn") as PackedScene).instantiate()
	var presets: Array[StringName] = []
	for node: Node in building.find_children("*", "Node3D", true, false):
		if node is WorldMusic:
			presets.append((node as WorldMusic).preset)
	for wanted: StringName in [&"gramophone", &"radio_set", &"broadcast_jazz"]:
		assert_true(presets.has(wanted), "le manoir a sa musique « %s »" % wanted)
	building.free()


func _make(preset: StringName) -> WorldMusic:
	var music := WorldMusic.new()
	music.preset = preset
	add_child_autofree(music)
	return music
