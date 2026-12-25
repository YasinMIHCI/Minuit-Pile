extends SceneTree
## Fabrique la maquette du manoir à partir de son plan (world/manor/manor_plan.gd) :
## - world/manor/building.tscn : murs, sols, escaliers, meubles en blocs, spots, lumières ;
## - world/manor/garden.scn et ground_mask.res : les plantes du parc et l'image de son sol (GardenPlan) ;
## - world/manor/navigation_mesh.res : la zone où les personnages peuvent marcher, précalculée.
## Ne pas modifier ces fichiers à la main : changer le plan, puis relancer cet outil.
##
## Commande (depuis le dossier du projet) :
##   <Godot_console.exe> --headless --path . -s res://tools/manor/build_manor.gd
## Ajouter « -- --no-navigation » pour ne refaire que la scène (plus rapide).

const OUTPUT_SCENE: String = "res://world/manor/building.tscn"
const OUTPUT_NAVIGATION: String = "res://world/manor/navigation_mesh.res"
## La zone où l'on calcule la marche : le domaine, de la cave à l'étage, sans l'avenue (personne n'y marche).
const NAVIGATION_AREA: AABB = AABB(Vector3(-47.0, -4.0, -77.0), Vector3(94.0, 16.0, 121.0))


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var started := Time.get_ticks_msec()
	var builder := ManorBuilder.new()
	var building := builder.build(ManorPlan.get_plan())
	for warning: String in builder.warnings:
		printerr("ATTENTION : " + warning)
	var error := _save_garden(builder.garden, building)
	if error != OK:
		printerr("Impossible d'enregistrer le parc (%s)" % error_string(error))
		quit(1)
		return
	var packed := PackedScene.new()
	error = packed.pack(building)
	if error != OK:
		printerr("Impossible d'emballer la scène (%s)" % error_string(error))
		quit(1)
		return
	error = ResourceSaver.save(packed, OUTPUT_SCENE)
	if error != OK:
		printerr("Impossible d'enregistrer %s (%s)" % [OUTPUT_SCENE, error_string(error)])
		quit(1)
		return
	print("Scène enregistrée : %s (%d nœuds)" % [OUTPUT_SCENE, _count_nodes(building)])
	if "--no-navigation" in OS.get_cmdline_user_args():
		building.free()
		quit(0)
		return
	# Le calcul de la zone de marche lit les positions globales : le manoir doit être dans l'arbre.
	root.add_child(building)
	await process_frame
	var mesh := ManorNavigation.make_navigation_mesh()
	mesh.filter_baking_aabb = NAVIGATION_AREA
	ManorNavigation.bake_from(building, mesh, ManorBuilder.closed_areas(ManorPlan.get_plan()))
	print("Zone de marche : %d polygones" % mesh.get_polygon_count())
	error = ResourceSaver.save(mesh, OUTPUT_NAVIGATION, ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		printerr("Impossible d'enregistrer %s (%s)" % [OUTPUT_NAVIGATION, error_string(error)])
		quit(1)
		return
	print("Zone de marche enregistrée : %s" % OUTPUT_NAVIGATION)
	print("Terminé en %.1f s" % ((Time.get_ticks_msec() - started) / 1000.0))
	building.queue_free()
	await process_frame
	quit(0 if builder.warnings.is_empty() else 2)


## Enregistre les plantes dans leur scène, et pose cette scène dans le bâtiment.
func _save_garden(garden: GardenBuilder, building: Node3D) -> Error:
	if garden == null:
		return OK
	print("Parc : " + garden.describe())
	var packed := PackedScene.new()
	var error := packed.pack(garden.root)
	garden.root.free()
	if error == OK:
		error = ResourceSaver.save(packed, GardenBuilder.SCENE_PATH, ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		return error
	var saved := ResourceLoader.load(GardenBuilder.SCENE_PATH, "PackedScene", ResourceLoader.CACHE_MODE_REPLACE) as PackedScene
	var instance := saved.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	building.add_child(instance)
	instance.owner = building
	return OK


func _count_nodes(node: Node) -> int:
	var count := 1
	for child: Node in node.get_children():
		count += _count_nodes(child)
	return count
