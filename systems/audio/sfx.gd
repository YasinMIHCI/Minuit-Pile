class_name Sfx
## Les bruitages enregistrés (étape 7.14) : pas, portes, serrures, objets, verres et couverts.
## Les fichiers sont dans assets/audio/sfx/, nommés « <jeu>_<n>.ogg » (step_wood_0.ogg…) :
## chaque jeu a plusieurs variantes, tirées au hasard, avec un peu de hauteur en plus ou en
## moins, pour que deux pas de suite ne sonnent jamais pareil.
##
## Un son joué ici est un petit lecteur qui se détruit tout seul à la fin : rien à rattacher
## à l'état du monde (un bruitage ne compte pas pour la boucle).

const DIR: String = "res://assets/audio/sfx/"

## Les jeux de sons et leur nombre de variantes (fichiers <jeu>_0.ogg à <jeu>_<n-1>.ogg).
const SETS: Dictionary[StringName, int] = {
	&"step_wood": 9,
	&"step_tile": 9,
	&"step_stone": 9,
	&"step_gravel": 10,
	&"step_grass": 9,
	&"door_open": 2,
	&"door_close": 4,
	&"door_creak": 3,
	&"door_locked": 2,
	&"lock": 2,
	&"pickup": 4,
	&"paper": 3,
	&"glass_clink": 2,
	&"cutlery": 3,
	&"pot": 3,
}

## Le bruit de pas selon la matière du sol (ManorPlan.floor_at).
const STEP_SETS: Dictionary[String, StringName] = {
	"parquet": &"step_wood",
	"parquet_light": &"step_wood",
	"wood_dark": &"step_wood",
	"tile": &"step_tile",
	"floor_marble": &"step_stone",
	"stone": &"step_stone",
	"gravel": &"step_gravel",
	"road": &"step_gravel",
	"grass": &"step_grass",
}

## Écart de hauteur tiré au hasard (en proportion : 0,06 = 6 %).
const PITCH_JITTER: float = 0.06
## Les bruitages des autres s'entendent dans un rayon raisonnable (comme une voix).
const UNIT_SIZE: float = 4.0
const MAX_DISTANCE: float = 24.0

static var _cache: Dictionary[String, AudioStream] = {}
static var _rng := RandomNumberGenerator.new()


## Lit tous les bruitages d'avance (pendant le chargement) : le premier pas sur un nouveau sol ou la
## première porte ne fait plus attendre l'image le temps de lire un fichier.
static func warm_up() -> void:
	if not _cache.is_empty():
		return
	for set_name: StringName in SETS:
		for index: int in SETS[set_name]:
			_stream_of(path_of(set_name, index))


static func _stream_of(path: String) -> AudioStream:
	if not _cache.has(path):
		_cache[path] = load(path) as AudioStream if ResourceLoader.exists(path) else null
	return _cache[path]


## Le chemin d'une variante.
static func path_of(set_name: StringName, index: int) -> String:
	return "%s%s_%d.ogg" % [DIR, set_name, index]


## Une variante au hasard du jeu (null si le jeu ou ses fichiers manquent).
static func pick(set_name: StringName) -> AudioStream:
	var count: int = SETS.get(set_name, 0)
	if count <= 0:
		return null
	return _stream_of(path_of(set_name, _rng.randi_range(0, count - 1)))


## Le jeu de pas pour une matière de sol (le parquet si on ne la connaît pas).
static func step_set(floor_material: String) -> StringName:
	return STEP_SETS.get(floor_material, &"step_wood")


## Joue un bruitage à un endroit du monde (une porte, un verre). Rend le lecteur (ou null).
static func play_at(context: Node, set_name: StringName, position: Vector3, volume_db: float = 0.0) -> AudioStreamPlayer3D:
	return play_stream_at(context, pick(set_name), "Sfx_%s" % set_name, position, volume_db)


## Pareil, pour un son qui n'est pas dans les jeux enregistrés (ceux de SfxSynth).
static func play_stream_at(context: Node, stream: AudioStream, player_name: String, position: Vector3, volume_db: float = 0.0) -> AudioStreamPlayer3D:
	if stream == null or context == null or not context.is_inside_tree():
		return null
	var player := AudioStreamPlayer3D.new()
	player.name = player_name
	player.stream = stream
	player.bus = AudioBuses.EFFECTS
	player.volume_db = volume_db
	player.unit_size = UNIT_SIZE
	player.max_distance = MAX_DISTANCE
	player.pitch_scale = 1.0 + _rng.randf_range(-PITCH_JITTER, PITCH_JITTER)
	player.finished.connect(player.queue_free)
	_host(context).add_child(player)
	player.global_position = position
	player.play()
	return player


## Joue un bruitage « dans la tête » du joueur (ses propres pas). Rend le lecteur (ou null).
static func play_flat(context: Node, set_name: StringName, volume_db: float = 0.0) -> AudioStreamPlayer:
	var stream := pick(set_name)
	if stream == null or context == null or not context.is_inside_tree():
		return null
	var player := AudioStreamPlayer.new()
	player.name = "Sfx_%s" % set_name
	player.stream = stream
	player.bus = AudioBuses.EFFECTS
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + _rng.randf_range(-PITCH_JITTER, PITCH_JITTER)
	player.finished.connect(player.queue_free)
	_host(context).add_child(player)
	player.play()
	return player


## Les lecteurs vont dans la scène en cours (ils survivent à l'objet qui les a lancés,
## une porte qu'on recharge par exemple) ; à défaut, sous l'objet lui-même.
static func _host(context: Node) -> Node:
	var scene := context.get_tree().current_scene
	return scene if scene != null else context


## La position d'un nœud dans le monde : la sienne, ou celle du premier parent en 3D.
static func position_of(node: Node) -> Vector3:
	var current := node
	while current != null:
		if current is Node3D:
			return (current as Node3D).global_position
		current = current.get_parent()
	return Vector3.ZERO
