@tool
class_name Schedule
extends Resource
## L'emploi du temps d'un personnage.
## Principe central : l'entrée active se calcule à partir de l'heure et des drapeaux.
## C'est la dernière entrée déjà commencée dont les conditions sont remplies.
## À heure égale, l'entrée placée plus bas dans la liste gagne (on écrit les variantes après).

@export var entries: Array[ScheduleEntry] = []


## L'entrée active à cette minute. Avant la première entrée, on renvoie la première.
func get_active_entry(minute: int, flags: FlagSet) -> ScheduleEntry:
	var best: ScheduleEntry = null
	for entry: ScheduleEntry in entries:
		if entry == null or entry.start_minute > minute:
			continue
		if not entry.conditions_met(flags, minute):
			continue
		if best == null or entry.start_minute >= best.start_minute:
			best = entry
	if best == null:
		return get_first_entry()
	return best


## L'entrée qui commence le plus tôt : là où le personnage se trouve à 9h00.
func get_first_entry() -> ScheduleEntry:
	var first: ScheduleEntry = null
	for entry: ScheduleEntry in entries:
		if entry != null and not entry.is_variant() and (first == null or entry.start_minute < first.start_minute):
			first = entry
	return first


## Les étapes de la journée jusqu'à cette minute : chaque fois que l'entrée active change.
## Une variante allumée par un drapeau commence à la minute du drapeau, pas avant.
func build_itinerary(until_minute: int, flags: FlagSet) -> Array[ScheduleStep]:
	var steps: Array[ScheduleStep] = []
	var previous: ScheduleEntry = null
	for point: int in get_change_minutes(until_minute, flags):
		var active := get_active_entry(point, flags)
		if active != previous:
			steps.append(ScheduleStep.new(point, active))
			previous = active
	return steps


## Les minutes où l'entrée active peut changer : débuts d'entrées et poses de drapeaux.
func get_change_minutes(until_minute: int, flags: FlagSet) -> Array[int]:
	var points: Array[int] = [0]
	for entry: ScheduleEntry in entries:
		if entry == null:
			continue
		if entry.start_minute <= until_minute:
			points.append(entry.start_minute)
		for flag: StringName in entry.get_condition_flags():
			var flag_minute := flags.get_flag_minute(flag)
			if flag_minute >= 0 and flag_minute <= until_minute:
				points.append(flag_minute)
	points.sort()
	var unique: Array[int] = []
	for point: int in points:
		if unique.is_empty() or unique.back() != point:
			unique.append(point)
	return unique


## Tous les drapeaux dont dépend cet emploi du temps.
func get_condition_flags() -> Array[StringName]:
	var result: Array[StringName] = []
	for entry: ScheduleEntry in entries:
		if entry == null:
			continue
		for flag: StringName in entry.get_condition_flags():
			if not result.has(flag):
				result.append(flag)
	return result
