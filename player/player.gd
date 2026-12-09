class_name Player
extends CharacterBody3D
## Le détective, vu à la première personne.
## Il marche, court un peu, s'accroupit, regarde à la souris, et passe d'un mode à l'autre :
## libre, en train d'examiner un objet, ou assis dans un fauteuil.

## Émis à chaque changement de mode.
signal state_changed(new_state: State)

enum State {
	FREE,  ## Se promène.
	EXAMINING,  ## Tourne un objet en main.
	SEATED,  ## Assis : peut attendre.
}

const GROUP: StringName = &"player"
## Regard vertical maximal : 85 degrés.
const MAX_PITCH: float = 1.4835
## Couches qui bloquent le joueur : 1 « monde » et 4 « objets ».
const BLOCKING_MASK: int = 1 | 8
const SIT_TWEEN_TIME: float = 0.45

@export_group("Déplacement")
@export var walk_speed: float = 2.6
@export var sprint_speed: float = 4.3
@export var crouch_speed: float = 1.3
## Plus c'est grand, plus le joueur démarre et s'arrête vite.
@export var acceleration: float = 10.0
## Force avec laquelle le joueur pousse les objets mobiles.
@export var push_force: float = 150.0

@export_group("Corps")
@export var stand_height: float = 1.75
@export var crouch_height: float = 1.05
## Distance entre le haut de la tête et les yeux.
@export var eye_below_top: float = 0.12
## Vitesse du passage debout / accroupi, en mètres par seconde.
@export var crouch_transition_speed: float = 4.0

var state: State = State.FREE

var _gravity: float = 9.8
var _pitch: float = 0.0
var _is_crouching: bool = false
var _current_height: float = 1.75
var _pre_sit_transform: Transform3D = Transform3D.IDENTITY
var _seat_tween: Tween

@onready var _head: Node3D = $Head
@onready var _interactor: Interactor = $Head/Camera3D/Interactor
@onready var _collision: CollisionShape3D = $CollisionShape3D
@onready var _capsule: CapsuleShape3D = _collision.shape as CapsuleShape3D
@onready var _hud: Hud = $Hud
@onready var _examine_view: ExamineView = $ExamineView
@onready var _wait_panel: WaitPanel = $WaitPanel


func _ready() -> void:
	add_to_group(GROUP)
	_gravity = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
	_current_height = stand_height
	_apply_height(stand_height)
	_interactor.target_changed.connect(_on_target_changed)
	_examine_view.closed.connect(_on_examine_closed)
	_wait_panel.stand_up_requested.connect(stand_up)
	Loop.loop_ending.connect(_on_loop_ending)


func _process(_delta: float) -> void:
	_update_mouse_mode()
	_interactor.active = state == State.FREE and not Loop.is_ending
	_hud.set_crosshair_visible(state == State.FREE)


func _unhandled_input(event: InputEvent) -> void:
	if Loop.is_ending:
		return
	if event is InputEventMouseMotion:
		if state == State.FREE and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_look((event as InputEventMouseMotion).screen_relative)
	elif event.is_action_pressed(&"interact"):
		if state == State.FREE and _interactor.try_interact(self):
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"toggle_watch"):
		if state != State.EXAMINING:
			_hud.toggle_watch()
			get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if state == State.SEATED:
		return
	var can_move := state == State.FREE and not Loop.is_ending
	_update_crouch(delta, can_move)

	if not is_on_floor():
		velocity.y -= _gravity * delta

	var input_dir := Vector2.ZERO
	if can_move:
		input_dir = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var direction := global_transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)
	direction.y = 0.0
	var target_velocity := direction.normalized() * input_dir.length() * _get_move_speed(input_dir)
	var weight := 1.0 - exp(-acceleration * delta)
	velocity.x = lerpf(velocity.x, target_velocity.x, weight)
	velocity.z = lerpf(velocity.z, target_velocity.z, weight)

	move_and_slide()
	_push_bodies(delta)


# --- Examiner ----------------------------------------------------------------

## Prend un objet en main pour l'examiner (appelé par Examinable).
func examine(examinable: Examinable) -> void:
	if state != State.FREE or examinable.visual == null:
		return
	_hud.hide_watch()
	_set_state(State.EXAMINING)
	_examine_view.open(examinable.visual, examinable.title_key, examinable.description_key, examinable.examine_rotation_degrees)


# --- S'asseoir ---------------------------------------------------------------

## S'assoit dans un fauteuil (appelé par Seat).
func sit(seat: Seat) -> void:
	if state != State.FREE:
		return
	_pre_sit_transform = global_transform
	_set_state(State.SEATED)
	_is_crouching = false
	_current_height = stand_height
	_apply_height(stand_height)
	velocity = Vector3.ZERO
	_collision.disabled = true

	var seat_transform := seat.get_seat_transform()
	var target_position := seat_transform.origin - Vector3.UP * _head.position.y
	var target_yaw := _closest_angle(rotation.y, seat_transform.basis.get_euler().y)
	_tween_body(target_position, target_yaw, 0.0)
	_wait_panel.open()


## Se lève du fauteuil et revient là où on était avant de s'asseoir.
func stand_up() -> void:
	if state != State.SEATED:
		return
	Clock.cancel_wait()
	_wait_panel.close()
	var target_yaw := _closest_angle(rotation.y, _pre_sit_transform.basis.get_euler().y)
	_tween_body(_pre_sit_transform.origin, target_yaw, _pitch)
	await _seat_tween.finished
	_collision.disabled = false
	_set_state(State.FREE)


# --- Outils pour le debug ----------------------------------------------------

## Place le joueur sur un spot (position et direction du regard).
func teleport_to(target: Transform3D) -> void:
	if state == State.EXAMINING:
		_examine_view.close()
	if state == State.SEATED:
		_kill_seat_tween()
		_wait_panel.close()
		_collision.disabled = false
		_set_state(State.FREE)
	global_position = target.origin
	rotation.y = target.basis.get_euler().y
	_pitch = 0.0
	_head.rotation.x = 0.0
	velocity = Vector3.ZERO


## Oriente le regard : yaw = gauche/droite, pitch = haut/bas, en degrés.
func set_look_degrees(yaw_degrees: float, pitch_degrees: float) -> void:
	rotation.y = deg_to_rad(yaw_degrees)
	_pitch = clampf(deg_to_rad(pitch_degrees), -MAX_PITCH, MAX_PITCH)
	_head.rotation.x = _pitch


## Fait comme la touche E : agit sur l'objet visé, repose l'objet examiné, ou se lève.
## Renvoie false s'il n'y avait rien à faire.
func debug_interact() -> bool:
	if state == State.EXAMINING:
		_examine_view.close()
		return true
	if state == State.SEATED:
		stand_up()
		return true
	# Le rayon n'est réactivé qu'à l'image suivante : on le fait tout de suite.
	_interactor.active = not Loop.is_ending
	_interactor.force_raycast_update()
	_interactor.refresh_target()
	return _interactor.try_interact(self)


func get_state_name() -> String:
	return String(State.find_key(state))


func is_crouching() -> bool:
	return _is_crouching


func get_eye_height() -> float:
	return _head.position.y


# --- Interne -----------------------------------------------------------------

func _set_state(new_state: State) -> void:
	if new_state == state:
		return
	state = new_state
	state_changed.emit(state)


func _look(relative: Vector2) -> void:
	var sensitivity := Settings.mouse_sensitivity
	rotate_y(-relative.x * sensitivity)
	var vertical := relative.y * sensitivity
	if Settings.invert_mouse_y:
		vertical = -vertical
	_pitch = clampf(_pitch - vertical, -MAX_PITCH, MAX_PITCH)
	_head.rotation.x = _pitch


func _get_move_speed(input_dir: Vector2) -> float:
	if _is_crouching:
		return crouch_speed
	# On ne court qu'en avançant (pas en reculant).
	if Input.is_action_pressed(&"sprint") and input_dir.y < -0.1:
		return sprint_speed
	return walk_speed


func _update_crouch(delta: float, can_move: bool) -> void:
	if can_move and Input.is_action_pressed(&"crouch"):
		_is_crouching = true
	elif _is_crouching and _can_stand_up():
		_is_crouching = false
	var target_height := crouch_height if _is_crouching else stand_height
	if not is_equal_approx(_current_height, target_height):
		_current_height = move_toward(_current_height, target_height, crouch_transition_speed * delta)
		_apply_height(_current_height)


func _apply_height(height: float) -> void:
	_capsule.height = height
	_collision.position.y = height * 0.5
	_head.position.y = height - eye_below_top


## Vrai s'il y a la place de se relever (pas de plafond bas au-dessus de la tête).
func _can_stand_up() -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = _capsule.radius * 0.95
	shape.height = stand_height
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (stand_height * 0.5 + 0.02))
	query.collision_mask = BLOCKING_MASK
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Pousse les objets mobiles (RigidBody3D) contre lesquels on marche.
func _push_bodies(delta: float) -> void:
	for i: int in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var body := collision.get_collider() as RigidBody3D
		if body == null:
			continue
		var push_direction := -collision.get_normal()
		push_direction.y = 0.0
		if push_direction.length_squared() < 0.01:
			continue
		body.apply_central_impulse(push_direction.normalized() * push_force * delta)


func _update_mouse_mode() -> void:
	var wanted := Input.MOUSE_MODE_VISIBLE
	if state != State.SEATED and get_window().has_focus() and not Debug.scripted_run:
		wanted = Input.MOUSE_MODE_CAPTURED
	if Input.mouse_mode != wanted:
		Input.mouse_mode = wanted


func _tween_body(target_position: Vector3, target_yaw: float, target_pitch: float) -> void:
	_kill_seat_tween()
	_seat_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_seat_tween.tween_property(self, ^"global_position", target_position, SIT_TWEEN_TIME)
	_seat_tween.tween_property(self, ^"rotation:y", target_yaw, SIT_TWEEN_TIME)
	_seat_tween.tween_property(_head, ^"rotation:x", target_pitch, SIT_TWEEN_TIME)
	_pitch = target_pitch


func _kill_seat_tween() -> void:
	if _seat_tween != null and _seat_tween.is_valid():
		_seat_tween.kill()


## L'angle équivalent à target le plus proche de current (pour tourner du bon côté).
static func _closest_angle(current: float, target: float) -> float:
	return current + wrapf(target - current, -PI, PI)


func _on_target_changed(target: Interactable) -> void:
	_hud.set_prompt(target.get_prompt_text() if target != null else "")


func _on_examine_closed() -> void:
	_set_state(State.FREE)


func _on_loop_ending(_reason: LoopManager.EndReason) -> void:
	_hud.hide_watch()
	if state == State.EXAMINING:
		_examine_view.close()
	elif state == State.SEATED:
		_wait_panel.close()
