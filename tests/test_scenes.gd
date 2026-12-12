extends GutTest
## Toutes les scènes et tous les scripts du projet se chargent sans erreur,
## et les pièces contiennent bien leurs spots.

const SKIPPED_DIRS: PackedStringArray = ["res://addons", "res://.godot", "res://tests"]

var _guard := GlobalStateGuard.new()


func before_each() -> void:
	_guard.capture()


func after_each() -> void:
	_guard.restore()


func test_every_script_loads() -> void:
	var scripts := _list_files("res://", "gd")
	assert_gt(scripts.size(), 15)
	for path: String in scripts:
		var script := load(path) as Script
		assert_not_null(script, "script chargé : " + path)


func test_every_scene_instantiates() -> void:
	var scenes := _list_files("res://", "tscn")
	assert_gt(scenes.size(), 10)
	for path: String in scenes:
		var packed := load(path) as PackedScene
		assert_not_null(packed, "scène chargée : " + path)
		if packed == null:
			continue
		var node := packed.instantiate()
		assert_not_null(node, "scène instanciée : " + path)
		if node != null:
			node.free()


func test_main_scene_is_the_manor() -> void:
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), "res://world/manor/manor.tscn")


func test_hall_and_salon_spots() -> void:
	var hall := (load("res://world/test_manor/rooms/hall.tscn") as PackedScene).instantiate() as Node3D
	var salon := (load("res://world/test_manor/rooms/salon.tscn") as PackedScene).instantiate() as Node3D
	add_child_autofree(hall)
	add_child_autofree(salon)
	salon.position = Vector3(11.4, 0.0, 0.0)
	await wait_process_frames(2)
	var ids := Spot.get_all_ids(get_tree())
	for expected: String in ["hall.entree", "hall.horloge", "hall.accueil", "hall.palier", "hall.console", "hall.salle_a_manger",
			"hall.escalier", "hall.fenetre_gauche", "hall.fenetre_droite",
			"salon.centre", "salon.fauteuil_1", "salon.fauteuil_2", "salon.fenetre", "salon.cheminee", "salon.canape"]:
		assert_has(ids, expected)
	# « salon » tout court trouve un spot du salon.
	var room_spot := Spot.find_in_tree(get_tree(), "salon")
	assert_not_null(room_spot)
	if room_spot != null:
		assert_true(String(room_spot.spot_id).begins_with("salon."))
	assert_eq(Spot.find_in_tree(get_tree(), "salon.fauteuil_2").spot_id, &"salon.fauteuil_2")
	assert_null(Spot.find_in_tree(get_tree(), "grenier"))
	assert_null(Spot.find_in_tree(get_tree(), "sal"), "pas de correspondance partielle d'un nom")


func test_salon_has_two_seats_and_the_invitation() -> void:
	var salon := (load("res://world/test_manor/rooms/salon.tscn") as PackedScene).instantiate() as Node3D
	add_child_autofree(salon)
	var seats := salon.find_children("*", "Seat", true, false)
	assert_eq(seats.size(), 2, "deux fauteuils où s'asseoir")
	var examinables := salon.find_children("*", "Examinable", true, false)
	var memory_ids: Array[StringName] = []
	for node: Node in examinables:
		memory_ids.append((node as Examinable).memory_id)
	assert_has(memory_ids, &"test_invitation")


func _list_files(dir_path: String, extension: String) -> PackedStringArray:
	var result := PackedStringArray()
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return result
	for sub: String in dir.get_directories():
		var sub_path := dir_path.path_join(sub)
		if SKIPPED_DIRS.has(sub_path) or sub.begins_with("."):
			continue
		result.append_array(_list_files(sub_path, extension))
	for file_name: String in dir.get_files():
		if file_name.get_extension() == extension:
			result.append(dir_path.path_join(file_name))
	return result


func test_manor_nodes_have_real_names() -> void:
	# Deux enfants du même nom : Godot renomme le second « @Area3D@19 », et plus rien ne le
	# retrouve par son nom (la commande « use », les parcours de test). Le plan doit l'éviter.
	var text := FileAccess.get_file_as_string("res://world/manor/building.tscn")
	var regex := RegEx.create_from_string("node name=\"(@[^\"]+)\"[^\\n]*parent=\"([^\"]+)\"")
	for found: RegExMatch in regex.search_all(text):
		fail_test("nœud sans vrai nom : %s/%s" % [found.get_string(2), found.get_string(1)])
	assert_true(true)
