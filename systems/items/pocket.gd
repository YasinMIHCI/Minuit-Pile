class_name Pocket
## La petite poche du détective : quelques objets ramassés pendant la boucle (une clé, une lettre…).
## Rien n'est caché : le contenu se lit dans les drapeaux « pocket.<objet> » de WorldState.
## La poche se vide donc toute seule à chaque nouvelle boucle.
## À ne pas confondre avec les souvenirs, qui eux survivent à la boucle.

## Nombre d'objets qu'on peut porter (décidé le 2026-12-10 : 5, peut encore changer).
const CAPACITY: int = 5
const FLAG_PREFIX: String = "pocket."


## Le drapeau d'un objet dans la poche : « pocket.study_key ».
static func get_flag(item_id: StringName) -> StringName:
	return StringName(FLAG_PREFIX + String(item_id))


static func has_item(item_id: StringName) -> bool:
	return item_id != &"" and WorldState.is_flag_set(get_flag(item_id))


## Les objets dans la poche, dans l'ordre où on les a pris.
static func get_items() -> Array[StringName]:
	var found: Array[Array] = []
	var flags := WorldState.get_all()
	for flag: StringName in flags:
		var text := String(flag)
		if text.begins_with(FLAG_PREFIX) and FlagSet.is_truthy(flags[flag]):
			found.append([WorldState.get_flag_minute(flag), StringName(text.substr(FLAG_PREFIX.length()))])
	found.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	var items: Array[StringName] = []
	for entry: Array in found:
		items.append(entry[1] as StringName)
	return items


static func is_full() -> bool:
	return get_items().size() >= CAPACITY


## Met un objet dans la poche. Renvoie false si elle est pleine (ou s'il y est déjà).
static func add_item(item_id: StringName) -> bool:
	if item_id == &"" or has_item(item_id) or is_full():
		return false
	WorldState.set_flag(get_flag(item_id), true)
	return true


## Retire un objet de la poche. Renvoie false s'il n'y était pas.
static func remove_item(item_id: StringName) -> bool:
	if not has_item(item_id):
		return false
	WorldState.set_flag(get_flag(item_id), false)
	return true
