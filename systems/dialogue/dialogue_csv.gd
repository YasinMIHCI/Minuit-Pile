@tool
class_name DialogueCsv
## Le tableau de traduction des dialogues (data/translations/dialogue.csv).
## Chaque réplique et chaque réponse des fichiers .dialogue porte un identifiant [ID:…].
## La colonne « fr » est recopiée depuis les fichiers .dialogue (ils font foi) ;
## la colonne « en » est écrite à la main. Le contexte « dialogue » est celui que
## Dialogue Manager utilise pour chercher ses traductions.
##
## Pour remettre le tableau à jour après avoir écrit des dialogues :
##   Godot_console.exe --headless --path <projet> -s res://tools/sync_dialogue_translations.gd

const CSV_PATH: String = "res://data/translations/dialogue.csv"
const CONTEXT: String = "dialogue"
const SKIPPED_DIRS: PackedStringArray = ["res://addons", "res://tests", "res://.godot"]


## Les fichiers .dialogue du jeu.
static func list_dialogue_files(dir_path: String = "res://") -> PackedStringArray:
	var files := PackedStringArray()
	if SKIPPED_DIRS.has(dir_path.trim_suffix("/")):
		return files
	for file_name: String in DirAccess.get_files_at(dir_path):
		if file_name.get_extension() == "dialogue":
			files.append(dir_path.path_join(file_name))
	for sub_dir: String in DirAccess.get_directories_at(dir_path):
		if not sub_dir.begins_with("."):
			files.append_array(list_dialogue_files(dir_path.path_join(sub_dir)))
	return files


## Toutes les répliques et réponses à traduire : [{ id, text, file, has_id }], dans l'ordre des fichiers.
## has_id est faux pour une ligne qui n'a pas d'identifiant [ID:…] (à corriger).
static func collect_lines() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for path: String in list_dialogue_files():
		var resource := load(path) as DialogueResource
		if resource == null:
			push_warning("Dialogue illisible : " + path)
			continue
		var keys: Array = resource.lines.keys()
		keys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a).to_int() < String(b).to_int())
		for key: Variant in keys:
			var data: Dictionary = resource.lines[key]
			var type := String(data.get(&"type", ""))
			if type != "dialogue" and type != "response":
				continue
			var text := String(data.get(&"text", ""))
			if text.is_empty():
				continue
			var static_id := String(data.get(&"static_id", ""))
			var has_id := not static_id.is_empty() and static_id != text
			result.append({ &"id": static_id if has_id else text, &"text": text, &"file": path, &"has_id": has_id })
	return result


## Lit le tableau : identifiant → { fr, en }.
static func read_csv(path: String = CSV_PATH) -> Dictionary:
	var rows := {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return rows
	var header := file.get_csv_line()
	var fr_column := header.find("fr")
	var en_column := header.find("en")
	while not file.eof_reached():
		var cells := file.get_csv_line()
		if cells.size() <= maxi(fr_column, en_column) or cells[0].is_empty():
			continue
		rows[cells[0]] = { &"fr": cells[fr_column], &"en": cells[en_column] }
	return rows


## Recopie le français des dialogues dans le tableau, garde l'anglais déjà écrit,
## ajoute les nouvelles lignes et retire celles qui n'existent plus.
## Renvoie un petit rapport : { added, changed, removed, missing_english, missing_id }.
static func sync(path: String = CSV_PATH) -> Dictionary:
	var old := read_csv(path)
	var report := { &"added": [], &"changed": [], &"removed": [], &"missing_english": [], &"missing_id": [] }
	var lines := PackedStringArray(["keys,?context,fr,en"])
	var seen := {}
	for line: Dictionary in collect_lines():
		var id := String(line[&"id"])
		if not line[&"has_id"]:
			(report[&"missing_id"] as Array).append("%s : %s" % [line[&"file"], id])
			continue
		if seen.has(id):
			continue
		seen[id] = true
		var english := ""
		if old.has(id):
			english = String(old[id][&"en"])
			if String(old[id][&"fr"]) != String(line[&"text"]):
				(report[&"changed"] as Array).append(id)
		else:
			(report[&"added"] as Array).append(id)
		if english.is_empty():
			(report[&"missing_english"] as Array).append(id)
		lines.append(",".join(PackedStringArray([_cell(id), _cell(CONTEXT), _cell(line[&"text"]), _cell(english)])))
	for id: String in old:
		if not seen.has(id):
			(report[&"removed"] as Array).append(id)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Impossible d'écrire " + path)
		return report
	file.store_string("\n".join(lines) + "\n")
	return report


static func _cell(text: String) -> String:
	return "\"%s\"" % text.replace("\"", "\"\"")
