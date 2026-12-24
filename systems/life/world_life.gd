class_name WorldLife
extends Node3D
## L'air du manoir (étape 8.7 bis) : des grains de poussière qui brillent dans la lumière des pièces, des
## feuilles mortes dehors (on est le 13 novembre). Les deux suivent la caméra (floating_field.gdshader) :
## il n'y en a que là où l'on regarde. Tout se déduit de l'endroit et de l'heure, rien à remettre à zéro.

const CHECK_INTERVAL: float = 0.25
const FADE_SPEED: float = 1.4
const DUST_COUNT: int = 150
const LEAF_COUNT: int = 70
## Présence de la poussière selon la qualité de l'image (minimale, basse, moyenne, haute).
const DUST_BY_QUALITY: Array[float] = [0.0, 0.4, 0.55, 0.55]

var _dust: MultiMeshInstance3D
var _leaves: MultiMeshInstance3D
var _wait: float = 0.0
var _indoors: bool = true
var _dust_strength: float = 0.0
var _leaf_strength: float = 0.0


func _ready() -> void:
	_dust = _field(DUST_COUNT, {
		&"box": Vector3(7.0, 3.6, 7.0), &"drift": Vector3(0.03, -0.015, 0.02), &"item_size": 0.0075,
	}, 1937)
	_leaves = _field(LEAF_COUNT, {
		&"leaves": true, &"box": Vector3(26.0, 9.0, 26.0), &"drift": Vector3(0.7, -0.75, 0.35), &"item_size": 0.1,
		&"color_a": Color(0.78, 0.36, 0.1), &"color_b": Color(0.85, 0.62, 0.2),
	}, 13)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = CHECK_INTERVAL
		var camera := get_viewport().get_camera_3d()
		if camera != null:
			_indoors = AmbientZone.contains(camera.global_position)
		(_leaves.multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter(&"brightness", LivingEffect.daylight(Clock.get_precise_minute()))
	_dust_strength = move_toward(_dust_strength, get_dust_target(), delta * FADE_SPEED)
	_leaf_strength = move_toward(_leaf_strength, 0.0 if _indoors else 1.0, delta * FADE_SPEED * 2.0)
	_show(_dust, _dust_strength)
	_show(_leaves, _leaf_strength)


## La poussière : seulement dans les pièces, et selon la qualité de l'image.
func get_dust_target() -> float:
	return DUST_BY_QUALITY[clampi(Settings.quality, 0, DUST_BY_QUALITY.size() - 1)] if _indoors else 0.0


func _show(field: MultiMeshInstance3D, strength: float) -> void:
	var wanted := strength > 0.005
	if field.visible != wanted:
		field.visible = wanted
	if wanted:
		(field.multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter(&"strength", strength)


func _field(count: int, parameters: Dictionary, seed_value: int) -> MultiMeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/floating_field.gdshader") as Shader
	for key: StringName in parameters:
		material.set_shader_parameter(key, parameters[key])
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = material
	# La boîte suit la caméra : toujours considérée comme visible.
	var field := LivingEffect.make_swarm(quad, count, 500.0, seed_value)
	field.visible = false
	add_child(field)
	return field
