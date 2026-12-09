class_name GrandClock
extends StaticBody3D
## La grande horloge du hall. Ses aiguilles suivent l'heure du jeu et elle sonne les heures :
## un coup à 1 h, deux à 2 h... douze à midi et à minuit.
## Pendant une attente (temps accéléré), elle ne sonne qu'un coup par heure.

## Temps entre deux coups, en secondes.
const STRIKE_INTERVAL: float = 1.8
## Rayon où sont posés les repères des heures sur le cadran.
const MARK_RADIUS: float = 0.205
## Amplitude du balancier, en radians.
const PENDULUM_SWING: float = 0.12

## Note de la cloche, en Hz.
@export var bell_frequency: float = 220.0

var _strikes_left: int = 0
var _swing_time: float = 0.0
var _strike_timer: Timer

@onready var _hour_pivot: Node3D = $Visual/HourPivot
@onready var _minute_pivot: Node3D = $Visual/MinutePivot
@onready var _pendulum_pivot: Node3D = $Visual/PendulumPivot
@onready var _marks: Node3D = $Visual/Marks
@onready var _chime: AudioStreamPlayer3D = $Chime


func _ready() -> void:
	_chime.stream = BellSynth.create_strike(bell_frequency, 3.0)
	_strike_timer = Timer.new()
	_strike_timer.one_shot = true
	_strike_timer.timeout.connect(_play_next_strike)
	add_child(_strike_timer)
	_build_hour_marks()
	Clock.hour_passed.connect(_on_hour_passed)
	_update_hands()


func _process(delta: float) -> void:
	_update_hands()
	_swing_time += delta
	_pendulum_pivot.rotation.z = sin(_swing_time * PI) * PENDULUM_SWING


## Nombre de coups pour une heure (9 à 24) : 12 à midi et à minuit.
static func strikes_for_hour(hour: int) -> int:
	var strikes := hour % 12
	return 12 if strikes == 0 else strikes


## Nombre de coups qu'il reste à sonner.
func get_strikes_left() -> int:
	return _strikes_left


func _update_hands() -> void:
	var precise := Clock.get_precise_minute()
	var minute_of_hour := fposmod(precise, 60.0)
	var hour := float(GameClock.START_HOUR) + precise / 60.0
	# Rotation négative autour de Z = sens des aiguilles d'une montre, vu de face.
	_minute_pivot.rotation.z = -TAU * minute_of_hour / 60.0
	_hour_pivot.rotation.z = -TAU * fposmod(hour, 12.0) / 12.0


func _on_hour_passed(hour: int) -> void:
	_strikes_left = strikes_for_hour(hour)
	if Clock.get_effective_scale() > 1.5:
		_strikes_left = 1
	_strike_timer.stop()
	_play_next_strike()


func _play_next_strike() -> void:
	if _strikes_left <= 0:
		return
	_strikes_left -= 1
	_chime.play()
	if _strikes_left > 0:
		_strike_timer.start(STRIKE_INTERVAL)


func _build_hour_marks() -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.016, 0.045, 0.006)
	mesh.material = preload("res://world/materials/ink.tres")
	for i: int in 12:
		var angle := TAU * i / 12.0
		var mark := MeshInstance3D.new()
		mark.mesh = mesh
		mark.position = Vector3(sin(angle), cos(angle), 0.0) * MARK_RADIUS
		mark.rotation.z = -angle
		_marks.add_child(mark)
