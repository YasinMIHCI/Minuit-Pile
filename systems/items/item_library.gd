@tool
class_name ItemLibrary
## Toutes les fiches d'objets (ItemDef) du dossier data/items, chargées une fois.

const ITEMS_DIR: String = "res://data/items"

static var _defs: Dictionary[StringName, ItemDef] = {}
static var _loaded: bool = false


## La fiche d'un objet, ou null s'il n'existe pas.
static func get_def(item_id: StringName) -> ItemDef:
	_ensure_loaded()
	return _defs.get(item_id)


static func get_all() -> Dictionary[StringName, ItemDef]:
	_ensure_loaded()
	return _defs


## Le nom d'un objet dans la langue du jeu (l'identifiant s'il n'a pas de fiche).
static func get_display_name(item_id: StringName) -> String:
	var def := get_def(item_id)
	return def.get_display_name() if def != null else String(item_id)


static func reload() -> void:
	_loaded = false
	_defs.clear()


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	for file: String in ResourceLoader.list_directory(ITEMS_DIR):
		if file.get_extension() != "tres":
			continue
		var def := load(ITEMS_DIR.path_join(file)) as ItemDef
		if def == null or def.item_id.is_empty():
			push_warning("Fiche d'objet illisible : " + file)
			continue
		_defs[def.item_id] = def
