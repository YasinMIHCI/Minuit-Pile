class_name LivingEffect
extends Node3D
## Ce qui bouge tout seul dans le décor (étape 8.7 bis) : le feu dans l'âtre, les bougies, la vapeur des
## casseroles, les papillons de nuit autour des lampadaires, l'eau de la fontaine.
## Rien n'est gardé dans la scène du manoir que ce nœud et sa sorte : le reste se construit au
## chargement. Aucun effet sur le jeu : ni drapeau, ni collision.
##
## Comme WorldMusic, ce script ne nomme pas les singletons : l'outil qui fabrique le manoir
## (tools/manor/build_manor.gd) tourne sans eux et doit pouvoir poser ces nœuds.

enum Kind { FIRE, CANDLES, STEAM, MOTHS, FOUNTAIN }

## Les lumières de ce groupe ne sont pas réglées par DayLight (elles vacillent toutes seules).
const LIVING_LIGHTS: StringName = &"living_lights"
## Au-delà de cette distance de la caméra, l'effet s'arrête (m).
const RANGE: float = 26.0
const CHECK_INTERVAL: float = 0.3
## Les bougies et les papillons : à partir de cette minute (18h30), quand le soleil est bas.
const EVENING: int = 570
const NIGHT: int = 660
const FIRE_COLOR: Color = Color(1.0, 0.62, 0.3)

@export var kind: Kind = Kind.FIRE
## Bougies : la place de chaque flamme.
@export var points: PackedVector3Array = []

var _light: OmniLight3D
var _light_energy: float = 0.0
var _sound: AudioStreamPlayer3D
var _wait: float = 0.0
var _clock: Node
var _time: float = 0.0
## Les gouttes de la fontaine, qui s'assombrissent la nuit.
var _water: Array[StandardMaterial3D] = []


func _ready() -> void:
	_clock = get_node_or_null(^"/root/Clock")
	_wait = randf() * CHECK_INTERVAL
	_time = randf() * 50.0
	match kind:
		Kind.FIRE:
			_build_fire()
		Kind.CANDLES:
			_build_candles()
		Kind.STEAM:
			_build_steam()
		Kind.MOTHS:
			_build_moths()
		Kind.FOUNTAIN:
			_build_fountain()
	_refresh()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = CHECK_INTERVAL
		_refresh()
	if _light != null and _light.visible:
		_time += delta
		# Deux battements qui ne tombent jamais ensemble : le feu ne se répète pas.
		var flicker := sin(_time * 7.3) * 0.5 + sin(_time * 12.7 + sin(_time * 3.1) * 2.0) * 0.5
		_light.light_energy = _light_energy * (1.0 + flicker * 0.09)


## Visible seulement près de la caméra, et à la bonne heure.
func _refresh() -> void:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var near := camera != null and camera.global_position.distance_squared_to(global_position) < RANGE * RANGE
	var wanted := near and is_lit(kind, int(_clock.get("minute")) if _clock != null else NIGHT)
	if visible != wanted:
		visible = wanted
	if wanted and _clock != null:
		var light := daylight(float(_clock.get("minute"))) * 0.7 + 0.3
		for material: StandardMaterial3D in _water:
			material.albedo_color = Color(light, light, light)
	if _sound != null and _sound.playing != wanted and _sound.is_inside_tree():
		if wanted:
			_sound.play(randf() * 2.0)
		else:
			_sound.stop()


## Vrai si cet effet se voit à cette minute de la journée.
static func is_lit(effect: Kind, minute: int) -> bool:
	match effect:
		Kind.CANDLES:
			return minute >= EVENING
		Kind.MOTHS:
			return minute >= NIGHT
	return true


## La lumière que reçoivent les petites choses sans ombre (gouttes, feuilles) : plein jour, puis la lune.
static func daylight(minute: float) -> float:
	return lerpf(1.0, 0.22, smoothstep(560.0, 690.0, minute))


func _build_fire() -> void:
	# Trois langues de feu de tailles différentes, un peu décalées.
	for flame: Array in [[Vector3(-0.19, -0.03, 0.03), 0.42, 0.42, 0.2], [Vector3(0.02, 0.0, -0.02), 0.46, 0.56, 0.55], [Vector3(0.21, -0.03, 0.04), 0.4, 0.38, 0.9]]:
		add_child(_flame(flame[0], Vector2(flame[1], flame[2]), flame[3], 1.0, 1.0))
	add_child(_sparks())
	_light = OmniLight3D.new()
	_light.name = &"FireLight"
	_light.add_to_group(LIVING_LIGHTS)
	_light.position = Vector3(0.0, 0.45, -0.55)
	_light.light_color = FIRE_COLOR
	_light.omni_range = 4.2
	_light.omni_attenuation = 0.8
	_light_energy = 1.0
	_light.light_energy = _light_energy
	add_child(_light)
	_sound = _loop_sound(SfxSynth.fire_crackle(), -16.0, 2.5, 14.0)


func _build_candles() -> void:
	for i: int in points.size():
		add_child(_flame(points[i], Vector2(0.03, 0.062), 0.13 * i, 0.55, 0.12))


## Une flamme : un rectangle dont le bas est posé sur at.
func _flame(at: Vector3, size: Vector2, seed_value: float, speed: float, turbulence: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.center_offset = Vector3(0.0, 0.5, 0.0)
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/flame.gdshader") as Shader
	material.set_shader_parameter(&"seed", seed_value)
	material.set_shader_parameter(&"speed", speed)
	material.set_shader_parameter(&"turbulence", turbulence)
	quad.material = material
	var flame := MeshInstance3D.new()
	flame.mesh = quad
	flame.position = at
	flame.scale = Vector3(size.x, size.y, size.x)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return flame


func _sparks() -> GPUParticles3D:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(0.2, 0.02, 0.05)
	process.direction = Vector3.UP
	process.spread = 25.0
	process.initial_velocity_min = 0.25
	process.initial_velocity_max = 0.6
	process.gravity = Vector3(0.0, 0.25, 0.0)
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 0.6
	process.turbulence_noise_scale = 3.0
	process.scale_min = 0.5
	process.scale_max = 1.0
	process.color_ramp = _ramp([Color(1.0, 0.85, 0.4, 1.0), Color(1.0, 0.45, 0.1, 1.0), Color(0.6, 0.1, 0.0, 0.0)])
	var sparks := _particles(process, 7, 1.1, 0.011, null)
	sparks.position = Vector3(0.0, 0.1, 0.0)
	return sparks


func _build_steam() -> void:
	for at: Vector3 in points:
		var process := ParticleProcessMaterial.new()
		process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		process.emission_sphere_radius = 0.03
		process.direction = Vector3.UP
		process.spread = 8.0
		process.initial_velocity_min = 0.22
		process.initial_velocity_max = 0.34
		process.gravity = Vector3.ZERO
		process.angle_min = 0.0
		process.angle_max = 360.0
		process.scale_min = 0.7
		process.scale_max = 1.2
		var grow := Curve.new()
		grow.add_point(Vector2(0.0, 0.3))
		grow.add_point(Vector2(1.0, 1.0))
		var grow_texture := CurveTexture.new()
		grow_texture.curve = grow
		process.scale_curve = grow_texture
		process.color_ramp = _ramp([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0.0)])
		var steam := _particles(process, 8, 2.2, 0.26, _puff_texture())
		steam.position = at
		add_child(steam)


func _build_moths() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/moths.gdshader") as Shader
	quad.material = material
	add_child(make_swarm(quad, 5, 1.2, hash(name) + int(position.x * 7.0)))


## Une nuée : count exemplaires d'un rectangle, chacun avec quatre nombres au hasard que le shader lit
## (INSTANCE_CUSTOM). extent : demi-côté de la boîte qui les contient (m).
static func make_swarm(mesh: Mesh, count: int, extent: float, seed_value: int) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var swarm := MultiMesh.new()
	swarm.transform_format = MultiMesh.TRANSFORM_3D
	swarm.use_custom_data = true
	swarm.mesh = mesh
	swarm.instance_count = count
	for i: int in count:
		swarm.set_instance_transform(i, Transform3D.IDENTITY)
		swarm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = swarm
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.custom_aabb = AABB(Vector3.ONE * -extent, Vector3.ONE * extent * 2.0)
	return instance


## Un jet au sommet, et l'eau qui déborde de la vasque.
func _build_fountain() -> void:
	var jet := ParticleProcessMaterial.new()
	jet.direction = Vector3.UP
	jet.spread = 9.0
	jet.initial_velocity_min = 2.4
	jet.initial_velocity_max = 3.1
	jet.gravity = Vector3(0.0, -6.5, 0.0)
	jet.scale_min = 0.6
	jet.scale_max = 1.2
	jet.color_ramp = _ramp([Color(0.85, 0.94, 1.0, 0.9), Color(0.75, 0.88, 1.0, 0.8), Color(0.75, 0.88, 1.0, 0.0)])
	var spray := _particles(jet, 80, 0.95, 0.06, _puff_texture())
	spray.position = Vector3(0.0, 2.3, 0.0)
	add_child(spray)
	var spill := ParticleProcessMaterial.new()
	spill.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	spill.emission_ring_axis = Vector3.UP
	spill.emission_ring_radius = 0.92
	spill.emission_ring_inner_radius = 0.88
	spill.emission_ring_height = 0.02
	spill.direction = Vector3.DOWN
	spill.spread = 6.0
	spill.initial_velocity_min = 0.1
	spill.initial_velocity_max = 0.3
	spill.gravity = Vector3(0.0, -6.5, 0.0)
	spill.color_ramp = _ramp([Color(0.85, 0.94, 1.0, 0.8), Color(0.75, 0.88, 1.0, 0.7), Color(0.75, 0.88, 1.0, 0.2)])
	var curtain := _particles(spill, 110, 0.62, 0.05, _puff_texture())
	curtain.position = Vector3(0.0, 1.93, 0.0)
	add_child(curtain)
	for part: GPUParticles3D in [spray, curtain]:
		_water.append((part.draw_pass_1 as QuadMesh).material as StandardMaterial3D)
	_sound = _loop_sound(SfxSynth.water_fall(), -14.0, 4.0, 24.0)


func _loop_sound(stream: AudioStream, volume_db: float, unit_size: float, max_distance: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.bus = AudioBuses.AMBIENCE if AudioServer.get_bus_index(AudioBuses.AMBIENCE) >= 0 else &"Master"
	player.volume_db = volume_db
	player.unit_size = unit_size
	player.max_distance = max_distance
	add_child(player)
	return player


## Un nuage de petits rectangles tournés vers la caméra.
static func _particles(process: ParticleProcessMaterial, amount: int, lifetime: float, size: float, texture: Texture2D) -> GPUParticles3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.disable_fog = true
	if texture != null:
		material.albedo_texture = texture
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = material
	var particles := GPUParticles3D.new()
	particles.process_material = process
	particles.amount = amount
	particles.lifetime = lifetime
	particles.draw_pass_1 = quad
	particles.preprocess = lifetime
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return particles


static func _ramp(colors: Array[Color]) -> GradientTexture1D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(range(colors.size()).map(func(i: int) -> float: return float(i) / (colors.size() - 1)))
	gradient.colors = PackedColorArray(colors)
	var texture := GradientTexture1D.new()
	texture.gradient = gradient
	return texture


## Une bouffée ronde aux bords doux.
static func _puff_texture() -> Texture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	return texture
