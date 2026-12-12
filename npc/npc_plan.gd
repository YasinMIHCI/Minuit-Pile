@tool
class_name NpcPlan
extends RefCounted
## Ce qu'un personnage devrait faire à une minute donnée : où il est, où il va, ce qu'il fait.

## L'entrée d'emploi du temps visée.
var entry: ScheduleEntry
var position: Vector3 = Vector3.ZERO
## Direction du regard (horizontale).
var forward: Vector3 = Vector3.FORWARD
## Vrai s'il est arrivé à son spot.
var arrived: bool = false
## Vrai s'il est retenu par le joueur.
var held: bool = false
## Vitesse du trajet en cours, en mètres par minute de jeu.
var speed: float = 0.0
## Position et regard du spot visé.
var target_position: Vector3 = Vector3.ZERO
var target_forward: Vector3 = Vector3.FORWARD


func get_spot_id() -> StringName:
	return entry.spot_id if entry != null else &""


func get_activity() -> StringName:
	return entry.activity if entry != null else &"idle"
