extends GutTest
## Étape 8.7 quater : le parc (GardenPlan, GardenBuilder, GardenPlants) et le ciel dessiné.

const BUILDING: String = "res://world/manor/building.tscn"
const GARDEN: String = "res://world/manor/garden.scn"
const MASK: String = "res://world/manor/ground_mask.res"

var _guard := GlobalStateGuard.new()


func before_each() -> void:
	_guard.capture()


func after_each() -> void:
	_guard.restore()


func _garden() -> Array[GardenPlants]:
	var garden := (load(GARDEN) as PackedScene).instantiate() as Node3D
	add_child_autofree(garden)
	var result: Array[GardenPlants] = []
	for node: Node in garden.get_children():
		result.append(node as GardenPlants)
	return result


func test_the_park_is_full_of_plants() -> void:
	var counts: Dictionary[String, int] = {}
	for plants: GardenPlants in _garden():
		assert_not_null(plants.multimesh, "%s a sa forme" % plants.name)
		assert_eq(plants.buffer.size() % GardenPlants.FLOATS_PER_PLANT, 0)
		counts[plants.plant_id] = int(counts.get(plants.plant_id, 0)) + plants.get_count()
	for plant_id: String in GardenBuilder.KINDS:
		assert_gt(int(counts.get(plant_id, 0)), 0, plant_id + " pousse quelque part")
	assert_gt(counts["grass_tuft"], 5000, "de l'herbe")
	assert_gt(counts["tree_oak"] + counts["tree_linden"] + counts["tree_birch"] + counts["tree_pine"], 60, "des arbres")
	assert_gt(counts["flower_mum"] + counts["flower_aster"], 500, "des fleurs")


func test_every_plant_model_is_credited() -> void:
	var credits := FileAccess.get_file_as_string("res://assets/CREDITS.csv")
	for plant_id: String in GardenBuilder.KINDS:
		var path := GardenPlants.MODEL_PATH % [plant_id, plant_id]
		assert_true(ResourceLoader.exists(path), path)
		assert_true(credits.contains(path.trim_prefix("res://")), "crédit de " + plant_id)


## Aux qualités basses : moins d'herbe, vue moins loin ; les arbres restent.
func test_low_quality_draws_fewer_plants() -> void:
	var minimal := GraphicsQuality.get_level(GraphicsQuality.MINIMAL)
	var high := GraphicsQuality.get_level(GraphicsQuality.HIGH)
	for plants: GardenPlants in _garden():
		plants.apply_quality(minimal)
		if plants.filler and plants.get_count() > 10:
			assert_lt(plants.multimesh.visible_instance_count, plants.get_count(), "%s : allégé" % plants.name)
		if plants.plant_id.begins_with("tree_"):
			assert_eq(plants.multimesh.visible_instance_count, -1, "tous les arbres")
			assert_eq(plants.visibility_range_end, 0.0, "les arbres se voient de loin")
		plants.apply_quality(high)
		if plants.filler:
			assert_eq(plants.multimesh.visible_instance_count, plants.get_count(), "%s : tout en haute" % plants.name)


## Rien ne pousse dans la maison, sur les allées ni sur les pieds des personnages.
func test_nothing_grows_where_people_walk() -> void:
	var spots: Array[Vector2] = []
	for spot: Dictionary in ManorPlan.get_plan()["spots"]:
		if String(spot["id"]).get_slice(".", 0) in ["cour", "jardin", "avenue"]:
			spots.append(Vector2(spot["at"][0], spot["at"][1]))
	var flat: Array[String] = ["leaf_scatter", "grass_tuft", "creeper", "hedge_sprig", "climbing_roses", "fern", "grass_tall"]
	for plants: GardenPlants in _garden():
		for i: int in plants.get_count():
			var from := i * GardenPlants.FLOATS_PER_PLANT
			var at := Vector3(plants.buffer[from + 3], plants.buffer[from + 7], plants.buffer[from + 11])
			if plants.plant_id == "grass_tuft":
				# Le bord du gravier est irrégulier : quelques touffes le débordent d'une main.
				for surface: Dictionary in GardenPlan.surfaces():
					if GardenPlan.inside(surface, Vector2(at.x, at.z)) > 0.4:
						fail_test("de l'herbe sur l'allée en %s" % at)
				continue
			if not flat.has(plants.plant_id):
				assert_eq(ManorPlan.room_at(at + Vector3.UP * 0.7), "", "%s dans une pièce (%s)" % [plants.plant_id, at])
				for spot: Vector2 in spots:
					if spot.distance_to(Vector2(at.x, at.z)) < 0.6:
						fail_test("%s sur un spot (%s)" % [plants.plant_id, spot])


## Un tronc et une bordure de buis arrêtent le joueur ; les allées restent libres.
func test_trees_and_box_edges_are_solid_and_paths_are_clear() -> void:
	var building := (load(BUILDING) as PackedScene).instantiate() as Node3D
	add_child_autofree(building)
	await wait_physics_frames(2)
	var space := building.get_world_3d().direct_space_state
	for tree: Array in GardenPlan.trees():
		assert_ne(_obstacle(space, Vector2(tree[1], tree[2])), "", "le tronc de %s est solide" % [tree])
	for surface: Dictionary in GardenPlan.surfaces():
		if not surface.has("line"):
			continue
		for point: Vector2 in GardenPlan.curve(surface):
			assert_eq(_obstacle(space, point), "", "allée libre en %s" % point)


## Le nom de ce qui empêche de se tenir là (vide : rien).
func _obstacle(space: PhysicsDirectSpaceState3D, at: Vector2) -> String:
	var query := PhysicsShapeQueryParameters3D.new()
	var body := CapsuleShape3D.new()
	body.radius = 0.3
	body.height = 1.6
	query.shape = body
	query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, ManorPlan.GROUND + 0.9, at.y))
	query.collision_mask = 1
	var hits := space.intersect_shape(query, 1)
	return "" if hits.is_empty() else str((hits[0]["collider"] as Node).get_path()).right(60)


## L'image du sol et le bruit des pas disent la même chose.
func test_the_ground_picture_matches_the_plan() -> void:
	var image := (load(MASK) as Texture2D).get_image()
	var ground: Array = (ManorPlan.get_plan()["ground"] as Dictionary)["rect"]
	var size := Vector2(float(ground[2]) - float(ground[0]), float(ground[3]) - float(ground[1]))
	for place: Array in [[0.0, 24.0, true], [-20.0, 32.5, false], [-20.0, -43.2, true], [0.0, 90.0, true], [9.0, -50.0, true], [20.0, -70.0, false], [-34.5, -12.0, true]]:
		var uv := (Vector2(place[0], place[1]) - Vector2(float(ground[0]), float(ground[1]))) / size
		var pixel := image.get_pixelv(Vector2i(uv * Vector2(image.get_size())))
		assert_eq(pixel.r > 0.5, bool(place[2]), "gravier en %s" % [place])
		assert_eq(ManorPlan.floor_at(Vector3(place[0], ManorPlan.GROUND + 0.05, place[1])) != "grass", bool(place[2]), "bruit des pas en %s" % [place])


func test_distances_to_the_shapes() -> void:
	assert_almost_eq(GardenPlan.inside({"rect": [0, 0, 4, 2]}, Vector2(2, 1)), 1.0, 0.001)
	assert_almost_eq(GardenPlan.inside({"rect": [0, 0, 4, 2]}, Vector2(7, 6)), -5.0, 0.001)
	assert_almost_eq(GardenPlan.inside({"disc": [0, 0, 3]}, Vector2(1, 0)), 2.0, 0.001)
	assert_almost_eq(GardenPlan.inside({"line": [[0, 0], [10, 0]], "width": 2.0}, Vector2(5, 3)), -2.0, 0.001)
	assert_almost_eq(GardenPlan.inside({"arc": [0, 0, 2, 4, -90, 90]}, Vector2(3, 0)), 1.0, 0.001)
	assert_lt(GardenPlan.inside({"arc": [0, 0, 2, 4, -90, 90]}, Vector2(-3, 0)), 0.0)


## Les étoiles seulement la nuit ; le ciel suit la lumière du jour.
func test_the_sky_follows_the_hour() -> void:
	var dome := SkyDome.new()
	add_child_autofree(dome)
	var material := dome.material_override as ShaderMaterial
	dome.apply(DayLight.sample(240.0), Vector3.UP)
	assert_eq(float(material.get_shader_parameter(&"stars")), 0.0, "pas d'étoile à 13h")
	var noon: Color = material.get_shader_parameter(&"cloud_light")
	dome.apply(DayLight.sample(840.0), Vector3.UP)
	assert_eq(float(material.get_shader_parameter(&"stars")), 1.0, "un ciel étoilé à 23h")
	var night: Color = material.get_shader_parameter(&"cloud_light")
	assert_gt(noon.get_luminance(), night.get_luminance() + 0.4, "des nuages sombres la nuit")
