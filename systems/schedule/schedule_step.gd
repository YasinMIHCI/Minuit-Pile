@tool
class_name ScheduleStep
extends RefCounted
## Une étape de la journée d'un personnage : à partir de telle minute, telle entrée est active.
## Une étape peut commencer plus tard que son entrée, quand c'est un drapeau qui l'allume.

var start_minute: int
var entry: ScheduleEntry


func _init(step_start: int = 0, step_entry: ScheduleEntry = null) -> void:
	start_minute = step_start
	entry = step_entry
