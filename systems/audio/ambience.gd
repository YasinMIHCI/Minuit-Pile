class_name Ambience
extends Node
## Le fond sonore du manoir (étapes 7.14 et 7.15) : vent et oiseaux dehors le jour, grillons la
## nuit, et l'orchestre quand ses musiciens jouent (WorldMusic « band » : le son vient du pianiste,
## on l'entend mieux en s'approchant).
## À l'intérieur, pas de souffle : on entend les pas, les verres, le feu, la musique et les voix.
## Tout se déduit de l'heure et de l'endroit où est le joueur.
## Un vrai enregistrement « assets/audio/<nom>.ogg » remplace le son calculé du même nom.

const AUDIO_DIR: String = "res://assets/audio/"
const SILENT_DB: float = -60.0
## Vitesse du fondu des volumes (décibels par seconde).
const FADE_DB_PER_SECOND: float = 30.0

var _wind: AudioStreamPlayer
var _birds: AudioStreamPlayer
var _crickets: AudioStreamPlayer
var _band: WorldMusic
var _targets: Dictionary[Node, float] = {}
var _check_timer: float = 0.0


func _ready() -> void:
	AudioBuses.ensure()
	_wind = _make_player("wind", AmbienceSynth.wind(), AudioBuses.AMBIENCE)
	_birds = _make_player("birds", AmbienceSynth.birds(), AudioBuses.AMBIENCE)
	_crickets = _make_player("crickets", AmbienceSynth.crickets(), AudioBuses.AMBIENCE)
	_band = WorldMusic.new()
	_band.name = &"Band"
	_band.preset = &"band"
	add_child(_band)
	_update_targets()


func _process(delta: float) -> void:
	_check_timer -= delta
	if _check_timer <= 0.0:
		_check_timer = 0.25
		_update_targets()
	for player: Node in _targets:
		var current: float = player.get(&"volume_db")
		var volume := move_toward(current, _targets[player], FADE_DB_PER_SECOND * delta)
		player.set(&"volume_db", volume)
		# Muet : il ne joue plus du tout (même à -60 décibels, une oreille attentive l'entendrait).
		player.set(&"stream_paused", volume <= SILENT_DB)


## Les volumes voulus, selon l'heure et l'endroit où est le joueur.
func _update_targets() -> void:
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Node3D
	var minute := Clock.get_precise_minute()
	var day := DayLight.is_daytime(minute)
	var outdoor := false
	if player != null:
		outdoor = is_outdoors(player.global_position)
	var levels := compute_levels(outdoor, day)
	_targets[_wind] = levels["wind"]
	_targets[_birds] = levels["birds"]
	_targets[_crickets] = levels["crickets"]


## Dehors : dans aucune pièce du plan (la cour, le jardin, la terrasse et l'avenue n'en sont pas).
static func is_outdoors(point: Vector3) -> bool:
	return ManorPlan.room_at(point).is_empty()


## Les volumes (dB) de chaque ambiance. Une fonction simple, pour les tests.
static func compute_levels(outdoor: bool, day: bool) -> Dictionary:
	return {
		"wind": -36.0 if outdoor else SILENT_DB,
		"birds": -27.0 if outdoor and day else SILENT_DB,
		"crickets": -34.0 if outdoor and not day else SILENT_DB,
	}


func _make_player(sound_name: String, fallback: AudioStream, bus: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = StringName(sound_name.capitalize())
	player.stream = load_or_synth(sound_name, fallback)
	player.bus = bus
	player.volume_db = SILENT_DB
	add_child(player)
	player.play()
	return player


## Le fichier assets/audio/<nom>.ogg (ou .wav) s'il existe, sinon le son calculé.
static func load_or_synth(sound_name: String, fallback: AudioStream) -> AudioStream:
	for extension: String in [".ogg", ".wav", ".mp3"]:
		var path := AUDIO_DIR + sound_name + extension
		if ResourceLoader.exists(path):
			var stream := load(path) as AudioStream
			if stream is AudioStreamOggVorbis:
				(stream as AudioStreamOggVorbis).loop = true
			return stream
	return fallback
