class_name MemoryStore
extends Node
## Les souvenirs du joueur (singleton « Memory »).
## C'est la seule chose qui survit à la boucle, avec les réglages et le compteur de boucles.
## Un souvenir est un identifiant ; son titre, son texte et sa catégorie sont dans sa fiche
## (MemoryDef, dossier data/memories, voir MemoryLibrary).

## Émis quand un nouveau souvenir est appris (jamais pour un souvenir déjà connu).
signal memory_learned(memory_id: StringName)

## Prévient (dans la console) quand on apprend un souvenir qui n'a pas de fiche.
var warn_unknown: bool = true

## Souvenirs connus, dans l'ordre où ils ont été appris.
var _known: Dictionary[StringName, bool] = {}


## Apprend un souvenir. Renvoie true s'il était nouveau.
func learn(memory_id: StringName) -> bool:
	if memory_id == &"" or _known.has(memory_id):
		return false
	if warn_unknown and not MemoryLibrary.has_def(memory_id):
		push_warning("Souvenir sans fiche dans data/memories : %s" % memory_id)
	_known[memory_id] = true
	memory_learned.emit(memory_id)
	return true


func knows(memory_id: StringName) -> bool:
	return _known.has(memory_id)


func get_known_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(_known.keys())
	return ids


func get_count() -> int:
	return _known.size()


## Oublie tout (outil de debug « save wipe » ou nouvelle partie).
func forget_all() -> void:
	_known.clear()


## Les souvenirs sous forme de liste de textes, pour la sauvegarde.
func to_save_data() -> Array[String]:
	var data: Array[String] = []
	for memory_id: StringName in _known:
		data.append(String(memory_id))
	return data


## Remplace les souvenirs par ceux de la sauvegarde.
func load_save_data(data: Array) -> void:
	_known.clear()
	for entry: Variant in data:
		if entry is String and not (entry as String).is_empty():
			_known[StringName(entry as String)] = true
