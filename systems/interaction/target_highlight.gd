class_name TargetHighlight
extends Node
## L'objet que l'on vise s'éclaire doucement (un liseré d'or, shaders/target_glow.gdshader) : on sait
## tout de suite qu'on peut y toucher. Seulement les petits objets (lettres, clés, verres, indices) :
## une porte ou une personne se passe d'éclat. Posé par Player.

const FADE_TIME: float = 0.16
## Un objet plus grand que ça (m) ne s'éclaire pas.
const MAX_SIZE: float = 1.3
const MAX_MESHES: int = 16

## L'éclat en cours : un par objet (l'ancien s'éteint pendant que le nouveau s'allume).
var _meshes: Array[MeshInstance3D] = []
var _material: ShaderMaterial
var _tween: Tween

static var _shader: Shader


## Éclaire l'objet visé (null : plus rien).
func set_target(target: Interactable) -> void:
	_release()
	if target == null or not is_inside_tree():
		return
	var meshes := meshes_of(target)
	if meshes.is_empty():
		return
	if _shader == null:
		_shader = load("res://shaders/target_glow.gdshader") as Shader
	_material = ShaderMaterial.new()
	_material.shader = _shader
	_material.set_shader_parameter(&"amount", 0.0)
	_meshes = meshes
	for mesh: MeshInstance3D in _meshes:
		mesh.material_overlay = _material
	_tween = create_tween()
	_tween.tween_property(_material, ^"shader_parameter/amount", 1.0, FADE_TIME)


func is_glowing() -> bool:
	return not _meshes.is_empty()


## L'ancien objet s'éteint en fondu.
func _release() -> void:
	if _meshes.is_empty():
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var meshes := _meshes
	var material := _material
	_meshes = []
	_material = null
	var fade := create_tween()
	fade.tween_property(material, ^"shader_parameter/amount", 0.0, FADE_TIME)
	fade.tween_callback(_clear_overlay.bind(meshes, material))


func _exit_tree() -> void:
	_clear_overlay(_meshes, _material)
	_meshes = []


static func _clear_overlay(meshes: Array[MeshInstance3D], material: ShaderMaterial) -> void:
	for mesh: MeshInstance3D in meshes:
		if is_instance_valid(mesh) and mesh.material_overlay == material:
			mesh.material_overlay = null


## Le dessin d'un objet visé : ce qu'on examine ou qu'on prend, sinon le « Visual » (ou « Look ») à côté
## de sa zone. Vide si c'est une porte, une personne ou un gros meuble.
static func meshes_of(target: Interactable) -> Array[MeshInstance3D]:
	var none: Array[MeshInstance3D] = []
	var root := _visual_of(target)
	if root == null or not root.is_visible_in_tree():
		return none
	var result: Array[MeshInstance3D] = []
	if root is MeshInstance3D:
		result.append(root as MeshInstance3D)
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.visible and mesh.material_overlay == null:
			result.append(mesh)
	if result.is_empty() or result.size() > MAX_MESHES:
		return none
	var box := AABB()
	for i: int in result.size():
		var part := result[i].global_transform * result[i].get_aabb()
		box = part if i == 0 else box.merge(part)
	return result if maxf(box.size.x, maxf(box.size.y, box.size.z)) <= MAX_SIZE else none


static func _visual_of(target: Interactable) -> Node3D:
	for child: Node in target.get_children():
		if child is Pickup and (child as Pickup).visual != null:
			return (child as Pickup).visual
		if child is Examinable and (child as Examinable).visual != null:
			return (child as Examinable).visual
	var parent := target.get_parent()
	if parent == null or parent is CharacterBody3D:
		return null
	for node_name: NodePath in [^"Visual", ^"Look"]:
		var found := parent.get_node_or_null(node_name) as Node3D
		if found != null:
			return found
	return null
