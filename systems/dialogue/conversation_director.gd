class_name ConversationDirector
extends Node
## Joue les conversations entre personnages (Conversation), comme le chef d'orchestre
## des événements joue les événements. Une conversation avance toute seule à partir de
## sa minute de départ : le joueur l'entend s'il est à portée, sinon il la rate.
##
## Entendre une réplique :
## - claire : à moins de CLEAR_RANGE mètres, sans mur ni porte fermée entre les deux ;
## - étouffée : une porte fermée entre les deux (pas de mur), à moins de MUFFLED_RANGE mètres ;
## - rien : trop loin, derrière un mur, ou pendant une attente (temps accéléré).
## Une réplique entendue apprend son souvenir s'il y en a un. Étouffée, elle ne l'apprend que si
## le joueur a accès à la pièce : la porte n'est pas verrouillée, ou il en a la clé en poche.
## Sinon il entend des voix sans saisir les mots importants (décision du 2026-12-10).
## Retenir l'un des personnages qui parlent interrompt la conversation (drapeau avec sa minute).

## Émis la première fois que le joueur entend une réplique.
signal line_heard(conversation: Conversation, line_index: int, muffled: bool, understood: bool)

enum Hearing { NONE, MUFFLED, CLEAR }

const GROUP: StringName = &"conversation_director"
const CLEAR_RANGE: float = 9.0
const MUFFLED_RANGE: float = 7.5
## Couches qui arrêtent le son : 1 « monde » (murs) et 6 « portes ».
const WALL_MASK: int = 1
const DOOR_MASK: int = 32
## Hauteur de la bouche d'un personnage au-dessus de ses pieds.
const MOUTH_HEIGHT: float = 1.5
## Les voix et les sous-titres sont recalculés 10 fois par seconde (optimisation : une réplique
## dure plusieurs secondes, inutile de tout refaire à chaque image).
const UPDATE_INTERVAL: float = 0.1

@export var conversations: Array[Conversation] = []

## Répliques déjà entendues pendant cette boucle (pour n'émettre line_heard qu'une fois).
var _heard: Dictionary[String, bool] = {}
var _update_wait: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	Loop.loop_started.connect(func(_n: int) -> void: _heard.clear())
	# Une nouvelle minute ou un saut dans le temps : on recalcule tout de suite (une réplique
	# commence souvent à la minute pile, on ne doit pas la manquer).
	Clock.minute_passed.connect(func(_m: int) -> void: _update_wait = 0.0)
	Clock.time_jumped.connect(func(_m: int) -> void: _update_wait = 0.0)
	# Un drapeau change (quelqu'un est retenu, un événement a lieu) : la conversation peut s'arrêter.
	WorldState.flag_changed.connect(func(_f: StringName, _v: Variant) -> void: _update_wait = 0.0)


func _process(delta: float) -> void:
	_update_wait -= delta
	if _update_wait > 0.0:
		return
	_update_wait = UPDATE_INTERVAL
	update()


## Met à jour les voix, les sous-titres et les souvenirs pour l'instant présent.
func update() -> void:
	var minute := Clock.get_precise_minute()
	var flags := WorldState.flags
	var npcs := Npc.get_all(get_tree())
	var listener := _get_listener()
	var normal_speed := Clock.running and Clock.get_effective_scale() <= 1.01 and not Loop.is_ending
	var can_listen := listener != null and normal_speed and not _player_is_talking()
	var subtitles := get_tree().get_first_node_in_group(Subtitles.GROUP) as Subtitles
	var subtitle_shown := false
	var voices: Dictionary[StringName, bool] = {}  # personnage → voix étouffée ?

	for conversation: Conversation in conversations:
		if conversation == null or conversation.get_line_index_at(flags, minute) < 0:
			continue
		_check_interruption(conversation, npcs)
		var index := conversation.get_line_index_at(flags, minute)
		if index < 0:
			continue
		var line := conversation.get_lines()[index]
		var mouth: Variant = find_mouth(line.speaker, npcs)
		if mouth == null:
			continue
		var world := get_viewport().find_world_3d()
		var clear_range := line.hearing_range if line.hearing_range > 0.0 else CLEAR_RANGE
		var hearing := Hearing.NONE
		if listener != null and world != null:
			hearing = compute_hearing(world, listener.global_position, mouth, clear_range)
		voices[line.speaker] = hearing != Hearing.CLEAR
		if not can_listen or hearing == Hearing.NONE:
			continue
		var key := "%s:%s" % [conversation.conversation_id, line.line_id]
		var muffled := hearing == Hearing.MUFFLED
		var understood := not muffled or has_access_through(find_door_between(world, listener.global_position, mouth))
		if subtitles != null and not subtitle_shown:
			subtitles.show_line(key, line.speaker, line.get_text(), muffled, understood, mouth)
			subtitle_shown = true
		if not _heard.has(key):
			_heard[key] = true
			if line.memory_id != &"" and understood:
				Memory.learn(line.memory_id)
			line_heard.emit(conversation, index, muffled, understood)

	if subtitles != null and not subtitle_shown:
		subtitles.clear()
	for npc_id: StringName in npcs:
		var speaking := normal_speed and voices.has(npc_id)
		npcs[npc_id].set_voice(speaking, voices.get(npc_id, false))


## La bouche de celui qui parle : un personnage présent, ou une voix sans corps (la radio).
## null si personne ne peut dire cette réplique en ce moment.
func find_mouth(speaker: StringName, npcs: Dictionary[StringName, Npc]) -> Variant:
	var npc: Npc = npcs.get(speaker)
	if npc != null:
		return npc.global_position + Vector3.UP * MOUTH_HEIGHT
	var source := VoiceSource.find(get_tree(), speaker)
	if source != null:
		return source.global_position
	return null


## Ce que le joueur entend d'une bouche placée en mouth, depuis son oreille en ear.
## clear_range : la portée de la voix (plus grande pour un micro ou la radio).
static func compute_hearing(world: World3D, ear: Vector3, mouth: Vector3, clear_range: float = CLEAR_RANGE) -> Hearing:
	var distance := ear.distance_to(mouth)
	if distance > clear_range:
		return Hearing.NONE
	var space := world.direct_space_state
	var wall_query := PhysicsRayQueryParameters3D.create(ear, mouth, WALL_MASK)
	if not space.intersect_ray(wall_query).is_empty():
		return Hearing.NONE
	var door_query := PhysicsRayQueryParameters3D.create(ear, mouth, DOOR_MASK)
	if not space.intersect_ray(door_query).is_empty():
		var muffled_range := MUFFLED_RANGE * clear_range / CLEAR_RANGE
		return Hearing.MUFFLED if distance <= muffled_range else Hearing.NONE
	return Hearing.CLEAR


## La porte fermée qui se trouve entre l'oreille et la bouche (null s'il n'y en a pas).
static func find_door_between(world: World3D, ear: Vector3, mouth: Vector3) -> Door:
	var door_query := PhysicsRayQueryParameters3D.create(ear, mouth, DOOR_MASK)
	var hit := world.direct_space_state.intersect_ray(door_query)
	if hit.is_empty():
		return null
	var node := hit[&"collider"] as Node
	while node != null and not node is Door:
		node = node.get_parent()
	return node as Door


## Vrai si le joueur a accès à la pièce derrière cette porte : elle n'est pas verrouillée,
## ou il en a la clé en poche. Sans accès, on entend des voix sans comprendre l'essentiel.
static func has_access_through(door: Door) -> bool:
	return door == null or not door.is_locked() or door.can_use_lock()


func get_conversation(conversation_id: StringName) -> Conversation:
	for conversation: Conversation in conversations:
		if conversation != null and conversation.conversation_id == conversation_id:
			return conversation
	return null


## L'état d'une conversation en texte court, pour le debug : « 3/6 », « finie », « en attente »…
func describe(conversation: Conversation) -> String:
	var flags := WorldState.flags
	var start := conversation.get_start_minute(flags)
	var total := conversation.get_lines().size()
	if start < 0:
		return tr("DBG_CONV_WAITING")
	var minute := Clock.get_precise_minute()
	if WorldState.has_flag(conversation.get_interrupted_flag()):
		return tr("DBG_CONV_INTERRUPTED") % GameClock.format_time(WorldState.get_flag_minute(conversation.get_interrupted_flag()))
	if minute >= conversation.get_end_minute(flags):
		return tr("DBG_CONV_FINISHED") % GameClock.format_time(start)
	var index := conversation.get_line_index_at(flags, minute)
	return tr("DBG_CONV_PLAYING") % [maxi(index + 1, 0), total, GameClock.format_time(start)]


## Un personnage qui parle est retenu par le joueur : la conversation s'arrête là.
func _check_interruption(conversation: Conversation, npcs: Dictionary[StringName, Npc]) -> void:
	var flag := conversation.get_interrupted_flag()
	if WorldState.has_flag(flag):
		return
	for speaker: StringName in conversation.get_speakers():
		var npc: Npc = npcs.get(speaker)
		if npc != null and npc.is_busy():
			WorldState.set_flag(flag, true)
			return


func _get_listener() -> Node3D:
	var viewport := get_viewport()
	if viewport == null:
		return null
	return viewport.get_camera_3d()


func _player_is_talking() -> bool:
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	return player != null and player.state == Player.State.TALKING
