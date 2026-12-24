extends GutTest
## Le décor de l'étape 8.7 : objets posés, radiateurs et appliques automatiques, façade.

const BUILDING: String = "res://world/manor/building.tscn"
const OBJECTS: Array[String] = ["light_wall_sconce", "radiator_cast_iron", "light_table_lamp", "vase_flowers_tall",
	"vase_flowers_small", "plant_fern_stand", "mirror_deco", "console_deco", "chair_side", "book_stack"]
## Le lot 2 : combien de fois chaque modèle est posé, au moins.
const LOT_2: Dictionary[String, int] = {"bust_ancestor": 4, "bust_lady": 2, "statue_deco_bronze": 3, "pedestal_marble": 9,
	"hall_bench": 2, "umbrella_stand": 1, "pilaster_deco": 30, "display_cabinet": 2, "card_table": 1, "cocktail_table": 7,
	"chair_ballroom": 18, "champagne_buffet": 1, "mirror_tall": 4, "bandstand_sunburst": 1, "sideboard_deco": 2,
	"candelabra": 4, "table_setting": 12, "serving_trolley": 2}
## Le lot 3 : le bureau, le fumoir et la bibliothèque.
const LOT_3: Dictionary[String, int] = {"bar_cart": 1, "humidor_cabinet": 1, "cue_rack": 1, "antlers_trophy": 3,
	"ashtray_stand": 4, "library_ladder": 1, "globe_stand": 2, "map_cabinet": 1, "desk_minister": 1, "filing_cabinet": 2}
## Le lot 4 : les chambres et les salles de bains.
const LOT_4: Dictionary[String, int] = {"bed_double": 6, "bed_single": 3, "nightstand": 14, "wardrobe": 9,
	"chest_drawers": 8, "writing_desk": 5, "armchair_bergere": 8, "trunk_travel": 6, "washbasin": 2, "toilet_1930": 2,
	"towel_rail": 2}
## Le lot 5 : l'office, la cuisine, la cave, la chambre noire et la régie.
const LOT_5: Dictionary[String, int] = {"bell_board": 1, "dresser_kitchen": 1, "copper_pans": 2, "kitchen_table": 1,
	"sink_stone": 1, "icebox": 1, "shelves_pantry": 3, "crate_vegetables": 4, "wine_barrel": 6, "photo_enlarger": 1,
	"light_safelight": 1, "equipment_rack": 2, "microphone_1930": 2}
## Le lot 6 : la serre, la terrasse, le jardin, la cour et le garage.
const LOT_6: Dictionary[String, int] = {"plant_table": 2, "wicker_armchair": 3, "wicker_table": 1, "citrus_planter": 6,
	"orchid_pot": 6, "garden_urn": 6, "garden_statue": 3, "balustrade": 20, "topiary_cone": 8, "bistro_set": 2,
	"wheelbarrow": 1, "workbench_garage": 1, "jerrycan": 4, "tire_stack": 2}
const PIECES: Array[String] = ["window", "doorway", "entrance", "cornice", "band", "plinth", "pilaster", "corner",
	"pediment", "tower_roof", "roof", "roof_lining"]

var _building: Node3D


func before_all() -> void:
	_building = (load(BUILDING) as PackedScene).instantiate() as Node3D
	add_child(_building)


func after_all() -> void:
	_building.free()


## Les places d'un modèle dans le manoir : un nœud par exemplaire, ou un ModelCopies par pièce.
func _places(model_id: String) -> Array[Vector3]:
	var result: Array[Vector3] = []
	var path := "res://assets/models/props/%s/%s.glb" % [model_id, model_id]
	for node: Node in _building.find_children("*", "Node3D", true, false):
		var copies := node as ModelCopies
		if copies != null and copies.model_id == model_id:
			for place: Transform3D in copies.places:
				result.append(copies.global_transform * place.origin)
		elif node.scene_file_path == path:
			result.append((node as Node3D).global_position)
	return result


func _count(model_id: String) -> int:
	return _places(model_id).size()


func test_every_new_object_is_in_the_manor() -> void:
	for model_id: String in OBJECTS:
		assert_gt(_count(model_id), 1, "%s est posé dans le manoir" % model_id)


func test_second_batch_is_in_the_manor() -> void:
	for model_id: String in LOT_2:
		assert_gte(_count(model_id), LOT_2[model_id], "%s est posé dans le manoir" % model_id)


func test_next_batches_are_in_the_manor() -> void:
	for batch: Dictionary[String, int] in [LOT_3, LOT_4, LOT_5, LOT_6]:
		for model_id: String in batch:
			assert_gte(_count(model_id), batch[model_id], "%s est posé dans le manoir" % model_id)


## La balustrade ferme la terrasse, mais laisse libre le passage vers le jardin.
func test_the_terrace_balustrade_leaves_the_stairs_open() -> void:
	for place: Vector3 in _places("balustrade"):
		assert_false(absf(place.x) < 3.0 and place.z < -25.0, "rien devant les marches (%.1f, %.1f)" % [place.x, place.z])


func test_every_diner_has_a_place_setting() -> void:
	var settings := _places("table_setting")
	for spot: Dictionary in ManorPlan.get_plan()["spots"]:
		if not String(spot["id"]).begins_with("salle_a_manger.table_"):
			continue
		var at := Vector2(float(spot["at"][0]), float(spot["at"][1]))
		assert_true(settings.any(func(place: Vector3) -> bool: return Vector2(place.x, place.z).distance_to(at) < 1.0),
				"un couvert devant %s" % spot["id"])


func test_painted_models_have_discreet_ink_lines() -> void:
	var scene := (load("res://assets/models/props/bust_lady/bust_lady.glb") as PackedScene).instantiate()
	var mesh := (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	assert_true(bool((mesh.surface_get_material(0) as ShaderMaterial).get_shader_parameter(&"soft_lines")))
	scene.free()


func test_repeated_models_share_one_draw() -> void:
	for node: Node in _building.find_children("*", "MultiMeshInstance3D", true, false):
		if node is ModelCopies:
			assert_not_null((node as ModelCopies).multimesh, "%s a trouvé sa forme" % node.name)
	assert_eq(_building.find_children("TableSettingCopies*", "", true, false).size(), 1, "les douze couverts d'un seul coup")


func test_radiators_and_sconces_place_themselves() -> void:
	assert_between(_count("radiator_cast_iron"), 15, 40, "un radiateur sous les fenêtres des pièces habillées")
	assert_between(_count("light_wall_sconce"), 40, 110, "des appliques, mais pas trop")


func test_facade_pieces_exist_and_are_placed() -> void:
	var used: Dictionary[String, int] = {}
	for node: Node in _building.get_node("Facade").get_children():
		var pieces := node as FacadePieces
		assert_not_null(pieces.multimesh, "%s a trouvé sa forme" % pieces.name)
		used[pieces.piece] = used.get(pieces.piece, 0) + pieces.places.size()
	for piece: String in PIECES:
		assert_not_null(FacadePieces.mesh_of(piece), "le morceau %s existe" % piece)
		assert_gt(used.get(piece, 0), 0, "le morceau %s est posé" % piece)
	assert_eq(used["entrance"], 1, "une seule grande entrée")
	assert_eq(used["roof"], 1, "un seul grand toit")


func test_every_facade_window_has_its_surround() -> void:
	var places: Array[Vector3] = []
	for node: Node in _building.get_node("Facade").get_children():
		if (node as FacadePieces).piece == "window":
			for place: Transform3D in (node as FacadePieces).places:
				places.append(place.origin)
	for opening: Dictionary in ManorPlan.get_plan()["openings"]:
		if String(opening["kind"]) != "window" or String((opening["rooms"] as Array)[0]) == "serre":
			continue
		var at := Vector2(float(opening["at"][0]), float(opening["at"][1]))
		assert_true(places.any(func(place: Vector3) -> bool: return Vector2(place.x, place.z).distance_to(at) < 0.25),
				"la fenêtre de %s en %s a son encadrement" % [opening["rooms"][0], at])


func test_roof_covers_the_main_building() -> void:
	var box := FacadePieces.mesh_of("roof").get_aabb()
	var block: Array = ManorPlan.get_plan()["facade"]["blocks"][0]["rect"]
	assert_lt(box.position.x, float(block[0]), "le toit couvre l'ouest")
	assert_lt(box.position.z, float(block[1]), "le toit couvre le nord")
	assert_gt(box.end.x, float(block[2]), "le toit couvre l'est")
	assert_gt(box.end.z, float(block[3]), "le toit couvre le sud")
	assert_gt(box.position.y, 9.0, "le toit est au-dessus du plafond du hall")


func test_facade_shape_is_not_copied_into_the_scene() -> void:
	assert_lt(FileAccess.get_file_as_bytes(BUILDING).size(), 5_000_000, "building.tscn reste léger")


## Les encadrements de la façade ne sont pas creux du côté de l'ouverture : depuis le seuil, on ne voit
## pas à travers (les lanternes de l'entrée semblaient flotter en l'air).
func test_facade_surrounds_are_closed_towards_the_opening() -> void:
	for piece: String in ["window", "doorway", "entrance"]:
		var faces := FacadePieces.mesh_of(piece).get_faces()
		for side: float in [-1.0, 1.0]:
			var area := 0.0
			for i: int in range(0, faces.size(), 3):
				# Godot : les faces visibles tournent dans le sens des aiguilles d'une montre.
				var normal := (faces[i + 2] - faces[i]).cross(faces[i + 1] - faces[i])
				var middle := (faces[i] + faces[i + 1] + faces[i + 2]) / 3.0
				if middle.x * side > 0.5 and normal.normalized().x * side < -0.95:
					area += normal.length() * 0.5
			assert_gt(area, 0.3, "%s : le côté %s est fermé (%.2f m²)" % [piece, "gauche" if side < 0.0 else "droit", area])
