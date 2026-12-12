@tool
class_name ScheduleEntry
extends Resource
## Une ligne d'emploi du temps : « à partir de 10h20, aller à salon.cheminee pour servir le thé ».
## Les conditions en font une variante : « si la robe est tachée, monter se changer ».

## Minute de jeu où l'entrée commence (0 = 9h00, 60 = 10h00...).
@export_range(0, 915) var start_minute: int = 0
## Le spot visé (« salon.fauteuil_2 »), jamais des coordonnées.
@export var spot_id: StringName = &""
## Ce que le personnage fait une fois arrivé (« read », « drink », « serve_tea »...).
@export var activity: StringName = &"idle"
## Drapeaux qui doivent être levés pour que l'entrée compte.
@export var required_flags: Array[StringName] = []
## Drapeaux qui doivent être baissés pour que l'entrée compte.
@export var forbidden_flags: Array[StringName] = []


## Vrai si les conditions sont remplies à cette minute.
func conditions_met(flags: FlagSet, minute: int) -> bool:
	for flag: StringName in required_flags:
		if not flags.is_flag_set_at(flag, minute):
			return false
	for flag: StringName in forbidden_flags:
		if flags.is_flag_set_at(flag, minute):
			return false
	return true


## Vrai si c'est une variante (une entrée avec des conditions).
func is_variant() -> bool:
	return not required_flags.is_empty() or not forbidden_flags.is_empty()


## Tous les drapeaux dont dépend l'entrée.
func get_condition_flags() -> Array[StringName]:
	var result: Array[StringName] = []
	result.append_array(required_flags)
	result.append_array(forbidden_flags)
	return result
