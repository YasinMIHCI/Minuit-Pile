extends GutTest
## Étape 7.12, le vrai manoir : les modèles Art déco des meubles et des objets-indices
## (tools/blender/make_props.py), les places assises des personnages, les moulures, les rideaux
## et les luminaires.

const BUILDING_SCENE: String = "res://world/manor/building.tscn"
const CREDITS: String = "res://assets/CREDITS.csv"

## Tous les modèles fabriqués par tools/blender/make_props.py.
const MODELS: Array[String] = [
	"chair_dining", "chair_armchair", "chair_simple", "sofa_deco", "bench_park", "bench_wood", "piano_grand",
	"lectern", "radio_desk", "gramophone", "radio_set", "music_stand", "drum_kit", "coat_rack", "phone_table",
	"stove", "safe", "bathtub", "boiler", "dressing_table", "folding_screen", "darkroom_tanks", "billiard",
	"fireplace", "palm", "sundial", "croquet_hoop", "croquet_stand", "rose_arch", "rake", "fountain", "gazebo", "gate_pillar", "lamp_post", "telephone_pole",
	"car_black", "car_black_plain", "car_wine", "car_blue", "van",
	"light_chandelier", "light_pendant", "light_enamel", "light_floor_lamp", "light_desk_lamp",
	"revolver", "hatbox_console", "tome", "record_sleeve", "key_board", "key_iron", "key_brass", "sketch_tools",
	"vial", "suitcase", "disc_case", "ashes_tray", "old_plan", "secretaire", "satchel_ledger", "deputy_jacket",
	"dynamite_charge", "detonator_box",
]

## Les spots où un personnage s'assoit : chacun a sa place (chaise, banc, canapé, tabouret).
const SEATED_SPOTS: Array[String] = [
	"salon.canape", "salon.canape_2", "salon.fauteuil_1", "salon.fauteuil_2", "salon.piano",
	"salle_a_manger.table_bout", "salle_a_manger.table_bout_2", "salle_a_manger.table_1", "salle_a_manger.table_2",
	"salle_a_manger.table_3", "salle_a_manger.table_4", "salle_a_manger.table_5", "salle_a_manger.table_6",
	"salle_a_manger.table_7", "salle_a_manger.table_8", "salle_a_manger.table_9", "salle_a_manger.table_10",
	"office.table", "office.table_2", "office.table_3", "office.table_4",
	"cuisine.table", "cuisine.table_2", "cuisine.table_3", "cuisine.table_4", "cuisine.table_5", "cuisine.table_6",
	"cuisine.banc_1", "cuisine.banc_2", "jardin.banc", "jardin.banc_2", "serre.banc", "serre.banc_2",
	"bureau.bureau", "bureau.visiteur", "salle_de_bal.estrade_pianiste",
]

var _guard := GlobalStateGuard.new()


func before_each() -> void:
	_guard.capture()


func after_each() -> void:
	_guard.restore()


func test_every_prop_model_exists_and_is_credited() -> void:
	var credits := FileAccess.get_file_as_string(CREDITS)
	for model_id: String in MODELS:
		var path := BlockProps.MODEL_PATH % [model_id, model_id]
		assert_true(ResourceLoader.exists(path), "modèle " + path)
		assert_true(credits.contains(path.trim_prefix("res://")), "crédit de " + model_id)


func test_furniture_uses_the_models_and_keeps_blocks_as_fallback() -> void:
	var builder := ManorBuilder.new()
	var chair := BlockProps.make(builder, "chair", {"model": "armchair"})
	assert_not_null(chair.get_node_or_null("Visual/ChairArmchair"), "le fauteuil de table")
	assert_true(chair.get_node_or_null("Seat") is NpcSeat, "une place assise")
	chair.free()
	var car := BlockProps.make(builder, "car", {"mat": "wall_dining"})
	assert_not_null(car.get_node_or_null("Visual/CarWine"), "la berline bordeaux")
	car.free()
	var bench := BlockProps.make(builder, "bench", {"model": "wood"})
	assert_not_null(bench.get_node_or_null("Visual/BenchWood"), "le banc de cuisine")
	assert_eq(bench.get_children().filter(func(child: Node) -> bool: return child is NpcSeat).size(), 2, "deux places sur un banc")
	bench.free()
	# Sans modèle, rien n'est posé (le meuble garde ses blocs).
	var visual := Node3D.new()
	assert_null(BlockProps.model(visual, "pas_de_modele"), "modèle absent")
	assert_eq(visual.get_child_count(), 0)
	visual.free()


func test_clues_use_their_models_but_keep_their_names() -> void:
	var builder := ManorBuilder.new()
	var keys := StoryProps.make(builder, "key_board", {})
	assert_not_null(keys.get_node_or_null("Board/KeyBoard"), "le tableau des clés")
	assert_not_null(keys.get_node_or_null("CellarKeyMesh/KeyIron"), "la clé de la cave")
	assert_not_null(keys.get_node_or_null("LogeKeyMesh/KeyBrass"), "la clé de la loge")
	keys.free()
	var clue := StoryProps.make(builder, "clue", {"model": "detonator_box", "look": [["Box", [0, 0.06, 0], [0.4, 0.12, 0.22], "iron"]]})
	assert_not_null(clue.get_node_or_null("Look/DetonatorBox"), "le modèle remplace les blocs")
	assert_null(clue.get_node_or_null("Look/Box"), "plus de bloc")
	clue.free()


func test_seated_spots_each_have_their_own_seat() -> void:
	var building := (load(BUILDING_SCENE) as PackedScene).instantiate()
	add_child_autofree(building)
	var plan := ManorPlan.get_plan()
	var floors: Dictionary[String, float] = {}
	for place: Dictionary in (plan["rooms"] as Array) + (plan["zones"] as Array):
		floors[String(place["id"])] = float(place.get("floor", 0.0))
	var taken: Dictionary[NpcSeat, String] = {}
	var found := 0
	for spot: Dictionary in plan["spots"]:
		var spot_id := String(spot["id"])
		if not SEATED_SPOTS.has(spot_id):
			continue
		found += 1
		var y := float(spot["y"]) if spot.has("y") else float(floors.get(spot_id.get_slice(".", 0), 0.0))
		var seat := NpcSeat.find_near(get_tree(), Vector3(float(spot["at"][0]), y, float(spot["at"][1])))
		assert_not_null(seat, "une place près de " + spot_id)
		if seat != null:
			assert_false(taken.has(seat), "%s et %s n'ont pas la même place" % [spot_id, taken.get(seat, "")])
			taken[seat] = spot_id
	assert_eq(found, SEATED_SPOTS.size(), "tous les spots assis existent")


func test_rooms_are_dressed_and_lit() -> void:
	var building := (load(BUILDING_SCENE) as PackedScene).instantiate()
	add_child_autofree(building)
	# Les moulures et les rideaux, fusionnés par matière.
	assert_not_null(building.get_node_or_null("Salon/TrimsMolding"), "corniche du salon")
	assert_not_null(building.get_node_or_null("Salon/TrimsWoodDark"), "plinthes et cimaise du salon")
	assert_not_null(building.get_node_or_null("Salon/TrimsCurtainGreen"), "rideaux verts du salon")
	assert_not_null(building.get_node_or_null("SalleAManger/TrimsCurtainGold"), "rideaux dorés de la salle à manger")
	# La cave reste nue.
	assert_null(building.get_node_or_null("Cave/TrimsMolding"), "pas de corniche à la cave")
	assert_null(building.get_node_or_null("Cave/TrimsWoodDark"), "pas de plinthe à la cave")
	# Les luminaires, sans ombre (leur ampoule est dedans).
	var chandelier := building.get_node_or_null("SalleAManger/Lights/Chandelier") as Node3D
	assert_not_null(chandelier, "le lustre de la salle à manger")
	assert_not_null(building.get_node_or_null("Salon/Lights/FloorLamp"), "le lampadaire du salon")
	assert_not_null(building.get_node_or_null("Bureau/Lights/DeskLamp"), "la lampe de banquier du bureau")
	if chandelier != null:
		for mesh: Node in chandelier.find_children("*", "MeshInstance3D", true, false):
			assert_eq((mesh as MeshInstance3D).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "un lustre ne fait pas d'ombre")
