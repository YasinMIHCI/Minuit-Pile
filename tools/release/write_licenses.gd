extends SceneTree
## Écrit LICENCES.txt (à mettre à côté du jeu exporté) : la licence de Godot Engine, celles des
## bibliothèques qu'il contient et celle de Dialogue Manager. Les mêmes textes sont dans le jeu
## (Crédits → Licences). Lancer :
## <console.exe> --headless --path . -s res://tools/release/write_licenses.gd -- <fichier de sortie>

const DIALOGUE_MANAGER_LICENSE: String = "res://addons/dialogue_manager/LICENSE"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var output := args[0] if not args.is_empty() else "res://builds/windows/LICENCES.txt"
	var lines := PackedStringArray()
	lines.append("Minuit Pile utilise Godot Engine et des bibliothèques libres. Voici leurs licences.")
	lines.append("Midnight Sharp uses Godot Engine and open-source libraries. Here are their licenses.")
	lines.append("")
	lines.append("=== Godot Engine — https://godotengine.org/license ===")
	lines.append(Engine.get_license_text())
	lines.append("")
	lines.append("=== Dialogue Manager — https://github.com/nathanhoad/godot_dialogue_manager ===")
	lines.append(FileAccess.get_file_as_string(DIALOGUE_MANAGER_LICENSE).strip_edges())
	lines.append("")
	lines.append("=== Bibliothèques contenues dans Godot Engine / Libraries included in Godot Engine ===")
	for component: Dictionary in Engine.get_copyright_info():
		lines.append("")
		lines.append(String(component.get("name", "")))
		for part: Dictionary in component.get("parts", []):
			for holder: String in part.get("copyright", PackedStringArray()):
				lines.append("  (c) " + holder)
			lines.append("  " + String(part.get("license", "")))
	var texts: Dictionary = Engine.get_license_info()
	for license_name: String in texts:
		lines.append("")
		lines.append("--- %s ---" % license_name)
		lines.append(String(texts[license_name]))
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file == null:
		push_error("Impossible d'écrire %s" % output)
		quit(1)
		return
	# Fins de ligne Windows : le fichier se lit dans le Bloc-notes.
	file.store_string("\r\n".join("\n".join(lines).split("\n")))
	file.close()
	print("Licences écrites : ", output)
	quit(0)
