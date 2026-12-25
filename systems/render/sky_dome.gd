class_name SkyDome
extends MeshInstance3D
## Les nuages, les étoiles et les collines autour du domaine (shaders/sky_dome.gdshader). Créé par
## DayLight, qui lui donne les couleurs de l'heure ; suit la caméra.

const RADIUS: float = 900.0
const NOISE_SIZE: int = 256

static var _noise: ImageTexture

var _material: ShaderMaterial


func _init() -> void:
	name = &"SkyDome"
	var sphere := SphereMesh.new()
	sphere.radius = RADIUS
	sphere.height = RADIUS * 2.0
	sphere.radial_segments = 32
	sphere.rings = 16
	mesh = sphere
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ignore_occlusion_culling = true
	extra_cull_margin = RADIUS
	_material = ShaderMaterial.new()
	_material.shader = load("res://shaders/sky_dome.gdshader") as Shader
	_material.set_shader_parameter(&"noise", get_noise())
	# Le fond du décor : avant tout ce qui est transparent (vitres, eau, encre).
	_material.render_priority = -100
	material_override = _material


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		global_position = camera.global_position


## state : l'état de la lumière (DayLight.sample) ; toward_light : d'où vient la lumière.
func apply(state: Dictionary, toward_light: Vector3) -> void:
	var horizon: Color = state["sky_horizon"]
	var top: Color = state["sky_top"]
	var light: Color = state["color"]
	var day := clampf(float(state["energy"]) / 1.2, 0.0, 1.0)
	var night := clampf((0.15 - horizon.get_luminance()) / 0.05, 0.0, 1.0)
	_material.set_shader_parameter(&"cloud_light", horizon.lerp(light, 0.4 + 0.45 * day).lightened(0.25 * day) if night <= 0.0 else horizon.lightened(0.07))
	_material.set_shader_parameter(&"cloud_shade", horizon.lerp(top, 0.1).lightened(0.12 * day))
	_material.set_shader_parameter(&"hills_far", horizon.lerp(top, 0.4).darkened(0.12))
	_material.set_shader_parameter(&"hills_near", horizon.lerp(Color(0.1, 0.17, 0.13), 0.62).darkened(0.35 * night))
	_material.set_shader_parameter(&"stars", night)
	_material.set_shader_parameter(&"light_direction", toward_light)


## Un nuage de gris qui se répète sans couture, calculé une fois.
static func get_noise() -> ImageTexture:
	if _noise == null:
		var source := FastNoiseLite.new()
		source.seed = 1937
		source.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		source.frequency = 0.012
		source.fractal_octaves = 4
		var image := source.get_seamless_image(NOISE_SIZE, NOISE_SIZE)
		image.generate_mipmaps()
		_noise = ImageTexture.create_from_image(image)
	return _noise
