class_name NotebookModel
extends RefCounted
## Ce que le carnet affiche, calculé à partir des souvenirs connus (sans interface).
## Le carnet se remplit tout seul : il suffit d'apprendre des souvenirs.

enum Tab { PEOPLE, PLACES, MYSTERIES }


## Onglet « Personnes » : une fiche par personne dont on sait quelque chose.
## Chaque fiche : { character_id, memories: Array[MemoryDef], more_to_find: bool }.
## Les personnes sont dans l'ordre alphabétique de leur identifiant.
static func get_people(known: Array[StringName]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for character_id: StringName in CharacterLibrary.get_ids():
		var memories: Array[MemoryDef] = []
		var missing := 0
		for def: MemoryDef in _sorted(MemoryLibrary.get_about(character_id)):
			if def.category == MemoryDef.Category.MYSTERY:
				continue
			if known.has(def.memory_id):
				memories.append(def)
			else:
				missing += 1
		if memories.is_empty():
			continue
		result.append({ &"character_id": character_id, &"memories": memories, &"more_to_find": missing > 0 })
	return result


## Onglet « Lieux et heures » : les souvenirs connus de ce type, dans l'ordre de la journée
## (ceux sans heure à la fin), puis par pièce.
static func get_places(known: Array[StringName]) -> Array[MemoryDef]:
	var result: Array[MemoryDef] = []
	for def: MemoryDef in MemoryLibrary.get_by_category(MemoryDef.Category.PLACE_TIME):
		if known.has(def.memory_id):
			result.append(def)
	result.sort_custom(func(a: MemoryDef, b: MemoryDef) -> bool:
		var minute_a := a.minute if a.minute >= 0 else 100000
		var minute_b := b.minute if b.minute >= 0 else 100000
		if minute_a != minute_b:
			return minute_a < minute_b
		if a.room != b.room:
			return a.room < b.room
		return String(a.memory_id) < String(b.memory_id))
	return result


## Onglet « Mystères » : { def: MemoryDef, solved_by: Array[MemoryDef] } pour chaque mystère connu.
## Un mystère est résolu dès qu'on connaît un souvenir qui y répond.
static func get_mysteries(known: Array[StringName]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for def: MemoryDef in _sorted(MemoryLibrary.get_by_category(MemoryDef.Category.MYSTERY)):
		if not known.has(def.memory_id):
			continue
		var solved_by: Array[MemoryDef] = []
		for answer: MemoryDef in _sorted(MemoryLibrary.get_answers(def.memory_id)):
			if known.has(answer.memory_id):
				solved_by.append(answer)
		result.append({ &"def": def, &"solved_by": solved_by })
	return result


## « 10:30 · Salon », « Salon », « 10:30 » ou "" selon ce que la fiche indique.
static func describe_place_time(def: MemoryDef) -> String:
	var parts := PackedStringArray()
	if def.minute >= 0:
		parts.append(GameClock.format_time(def.minute))
	if not def.room.is_empty():
		parts.append(String(TranslationServer.translate("ROOM_" + def.room.to_upper())))
	return " · ".join(parts)


static func _sorted(defs: Array[MemoryDef]) -> Array[MemoryDef]:
	var copy: Array[MemoryDef] = defs.duplicate()
	copy.sort_custom(func(a: MemoryDef, b: MemoryDef) -> bool: return String(a.memory_id) < String(b.memory_id))
	return copy
