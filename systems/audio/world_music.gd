class_name WorldMusic
extends Node3D
## De la musique jouée dans le monde (étape 7.15) : l'orchestre de la salle de bal, le gramophone
## du salon, la TSF de l'office, le disque de jazz que la régie diffuse à minuit.
## Le son vient d'un point du manoir : on l'entend mieux en s'approchant, étouffé de loin.
##
## Comme tout le reste, ce qu'on entend se déduit de l'heure et des drapeaux : une « séance »
## commence à une minute connue (le début de l'activité du musicien suivi, ou le début d'une plage
## horaire), et le morceau en cours se calcule depuis ce début. Après un saut dans le temps, la
## musique reprend là où elle en serait, comme si elle avait joué sans le joueur.
## Une fois lancée, elle joue normalement, morceau après morceau.
##
## Ce script ne nomme pas les singletons (Clock, Loop, WorldState) ni les personnages (Npc) : il
## les cherche dans l'arbre. Ainsi l'outil qui fabrique le manoir (tools/manor/build_manor.gd),
## qui tourne sans eux, peut poser des sources de musique dans les meubles.

const MUSIC_DIR: String = "res://assets/audio/music/"
const SILENT_DB: float = -60.0
## Vitesse des fondus (décibels par seconde).
const FADE_DB_PER_SECOND: float = 24.0
## Intervalle entre deux vérifications (secondes).
const CHECK_INTERVAL: float = 0.25
## Le groupe des personnages (Npc.GROUP).
const NPC_GROUP: StringName = &"npcs"

## Les réglages tout prêts. Les plages horaires sont en minutes de jeu (0 = 9h00).
const PRESETS: Dictionary[StringName, Dictionary] = {
	# L'orchestre : il joue quand le pianiste joue. Le premier morceau est toujours « Hot Swing » :
	# quand il démarre, on sait quelle heure il est.
	&"band": {
		"tracks": ["band_hot_swing", "band_in_your_arms", "band_opportunity_walks", "band_shades_of_spring", "band_long_stroll", "band_hard_boiled"],
		"follow": &"pianist",
		"activities": [&"play"],
		"volume_db": -5.0,
		"unit_size": 8.0,
		"max_distance": 60.0,
	},
	# Le gramophone du salon : des rags sur un vieux disque, l'après-midi et à l'apéritif (14h30 – 19h30).
	&"gramophone": {
		"tracks": ["gramophone_fig_leaf_rag", "gramophone_maple_leaf_rag", "gramophone_olde_timey"],
		"sessions": [Vector2i(330, 630)],
		"volume_db": -9.0,
		"unit_size": 3.0,
		"max_distance": 22.0,
	},
	# La TSF de l'office : Radio-Paris joue Satie pour le personnel, de 9h à 22h.
	&"radio_set": {
		"tracks": ["radio_gymnopedie"],
		"sessions": [Vector2i(0, 780)],
		"volume_db": -13.0,
		"unit_size": 2.5,
		"max_distance": 16.0,
	},
	# La régie de la radio : si le joueur a pris le disque du signal, c'est du jazz qui part sur
	# les ondes à minuit et deux (docs/chronologie.md, 0h01).
	&"broadcast_jazz": {
		"tracks": ["band_hot_swing", "band_opportunity_walks"],
		"sessions": [Vector2i(902, 916)],
		"required_flags": [&"event.jeannot_reconnects.done"],
		"volume_db": -8.0,
		"unit_size": 6.0,
		"max_distance": 40.0,
	},
}

## Le réglage tout prêt utilisé (une clé de PRESETS). Vide : on se sert des champs ci-dessous.
@export var preset: StringName = &""
## Les morceaux, dans l'ordre (noms des fichiers de assets/audio/music/, sans extension).
@export var tracks: PackedStringArray = []
## Le personnage dont on suit le jeu (vide : on suit les plages horaires).
@export var follow_character: StringName = &""
## Ses activités qui font jouer la musique.
@export var playing_activities: Array[StringName] = [&"play"]
## Les plages horaires où la musique joue : [début, fin[ en minutes de jeu.
@export var sessions: Array[Vector2i] = []
## Drapeaux qui doivent être levés (sinon : silence).
@export var required_flags: Array[StringName] = []
## Drapeaux qui doivent être baissés (sinon : silence).
@export var forbidden_flags: Array[StringName] = []
@export var volume_db: float = -8.0
@export var unit_size: float = 4.0
@export var max_distance: float = 30.0

var _player: AudioStreamPlayer3D
var _streams: Array[AudioStream] = []
var _lengths: PackedFloat32Array = []
var _session_start: float = -1.0
var _track_index: int = -1
var _target_db: float = SILENT_DB
var _check_timer: float = 0.0
## Le morceau joué par le son calculé quand aucun fichier n'existe (l'orchestre seulement).
var _fallback: AudioStream
var _active: bool = false
var _clock: Node
var _loop: Node
var _world_state: Node


func _ready() -> void:
	AudioBuses.ensure()
	_apply_preset()
	_player = AudioStreamPlayer3D.new()
	_player.name = &"Player"
	_player.bus = AudioBuses.MUSIC
	_player.unit_size = unit_size
	_player.max_distance = max_distance
	_player.volume_db = SILENT_DB
	_player.finished.connect(_on_track_finished)
	add_child(_player)
	# Dans l'éditeur ou l'outil qui fabrique le manoir, il n'y a ni horloge ni boucle : rien à jouer.
	_clock = get_node_or_null(^"/root/Clock")
	_loop = get_node_or_null(^"/root/Loop")
	_world_state = get_node_or_null(^"/root/WorldState")
	_active = not Engine.is_editor_hint() and _clock != null and _loop != null and _world_state != null
	set_process(_active)
	if _active:
		_load_tracks()
		_clock.connect(&"time_jumped", func(_minute: int) -> void: _resync())
		_loop.connect(&"loop_started", func(_loop_number: int) -> void: _stop_session())
		_update()


func _process(delta: float) -> void:
	_check_timer -= delta
	if _check_timer <= 0.0:
		_check_timer = CHECK_INTERVAL
		_update()
	_player.volume_db = move_toward(_player.volume_db, _target_db, FADE_DB_PER_SECOND * delta)
	if _target_db <= SILENT_DB and _player.volume_db <= SILENT_DB and _player.playing:
		_player.stop()


## Vrai si la musique joue (ou commence à jouer).
func is_playing() -> bool:
	return _session_start >= 0.0


## Le nom du morceau en cours (vide s'il n'y en a pas).
func get_current_track() -> String:
	if _track_index < 0 or _track_index >= tracks.size():
		return ""
	return tracks[_track_index]


## Le nombre de morceaux trouvés (les fichiers absents sont sautés).
func get_track_count() -> int:
	return _streams.size()


## Le morceau et la position (secondes) après « elapsed » secondes de séance, la liste tournant
## en boucle. Renvoie (index, position). Une fonction simple, pour les tests.
static func locate(lengths: PackedFloat32Array, elapsed: float) -> Vector2:
	var total := 0.0
	for length: float in lengths:
		total += maxf(length, 0.0)
	if lengths.is_empty() or total <= 0.0:
		return Vector2(0, 0.0)
	var time := fposmod(maxf(elapsed, 0.0), total)
	for index: int in lengths.size():
		if time < lengths[index]:
			return Vector2(index, time)
		time -= lengths[index]
	return Vector2(lengths.size() - 1, 0.0)


## La minute où commence la séance en cours, ou -1 si rien ne joue à cette minute.
## Les drapeaux comptent comme dans les emplois du temps (posés avant ou à cette minute).
func compute_session_start(minute: float) -> float:
	if not _active:
		return -1.0
	for flag: StringName in required_flags:
		if not _world_state.call(&"is_flag_set", flag):
			return -1.0
	for flag: StringName in forbidden_flags:
		if _world_state.call(&"is_flag_set", flag):
			return -1.0
	if _loop.get(&"is_ending"):
		return -1.0
	if follow_character != &"":
		var musician := _find_musician()
		if musician == null or musician.call(&"is_away") or not playing_activities.has(musician.call(&"get_activity")):
			return -1.0
		var plan: Object = musician.call(&"get_plan")
		if plan == null or plan.get(&"entry") == null or not plan.get(&"arrived"):
			return -1.0
		return float((plan.get(&"entry") as Resource).get(&"start_minute"))
	for session: Vector2i in sessions:
		if minute >= session.x and minute < session.y:
			var start := float(session.x)
			# Une séance qui attend un drapeau commence quand il est levé.
			for flag: StringName in required_flags:
				start = maxf(start, float(_world_state.call(&"get_flag_minute", flag)))
			return start
	return -1.0


## Le personnage suivi (un Npc), ou null s'il n'est pas dans la scène.
func _find_musician() -> Node3D:
	for node: Node in get_tree().get_nodes_in_group(NPC_GROUP):
		var definition: Object = node.get(&"character")
		if definition != null and definition.get(&"character_id") == follow_character:
			return node as Node3D
	return null


func _update() -> void:
	if not _active or not is_inside_tree():
		return
	var start := compute_session_start(_clock.call(&"get_precise_minute"))
	if start < 0.0:
		_stop_session()
		return
	if follow_character != &"":
		var musician := _find_musician()
		if musician != null:
			global_position = musician.global_position + Vector3.UP * 1.2
	if start != _session_start:
		_session_start = start
		_resync()
	_target_db = volume_db


## Recale le morceau et sa position sur le temps écoulé depuis le début de la séance.
func _resync() -> void:
	if _session_start < 0.0:
		return
	if _streams.is_empty():
		_play_fallback()
		return
	var elapsed_minutes := float(_clock.call(&"get_precise_minute")) - _session_start
	var elapsed := elapsed_minutes * float(_clock.get(&"seconds_per_game_hour")) / 60.0
	var found := locate(_lengths, elapsed)
	_play_track(int(found.x), found.y)


func _play_track(index: int, from: float) -> void:
	_track_index = clampi(index, 0, _streams.size() - 1)
	_player.stream = _streams[_track_index]
	_player.play(from)


func _play_fallback() -> void:
	if _fallback == null:
		return
	if _player.stream != _fallback or not _player.playing:
		_player.stream = _fallback
		_player.play()


func _stop_session() -> void:
	_session_start = -1.0
	_target_db = SILENT_DB


func _on_track_finished() -> void:
	if _session_start < 0.0 or _streams.is_empty():
		return
	_play_track((_track_index + 1) % _streams.size(), 0.0)


func _apply_preset() -> void:
	if preset == &"":
		return
	if not PRESETS.has(preset):
		push_error("WorldMusic : réglage inconnu « %s »" % preset)
		return
	var data: Dictionary = PRESETS[preset]
	tracks = PackedStringArray(data.get("tracks", []))
	follow_character = data.get("follow", &"")
	if data.has("activities"):
		playing_activities.assign(data["activities"])
	sessions.assign(data.get("sessions", []))
	required_flags.assign(data.get("required_flags", []))
	forbidden_flags.assign(data.get("forbidden_flags", []))
	volume_db = float(data.get("volume_db", volume_db))
	unit_size = float(data.get("unit_size", unit_size))
	max_distance = float(data.get("max_distance", max_distance))
	if preset == &"band":
		# Sans enregistrement, l'orchestre joue la boucle de swing calculée par le jeu.
		_fallback = AmbienceSynth.swing()


func _load_tracks() -> void:
	_streams.clear()
	_lengths.clear()
	var found := PackedStringArray()
	for track: String in tracks:
		var path := MUSIC_DIR + track + ".ogg"
		if not ResourceLoader.exists(path):
			continue
		var stream := load(path) as AudioStream
		if stream == null:
			continue
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = false
		_streams.append(stream)
		_lengths.append(stream.get_length())
		found.append(track)
	tracks = found
