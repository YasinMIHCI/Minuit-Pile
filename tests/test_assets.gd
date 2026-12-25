extends GutTest
## Chaîne d'assets (étape 4.2) : chaque fichier de assets/ a son crédit et sa licence,
## et chaque modèle 3D est importé avec le cel-shading du jeu, dans son budget de triangles.

const ASSETS_DIR: String = "res://assets"
const CREDITS_PATH: String = "res://assets/CREDITS.csv"
const MODEL_EXTENSIONS: PackedStringArray = ["glb", "gltf", "fbx"]
## Fichiers techniques qui ne demandent pas de crédit.
const IGNORED_EXTENSIONS: PackedStringArray = ["import", "gitkeep", "csv", "txt", "md", "uid"]
## Budgets de triangles par dossier (docs/architecture.md §13).
const BUDGETS: Dictionary[String, int] = {
	# Le vaisselier démonté : ses douze tiroirs et placards ont un dedans.
	"res://assets/models/props/dresser_kitchen": 10500,
	"res://assets/models/props": 10000,
	# La façade et les toits de tout le manoir (12 morceaux).
	"res://assets/models/building": 60000,
	"res://assets/models/characters": 20000,
}


func test_every_asset_has_a_credit_line() -> void:
	var credits := _read_credits()
	for path: String in credits:
		assert_true(FileAccess.file_exists("res://" + path), "CREDITS.csv cite un fichier absent : " + path)
		assert_false(String(credits[path][&"license"]).is_empty(), "licence manquante pour " + path)
	for path: String in _list_files(ASSETS_DIR):
		var relative := path.trim_prefix("res://")
		assert_true(credits.has(relative) or _is_extracted_from_credited_model(relative, credits),
			"%s n'a pas de ligne dans assets/CREDITS.csv" % relative)


func test_models_are_toon_and_within_budget() -> void:
	var models := PackedStringArray()
	for path: String in _list_files(ASSETS_DIR + "/models"):
		if MODEL_EXTENSIONS.has(path.get_extension()):
			models.append(path)
	assert_gt(models.size(), 0, "au moins un modèle")
	for path: String in models:
		var scene := load(path) as PackedScene
		assert_not_null(scene, "le modèle s'importe : " + path)
		if scene == null:
			continue
		var root := scene.instantiate()
		var triangles := _check_meshes(root, path)
		var budget := _budget_for(path)
		assert_lt(triangles, budget + 1, "%s : %d triangles pour un budget de %d" % [path, triangles, budget])
		root.free()


# --- Outils du test -------------------------------------------------------------

## Vrai pour une image que Godot a sortie d'un modèle .glb (« master_T_Hair.jpg » à côté de
## « master.glb ») : elle a le crédit du modèle.
func _is_extracted_from_credited_model(relative: String, credits: Dictionary) -> bool:
	if not ["jpg", "jpeg", "png", "webp"].has(relative.get_extension()):
		return false
	var dir := relative.get_base_dir()
	for path: String in credits:
		if path.get_base_dir() == dir and MODEL_EXTENSIONS.has(path.get_extension()):
			if relative.get_file().begins_with(path.get_file().get_basename() + "_"):
				return true
	return false


## Vérifie que chaque surface utilise le cel-shading et renvoie le nombre de triangles.
func _check_meshes(node: Node, path: String) -> int:
	var triangles := 0
	var mesh_instance := node as MeshInstance3D
	if mesh_instance != null and mesh_instance.mesh != null:
		var mesh := mesh_instance.mesh
		for surface: int in mesh.get_surface_count():
			assert_true(ToonMaterial.is_toon(mesh_instance.get_active_material(surface)),
				"%s : %s (surface %d) n'est pas en cel-shading" % [path, node.name, surface])
			var arrays := mesh.surface_get_arrays(surface)
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			triangles += (indices.size() if not indices.is_empty() else vertices.size()) / 3
	for child: Node in node.get_children():
		var part_triangles := _check_meshes(child, path)
		# Un meuble qui s'ouvre a deux formes, jamais dessinées ensemble : entière (fermé) et démontée.
		if child.name == FurnitureParts.SPLIT_NODE:
			triangles = maxi(triangles, part_triangles)
		else:
			triangles += part_triangles
	return triangles


func _budget_for(path: String) -> int:
	for dir: String in BUDGETS:
		if path.begins_with(dir):
			return BUDGETS[dir]
	return 10000


func _read_credits() -> Dictionary:
	var result := {}
	var file := FileAccess.open(CREDITS_PATH, FileAccess.READ)
	assert_not_null(file, "assets/CREDITS.csv existe")
	if file == null:
		return result
	var header := file.get_csv_line()
	assert_eq(header, PackedStringArray(["path", "title", "author", "source", "license"]))
	while not file.eof_reached():
		var cells := file.get_csv_line()
		if cells.size() < 5 or cells[0].is_empty():
			continue
		result[cells[0]] = { &"title": cells[1], &"author": cells[2], &"source": cells[3], &"license": cells[4] }
	return result


func _list_files(dir_path: String) -> PackedStringArray:
	var files := PackedStringArray()
	for file_name: String in DirAccess.get_files_at(dir_path):
		if not IGNORED_EXTENSIONS.has(file_name.get_extension()) and not file_name.begins_with("."):
			files.append(dir_path.path_join(file_name))
	for sub_dir: String in DirAccess.get_directories_at(dir_path):
		files.append_array(_list_files(dir_path.path_join(sub_dir)))
	return files


func test_the_interface_uses_the_game_fonts() -> void:
	assert_true(DecoStyle.has_font_files(), "les polices sont dans assets/fonts/")
	DecoStyle.reset()
	assert_true(DecoStyle.display_font() is FontFile, "Limelight pour les grands titres")
	assert_true(DecoStyle.body_font() is FontFile, "EB Garamond pour le texte")
	var title := DecoStyle.title_font() as FontVariation
	assert_not_null(title)
	assert_true(title.base_font is FontFile, "Josefin Sans, sans variation emboîtée")
	assert_eq(title.variation_opentype.values(), [600], "en semi-gras")
	assert_eq(title.spacing_glyph, 2, "en lettres espacées")
	for path: String in [DecoStyle.DISPLAY_FONT_FILE, DecoStyle.TITLE_FONT_FILE, DecoStyle.BODY_FONT_FILE, DecoStyle.HAND_FONT_FILE]:
		assert_true(FileAccess.file_exists(path.get_base_dir().path_join("OFL.txt")), "licence OFL à côté de " + path)
