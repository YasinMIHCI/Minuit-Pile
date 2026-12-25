class_name NotebookModel
extends RefCounted
## Des listes de souvenirs, calculées à partir de ce que le joueur sait (sans interface) : la frise de
## la journée du carnet, et les mystères du bilan entre deux boucles. Le schéma est dans NotebookCards.

## La frise de la journée : les souvenirs connus de ce type, dans l'ordre de la journée
## (ceux sans heure à la fin), puis par pièce.
static func get_places(known: Array[StringName]) -> Array[MemoryDef]:
	var result: Array[MemoryDef] = []
	for memory_id: StringName in known:
		var def := MemoryLibrary.get_def(memory_id)
		# Un moment de la journée a une heure ; un lieu peut ne pas en avoir.
		if def != null and def.category != MemoryDef.Category.MYSTERY and (def.minute >= 0 or def.category == MemoryDef.Category.PLACE_TIME):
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


## Les mystères : { def: MemoryDef, solved_by: Array[MemoryDef] } pour chaque mystère connu.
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
