extends SceneTree
## Convertit les matériaux standard (StandardMaterial3D) d'un dossier en matériaux
## cel-shading du jeu (ToonMaterial), en gardant couleur, texture et transparence.
## Le fichier garde son nom : les scènes qui l'utilisent n'ont rien à changer.
## À lancer en ligne de commande :
##   Godot_console.exe --headless --path <projet> -s res://tools/convert_materials_to_toon.gd -- res://world/materials

const DEFAULT_DIR: String = "res://world/materials"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var dir_path := args[0] if not args.is_empty() else DEFAULT_DIR
	var converted := 0
	for file_name: String in DirAccess.get_files_at(dir_path):
		if file_name.get_extension() != "tres":
			continue
		var path := dir_path.path_join(file_name)
		var standard := load(path) as BaseMaterial3D
		if standard == null:
			continue
		var toon := ToonMaterial.from_standard(standard)
		toon.take_over_path(path)
		var error := ResourceSaver.save(toon, path)
		if error != OK:
			push_error("Impossible d'enregistrer %s (%s)" % [path, error_string(error)])
			continue
		converted += 1
		print("%s -> toon (reflet %.2f)" % [file_name, toon.get_shader_parameter(&"gloss")])
	print("%d matériau(x) converti(s)." % converted)
	quit()
