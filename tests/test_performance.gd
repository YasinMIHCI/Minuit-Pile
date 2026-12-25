extends GutTest
## La grosse mise à jour d'optimisation : qualité de l'image (GraphicsQuality), manoir fusionné
## avec occulteurs, personnages figés hors de la vue, portes et conversations moins souvent.

const BUILDING_SCENE: String = "res://world/manor/building.tscn"
## Avant la fusion, le manoir comptait 1940 maillages (plus ceux des modèles) ; on doit rester bien en dessous.
const MAX_BUILDING_MESHES: int = 1200


func after_each() -> void:
	# Remet la fenêtre comme le veulent les réglages (un test change la qualité).
	GraphicsQuality.apply(get_tree(), Settings.quality)


func test_quality_levels_go_from_light_to_heavy() -> void:
	assert_eq(GraphicsQuality.LEVELS.size(), 4, "minimale, basse, moyenne, haute")
	for level: int in range(GraphicsQuality.MINIMAL, GraphicsQuality.HIGH):
		var lighter := GraphicsQuality.get_level(level)
		var heavier := GraphicsQuality.get_level(level + 1)
		assert_lt(float(lighter["scale"]), float(heavier["scale"]), "la résolution monte")
		assert_lt(float(lighter["detail_range"]), float(heavier["detail_range"]), "on voit les objets plus loin")
		assert_lt(float(lighter["shadow_distance"]), float(heavier["shadow_distance"]), "les ombres portent plus loin")
	assert_eq(GraphicsQuality.get_level(-3), GraphicsQuality.get_level(GraphicsQuality.MINIMAL), "borné en bas")
	assert_eq(GraphicsQuality.get_level(9), GraphicsQuality.get_level(GraphicsQuality.HIGH), "borné en haut")
	assert_eq(GraphicsQuality.default_level(), GraphicsQuality.HIGH, "sans écran (tests), qualité haute")


func test_an_old_save_does_not_force_the_quality() -> void:
	var saved := Settings.to_dict()
	Settings.from_dict({"quality": 0})
	assert_eq(Settings.quality, GraphicsQuality.default_level(), "une ancienne sauvegarde : qualité selon la carte graphique")
	assert_false(Settings.quality_chosen)
	Settings.from_dict({"quality": 0, "quality_chosen": true})
	assert_eq(Settings.quality, GraphicsQuality.LOW, "choisie dans les options (ancienne sauvegarde, 0 = basse) : on la garde")
	assert_true(Settings.to_dict()["quality_chosen"], "et on s'en souvient")
	Settings.from_dict(saved)


func test_low_quality_lightens_the_window() -> void:
	GraphicsQuality.apply(get_tree(), GraphicsQuality.LOW)
	var root := get_tree().root
	assert_almost_eq(root.scaling_3d_scale, 0.6, 0.001, "rendu 3D à 60 %")
	assert_eq(root.scaling_3d_mode, Viewport.SCALING_3D_MODE_FSR, "agrandi par FSR")
	assert_eq(root.msaa_3d, Viewport.MSAA_DISABLED, "sans anticrénelage")
	GraphicsQuality.apply(get_tree(), GraphicsQuality.HIGH)
	assert_almost_eq(root.scaling_3d_scale, 1.0, 0.001, "rendu 3D complet")
	assert_eq(root.scaling_3d_mode, Viewport.SCALING_3D_MODE_BILINEAR, "pas d'agrandissement")
	assert_eq(root.msaa_3d, Viewport.MSAA_2X, "anticrénelage")


func test_quality_settings_reach_the_scene() -> void:
	var scene := Node3D.new()
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ssao_enabled = true
	world.environment.glow_enabled = true
	scene.add_child(world)
	var moon := DirectionalLight3D.new()
	moon.shadow_enabled = true
	scene.add_child(moon)
	var lamp := OmniLight3D.new()
	lamp.shadow_enabled = true
	scene.add_child(lamp)
	var plain_lamp := OmniLight3D.new()
	scene.add_child(plain_lamp)
	var props := Node3D.new()
	props.name = GraphicsQuality.PROPS_NODE
	scene.add_child(props)
	var cup := _box(Vector3(0.2, 0.1, 0.2))
	props.add_child(cup)
	var wardrobe := _box(Vector3(1.2, 2.4, 0.6))
	props.add_child(wardrobe)
	add_child_autofree(scene)

	GraphicsQuality.apply_to_scene(scene, GraphicsQuality.get_level(GraphicsQuality.LOW))
	assert_false(world.environment.ssao_enabled, "basse : pas d'occlusion ambiante")
	assert_false(world.environment.glow_enabled, "basse : pas de halo")
	assert_false(lamp.shadow_enabled, "basse : les lampes n'ont plus d'ombre")
	assert_true(lamp.distance_fade_enabled, "les lampes lointaines s'éteignent")
	assert_almost_eq(moon.directional_shadow_max_distance, 22.0, 0.01, "ombres de la lune courtes")
	assert_eq(moon.directional_shadow_mode, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS)
	assert_almost_eq(cup.visibility_range_end, 20.0, 0.01, "une tasse disparaît au loin")
	assert_eq(wardrobe.visibility_range_end, 0.0, "une armoire reste toujours visible")

	GraphicsQuality.apply_to_scene(scene, GraphicsQuality.get_level(GraphicsQuality.HIGH))
	assert_true(world.environment.ssao_enabled, "haute : occlusion ambiante")
	assert_true(lamp.shadow_enabled, "haute : la lampe retrouve son ombre")
	assert_false(plain_lamp.shadow_enabled, "une lampe sans ombre n'en gagne pas")
	assert_eq(moon.directional_shadow_mode, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS)
	assert_almost_eq(cup.visibility_range_end, 50.0, 0.01, "la tasse se voit de plus loin")


func test_the_manor_is_merged_and_hides_what_is_behind_walls() -> void:
	assert_true(ProjectSettings.get_setting("rendering/occlusion_culling/use_occlusion_culling", false), "occlusion activée")
	var building := (load(BUILDING_SCENE) as PackedScene).instantiate()
	# Les meubles démontés (FurnitureParts) sont cachés tant qu'on n'ouvre rien : pas dessinés.
	var meshes := building.find_children("*", "MeshInstance3D", true, false).filter(_is_drawn.bind(building))
	assert_lt(meshes.size(), MAX_BUILDING_MESHES, "murs et meubles fusionnés (%d maillages)" % meshes.size())
	var occluders := building.find_children("*", "OccluderInstance3D", true, false)
	assert_gt(occluders.size(), 20, "un occulteur par pièce")
	for node: Node in occluders:
		var occluder := (node as OccluderInstance3D).occluder as ArrayOccluder3D
		assert_not_null(occluder, "occulteur fait de murs : " + str(building.get_path_to(node)))
		if occluder != null:
			assert_eq(occluder.indices.size() % 36, 0, "des boîtes entières (12 triangles chacune)")
	# Les collisions ne sont pas fusionnées : le joueur bute toujours contre chaque mur.
	assert_gt(building.find_children("*", "CollisionShape3D", true, false).size(), 500, "les collisions restent")
	building.free()


func _is_drawn(node: Node, root: Node) -> bool:
	while node != root:
		if node is Node3D and not (node as Node3D).visible:
			return false
		node = node.get_parent()
	return true


func test_an_unseen_character_stops_animating() -> void:
	var model := Node3D.new()
	var player := AnimationPlayer.new()
	var library := AnimationLibrary.new()
	var idle := Animation.new()
	idle.length = 1.0
	library.add_animation(&"Idle", idle)
	player.add_animation_library(&"", library)
	model.add_child(player)
	add_child_autofree(model)
	var animator := CharacterAnimator.new()
	model.add_child(animator)
	assert_true(animator.setup(model), "le modèle a ses animations")
	animator.set_enabled(false)
	assert_false(player.active, "figé hors de la vue")
	animator.set_enabled(true)
	assert_true(player.active, "réanimé quand on le voit")


func _box(size: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	return instance
