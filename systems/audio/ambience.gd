class_name Ambience
extends Node
## Le fond sonore du manoir (étapes 7.14 et 7.15) : vent et oiseaux dehors le jour, grillons la
## nuit, murmure des invités quand il y a du monde autour du joueur, et l'orchestre quand ses
## musiciens jouent (WorldMusic « band » : le son vient du pianiste, on l'entend mieux en s'approchant).
## Tout se déduit de l'heure, de l'endroit où est le joueur et de ce que font les personnages.
## Un vrai enregistrement « assets/audio/<nom>.ogg » remplace le son calculé du même nom.

const AUDIO_DIR: String = "res://assets/audio/"
## Les pièces à ciel ouvert.
const OUTDOOR_ROOMS: Array[String] = ["cour", "jardin", "terrasse", "avenue"]
## Distance (m) en deçà de laquelle un personnage compte dans le murmure.
const MURMUR_RANGE: float = 12.0
const SILENT_DB: float = -60.0
## Vitesse du fondu des volumes (décibels par seconde).
const FADE_DB_PER_SECOND: float = 30.0

var _wind: AudioStreamPlayer
var _birds: AudioStreamPlayer
var _crickets: AudioStreamPlayer
var _murmur: AudioStreamPlayer
var _band: WorldMusic
var _targets: Dictionary[Node, float] = {}
var _check_timer: float = 0.0


func _ready() -> void:
	AudioBuses.ensure()
	_wind = _make_player("wind", AmbienceSynth.wind(), AudioBuses.AMBIENCE)
	_birds = _make_player("birds", AmbienceSynth.birds(), AudioBuses.AMBIENCE)
	_crickets = _make_player("crickets", AmbienceSynth.crickets(), AudioBuses.AMBIENCE)
	_murmur = _make_player("murmur", AmbienceSynth.murmur(), AudioBuses.AMBIENCE)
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
		player.set(&"volume_db", move_toward(current, _targets[player], FADE_DB_PER_SECOND * delta))


## Les volumes voulus, selon l'heure, l'endroit et le monde autour du joueur.
func _update_targets() -> void:
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Node3D
	var minute := Clock.get_precise_minute()
	var day := DayLight.is_daytime(minute)
	var outdoor := false
	var position := Vector3.ZERO
	if player != null:
		position = player.global_position
		outdoor = OUTDOOR_ROOMS.has(ManorPlan.room_at(position))
	var levels := compute_levels(outdoor, day, _count_people_near(position))
	_targets[_wind] = levels["wind"]
	_targets[_birds] = levels["birds"]
	_targets[_crickets] = levels["crickets"]
	_targets[_murmur] = levels["murmur"]


## Les volumes (dB) de chaque ambiance. Une fonction simple, pour les tests.
static func compute_levels(outdoor: bool, day: bool, people_near: int) -> Dictionary:
	var murmur := SILENT_DB
	if people_near >= 3:
		murmur = -26.0 + minf(float(people_near - 3), 8.0) * 1.5
	return {
		"wind": -20.0 if outdoor else -34.0,
		"birds": -18.0 if outdoor and day else SILENT_DB,
		"crickets": (-22.0 if outdoor else -40.0) if not day else SILENT_DB,
		"murmur": murmur,
	}


func _count_people_near(position: Vector3) -> int:
	var count := 0
	for npc: Npc in Npc.get_all(get_tree()).values():
		if npc.is_away() or npc.is_lying():
			continue
		if npc.global_position.distance_to(position) <= MURMUR_RANGE:
			count += 1
	return count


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
