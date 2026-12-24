@tool
class_name MemoryLibrary
## Toutes les fiches de souvenirs (MemoryDef) du dossier data/memories, chargées une fois.
## Memory (le singleton) ne garde que des identifiants ; les textes viennent d'ici.

const MEMORIES_DIR: String = "res://data/memories"

static var _defs: Dictionary[StringName, MemoryDef] = {}
static var _loaded: bool = false


## La fiche d'un souvenir, ou null s'il n'existe pas.
static func get_def(memory_id: StringName) -> MemoryDef:
	_ensure_loaded()
	return _defs.get(memory_id)


static func has_def(memory_id: StringName) -> bool:
	_ensure_loaded()
	return _defs.has(memory_id)


## Toutes les fiches, rangées par identifiant.
static func get_all() -> Dictionary[StringName, MemoryDef]:
	_ensure_loaded()
	return _defs


## Le titre d'un souvenir dans la langue du jeu (l'identifiant s'il n'a pas de fiche).
static func get_title(memory_id: StringName) -> String:
	var def := get_def(memory_id)
	return def.get_title() if def != null else String(memory_id)


## Les fiches d'une catégorie.
static func get_by_category(category: MemoryDef.Category) -> Array[MemoryDef]:
	var result: Array[MemoryDef] = []
	for def: MemoryDef in get_all().values():
		if def.category == category:
			result.append(def)
	return result


## Les fiches qui parlent d'un personnage.
static func get_about(character_id: StringName) -> Array[MemoryDef]:
	var result: Array[MemoryDef] = []
	for def: MemoryDef in get_all().values():
		if def.characters.has(character_id):
			result.append(def)
	return result


## Vrai si ce souvenir est une question (un autre souvenir y répond), pas un fait.
static func is_question(memory_id: StringName) -> bool:
	return not get_answers(memory_id).is_empty()


## Les souvenirs qui répondent à un mystère.
static func get_answers(mystery_id: StringName) -> Array[MemoryDef]:
	var result: Array[MemoryDef] = []
	for def: MemoryDef in get_all().values():
		if def.resolves.has(mystery_id):
			result.append(def)
	return result


## Oublie les fiches chargées (après un changement dans l'éditeur).
static func reload() -> void:
	_loaded = false
	_defs.clear()


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	for file: String in ResourceLoader.list_directory(MEMORIES_DIR):
		if file.get_extension() != "tres":
			continue
		var def := load(MEMORIES_DIR.path_join(file)) as MemoryDef
		if def == null or def.memory_id.is_empty():
			push_warning("Fiche de souvenir illisible : " + file)
			continue
		_defs[def.memory_id] = def
