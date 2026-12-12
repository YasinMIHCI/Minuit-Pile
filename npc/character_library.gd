@tool
class_name CharacterLibrary
## Toutes les fiches de personnages (CharacterDef) du dossier res://characters,
## chargées une seule fois. Sert à afficher les noms (dialogues, sous-titres, carnet).

const CHARACTERS_DIR: String = "res://characters"
## L'identifiant du détective dans les fichiers .dialogue (« detective: … »).
const DETECTIVE_ID: StringName = &"detective"
const DETECTIVE_NAME_KEY: String = "NPC_DETECTIVE"
## Ceux qui parlent sans être des personnages du manoir (pas de fiche, pas d'emploi du temps).
const VOICE_ONLY_NAME_KEYS: Dictionary[StringName, String] = {
	&"taxi_driver": "NPC_TAXI_DRIVER",
	&"radio": "NPC_RADIO",
}

static var _defs: Dictionary[StringName, CharacterDef] = {}
static var _loaded: bool = false


## Toutes les fiches, rangées par identifiant.
static func get_all() -> Dictionary[StringName, CharacterDef]:
	_ensure_loaded()
	return _defs


## La fiche d'un personnage, ou null.
static func get_def(character_id: StringName) -> CharacterDef:
	_ensure_loaded()
	return _defs.get(character_id)


## Les identifiants, dans l'ordre alphabétique.
static func get_ids() -> Array[StringName]:
	_ensure_loaded()
	var ids: Array[StringName] = []
	ids.assign(_defs.keys())
	# Comparer des StringName ne suit pas l'alphabet : on compare leur texte.
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return ids


## La clé de traduction du nom d'un personnage (« NPC_TEST_BUTLER »), ou "" s'il est inconnu.
static func get_name_key(character_id: StringName) -> String:
	if character_id == DETECTIVE_ID:
		return DETECTIVE_NAME_KEY
	if VOICE_ONLY_NAME_KEYS.has(character_id):
		return VOICE_ONLY_NAME_KEYS[character_id]
	var def := get_def(character_id)
	if def == null:
		return ""
	if not def.cover_name_key.is_empty() and not _knows_true_name(def):
		return def.cover_name_key
	return def.name_key


## Le nom affiché d'un personnage, dans la langue du jeu.
## Un identifiant inconnu est affiché tel quel (utile pour repérer une faute de frappe).
static func get_display_name(character_id: StringName) -> String:
	var key := get_name_key(character_id)
	if key.is_empty():
		return String(character_id)
	return String(TranslationServer.translate(key))


## Vrai si le joueur connaît le vrai nom de ce personnage. Dans l'éditeur (outil de
## chronologie), il n'y a pas de partie : on montre le vrai nom.
static func _knows_true_name(def: CharacterDef) -> bool:
	if Engine.is_editor_hint() or def.true_name_memory == &"":
		return true
	return Memory.knows(def.true_name_memory)


## Oublie les fiches chargées (après un changement dans l'éditeur).
static func reload() -> void:
	_loaded = false
	_defs.clear()


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	for folder: String in ResourceLoader.list_directory(CHARACTERS_DIR):
		if not folder.ends_with("/"):
			continue
		var folder_path := CHARACTERS_DIR.path_join(folder.trim_suffix("/"))
		for file: String in ResourceLoader.list_directory(folder_path):
			if file.get_extension() != "tres":
				continue
			var def := load(folder_path.path_join(file)) as CharacterDef
			if def != null and not def.character_id.is_empty():
				_defs[def.character_id] = def
