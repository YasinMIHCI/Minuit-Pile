class_name Deduction
extends Node
## Une déduction du détective : quand il connaît assez d'indices (des souvenirs), il en tire une
## conclusion (un autre souvenir). Exemple : deux erreurs de Victor repérées → « Victor se souvient ».
## Dès le premier indice, la question peut s'ouvrir dans le carnet (un souvenir « mystère »).
## Rien d'autre n'est retenu : tout se recalcule à partir de ce que le joueur sait.

## Les indices.
@export var clue_memories: Array[StringName] = []
## Combien d'indices il faut connaître pour conclure.
@export_range(1, 10) var min_clues: int = 2
## La conclusion.
@export var memory_id: StringName = &""
## La question qu'on se pose dès le premier indice (un mystère du carnet), ou vide.
@export var mystery_memory_id: StringName = &""


func _enter_tree() -> void:
	if not Memory.memory_learned.is_connected(_on_memory_learned):
		Memory.memory_learned.connect(_on_memory_learned)


func _ready() -> void:
	check()


func _exit_tree() -> void:
	if Memory.memory_learned.is_connected(_on_memory_learned):
		Memory.memory_learned.disconnect(_on_memory_learned)


## Apprend la question et la conclusion si les indices connus suffisent.
func check() -> void:
	var known := count_known_clues()
	if known >= 1 and mystery_memory_id != &"" and not Memory.knows(mystery_memory_id):
		Memory.learn(mystery_memory_id)
	if known >= min_clues and memory_id != &"" and not Memory.knows(memory_id):
		Memory.learn(memory_id)


## Combien d'indices le joueur connaît déjà.
func count_known_clues() -> int:
	var count := 0
	for clue: StringName in clue_memories:
		if Memory.knows(clue):
			count += 1
	return count


func _on_memory_learned(learned: StringName) -> void:
	if clue_memories.has(learned):
		check()
