class_name CharacterAnimator
extends Node
## Fait jouer les animations du modèle 3D d'un personnage selon ce qu'il fait.
## Npc l'ajoute tout seul quand la fiche du personnage a un modèle.
##
## Deux cas :
## - les personnages du manoir (tools/blender/make_characters.py) n'ont pas d'animations à eux :
##   ils partagent toutes celles de la bibliothèque commune (même squelette pour tous). On choisit
##   l'animation selon l'activité (boire, danser, travailler…), la place assise s'il y en a une,
##   et la vitesse de la marche suit la vitesse réelle (les pieds ne glissent pas).
## - un modèle qui a ses propres animations (le majordome de test) : on cherche un nom qui contient
##   le mot voulu (« Walk », « CharacterArmature|Walk »…), sans tenir compte des majuscules.

## Durée du fondu entre deux animations, en secondes.
const BLEND_TIME: float = 0.3
## La bibliothèque d'animations partagée (le squelette seul et ses animations).
const SHARED_LIBRARY_PATH: String = "res://assets/models/characters/shared/character_animations.glb"
## Chemin du squelette dans les modèles du manoir (comme dans la bibliothèque partagée).
const SHARED_SKELETON_PATH: NodePath = ^"Armature/Skeleton3D"
## Le seul os qui garde sa position animée (il monte et descend) ; les autres ne font que tourner,
## pour respecter la taille de chacun.
const MOVING_BONE: StringName = &"pelvis"
const HEAD_BONE: StringName = &"Head"
const NECK_BONE: StringName = &"neck_01"
## Le visage est un peu au-dessus de la base du crâne (m).
const FACE_ABOVE_HEAD_BONE: float = 0.09

## Mots cherchés pour chaque état, dans l'ordre de préférence (modèles qui ont leurs animations).
const WORDS: Dictionary[StringName, PackedStringArray] = {
	&"walk": ["walk", "run"],
	&"idle": ["idle", "stand"],
	&"talk": ["talk", "idle", "stand"],
}
## Mots cherchés pour certaines activités (les autres cherchent leur propre nom).
const ACTIVITY_WORDS: Dictionary[StringName, PackedStringArray] = {
	&"dead": ["death", "die", "dead"],
	&"collapsed": ["death", "die", "dead"],
	&"panic": ["run", "walk"],
	&"dance": ["dance", "idle"],
}
## Activités jouées une seule fois (on reste sur la dernière image).
const ONE_SHOT_ACTIVITIES: Array[StringName] = [&"dead", &"collapsed"]

## Bibliothèque partagée, debout : activité -> animation qui tourne en boucle.
const STANDING: Dictionary[StringName, StringName] = {
	&"talk": &"talk", &"chat": &"talk", &"greet": &"talk", &"welcome": &"talk", &"speech": &"talk",
	&"take_speech": &"talk", &"speech_rehearsal": &"talk", &"rehearse": &"talk", &"confront": &"talk",
	&"complain": &"talk", &"report": &"talk", &"sing": &"talk", &"play": &"talk",
	&"dance": &"dance",
	&"phone": &"phone",
	&"guard": &"fold_arms", &"watch": &"fold_arms", &"watch_arrivals": &"fold_arms", &"wait_midnight": &"fold_arms",
	&"panic": &"no", &"distraught": &"no", &"scream": &"hit",
	&"drunk": &"lean",
	&"hide": &"crouch", &"snoop": &"crouch",
	&"aim": &"aim", &"take_revolver": &"pickup",
	&"dead": &"death", &"collapsed": &"death",
}
## Bibliothèque partagée, debout : activité -> geste fait de temps en temps (sur l'attente).
const GESTURES: Dictionary[StringName, StringName] = {
	&"drink": &"drink", &"aperitif": &"drink", &"toast": &"drink", &"tea": &"drink", &"wait_tea": &"drink",
	&"smoke": &"drink", &"eat": &"drink",
	&"work": &"interact", &"serve": &"interact", &"serve_tea": &"interact", &"serve_lunch": &"interact",
	&"serve_drinks": &"interact", &"serve_dinner": &"interact", &"prepare": &"interact",
	&"prepare_toast": &"interact", &"polish": &"interact", &"cook": &"interact", &"fetch": &"interact",
	&"help": &"interact", &"count": &"interact", &"dress": &"interact", &"dress_for_dinner": &"interact",
	&"change_dress": &"interact", &"develop": &"interact", &"shave": &"interact", &"wind_clock": &"interact",
	&"check": &"interact", &"photo": &"interact", &"read": &"interact", &"write": &"interact",
	&"check_time": &"yes",
}
## Travaux propres à certains personnages (activité « work ») : animation en boucle.
const CHARACTER_WORK: Dictionary[StringName, StringName] = {
	&"gardener": &"water",
	&"technician": &"kneel_work",
	&"technician_2": &"kneel_work",
}
## Assis : activités où l'on parle (les autres restent assis tranquilles).
const SEATED_TALK: Array[StringName] = [&"talk", &"chat", &"eat", &"play", &"greet", &"complain", &"confront", &"toast", &"aperitif"]
## Activités où le personnage se couche ou tombe : jamais assis.
const NEVER_SEATED: Array[StringName] = [&"dead", &"collapsed", &"dance", &"panic", &"hide", &"snoop", &"aim", &"take_revolver",
	&"serve", &"confront", &"help"]
## Animations jouées une seule fois (les autres tournent en boucle).
const SHARED_ONE_SHOTS: Array[StringName] = [&"sit_down", &"stand_up", &"death", &"interact", &"pickup",
	&"shoot", &"hit", &"drink", &"yes", &"lie_up", &"search", &"knockback"]
## Vitesse naturelle des marches (m/s) : l'animation est accélérée ou ralentie pour la suivre.
const NATURAL_SPEEDS: Dictionary[StringName, float] = {
	&"walk": 0.97, &"walk_formal": 0.97, &"carry_walk": 0.65, &"jog": 5.26, &"crouch_walk": 0.75,
}
## Au-delà de cette vitesse (m/s), on court.
const JOG_SPEED: float = 2.3
## Hauteur du bassin au-dessus de l'assise quand on est assis (m).
const PELVIS_ABOVE_SEAT: float = 0.1
## Temps entre deux gestes (s).
const GESTURE_DELAY: Vector2 = Vector2(4.0, 9.0)

static var _shared_library: AnimationLibrary

var _player: AnimationPlayer
var _current: StringName = &""
var _shared: bool = false
var _model: Node3D
var _skeleton: Skeleton3D
var _pelvis_index: int = -1
var _head_index: int = -1
var _head_look: HeadLook
var _seat: NpcSeat
var _last_position: Vector3
var _has_last_position: bool = false
var _speed: float = 0.0
var _gesture_left: float = 0.0
var _gesture_playing: bool = false
var _base: StringName = &""
## Vrai à la première image après un gel (il revient dans le champ de la caméra).
var _resuming: bool = false


## Prépare les animations du modèle. Renvoie faux s'il ne peut pas en jouer.
func setup(model: Node) -> bool:
	_model = model as Node3D
	var players := model.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty() and not (players[0] as AnimationPlayer).get_animation_list().is_empty():
		_player = players[0] as AnimationPlayer
		return true
	_skeleton = model.get_node_or_null(SHARED_SKELETON_PATH) as Skeleton3D
	var library := get_shared_library()
	if _skeleton == null or library == null:
		return false
	_pelvis_index = _skeleton.find_bone(MOVING_BONE)
	_head_index = _skeleton.find_bone(HEAD_BONE)
	_player = AnimationPlayer.new()
	_player.name = &"SharedAnimations"
	model.add_child(_player)
	_player.root_node = _player.get_path_to(model)
	_player.add_animation_library(&"", library)
	var npc := get_parent() as Npc
	if npc != null and _head_index >= 0:
		_head_look = HeadLook.new()
		_head_look.name = &"HeadLook"
		_head_look.setup(npc, _head_index, _skeleton.find_bone(NECK_BONE))
		_skeleton.add_child(_head_look)
	_shared = true
	return true


## Fige ou relance les animations (optimisation : un personnage qu'on ne voit pas ne s'anime pas).
## Seule l'image est figée : sa place, son état et son emploi du temps continuent sans elle.
func set_enabled(value: bool) -> void:
	if _player == null or _player.active == value:
		return
	_player.active = value
	if _head_look != null:
		_head_look.active = value
	if not value:
		return
	# Il revient dans le champ : on ne mesure pas sa vitesse sur le temps où il était figé, et ce
	# qu'il a commencé hors de la vue (tomber, s'asseoir) est déjà fini : on ne le voit pas le refaire.
	_has_last_position = false
	_resuming = true
	_finish_one_shot()


## Saute à la fin de l'animation en cours si elle ne tourne pas en boucle (la chute d'un mort).
func _finish_one_shot() -> void:
	var playing := _player.current_animation
	if playing.is_empty():
		return
	var animation := _player.get_animation(playing)
	if animation != null and animation.loop_mode == Animation.LOOP_NONE:
		_player.seek(animation.length, true)


## Où est le visage dans le monde (Vector3.INF si le modèle n'a pas d'os de tête connu).
func get_head_position() -> Vector3:
	if _skeleton == null or _head_index < 0:
		return Vector3.INF
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_head_index).origin + Vector3.UP * FACE_ABOVE_HEAD_BONE


## Vrai si le modèle joue les animations de la bibliothèque partagée.
func uses_shared_library() -> bool:
	return _shared


## L'animation en cours (son nom dans le modèle), vide s'il n'y en a pas.
func get_current() -> StringName:
	return _current


## La place assise occupée (null si debout).
func get_seat() -> NpcSeat:
	return _seat


## Choisit et lance l'animation qui va avec l'état du personnage (sans place ni vitesse).
func play_for(state: Npc.State, activity: StringName) -> void:
	if _player == null:
		return
	if _shared:
		_play(choose_shared(state, activity, &"", null, 0.0, false))
		return
	var wanted := &""
	match state:
		Npc.State.WALK:
			wanted = find_animation(_player, WORDS[&"walk"])
		Npc.State.TALK:
			wanted = find_animation(_player, WORDS[&"talk"])
		Npc.State.ACTIVITY:
			wanted = find_animation(_player, ACTIVITY_WORDS.get(activity, PackedStringArray([String(activity)])))
	if wanted.is_empty():
		wanted = find_animation(_player, WORDS[&"idle"])
	if wanted.is_empty() or wanted == _current:
		return
	_current = wanted
	var animation := _player.get_animation(wanted)
	if animation != null:
		var one_shot := state == Npc.State.ACTIVITY and ONE_SHOT_ACTIVITIES.has(activity)
		animation.loop_mode = Animation.LOOP_NONE if one_shot else Animation.LOOP_LINEAR
	_player.play(wanted, BLEND_TIME)


## Appelé à chaque image par le personnage : état, activité, place assise éventuelle.
## La vitesse se mesure au déplacement du personnage.
func drive(state: Npc.State, activity: StringName, character_id: StringName, is_staff: bool, seat: NpcSeat, delta: float) -> void:
	if _player == null:
		return
	var owner_node := get_parent() as Node3D
	if owner_node != null and delta > 0.0:
		var position := owner_node.global_position
		if _has_last_position:
			var moved := Vector2(position.x - _last_position.x, position.z - _last_position.z).length() / delta
			# Lissé : un saut dans le temps ne fait pas courir le personnage.
			_speed = lerpf(_speed, minf(moved, 12.0), 1.0 - exp(-8.0 * delta))
		_last_position = position
		_has_last_position = true
	if not _shared:
		return  # Les modèles qui ont leurs animations suivent l'état (play_for).
	_seat = seat if state != Npc.State.WALK and not NEVER_SEATED.has(activity) else null
	var wanted := choose_shared(state, activity, character_id, _seat, _speed, is_staff)
	var instant := _resuming
	_resuming = false
	_update_gesture(state, activity, wanted, delta)
	if not _gesture_playing:
		_play(wanted, instant)
	if NATURAL_SPEEDS.has(_current) and state == Npc.State.WALK:
		_player.speed_scale = clampf(_speed / NATURAL_SPEEDS[_current], 0.4, 3.0)
	else:
		_player.speed_scale = 1.0
	_align_on_seat(delta, instant)


## L'animation de la bibliothèque partagée pour cet état, cette activité, cette place, cette vitesse.
static func choose_shared(state: Npc.State, activity: StringName, character_id: StringName, seat: NpcSeat, speed: float, is_staff: bool) -> StringName:
	match state:
		Npc.State.WALK:
			if activity == &"panic" or speed > JOG_SPEED:
				return &"jog"
			if is_staff and String(activity).begins_with("serve"):
				return &"carry_walk"
			return &"walk" if is_staff else &"walk_formal"
		Npc.State.TALK:
			return &"sit_talk" if seat != null else &"talk"
	if seat != null:
		return &"sit_talk" if SEATED_TALK.has(activity) else &"sit"
	if state == Npc.State.IDLE:
		return &"idle"
	if activity == &"work" and CHARACTER_WORK.has(character_id):
		return CHARACTER_WORK[character_id]
	return STANDING.get(activity, &"idle")


## La bibliothèque partagée, chargée une fois pour tous : seules les rotations des os (et la
## position du bassin) sont gardées, et chaque animation sait si elle tourne en boucle.
static func get_shared_library() -> AnimationLibrary:
	if _shared_library != null:
		return _shared_library
	if not ResourceLoader.exists(SHARED_LIBRARY_PATH):
		return null
	var scene := load(SHARED_LIBRARY_PATH) as PackedScene
	var root := scene.instantiate()
	var players := root.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		root.free()
		return null
	var source := players[0] as AnimationPlayer
	var library := AnimationLibrary.new()
	for animation_name: StringName in source.get_animation_list():
		var animation := (source.get_animation(animation_name)).duplicate(true) as Animation
		for track: int in range(animation.get_track_count() - 1, -1, -1):
			var bone := animation.track_get_path(track).get_concatenated_subnames()
			var type := animation.track_get_type(track)
			var keep := type == Animation.TYPE_ROTATION_3D and bone != "root"
			keep = keep or (type == Animation.TYPE_POSITION_3D and bone == String(MOVING_BONE))
			if not keep:
				animation.remove_track(track)
		animation.loop_mode = Animation.LOOP_NONE if SHARED_ONE_SHOTS.has(animation_name) else Animation.LOOP_LINEAR
		library.add_animation(animation_name, animation)
	root.free()
	_shared_library = library
	return library


## Vrai si le modèle sait tomber (une animation de mort).
func has_lying_animation() -> bool:
	return _player != null and not find_animation(_player, ACTIVITY_WORDS[&"dead"]).is_empty()


## Le nom de la première animation qui contient un des mots (dans l'ordre des mots).
static func find_animation(player: AnimationPlayer, words: PackedStringArray) -> StringName:
	var names := player.get_animation_list()
	for word: String in words:
		if word.is_empty():
			continue
		# D'abord un nom qui finit par le mot (« Armature|Walk »), puis un nom qui le contient.
		for animation_name: String in names:
			if animation_name.to_lower().get_slice("|", animation_name.count("|")) == word:
				return StringName(animation_name)
		for animation_name: String in names:
			if animation_name.to_lower().contains(word):
				return StringName(animation_name)
	return &""


## instant : tout de suite, sans fondu ni mouvement pour s'asseoir, et une animation qui ne
## tourne pas en boucle est déjà finie (il revient dans le champ après un gel).
func _play(wanted: StringName, instant: bool = false) -> void:
	if wanted == _current or not _player.has_animation(wanted):
		if instant:
			_finish_one_shot()
		return
	# On s'assoit avec le mouvement pour s'asseoir, puis on reste assis.
	var sitting_down := not instant and (wanted == &"sit" or wanted == &"sit_talk") and _current != &"sit" and _current != &"sit_talk" \
		and _current != &"" and _player.has_animation(&"sit_down")
	_current = wanted
	if sitting_down:
		_player.play(&"sit_down", BLEND_TIME)
		_player.queue(wanted)
	elif instant:
		_player.clear_queue()
		_player.play(wanted, 0.0)
		_finish_one_shot()
		_player.advance(0.0)
	else:
		_player.play(wanted, BLEND_TIME)


## Les gestes de temps en temps (boire une gorgée, poser quelque chose…), sur l'animation d'attente.
func _update_gesture(state: Npc.State, activity: StringName, base: StringName, delta: float) -> void:
	var gesture: StringName = GESTURES.get(activity, &"") if state == Npc.State.ACTIVITY and base == &"idle" else &""
	if _gesture_playing:
		if gesture.is_empty() or not _player.is_playing() or _player.current_animation != String(gesture):
			_gesture_playing = false
		return
	if gesture.is_empty() or not _player.has_animation(gesture):
		_gesture_left = randf_range(1.0, GESTURE_DELAY.x)
		return
	_gesture_left -= delta
	if _gesture_left > 0.0:
		return
	_gesture_left = randf_range(GESTURE_DELAY.x, GESTURE_DELAY.y)
	_gesture_playing = true
	_player.play(gesture, BLEND_TIME)
	_player.queue(base)
	_current = base


## Assis : le modèle glisse pour que le bassin tombe au-dessus de l'assise. Debout : il revient.
## instant : il y est tout de suite (il revient dans le champ après un gel).
func _align_on_seat(delta: float, instant: bool = false) -> void:
	if _model == null:
		return
	var follow := 1.0 if instant else 1.0 - exp(-10.0 * delta)
	if _seat == null or _skeleton == null or _pelvis_index < 0 or not is_instance_valid(_seat):
		_model.position = _model.position.lerp(Vector3.ZERO, follow)
		return
	# Pendant qu'il s'assoit, on ne bouge pas (le bassin descend tout seul).
	if _player.current_animation != "sit" and _player.current_animation != "sit_talk":
		return
	var parent := _model.get_parent() as Node3D
	if parent == null:
		return
	var pelvis := _skeleton.global_transform * _skeleton.get_bone_global_pose(_pelvis_index).origin
	var target := _seat.global_position + Vector3.UP * PELVIS_ABOVE_SEAT
	var error := parent.global_transform.basis.inverse() * (target - pelvis)
	_model.position += error * follow
