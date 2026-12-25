extends GutTest
## Aucun texte visible en dur : chaque clé utilisée dans le code et les scènes
## doit exister dans les traductions, en français et en anglais.

const CSV_PATH: String = "res://data/translations/ui.csv"
## Une clé de traduction : des majuscules et des chiffres, avec au moins un « _ ».
const KEY_PATTERN: String = "[\"']([A-Z][A-Z0-9]*(?:_[A-Z0-9]+)+)[\"']"
## Dossiers qu'on ne fouille pas.
const SKIPPED_DIRS: PackedStringArray = ["res://addons", "res://.godot", "res://tests"]
## Fichiers dont les noms en majuscules ne sont pas des clés de traduction (les noms d'API des
## succès Steam, saisis tels quels dans Steamworks).
const SKIPPED_FILES: PackedStringArray = ["res://autoload/achievements.gd"]

var _rows: Dictionary[String, PackedStringArray] = {}
var _locale: String


func before_all() -> void:
	var file := FileAccess.open(CSV_PATH, FileAccess.READ)
	var header := file.get_csv_line()
	assert_eq(header, PackedStringArray(["keys", "fr", "en"]))
	while not file.eof_reached():
		var line := file.get_csv_line()
		if line.size() < 1 or line[0].is_empty():
			continue
		_rows[line[0]] = line


func before_each() -> void:
	_locale = TranslationServer.get_locale()


func after_each() -> void:
	TranslationServer.set_locale(_locale)


func test_every_row_has_french_and_english() -> void:
	assert_gt(_rows.size(), 20)
	for key: String in _rows:
		var row := _rows[key]
		assert_eq(row.size(), 3, "3 colonnes pour " + key)
		if row.size() == 3:
			assert_false(row[1].is_empty(), "français manquant pour " + key)
			assert_false(row[2].is_empty(), "anglais manquant pour " + key)


func test_french_and_english_have_the_same_placeholders() -> void:
	var placeholder := RegEx.create_from_string("%[0-9]*[sd]|%0[0-9]d")
	for key: String in _rows:
		var row := _rows[key]
		if row.size() != 3:
			continue
		var fr_count := placeholder.search_all(row[1]).size()
		var en_count := placeholder.search_all(row[2]).size()
		assert_eq(fr_count, en_count, "même nombre de %s/%d pour " + key)


func test_every_key_used_in_the_project_exists() -> void:
	var regex := RegEx.create_from_string(KEY_PATTERN)
	var missing: PackedStringArray = []
	var files := _list_files("res://", ["gd", "tscn"])
	assert_gt(files.size(), 10)
	for path: String in files:
		var text := FileAccess.get_file_as_string(path)
		for found: RegExMatch in regex.search_all(text):
			var key := found.get_string(1)
			# Les trouvailles du manoir sont citées en abrégé : « PHONE_LOG » pour STORY_PHONE_LOG_TITLE.
			if not _rows.has(key) and not (_rows.has("STORY_%s_TITLE" % key) and _rows.has("STORY_%s_TEXT" % key)):
				missing.append("%s (%s)" % [key, path])
	assert_eq(missing, PackedStringArray(), "clés absentes de ui.csv")


func test_translations_are_loaded_in_both_languages() -> void:
	TranslationServer.set_locale("fr")
	assert_eq(tr("ACTION_SIT"), "S'asseoir")
	TranslationServer.set_locale("en")
	assert_eq(tr("ACTION_SIT"), "Sit down")


func _list_files(dir_path: String, extensions: PackedStringArray) -> PackedStringArray:
	var result := PackedStringArray()
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return result
	for sub: String in dir.get_directories():
		var sub_path := dir_path.path_join(sub)
		if SKIPPED_DIRS.has(sub_path) or sub.begins_with("."):
			continue
		result.append_array(_list_files(sub_path, extensions))
	for file_name: String in dir.get_files():
		if extensions.has(file_name.get_extension()) and not SKIPPED_FILES.has(dir_path.path_join(file_name)):
			result.append(dir_path.path_join(file_name))
	return result
