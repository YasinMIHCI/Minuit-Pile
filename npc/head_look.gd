class_name HeadLook
extends SkeletonModifier3D
## Les personnages tournent la tête vers le détective quand il passe tout près ou leur parle
## (étape 8.7 bis). Posé sous le squelette par CharacterAnimator, après les animations : le cou fait un
## tiers du mouvement, la tête le reste. Purement visuel : ce qu'ils voient vraiment (Witnesses) ne
## change pas.

const RANGE: float = 3.4
const TALK_RANGE: float = 6.0
## Jusqu'où la tête peut tourner, et l'angle au-delà duquel ils ne vous ont pas remarqué (radians).
const MAX_YAW: float = 1.05
const MAX_PITCH: float = 0.45
const NOTICE_YAW: float = 1.75
const TURN_SPEED: float = 5.0
const NECK_PART: float = 0.35
## Activités où l'on a la tête ailleurs.
const BUSY_ACTIVITIES: Array[StringName] = [&"dead", &"collapsed", &"panic", &"aim", &"dance", &"hide", &"sleep", &"play", &"sing", &"scream"]

var _npc: Npc
var _head: int = -1
var _neck: int = -1
var _yaw: float = 0.0
var _pitch: float = 0.0
var _weight: float = 0.0


func setup(npc: Npc, head: int, neck: int) -> void:
	_npc = npc
	_head = head
	_neck = neck


## L'importance du regard en ce moment (0 = tête de l'animation).
func get_weight() -> float:
	return _weight


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or _npc == null or _head < 0:
		return
	var camera := get_viewport().get_camera_3d()
	var wanted := 0.0
	if camera != null and not BUSY_ACTIVITIES.has(_npc.get_activity()) and not _npc.is_lying():
		var body := _npc.global_basis.orthonormalized()
		var eyes := skeleton.global_transform * skeleton.get_bone_global_pose(_head).origin
		var to_camera := body.inverse() * (camera.global_position - eyes)
		var yaw := atan2(-to_camera.x, -to_camera.z)
		var reach := TALK_RANGE if _npc.is_busy() else RANGE
		if to_camera.length() < reach and absf(yaw) < NOTICE_YAW:
			wanted = 1.0
			var weight := 1.0 - exp(-TURN_SPEED * delta)
			_yaw = lerpf(_yaw, clampf(yaw, -MAX_YAW, MAX_YAW), weight)
			_pitch = lerpf(_pitch, clampf(atan2(to_camera.y, Vector2(to_camera.x, to_camera.z).length()), -MAX_PITCH, MAX_PITCH), weight)
	_weight = move_toward(_weight, wanted, delta * 2.2)
	if _weight <= 0.001:
		_yaw = 0.0
		_pitch = 0.0
		return
	var ease_weight := smoothstep(0.0, 1.0, _weight)
	_turn(skeleton, _neck, ease_weight * NECK_PART)
	_turn(skeleton, _head, ease_weight * (1.0 - NECK_PART))


## Tourne un os (dans le repère du corps) de la part demandée du regard.
func _turn(skeleton: Skeleton3D, bone: int, part: float) -> void:
	if bone < 0:
		return
	var body := _npc.global_basis.orthonormalized()
	var turn := Basis(body.y, _yaw * part)
	turn = Basis(turn * body.x, _pitch * part) * turn
	var to_skeleton := skeleton.global_basis.orthonormalized()
	var local_turn := to_skeleton.inverse() * turn * to_skeleton
	var pose := skeleton.get_bone_global_pose(bone)
	skeleton.set_bone_global_pose(bone, Transform3D(local_turn * pose.basis, pose.origin))
