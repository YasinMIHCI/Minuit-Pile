extends GutTest
## Les bruitages enregistrés (étape 7.14) : pas selon le sol, portes, serrures, objets, verres.

const DOOR_SCENE: String = "res://world/props/door.tscn"

var _guard := GlobalStateGuard.new()


func before_each() -> void:
	_guard.capture()
	WorldState.reset()


func after_each() -> void:
	WorldState.reset()
	_guard.restore()


func test_every_sound_set_has_its_recordings() -> void:
	for set_name: StringName in Sfx.SETS:
		var count: int = Sfx.SETS[set_name]
		assert_gt(count, 0, "%s a des variantes" % set_name)
		for index: int in count:
			var path := Sfx.path_of(set_name, index)
			assert_true(ResourceLoader.exists(path), "le son existe : " + path)
			assert_not_null(load(path) as AudioStream, "c'est un son : " + path)
	assert_null(Sfx.pick(&"no_such_sound"), "un jeu inconnu ne joue rien")


func test_every_floor_of_the_manor_has_its_footsteps() -> void:
	var materials: Array[String] = ["parquet", "grass"]
	for data: Dictionary in ManorPlan.get_plan()["rooms"]:
		materials.append(String(data.get("floor_mat", "parquet")))
	for surface: Dictionary in ManorPlan.get_plan()["surfaces"]:
		materials.append(String(surface["mat"]))
	for material: String in materials:
		assert_true(Sfx.STEP_SETS.has(material), "le sol « %s » a son bruit de pas" % material)
		assert_true(Sfx.SETS.has(Sfx.step_set(material)), "son jeu de pas existe : " + material)


func test_the_floor_under_the_feet() -> void:
	var ground := ManorPlan.GROUND + 0.05
	assert_eq(ManorPlan.floor_at(Vector3(0.0, 0.05, -2.0)), "floor_marble", "le hall est en marbre")
	assert_eq(ManorPlan.floor_at(Vector3(12.0, 0.05, -2.0)), "parquet", "le salon est en parquet")
	assert_eq(ManorPlan.floor_at(Vector3(0.0, ground, 24.0)), "gravel", "l'allée de la cour est en gravier")
	assert_eq(ManorPlan.floor_at(Vector3(-20.0, ground, 30.0)), "grass", "la pelouse")
	assert_eq(ManorPlan.floor_at(Vector3(0.0, 0.05, -23.0)), "stone", "la terrasse est en pierre")
	assert_eq(Sfx.step_set("floor_marble"), &"step_stone", "sur le marbre, des pas sur la pierre")
	assert_eq(Sfx.step_set("inconnu"), &"step_wood", "un sol inconnu : le parquet")


func test_a_sound_plays_in_the_world_on_the_effects_bus() -> void:
	var anchor := Node3D.new()
	add_child_autofree(anchor)
	var player := Sfx.play_at(anchor, &"glass_clink", Vector3(1.0, 2.0, 3.0), -6.0)
	assert_not_null(player, "le son est joué")
	assert_eq(player.bus, AudioBuses.EFFECTS, "sur le bus des bruitages")
	assert_almost_eq(player.global_position, Vector3(1.0, 2.0, 3.0), Vector3.ONE * 0.001, "à l'endroit voulu")
	assert_true(player.playing, "il joue")
	player.queue_free()


func test_doors_make_noise() -> void:
	var door := (load(DOOR_SCENE) as PackedScene).instantiate() as Door
	door.door_id = &"test_sfx_door"
	door.starts_locked = true
	add_child_autofree(door)
	var host := get_tree().current_scene if get_tree().current_scene != null else door
	var before := _count_sounds(host, "Sfx_door_locked")
	door._on_interacted(null)
	assert_eq(_count_sounds(host, "Sfx_door_locked"), before + 1, "la poignée d'une porte verrouillée résiste")
	WorldState.set_flag(door.get_locked_flag(), false)
	WorldState.set_flag(door.get_open_flag(), true)
	var opened := _count_sounds(host, "Sfx_door_open")
	door._physics_process(0.05)
	assert_eq(_count_sounds(host, "Sfx_door_open"), opened + 1, "la porte s'ouvre avec un bruit")


func _count_sounds(host: Node, prefix: String) -> int:
	var count := 0
	for child: Node in host.get_children():
		if String(child.name).begins_with(prefix):
			count += 1
	return count
