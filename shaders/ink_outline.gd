class_name InkOutline
extends MeshInstance3D
## Le rectangle plein écran qui porte le post-traitement « contours encrés »
## (shaders/ink_outline.gdshader). À placer en enfant d'une Camera3D : il dessine
## par-dessus tout ce que cette caméra voit.

const GROUP: StringName = &"ink_outlines"
const SHADER: Shader = preload("res://shaders/ink_outline.gdshader")


func _ready() -> void:
	add_to_group(GROUP)
	if mesh == null:
		var quad := QuadMesh.new()
		quad.size = Vector2(2.0, 2.0)
		mesh = quad
	if material_override == null:
		var material := ShaderMaterial.new()
		material.shader = SHADER
		# Dessiné après tous les objets transparents.
		material.render_priority = 100
		material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Jamais retiré de l'affichage, même si le rectangle sort du champ de la caméra.
	extra_cull_margin = 16384.0
	position = Vector3(0, 0, -1)


func get_parameter(parameter: StringName) -> Variant:
	return (material_override as ShaderMaterial).get_shader_parameter(parameter)


func set_parameter(parameter: StringName, value: Variant) -> void:
	(material_override as ShaderMaterial).set_shader_parameter(parameter, value)


## Change un réglage de tous les contours encrés (caméra du joueur, vue d'examen…).
static func set_all(tree: SceneTree, parameter: StringName, value: Variant) -> void:
	for node: Node in tree.get_nodes_in_group(GROUP):
		(node as InkOutline).set_parameter(parameter, value)


## Montre ou cache tous les contours encrés.
static func show_all(tree: SceneTree, shown: bool) -> void:
	for node: Node in tree.get_nodes_in_group(GROUP):
		(node as InkOutline).visible = shown
