class_name Player
extends CharacterBody3D
## Le détective, vu à la première personne.
## Il marche, court un peu, s'accroupit, regarde à la souris, et passe d'un mode à l'autre :
## libre, en train d'examiner un objet, assis dans un fauteuil, ou en conversation.

## Émis à chaque changement de mode.
signal state_changed(new_state: State)

enum State {
	FREE,  ## Se promène.
	EXAMINING,  ## Tourne un objet en main.
	SEATED,  ## Assis : peut attendre.
	TALKING,  ## En conversation : le personnage est retenu, le temps continue.
}

const GROUP: StringName = &"player"
## Regard vertical maximal : 85 degrés.
const MAX_PITCH: float = 1.4835
## Couches qui bloquent le joueur : 1 « monde » et 4 « objets ».
const BLOCKING_MASK: int = 1 | 8
const SIT_TWEEN_TIME: float = 0.45
## Vitesse à laquelle le regard se pose sur la personne à qui l'on parle.
const TALK_LOOK_SPEED: float = 5.0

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
var _talk_npc: Npc = null
## Une scène scriptée tient le joueur (l'intro en taxi) : il ne bouge plus, sans collision.
var frozen: bool = false
## Secousse de la caméra en cours (un coup de feu tout près) : force restante, en mètres.
var _shake: float = 0.0
## Ce qu'il reste à marcher avant le prochain bruit de pas (mètres).
var _stride_left: float = 0.0
## La longueur de la foulée en cours, et le nombre de pas faits (pour le balancement de la caméra).
var _stride_length: float = STRIDE_WALK
var _steps_done: int = 0
## Vitesse de chute à l'image d'avant (pour fléchir les genoux à la réception).
var _fall_speed: float = 0.0
var _camera_feel: CameraFeel
var _highlight: TargetHighlight
var _letterbox: Letterbox

@onready var _head: Node3D = $Head
@onready var _camera: Camera3D = $Head/Camera3D
@onready var _interactor: Interactor = $Head/Camera3D/Interactor
@onready var _collision: CollisionShape3D = $CollisionShape3D
@onready var _capsule: CapsuleShape3D = _collision.shape as CapsuleShape3D
@onready var _hud: Hud = $Hud
@onready var _examine_view: ExamineView = $ExamineView
@onready var _wait_panel: WaitPanel = $WaitPanel
@onready var _dialogue: DialogueBalloon = $DialogueBalloon
@onready var _document_view: DocumentView = $DocumentView
@onready var _code_lock_view: CodeLockView = $CodeLockView


func _ready() -> void:
	add_to_group(GROUP)
	# Les bruitages sont lus maintenant, pendant le chargement, pas au premier pas.
	Sfx.warm_up()
	_camera_feel = CameraFeel.new()
	_camera_feel.name = &"CameraFeel"
	_camera_feel.setup(self, _head, _camera)
	add_child(_camera_feel)
	_highlight = TargetHighlight.new()
	_highlight.name = &"TargetHighlight"
	add_child(_highlight)
	_gravity = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
	_current_height = stand_height
	_apply_height(stand_height)
	_interactor.target_changed.connect(_on_target_changed)
	_examine_view.closed.connect(_on_examine_closed)
	_apply_settings()
	Settings.changed.connect(_apply_settings)
	_document_view.closed.connect(_on_examine_closed)
	_code_lock_view.closed.connect(_on_examine_closed)
	_wait_panel.stand_up_requested.connect(stand_up)
	_dialogue.finished.connect(_on_dialogue_finished)
	_dialogue.line_shown.connect(_on_line_shown)
	_dialogue.typing_finished.connect(_quiet_talk_npc)
	_letterbox = Letterbox.new()
	_letterbox.name = &"Letterbox"
	add_child(_letterbox)
	state_changed.connect(func(new_state: State) -> void: _letterbox.set_shown(new_state == State.TALKING))
	Loop.loop_ending.connect(_on_loop_ending)


func _process(delta: float) -> void:
	_update_shake(delta)
	_update_mouse_mode()
	_update_stick_look(delta)
	_update_talk_look(delta)
	_interactor.active = state == State.FREE and not Loop.is_ending
	_hud.set_crosshair_visible(state == State.FREE)
	_update_prompt()


func _unhandled_input(event: InputEvent) -> void:
	if Loop.is_ending:
		return
	if event is InputEventMouseMotion:
		if state == State.FREE and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_look((event as InputEventMouseMotion).screen_relative)
	elif event.is_action_pressed(&"interact"):
		if state == State.FREE and _interactor.try_interact(self):
			_hud.pop_crosshair()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"interact_alt"):
		if state == State.FREE and _interactor.try_alt_interact(self):
			_hud.pop_crosshair()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"toggle_watch"):
		if state != State.EXAMINING:
			_hud.toggle_watch()
			get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if state == State.SEATED or frozen:
		_camera_feel.hold()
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

	var was_on_floor := is_on_floor()
	_fall_speed = -velocity.y
	move_and_slide()
	if is_on_floor() and not was_on_floor and _fall_speed > 1.5:
		_camera_feel.bump(_fall_speed)
	_push_bodies(delta)
	_update_footsteps(delta)
	_camera_feel.tick()


# --- Examiner ----------------------------------------------------------------

## Prend un objet en main pour l'examiner (appelé par Examinable).
func examine(examinable: Examinable) -> void:
	if state != State.FREE or examinable.visual == null:
		return
	_hud.hide_watch()
	_set_state(State.EXAMINING)
	_examine_view.open(examinable.visual, examinable.title_key, examinable.description_key, examinable.examine_rotation_degrees)


## Lit un document (appelé par Readable). Le temps continue pendant la lecture.
func read(readable: Readable) -> void:
	if state != State.FREE:
		return
	_hud.hide_watch()
	_set_state(State.EXAMINING)
	_document_view.open(readable.title_key, readable.text_key, readable.handwritten)
	readable.learn_memories()


## Compose le code d'une serrure (appelé par CodeLock).
func enter_code(lock: CodeLock) -> void:
	if state != State.FREE:
		return
	_hud.hide_watch()
	_set_state(State.EXAMINING)
	_code_lock_view.open(lock)


func get_document_view() -> DocumentView:
	return _document_view


func get_code_lock_view() -> CodeLockView:
	return _code_lock_view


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


# --- Parler -------------------------------------------------------------------

## Engage la conversation avec un personnage (appelé par Talkable). Il est retenu jusqu'à la fin.
## cue : le repère du fichier .dialogue où commencer (vide = celui de sa fiche).
func talk(npc: Npc, cue: String = "") -> void:
	if state != State.FREE or npc.character == null or npc.character.dialogue == null:
		return
	_talk_npc = npc
	_hud.hide_watch()
	_set_state(State.TALKING)
	npc.hold(self)
	# La première rencontre ouvre sa fiche dans le carnet.
	if npc.character.intro_memory != &"":
		Memory.learn(npc.character.intro_memory)
	var start_cue := cue if not cue.is_empty() else npc.character.dialogue_cue
	_dialogue.open(npc.character.dialogue, start_cue, DialogueContext.new(npc.character.character_id))


## Ouvre un dialogue sans personnage du manoir (le chauffeur de taxi, une voix à la radio).
func start_dialogue(resource: DialogueResource, cue: String, context: DialogueContext) -> void:
	if state != State.FREE:
		return
	_hud.hide_watch()
	_set_state(State.TALKING)
	_dialogue.open(resource, cue, context)


## Les réglages qui touchent la caméra (champ de vision ; CameraFeel l'ouvre un peu en courant).
func _apply_settings() -> void:
	_camera.fov = Settings.field_of_view


## Secoue la caméra (un coup de feu, une chute) : strength en mètres, qui s'éteint en une demi-seconde
## environ. Le regard du joueur ne bouge pas : seule l'image tremble.
func shake_camera(strength: float) -> void:
	# Accessibilité : les secousses peuvent être coupées dans les options.
	if not Settings.camera_shake:
		return
	_shake = maxf(_shake, strength)
	Gamepad.rumble(clampf(strength, 0.0, 1.0), clampf(strength * 1.5, 0.0, 1.0), 0.35)


## Fige le joueur pour une scène scriptée (sans collision ni gravité), ou le libère.
func set_frozen(value: bool) -> void:
	frozen = value
	_collision.disabled = value
	velocity = Vector3.ZERO


## Le personnage avec qui on parle, ou null.
func get_talk_npc() -> Npc:
	return _talk_npc


## La bulle de conversation (pour la console et les tests).
func get_dialogue_balloon() -> DialogueBalloon:
	return _dialogue


# --- Outils pour le debug ----------------------------------------------------

## Place le joueur sur un spot (position et direction du regard).
func teleport_to(target: Transform3D) -> void:
	if state == State.EXAMINING:
		_examine_view.close()
	if state == State.TALKING:
		_dialogue.close()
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
	_camera_feel.hold()


## Rend la caméra du joueur active (après une scène vue par une autre caméra).
func make_camera_current() -> void:
	_camera.make_current()


## La position des yeux (la caméra) : c'est ce que les personnages voient.
func get_eye_position() -> Vector3:
	return _head.global_position


## Affiche un court message au milieu de l'écran (« Ta poche est pleine »).
func show_message(text: String) -> void:
	_hud.show_message(text)


func get_hud() -> Hud:
	return _hud


## Oriente le regard : yaw = gauche/droite, pitch = haut/bas, en degrés.
func set_look_degrees(yaw_degrees: float, pitch_degrees: float) -> void:
	rotation.y = deg_to_rad(yaw_degrees)
	_pitch = clampf(deg_to_rad(pitch_degrees), -MAX_PITCH, MAX_PITCH)
	_head.rotation.x = _pitch


## Fait comme la touche F : la deuxième action de l'objet visé. Renvoie false s'il n'y en a pas.
func debug_alt_interact() -> bool:
	if state != State.FREE:
		return false
	_interactor.active = not Loop.is_ending
	_interactor.force_raycast_update()
	_interactor.refresh_target()
	return _interactor.try_alt_interact(self)


## Fait comme la touche E : agit sur l'objet visé, repose l'objet examiné, se lève,
## ou termine la conversation. Renvoie false s'il n'y avait rien à faire.
func debug_interact() -> bool:
	if state == State.EXAMINING:
		_close_views()
		return true
	if state == State.TALKING:
		_dialogue.close()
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

func _update_shake(delta: float) -> void:
	if _shake <= 0.0:
		return
	_shake = maxf(0.0, _shake - delta * 0.12 - _shake * delta * 4.0)
	_camera.h_offset = randf_range(-_shake, _shake)
	_camera.v_offset = randf_range(-_shake, _shake)


func _set_state(new_state: State) -> void:
	if new_state == state:
		return
	state = new_state
	state_changed.emit(state)


func _look(relative: Vector2) -> void:
	_turn_head(relative * Settings.mouse_sensitivity)


## Le regard au stick droit de la manette (Gamepad).
func _update_stick_look(delta: float) -> void:
	if state != State.FREE or Loop.is_ending:
		return
	var stick := Gamepad.get_look_vector()
	if stick == Vector2.ZERO:
		return
	_turn_head(stick * deg_to_rad(Settings.gamepad_look_speed) * delta)


## En conversation, le regard glisse tout seul vers le visage de la personne (sans à-coup).
func _update_talk_look(delta: float) -> void:
	if state != State.TALKING or _talk_npc == null or not is_instance_valid(_talk_npc) or Loop.is_ending:
		return
	var to_face := _talk_npc.get_head_position() - _head.global_position
	var flat := Vector2(to_face.x, to_face.z).length()
	if flat < 0.2:
		return
	var weight := 1.0 - exp(-TALK_LOOK_SPEED * delta)
	rotation.y = lerp_angle(rotation.y, atan2(-to_face.x, -to_face.z), weight)
	_pitch = lerpf(_pitch, clampf(atan2(to_face.y, flat), -0.7, 0.7), weight)
	_head.rotation.x = _pitch


## Où en est la marche : un pas entier = 1 (le bruit de pas tombe pile sur les nombres entiers).
func get_stride_phase() -> float:
	return float(_steps_done) - clampf(_stride_left / maxf(_stride_length, 0.01), 0.0, 1.0)


## Tourne la tête : angle.x vers la droite, angle.y vers le bas (radians).
func _turn_head(angle: Vector2) -> void:
	rotate_y(-angle.x)
	var vertical := angle.y
	if Settings.invert_mouse_y:
		vertical = -vertical
	_pitch = clampf(_pitch - vertical, -MAX_PITCH, MAX_PITCH)
	_head.rotation.x = _pitch


## Longueur d'une foulée (un bruit de pas) et volume : accroupi, on marche à pas feutrés.
const STRIDE_WALK: float = 0.85
const STRIDE_SPRINT: float = 1.2
const STRIDE_CROUCH: float = 0.6
const STEP_VOLUME_WALK: float = -15.0
const STEP_VOLUME_SPRINT: float = -10.0
const STEP_VOLUME_CROUCH: float = -27.0


## Un bruit de pas à chaque foulée, selon le sol sous les pieds (ManorPlan.floor_at).
func _update_footsteps(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	if not is_on_floor() or speed < 0.4:
		# Arrêté : le premier pas suivant sonne vite.
		_stride_left = minf(_stride_left, 0.25)
		return
	_stride_left -= speed * delta
	if _stride_left > 0.0:
		return
	var sprinting := speed > walk_speed * 1.15
	_stride_left = STRIDE_CROUCH if _is_crouching else (STRIDE_SPRINT if sprinting else STRIDE_WALK)
	_stride_length = _stride_left
	_steps_done += 1
	var volume := STEP_VOLUME_CROUCH if _is_crouching else (STEP_VOLUME_SPRINT if sprinting else STEP_VOLUME_WALK)
	Sfx.play_flat(self, Sfx.step_set(ManorPlan.floor_at(global_position)), volume)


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
	var looking := state == State.FREE or state == State.EXAMINING
	if looking and get_window().has_focus() and not Debug.scripted_run:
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
	_highlight.set_target(target)
	_update_prompt()


## L'invite d'action, recalculée à chaque image : une porte passe d'« Ouvrir » à « Fermer »...
func _update_prompt() -> void:
	var target := _interactor.target if _interactor.active else null
	var actions: Array[PackedStringArray] = []
	if target != null:
		actions = target.get_actions()
	_hud.set_actions(actions)


func _on_examine_closed() -> void:
	if not (_examine_view.is_open or _document_view.is_open or _code_lock_view.is_open):
		_set_state(State.FREE)


func _close_views() -> void:
	_examine_view.close()
	_document_view.close()
	_code_lock_view.close()


## Le personnage à qui l'on parle murmure pendant que sa réplique s'écrit.
func _on_line_shown(line: DialogueLine) -> void:
	if _talk_npc == null or not is_instance_valid(_talk_npc):
		return
	_talk_npc.set_voice(StringName(line.character) == _talk_npc.get_character_id() and _dialogue.is_typing())


func _quiet_talk_npc() -> void:
	if _talk_npc != null and is_instance_valid(_talk_npc):
		_talk_npc.set_voice(false)


func _on_dialogue_finished() -> void:
	_quiet_talk_npc()
	if _talk_npc != null and is_instance_valid(_talk_npc):
		_talk_npc.release()
	_talk_npc = null
	if state == State.TALKING:
		_set_state(State.FREE)


func _on_loop_ending(_reason: LoopManager.EndReason) -> void:
	_hud.hide_watch()
	if state == State.EXAMINING:
		_close_views()
	elif state == State.SEATED:
		_wait_panel.close()
	elif state == State.TALKING:
		_dialogue.close()
