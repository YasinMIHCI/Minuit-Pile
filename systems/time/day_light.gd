class_name DayLight
extends Node
## La lumière de la journée (étape 7.13) : le soleil se lève à l'est le matin, passe au sud à
## midi, rougit vers 19h, se couche vers 20h15 ; puis la lune prend le relais. Le ciel, la
## lumière ambiante, le brouillard et les lampes du manoir suivent.
## Tout se calcule à partir de l'heure (Clock) : rien à sauvegarder, rien à remettre à zéro.

## La lumière directionnelle (le soleil le jour, la lune la nuit).
@export var light_path: NodePath = ^"../Moon"
@export var environment_path: NodePath = ^"../WorldEnvironment"
## Le décor dont on règle les lampes (plus faibles le jour).
@export var lamps_root_path: NodePath = ^"../Building"

## Les moments clés : [minute, hauteur (degrés), direction (degrés, 0 = nord, 90 = est),
## couleur de la lumière, énergie, haut du ciel, horizon, ambiance, énergie ambiante,
## couleur du brouillard, force des lampes (1 = la nuit)].
const KEYS: Array = [
	[0, 28.0, 100.0, Color(1.0, 0.94, 0.84), 1.5, Color(0.26, 0.45, 0.74), Color(0.72, 0.78, 0.84), Color(0.78, 0.82, 0.9), 0.75, Color(0.72, 0.76, 0.82), 0.25],
	[240, 62.0, 180.0, Color(1.0, 0.98, 0.92), 1.8, Color(0.2, 0.42, 0.8), Color(0.72, 0.8, 0.9), Color(0.8, 0.84, 0.92), 0.85, Color(0.74, 0.8, 0.88), 0.2],
	[480, 32.0, 250.0, Color(1.0, 0.86, 0.66), 1.5, Color(0.24, 0.38, 0.66), Color(0.86, 0.74, 0.6), Color(0.82, 0.76, 0.7), 0.7, Color(0.8, 0.72, 0.62), 0.35],
	[600, 9.0, 285.0, Color(1.0, 0.58, 0.32), 1.0, Color(0.18, 0.22, 0.42), Color(0.95, 0.55, 0.32), Color(0.7, 0.55, 0.5), 0.5, Color(0.55, 0.4, 0.35), 0.7],
	[675, 1.0, 295.0, Color(0.9, 0.45, 0.35), 0.06, Color(0.05, 0.07, 0.16), Color(0.3, 0.22, 0.28), Color(0.4, 0.4, 0.55), 0.38, Color(0.12, 0.1, 0.16), 1.0],
	# La lune se lève à l'est-sud-est (la direction change quand la lumière est presque éteinte).
	[690, 42.0, 140.0, Color(0.62, 0.72, 1.0), 0.2, Color(0.02, 0.03, 0.07), Color(0.08, 0.1, 0.17), Color(0.32, 0.38, 0.55), 0.32, Color(0.05, 0.07, 0.12), 1.0],
	[720, 42.0, 140.0, Color(0.62, 0.72, 1.0), 0.45, Color(0.015, 0.022, 0.06), Color(0.07, 0.09, 0.16), Color(0.32, 0.38, 0.55), 0.32, Color(0.05, 0.07, 0.12), 1.0],
]

var _light: DirectionalLight3D
var _environment: Environment
var _sky: ProceduralSkyMaterial
var _dome: SkyDome
var _lamps: Array[Light3D] = []
var _lamp_energy: Array[float] = []
var _last_minute: float = -1.0


func _ready() -> void:
	_light = get_node_or_null(light_path) as DirectionalLight3D
	var world_environment := get_node_or_null(environment_path) as WorldEnvironment
	if world_environment != null and world_environment.environment != null:
		# Une copie : on ne modifie pas la ressource partagée du fichier de scène.
		_environment = world_environment.environment.duplicate(true) as Environment
		world_environment.environment = _environment
		if _environment.sky != null:
			_sky = _environment.sky.sky_material as ProceduralSkyMaterial
		_dome = SkyDome.new()
		add_child(_dome)
	var lamps_root := get_node_or_null(lamps_root_path)
	if lamps_root != null:
		for node: Node in lamps_root.find_children("*", "OmniLight3D", true, false):
			# Le feu de la cheminée vacille tout seul (LivingEffect) et brûle aussi le jour.
			if node.is_in_group(LivingEffect.LIVING_LIGHTS):
				continue
			_lamps.append(node as Light3D)
			_lamp_energy.append((node as Light3D).light_energy)
	apply(Clock.get_precise_minute())


func _process(_delta: float) -> void:
	var minute := Clock.get_precise_minute()
	if absf(minute - _last_minute) < 0.05:
		return
	apply(minute)


## Règle la lumière pour cette minute de la journée (avec sa fraction).
func apply(minute: float) -> void:
	_last_minute = minute
	var state := sample(minute)
	if _light != null:
		_light.basis = Basis.from_euler(Vector3(deg_to_rad(-float(state["elevation"])), deg_to_rad(180.0 - float(state["azimuth"])), 0.0))
		_light.light_color = state["color"]
		_light.light_energy = state["energy"]
	if _sky != null:
		_sky.sky_top_color = state["sky_top"]
		_sky.sky_horizon_color = state["sky_horizon"]
		_sky.ground_horizon_color = (state["sky_horizon"] as Color).darkened(0.5)
	if _dome != null:
		_dome.apply(state, _light.basis.z if _light != null else Vector3.UP)
	if _environment != null:
		_environment.ambient_light_color = state["ambient"]
		_environment.ambient_light_energy = state["ambient_energy"]
		_environment.fog_light_color = state["fog"]
	var factor := float(state["lamps"])
	for i: int in _lamps.size():
		if is_instance_valid(_lamps[i]):
			_lamps[i].light_energy = _lamp_energy[i] * factor


## L'état de la lumière à cette minute, interpolé entre les moments clés.
static func sample(minute: float) -> Dictionary:
	var before: Array = KEYS[0]
	var after: Array = KEYS[KEYS.size() - 1]
	for i: int in KEYS.size():
		var key: Array = KEYS[i]
		if float(key[0]) <= minute:
			before = key
			after = KEYS[mini(i + 1, KEYS.size() - 1)]
	var span := float(after[0]) - float(before[0])
	var t := 0.0 if span <= 0.0 else clampf((minute - float(before[0])) / span, 0.0, 1.0)
	t = smoothstep(0.0, 1.0, t)
	return {
		"elevation": lerpf(before[1], after[1], t),
		"azimuth": lerpf(before[2], after[2], t),
		"color": (before[3] as Color).lerp(after[3], t),
		"energy": lerpf(before[4], after[4], t),
		"sky_top": (before[5] as Color).lerp(after[5], t),
		"sky_horizon": (before[6] as Color).lerp(after[6], t),
		"ambient": (before[7] as Color).lerp(after[7], t),
		"ambient_energy": lerpf(before[8], after[8], t),
		"fog": (before[9] as Color).lerp(after[9], t),
		"lamps": lerpf(before[10], after[10], t),
	}


## Vrai s'il fait jour (le soleil éclaire encore).
static func is_daytime(minute: float) -> bool:
	return minute < 675.0
