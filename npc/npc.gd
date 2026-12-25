class_name Npc
extends CharacterBody3D
## Un personnage du manoir : son modèle 3D (ou une capsule de couleur s'il n'en a pas).
## Son plan (où il doit être, ce qu'il fait) vient de son NpcPlanner : (heure, drapeaux).
## Deux niveaux de simulation :
## - ABSTRACT : loin du joueur, ou temps accéléré. Il est posé là où le plan le place.
## - FULL : près du joueur à vitesse normale, ou retenu. Il marche vraiment (navigation,
##   collisions), et peut donc être en retard sur son plan.

signal state_changed(new_state: State)

enum Mode { ABSTRACT, FULL }
enum State {
	IDLE,  ## Arrivé, rien de spécial à faire.
	WALK,  ## En chemin.
	ACTIVITY,  ## Arrivé, fait son activité (lire, boire...).
	TALK,  ## Retenu par le joueur.
}

const GROUP: StringName = &"npcs"
## En dessous de cette distance au joueur, simulation complète.
const FULL_SIM_DISTANCE: float = 14.0
## Écart au plan toléré avant de le recaler d'un coup (quand on ne le voit pas).
const CATCH_UP_TOLERANCE: float = 0.6
const ARRIVE_DISTANCE: float = 0.3
## Distance maximale pour finir le trajet d'un pas (spot dans un fauteuil, hors zone de marche).
const LAST_STEP_DISTANCE: float = 1.2
const TURN_SPEED: float = 8.0
## Hauteur de marche qu'il peut monter en marchant (comme la zone de marche).
const STEP_HEIGHT: float = 0.26
## Écart toléré avec la zone de marche quand il marche. Au-delà (il quitte un fauteuil,
## on l'a bousculé...), il revient d'un pas sur la zone.
const OFF_MESH_TOLERANCE: float = 0.25
## Voix : volume, et filtre (en Hz) qui assourdit le son derrière une porte.
const VOICE_VOLUME_DB: float = -10.0
const VOICE_CLEAR_CUTOFF: float = 6000.0
const VOICE_MUFFLED_CUTOFF: float = 700.0
## Activités où le personnage est allongé par terre (mort, effondré).
const LYING_ACTIVITIES: Array[StringName] = [&"dead", &"collapsed"]
## Activité d'un personnage qui n'est pas au manoir (pas encore arrivé, ou reparti) : caché.
const AWAY_ACTIVITY: StringName = &"away"
## Vitesse de course quand il panique, en mètres par seconde réelle.
const PANIC_SPEED: float = 3.6
## Optimisation : hors de la vue (ou très loin), le personnage cesse de s'animer ; si en plus il est
## loin du joueur (et pas en simulation complète), il n'est remis à sa place que 4 fois par seconde.
## Sa place, son état et son emploi du temps se calculent toujours à partir de l'heure et des
## drapeaux : rien ne dépend de ses animations.
const FAR_DISTANCE: float = 25.0
const FAR_UPDATE_INTERVAL: float = 0.25
const ANIMATION_DISTANCE: float = 45.0
const VIEW_CHECK_INTERVAL: float = 0.25
## Au-delà de cette distance en un pas de la physique, il a été déplacé d'un coup : on ne glisse pas.
const SMOOTH_LIMIT: float = 1.0
## Rayon de la sphère qui l'englobe, pour savoir s'il est dans le champ de la caméra.
const VIEW_RADIUS: float = 1.2
## Bruitages (Sfx) : on entend ses pas et ce qu'il fait (verres, couverts, casseroles)
## seulement s'il est assez près de la caméra.
const SOUND_DISTANCE: float = 12.0
const STRIDE: float = 0.8
const STEP_VOLUME_DB: float = -20.0
## Les pas des autres ne s'entendent que de près, et jamais plus de quatre par seconde en tout : dans
## un hall plein de monde, trente personnes faisaient un frottement continu.
const STEP_DISTANCE: float = 7.0
const STEP_MIN_GAP_MSEC: int = 250
const ACTIVITY_VOLUME_DB: float = -12.0
## Le bruit de chaque activité qui en fait un, et l'intervalle entre deux bruits (secondes).
const ACTIVITY_SOUNDS: Dictionary[StringName, StringName] = {
	&"drink": &"glass_clink", &"aperitif": &"glass_clink", &"toast": &"glass_clink",
	&"serve_drinks": &"glass_clink", &"tea": &"glass_clink", &"wait_tea": &"glass_clink",
	&"eat": &"cutlery", &"serve_lunch": &"cutlery", &"serve_dinner": &"cutlery",
	&"cook": &"pot", &"prepare": &"pot",
}
const ACTIVITY_SOUND_MIN_GAP: float = 4.0
const ACTIVITY_SOUND_MAX_GAP: float = 11.0

@export var character: CharacterDef

var mode: Mode = Mode.ABSTRACT
var state: State = State.IDLE
var planner: NpcPlanner

var _gravity: float = 9.8
var _spots: Dictionary[StringName, Spot] = {}
var _talk_target: Node3D = null
var _debug_release_minute: int = -1
var _full_target: StringName = &""
var _full_arrived: bool = false
var _last_plan: NpcPlan
## Fait jouer les animations du modèle (absent si le personnage est une capsule).
var animator: CharacterAnimator
var _lying: bool = false
var _away: bool = false
## La place assise du spot visé (recherchée une fois par spot).
var _seat: NpcSeat
var _seat_spot: StringName = &"-"
## Le spot où il se trouvait vraiment quand le joueur l'a retenu (vide s'il était en chemin).
var _held_spot: StringName = &""
## Le dernier pas entendu, tous personnages confondus (millisecondes).
static var _last_step_msec: int = 0
## Ce qu'il reste à marcher avant son prochain pas, et à attendre avant le prochain bruit d'activité.
var _stride_left: float = 0.0
var _activity_sound_wait: float = 0.0
## Mise à jour espacée quand il est loin : temps avant la prochaine, et temps cumulé depuis la dernière.
var _far_wait: float = 0.0
var _far_delta: float = 0.0
## Le dernier point du plan posé au sol (pour ne pas refaire le rayon vers le sol s'il ne bouge pas).
var _ground_from: Vector3 = Vector3.INF
var _ground_point: Vector3 = Vector3.ZERO
## Animé ou figé (hors de la vue), vérifié toutes les VIEW_CHECK_INTERVAL secondes.
var _animated: bool = true
var _view_wait: float = 0.0
var _player_node: Node3D
## Fluidité : sa place et son orientation aux deux derniers pas de la physique (voir _process).
var _tick_previous: Vector3 = Vector3.ZERO
var _tick_current: Vector3 = Vector3.ZERO
var _tick_previous_yaw: float = 0.0
var _tick_current_yaw: float = 0.0
var _visual_height: float = 0.0

@onready var _agent: NavigationAgent3D = $NavigationAgent3D
@onready var _body_mesh: MeshInstance3D = $Visual/Body
@onready var _visual: Node3D = $Visual
@onready var _label: Label3D = $DebugLabel
@onready var _voice: AudioStreamPlayer3D = $Voice


func _ready() -> void:
	add_to_group(GROUP)
	_gravity = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
	# Les convives ne reposent pas tous leur verre au même instant, et les personnages
	# lointains ne se mettent pas tous à jour à la même image.
	_activity_sound_wait = randf_range(0.0, ACTIVITY_SOUND_MAX_GAP)
	_far_wait = randf() * FAR_UPDATE_INTERVAL
	_view_wait = randf() * VIEW_CHECK_INTERVAL
	if character == null:
		push_error("Personnage sans fiche (CharacterDef) : %s" % get_path())
		set_physics_process(false)
		return
	_build_visual()
	# Le murmure de sa voix est calculé maintenant (pendant le chargement) plutôt qu'à sa première
	# réplique, où il ferait un petit arrêt de l'image.
	VoiceSynth.create_babble(character.voice_pitch)
	planner = NpcPlanner.new(character, WorldState.flags, _resolve_spot, _find_path)
	Clock.time_jumped.connect(_on_time_jumped)
	NavigationServer3D.map_changed.connect(_on_map_changed)
	_snap_to_plan()
	set_process(false)


func _physics_process(delta: float) -> void:
	if _debug_release_minute >= 0 and Clock.minute >= _debug_release_minute:
		_debug_release_minute = -1
		release()
	# Loin du joueur et hors de sa vue : quelques mises à jour par seconde suffisent (il est posé
	# là où dit son plan). Visible, il bouge à chaque image (sinon il avancerait par petits sauts).
	if mode == Mode.ABSTRACT and not _animated and _is_far():
		_far_wait -= delta
		_far_delta += delta
		if _far_wait > 0.0:
			return
		_far_wait = FAR_UPDATE_INTERVAL
		delta = _far_delta
	_far_delta = 0.0
	var plan := get_plan()
	_update_mode(plan)
	if mode == Mode.ABSTRACT:
		_apply_abstract(plan, delta)
	else:
		_apply_full(plan, delta)
	_update_state(plan)
	_update_pose()
	_update_sounds(delta)
	_update_animation_lod(delta)
	if _animated and animator != null and animator.uses_shared_library():
		animator.drive(state, get_activity(), character.character_id, character.is_staff, _find_seat(plan), delta)
	_update_label()
	_remember_tick()


## La physique avance 60 fois par seconde, l'image peut être affichée bien plus souvent : entre deux
## pas, le modèle (pas le corps) glisse de l'ancienne place à la nouvelle. Seulement s'il bouge.
func _process(_delta: float) -> void:
	var fraction := clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
	var behind := _tick_previous.lerp(_tick_current, fraction) - _tick_current
	_visual.position = global_basis.inverse() * behind + Vector3(0.0, _visual_height, 0.0)
	_visual.rotation.y = lerp_angle(_tick_previous_yaw, _tick_current_yaw, fraction) - _tick_current_yaw


func _remember_tick() -> void:
	var here := global_position
	var follows := _animated and _tick_current.distance_squared_to(here) < SMOOTH_LIMIT * SMOOTH_LIMIT
	_tick_previous = _tick_current if follows else here
	_tick_previous_yaw = _tick_current_yaw if follows else rotation.y
	_tick_current = here
	_tick_current_yaw = rotation.y
	var moving := not _tick_previous.is_equal_approx(_tick_current) or absf(angle_difference(_tick_previous_yaw, _tick_current_yaw)) > 0.0005
	if moving != is_processing():
		set_process(moving)
		if not moving:
			_visual.position = Vector3(0.0, _visual_height, 0.0)
			_visual.rotation.y = 0.0


## Où est son visage (pour le regard du joueur) : l'os de la tête, ou une hauteur d'homme.
func get_head_position() -> Vector3:
	if animator != null:
		var head := animator.get_head_position()
		if head != Vector3.INF:
			return head
	return global_position + Vector3.UP * 1.55


## Le joueur (gardé en mémoire : le chercher à chaque image coûte).
func _get_player() -> Node3D:
	if _player_node == null or not is_instance_valid(_player_node) or not _player_node.is_inside_tree():
		_player_node = get_tree().get_first_node_in_group(Player.GROUP) as Node3D
	return _player_node


## Vrai s'il est assez loin du joueur pour être mis à jour moins souvent (et pas retenu).
func _is_far() -> bool:
	var player := _get_player()
	if player == null or is_busy():
		return false
	return player.global_position.distance_squared_to(global_position) > FAR_DISTANCE * FAR_DISTANCE


## Hors du champ de la caméra, très loin ou caché : ses animations s'arrêtent (figé).
func _update_animation_lod(delta: float) -> void:
	if animator == null:
		return
	_view_wait -= delta
	if _view_wait > 0.0:
		return
	_view_wait = VIEW_CHECK_INTERVAL
	var wanted := visible and _is_in_view(get_viewport().get_camera_3d())
	if wanted != _animated:
		_animated = wanted
		animator.set_enabled(wanted)


## Vrai si la caméra peut le voir : assez près et dans son champ (une sphère autour du corps).
func _is_in_view(camera: Camera3D) -> bool:
	if camera == null:
		return true
	var center := global_position + Vector3.UP * 0.9
	if camera.global_position.distance_squared_to(center) > ANIMATION_DISTANCE * ANIMATION_DISTANCE:
		return false
	for plane: Plane in camera.get_frustum():
		if plane.distance_to(center) > VIEW_RADIUS:
			return false
	return true


## Ses pas quand il marche, et le bruit de son activité (un verre qu'on repose, des couverts).
func _update_sounds(delta: float) -> void:
	if mode != Mode.FULL or _lying or _away or not visible:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var distance := camera.global_position.distance_to(global_position)
	if distance > SOUND_DISTANCE:
		return
	if state == State.WALK:
		var speed := Vector2(velocity.x, velocity.z).length()
		if speed < 0.3:
			return
		_stride_left -= speed * delta
		if _stride_left <= 0.0:
			_stride_left = STRIDE
			var now := Time.get_ticks_msec()
			if distance > STEP_DISTANCE or now - _last_step_msec < STEP_MIN_GAP_MSEC:
				return
			_last_step_msec = now
			Sfx.play_at(self, Sfx.step_set(ManorPlan.floor_at(global_position)), global_position, STEP_VOLUME_DB)
		return
	var sound: StringName = ACTIVITY_SOUNDS.get(get_activity(), &"")
	if state != State.ACTIVITY or sound == &"":
		return
	_activity_sound_wait -= delta
	if _activity_sound_wait > 0.0:
		return
	_activity_sound_wait = randf_range(ACTIVITY_SOUND_MIN_GAP, ACTIVITY_SOUND_MAX_GAP)
	Sfx.play_at(self, sound, global_position + Vector3.UP * 0.9, ACTIVITY_VOLUME_DB)


## Le plan à l'instant présent.
func get_plan() -> NpcPlan:
	_last_plan = planner.get_plan(Clock.get_precise_minute())
	return _last_plan


# --- Retenir le personnage ----------------------------------------------------

## Vrai si le joueur le retient (conversation). Se lit dans les drapeaux.
func is_busy() -> bool:
	return planner != null and planner.is_held_now()


## Le joueur le retient : il s'arrête et se tourne vers lui. Le temps continue de passer.
func hold(by: Node3D = null) -> void:
	_talk_target = by
	# Arrêté en chemin, il reste debout : la chaise de sa destination n'est pas la sienne.
	if not is_busy():
		var plan := get_plan()
		var in_place := _full_arrived if mode == Mode.FULL else plan.arrived
		_held_spot = (_full_target if mode == Mode.FULL else plan.get_spot_id()) if in_place else &""
	WorldState.clear_flag(character.get_released_flag())
	WorldState.clear_flag(character.get_held_flag())
	WorldState.set_flag(character.get_held_flag(), global_position)
	_update_mode(get_plan())


## Le joueur le relâche : il repart vers son spot en se dépêchant.
func release() -> void:
	_talk_target = null
	if is_busy():
		WorldState.set_flag(character.get_released_flag(), global_position)
	# Sans attendre l'image suivante : sa présence compte tout de suite pour les événements.
	_update_mode(get_plan())


## Le retient pendant un certain nombre de minutes de jeu (outil de debug).
func hold_for(minutes: int) -> void:
	hold()
	_debug_release_minute = Clock.minute + maxi(minutes, 1)


# --- L'enfermer --------------------------------------------------------------------

## Une porte vient d'être verrouillée sur lui : il attend à ce spot, quoi que dise son programme.
func lock_in(wait_spot: StringName) -> void:
	WorldState.clear_flag(character.get_freed_flag())
	WorldState.clear_flag(character.get_locked_flag())
	WorldState.set_flag(character.get_locked_flag(), wait_spot)
	_update_mode(get_plan())


## La porte est rouverte : il reprend son programme en se dépêchant.
func free_from_lock() -> void:
	if is_locked_in():
		WorldState.set_flag(character.get_freed_flag(), global_position)
	_update_mode(get_plan())


## Vrai s'il est enfermé en ce moment. Se lit dans les drapeaux.
func is_locked_in() -> bool:
	return planner != null and planner.is_locked_now()


## Vrai s'il se trouve dans cette pièce (arrivé à un spot de la pièce, retenu ou non).
func is_in_room(room: String) -> bool:
	var plan := get_plan()
	var arrived := _full_arrived if mode == Mode.FULL else plan.arrived
	return (arrived or plan.held) and Spot.matches(plan.get_spot_id(), room)


# --- Présence (pour les événements) ------------------------------------------

## Vrai s'il est en ce moment à ce spot (ou dans cette pièce), arrivé et libre.
func is_present(spot_query: String) -> bool:
	if is_busy():
		return false
	if mode == Mode.FULL:
		return _full_arrived and Spot.matches(_full_target, spot_query)
	return planner.is_at(spot_query, Clock.get_precise_minute())


## Même question pour une autre minute, d'après le plan seul (saut dans le temps).
func is_present_at_minute(spot_query: String, minute: float) -> bool:
	return planner.is_at(spot_query, minute)


# --- Voix (conversations entre personnages) -------------------------------------

## Fait parler le personnage (un murmure en 3D) ou le fait taire.
## muffled : le joueur l'entend à travers une porte (son assourdi).
func set_voice(speaking: bool, muffled: bool = false) -> void:
	if not speaking:
		if _voice.playing:
			_voice.stop()
		return
	if _voice.stream == null:
		_voice.stream = VoiceSynth.create_babble(character.voice_pitch)
	_voice.attenuation_filter_cutoff_hz = VOICE_MUFFLED_CUTOFF if muffled else VOICE_CLEAR_CUTOFF
	_voice.volume_db = VOICE_VOLUME_DB - (6.0 if muffled else 0.0)
	if not _voice.playing:
		_voice.play(randf() * VoiceSynth.LOOP_SECONDS)


func is_speaking() -> bool:
	return _voice.playing


# --- Infos ---------------------------------------------------------------------

func get_character_id() -> StringName:
	return character.character_id if character != null else &""


func get_activity() -> StringName:
	return _last_plan.get_activity() if _last_plan != null else &"idle"


func get_spot_id() -> StringName:
	return _last_plan.get_spot_id() if _last_plan != null else &""


func get_state_name() -> String:
	return String(State.find_key(state))


func get_mode_name() -> String:
	return String(Mode.find_key(mode))


## Les personnages de la scène, rangés par identifiant.
static func get_all(tree: SceneTree) -> Dictionary[StringName, Npc]:
	var result: Dictionary[StringName, Npc] = {}
	for node: Node in tree.get_nodes_in_group(GROUP):
		var npc := node as Npc
		if npc != null and npc.character != null:
			result[npc.character.character_id] = npc
	return result


# --- Simulation ----------------------------------------------------------------

func _update_mode(plan: NpcPlan) -> void:
	var player := _get_player()
	var normal_speed := Clock.running and Clock.get_effective_scale() <= 1.01
	var near := player != null and player.global_position.distance_to(global_position) < FULL_SIM_DISTANCE
	var wanted := Mode.ABSTRACT
	if is_busy() or (near and normal_speed):
		wanted = Mode.FULL
	elif mode == Mode.FULL and normal_speed:
		# En retard sur son plan et sous les yeux du joueur : il continue à marcher pour de vrai.
		if global_position.distance_to(plan.position) > CATCH_UP_TOLERANCE and _is_visible_to_player():
			wanted = Mode.FULL
	if wanted == mode:
		return
	mode = wanted
	if mode == Mode.FULL:
		_full_target = plan.get_spot_id()
		_agent.target_position = plan.target_position
		_full_arrived = plan.arrived and global_position.distance_to(plan.target_position) < ARRIVE_DISTANCE


func _apply_abstract(plan: NpcPlan, delta: float) -> void:
	# Le rayon vers le sol seulement s'il a bougé (assis, il reste au même endroit des heures).
	if not plan.position.is_equal_approx(_ground_from):
		_ground_from = plan.position
		_ground_point = _on_ground(plan.position)
	if not global_position.is_equal_approx(_ground_point):
		global_position = _ground_point
	velocity = Vector3.ZERO
	_face(plan.forward, delta, Clock.get_effective_scale() > 1.01)


func _apply_full(plan: NpcPlan, delta: float) -> void:
	if is_busy():
		velocity.x = 0.0
		velocity.z = 0.0
		if _talk_target != null and is_instance_valid(_talk_target):
			_face(_talk_target.global_position - global_position, delta, false)
		_move_with_gravity(delta)
		return
	if plan.get_spot_id() != _full_target:
		_full_target = plan.get_spot_id()
		_full_arrived = false
		_agent.target_position = plan.target_position
	if _full_arrived:
		velocity = Vector3.ZERO
		global_position = plan.target_position
		_face(plan.target_forward, delta, false)
		return
	_step_back_on_navmesh()
	var to_target := plan.target_position - global_position
	# Au même étage seulement : passer sous un spot de l'étage, ce n'est pas y être arrivé.
	var same_floor := absf(to_target.y) < 1.0
	to_target.y = 0.0
	var finished := _agent.is_navigation_finished() and to_target.length() < LAST_STEP_DISTANCE and same_floor
	if (to_target.length() < ARRIVE_DISTANCE and same_floor) or finished:
		_full_arrived = true
		global_position = plan.target_position
		velocity = Vector3.ZERO
		return
	var direction := to_target
	if NavPaths.is_ready(get_world_3d()) and not _agent.is_navigation_finished():
		direction = _agent.get_next_path_position() - global_position
		direction.y = 0.0
		if direction.length() < 0.05:
			direction = to_target
	direction = direction.normalized()
	# Jamais plus loin que son but en une seule image : quand le temps s'accélère, il le dépassait,
	# faisait demi-tour et tournait autour sans jamais arriver (un événement pouvait être manqué).
	var speed := minf(_get_physical_speed(plan), to_target.length() / maxf(delta, 0.0001)) if same_floor else _get_physical_speed(plan)
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	_move_with_gravity(delta)
	_face(direction, delta, false)


## Vitesse réelle en m/s. S'il est en retard sur son plan, il se dépêche.
func _get_physical_speed(plan: NpcPlan) -> float:
	var meters_per_minute := plan.speed if plan.speed > 0.0 else character.walk_speed
	if plan.arrived:
		meters_per_minute = character.walk_speed * NpcPlanner.HURRY_FACTOR
	var seconds_per_minute := Clock.seconds_per_game_hour / float(GameClock.MINUTES_PER_HOUR)
	var speed := meters_per_minute / seconds_per_minute * Clock.speed_multiplier
	# Panique : il court, même si le temps est ralenti.
	if plan.get_activity() == &"panic":
		speed = maxf(speed, PANIC_SPEED * Clock.speed_multiplier)
	return speed


func _move_with_gravity(delta: float) -> void:
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= _gravity * delta
	var wanted := Vector3(velocity.x, 0.0, velocity.z) * delta
	var start := global_position
	move_and_slide()
	if is_on_wall() and wanted.length() > 0.0001:
		var progress := Vector3(global_position.x - start.x, 0.0, global_position.z - start.z)
		if progress.length() < wanted.length() * 0.5:
			_try_step_up(wanted)


## Pose une position du plan sur le sol (le plan suit la zone de marche, un peu au-dessus du sol).
func _on_ground(point: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.3, point + Vector3.DOWN * 0.3, 1)
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return point
	return Vector3(point.x, (hit[&"position"] as Vector3).y, point.z)


## S'il est hors de la zone de marche (il se lève d'un fauteuil...), il y revient d'un pas.
func _step_back_on_navmesh() -> void:
	var world := get_world_3d()
	if not NavPaths.is_ready(world):
		return
	var closest := NavigationServer3D.map_get_closest_point(world.navigation_map, global_position)
	var gap := Vector2(closest.x - global_position.x, closest.z - global_position.z).length()
	if gap > OFF_MESH_TOLERANCE:
		global_position = _on_ground(closest)
		velocity = Vector3.ZERO


## Bloqué par une marche d'escalier : on essaie de monter dessus.
func _try_step_up(motion: Vector3) -> void:
	var up := Vector3.UP * STEP_HEIGHT
	if test_move(global_transform, up):
		return  # Pas la place au-dessus.
	var raised := global_transform.translated(up)
	var forward := motion.normalized() * maxf(motion.length(), 0.05)
	if test_move(raised, forward):
		return  # Un vrai mur, pas une marche.
	global_position += up + forward
	apply_floor_snap()


func _update_state(plan: NpcPlan) -> void:
	var new_state := State.WALK
	var arrived := _full_arrived if mode == Mode.FULL else plan.arrived
	if is_busy():
		new_state = State.TALK
	elif arrived:
		new_state = State.IDLE if plan.get_activity() == &"idle" else State.ACTIVITY
	if new_state != state:
		state = new_state
		state_changed.emit(state)


## Met le modèle 3D de la fiche à la place de la capsule (s'il y en a un).
func _build_visual() -> void:
	if character.model == null:
		_body_mesh.material_override = ToonMaterial.make(character.body_color)
		return
	var model := character.model.instantiate()
	model.name = &"Model"
	_visual.add_child(model)
	# La capsule et son visage ne servent plus.
	for child: Node in [_body_mesh, $Visual/Face]:
		_visual.remove_child(child)
		child.queue_free()
	_body_mesh = null
	animator = CharacterAnimator.new()
	animator.name = &"Animator"
	add_child(animator)
	if animator.setup(model) and not animator.uses_shared_library():
		state_changed.connect(func(new_state: State) -> void: animator.play_for(new_state, get_activity()))
		animator.play_for(state, get_activity())
	elif animator.uses_shared_library():
		animator.play_for(state, get_activity())


## La place assise du spot où il est arrivé (null s'il marche ou si le spot n'en a pas).
## Retenu par le joueur, il garde la place où il est : son plan, lui, vise peut-être déjà un autre
## spot (il s'asseyait dans le vide, puis son image glissait jusqu'à la chaise d'une autre pièce).
func _find_seat(plan: NpcPlan) -> NpcSeat:
	if state == State.WALK or plan == null:
		return null
	var spot_id := _held_spot if state == State.TALK else plan.get_spot_id()
	if spot_id == &"":
		return null
	if spot_id != _seat_spot:
		_seat_spot = spot_id
		_seat = NpcSeat.find_near(get_tree(), global_position if state == State.TALK else plan.target_position)
	return _seat if is_instance_valid(_seat) else null


## Vrai s'il est allongé par terre (mort ou effondré).
func is_lying() -> bool:
	return _lying


## Vrai s'il n'est pas au manoir (arrivé au bout de l'avenue avec l'activité « away »).
func is_away() -> bool:
	return _away


## Couche le personnage quand son activité le demande. On ne lui parle plus, on ne le heurte plus.
## Le cache quand il n'est pas au manoir.
func _update_pose() -> void:
	var away := _last_plan != null and _last_plan.arrived and get_activity() == AWAY_ACTIVITY
	if away != _away:
		_away = away
		visible = not away
		($CollisionShape3D as CollisionShape3D).disabled = away or _lying
		($Interactable as Interactable).enabled = not away and not _lying
	var lying := state == State.ACTIVITY and LYING_ACTIVITIES.has(get_activity())
	if lying == _lying:
		return
	_lying = lying
	($CollisionShape3D as CollisionShape3D).disabled = lying or _away
	($Interactable as Interactable).enabled = not lying and not _away
	# Sans animation de chute, on couche le modèle (ou la capsule) sur le sol.
	if animator == null or not animator.has_lying_animation():
		_visual.rotation.x = -PI / 2.0 if lying else 0.0
		_visual_height = 0.3 if lying else 0.0
		_visual.position.y = _visual_height


## Vrai si le personnage a un vrai modèle 3D (pas la capsule).
func has_model() -> bool:
	return _visual.has_node(^"Model")


func _update_label() -> void:
	_label.visible = Debug.overlay_visible
	if _label.visible:
		_label.text = "%s\n%s · %s\n%s" % [tr(character.name_key), get_activity(), get_spot_id(), get_mode_name()]


func _snap_to_plan() -> void:
	mode = Mode.ABSTRACT
	var plan := get_plan()
	global_position = _on_ground(plan.position)
	velocity = Vector3.ZERO
	_face(plan.forward, 0.0, true)


## Tourne le personnage vers une direction (horizontale).
func _face(direction: Vector3, delta: float, instant: bool) -> void:
	direction.y = 0.0
	if direction.length() < 0.001:
		return
	var target_yaw := atan2(-direction.x, -direction.z)
	if instant:
		rotation.y = target_yaw
	else:
		rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-TURN_SPEED * delta))


func _is_visible_to_player() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var head := global_position + Vector3.UP * 1.5
	if not camera.is_position_in_frustum(head):
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, head, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _resolve_spot(spot_id: StringName) -> Variant:
	var spot: Spot = _spots.get(spot_id)
	if spot == null or not is_instance_valid(spot):
		_spots = Spot.get_all(get_tree())
		spot = _spots.get(spot_id)
	return spot.global_transform if spot != null else null


func _find_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	return NavPaths.find_path(get_world_3d(), from, to)


func _on_time_jumped(_minute: int) -> void:
	# Un peu plus tard : le chef d'orchestre doit d'abord rejouer les événements sautés,
	# qui peuvent changer le programme (thé servi, robe tachée...).
	_snap_to_plan.call_deferred()


func _on_map_changed(map: RID) -> void:
	if is_inside_tree() and map == get_world_3d().navigation_map:
		planner.invalidate()
