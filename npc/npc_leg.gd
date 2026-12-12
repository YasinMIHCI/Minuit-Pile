@tool
class_name NpcLeg
extends RefCounted
## Un trajet d'un personnage : partir d'un point à une minute donnée et suivre un chemin
## jusqu'à son spot. Un trajet de longueur nulle = rester sur place (par exemple retenu).

var start_minute: float = 0.0
## Vitesse en mètres par minute de jeu.
var speed: float = 2.6
## L'entrée d'emploi du temps visée.
var entry: ScheduleEntry
## L'entrée que donne l'emploi du temps à ce moment-là (différente de entry s'il est enfermé).
var scheduled_entry: ScheduleEntry
## Vrai si le personnage est retenu par le joueur pendant ce trajet (il ne bouge pas).
var held: bool = false
## Vrai s'il est enfermé dans une pièce (il attend près de la porte).
var locked: bool = false
## Direction du regard une fois arrivé (celle du spot).
var final_forward: Vector3 = Vector3.FORWARD

var _points: PackedVector3Array = PackedVector3Array()
var _cumulative: PackedFloat32Array = PackedFloat32Array()
var _length: float = 0.0


func _init(leg_start: float = 0.0, points: PackedVector3Array = PackedVector3Array(), leg_speed: float = 2.6) -> void:
	start_minute = leg_start
	speed = maxf(leg_speed, 0.01)
	set_points(points)


func set_points(points: PackedVector3Array) -> void:
	_points = points
	_cumulative = PackedFloat32Array()
	_length = 0.0
	for i: int in _points.size():
		if i > 0:
			_length += _points[i - 1].distance_to(_points[i])
		_cumulative.append(_length)


func get_length() -> float:
	return _length


func get_points() -> PackedVector3Array:
	return _points


func get_end() -> Vector3:
	return _points[_points.size() - 1] if not _points.is_empty() else Vector3.ZERO


## Minute d'arrivée au bout du trajet.
func get_arrival_minute() -> float:
	return start_minute + _length / speed


func is_arrived_at(minute: float) -> bool:
	return minute >= get_arrival_minute()


## Position sur le chemin à cette minute.
func get_position_at(minute: float) -> Vector3:
	if _points.is_empty():
		return Vector3.ZERO
	var distance := clampf((minute - start_minute) * speed, 0.0, _length)
	return _point_at_distance(distance)


## Direction de marche à cette minute (ou celle du spot une fois arrivé).
func get_forward_at(minute: float) -> Vector3:
	if is_arrived_at(minute) or _points.size() < 2:
		return final_forward
	var distance := clampf((minute - start_minute) * speed, 0.0, _length)
	for i: int in range(1, _points.size()):
		if _cumulative[i] >= distance:
			var direction := _points[i] - _points[i - 1]
			direction.y = 0.0
			if direction.length() > 0.001:
				return direction.normalized()
	return final_forward


func _point_at_distance(distance: float) -> Vector3:
	for i: int in range(1, _points.size()):
		if _cumulative[i] >= distance:
			var segment := _cumulative[i] - _cumulative[i - 1]
			var t := 0.0 if segment <= 0.0 else (distance - _cumulative[i - 1]) / segment
			return _points[i - 1].lerp(_points[i], t)
	return _points[_points.size() - 1]
