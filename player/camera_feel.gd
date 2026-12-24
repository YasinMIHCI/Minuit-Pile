class_name CameraFeel
extends Node
## La vie de la caméra du détective (étape 8.7 bis, « game feel »). Posé par Player.
##
## 1. Fluidité : la physique avance 60 fois par seconde, l'image peut être affichée 120 ou 144 fois.
##    Entre deux pas de la physique, la caméra glisse de l'ancienne position à la nouvelle : sans ça,
##    le décor avance par petits sauts, même quand le jeu tourne vite.
## 2. Le corps : un léger balancement au rythme des pas (les mêmes que les bruits de pas), une
##    respiration à l'arrêt, un fléchissement à la réception, un champ de vision qui s'ouvre un peu en
##    courant et se resserre sur le visage de la personne à qui l'on parle.
##
## Le balancement se règle dans les options (Settings.camera_motion, 0 = aucun : mal des transports).
## Tout est ajouté sur la caméra, jamais sur le corps : les collisions n'en savent rien, et ce que
## voient les personnages (Player.get_eye_position) non plus.

## Au-delà de cette distance en un pas, c'est une téléportation : on ne glisse pas.
const SNAP_DISTANCE: float = 0.6
## Balancement en marchant : hauteur et côté (mètres), inclinaison (degrés).
const BOB_HEIGHT: float = 0.014
const BOB_SIDE: float = 0.011
const BOB_ROLL: float = 0.18
## La tête penche un peu quand on marche de côté (degrés).
const STRAFE_ROLL: float = 0.6
const BREATH_HEIGHT: float = 0.0035
const BREATH_PERIOD: float = 4.2
## Champ de vision (degrés) : en courant, en parlant.
const SPRINT_FOV: float = 4.0
const TALK_FOV: float = -8.0
const FOV_SPEED: float = 5.0
## Le ressort du fléchissement (réception d'un saut de marche, choc).
const DIP_STIFFNESS: float = 170.0
const DIP_DAMPING: float = 20.0
const MAX_DIP: float = 0.14

var _player: Player
var _head: Node3D
var _camera: Camera3D
## Les yeux au pas de physique d'avant et au dernier.
var _previous: Vector3 = Vector3.ZERO
var _current: Vector3 = Vector3.ZERO
var _has_ticks: bool = false
var _phase: float = 0.0
var _walk_weight: float = 0.0
var _roll: float = 0.0
var _fov_offset: float = 0.0
var _breath: float = 0.0
var _dip: float = 0.0
var _dip_speed: float = 0.0


func setup(player: Player, head: Node3D, camera: Camera3D) -> void:
	_player = player
	_head = head
	_camera = camera


## Appelé à la fin de chaque pas de physique du joueur.
func tick() -> void:
	var eye := _head.global_position
	var follows := _has_ticks and _current.distance_squared_to(eye) < SNAP_DISTANCE * SNAP_DISTANCE
	_previous = _current if follows else eye
	_current = eye
	_has_ticks = true


## Le joueur est assis ou porté par une scène : rien à lisser.
func hold() -> void:
	_has_ticks = false


## Un choc vers le bas (réception) : speed en mètres par seconde.
func bump(speed: float) -> void:
	_dip_speed -= clampf(speed, 0.0, 6.0) * 0.32


## Le décalage de la caméra dû au lissage, en mètres (repère du monde).
func get_smoothing_offset() -> Vector3:
	if not _has_ticks or not _head.global_position.is_equal_approx(_current):
		return Vector3.ZERO
	var fraction := clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
	return _previous.lerp(_current, fraction) - _current


func _process(delta: float) -> void:
	if _player == null:
		return
	var motion := clampf(Settings.camera_motion, 0.0, 1.0)
	var free := _player.state == Player.State.FREE and not _player.frozen
	var velocity := _player.velocity if free else Vector3.ZERO
	var speed := Vector2(velocity.x, velocity.z).length()

	# Le pas : on suit la foulée du joueur (un bruit de pas = le point le plus bas).
	_walk_weight = _ease(_walk_weight, clampf(speed / _player.walk_speed, 0.0, 1.5), 8.0, delta)
	_phase = _ease(_phase, _player.get_stride_phase(), 28.0, delta)
	_breath = fmod(_breath + delta / BREATH_PERIOD, 1.0)
	var height := -cos(TAU * _phase) * BOB_HEIGHT * _walk_weight
	height += sin(TAU * _breath) * BREATH_HEIGHT * clampf(1.0 - _walk_weight, 0.0, 1.0)
	var side := sin(PI * _phase) * BOB_SIDE * _walk_weight
	var strafe := _player.global_basis.x.dot(velocity) / maxf(_player.sprint_speed, 0.1)
	_roll = _ease(_roll, -strafe * STRAFE_ROLL, 7.0, delta)
	var roll := _roll - sin(PI * _phase) * BOB_ROLL * _walk_weight

	# Le ressort (pas de temps borné : une image très longue ne l'emballe pas).
	var step := minf(delta, 0.03)
	_dip_speed += (-DIP_STIFFNESS * _dip - DIP_DAMPING * _dip_speed) * step
	_dip = clampf(_dip + _dip_speed * step, -MAX_DIP, MAX_DIP)

	var offset := _head.global_basis.inverse() * get_smoothing_offset()
	_camera.position = offset + Vector3(side, height + _dip, 0.0) * motion
	_camera.rotation.z = deg_to_rad(roll) * motion

	var wanted := 0.0
	if _player.state == Player.State.TALKING:
		wanted = TALK_FOV
	elif free and speed > _player.walk_speed * 1.15:
		wanted = SPRINT_FOV
	_fov_offset = _ease(_fov_offset, wanted, FOV_SPEED, delta)
	_camera.fov = Settings.field_of_view + _fov_offset * motion


## Rapproche value de target, pareil quel que soit le nombre d'images par seconde.
static func _ease(value: float, target: float, speed: float, delta: float) -> float:
	return lerpf(value, target, 1.0 - exp(-speed * delta))
