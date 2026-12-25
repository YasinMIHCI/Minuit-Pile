@tool
class_name GardenPlants
extends MultiMeshInstance3D
## Une même plante répétée dans un coin du domaine (tools/garden/make_plants.py), dessinée d'un seul
## coup. Posé par GardenBuilder dans world/manor/garden.scn : la scène ne garde que le nom de la plante
## et ses places ; la forme est lue dans le .glb au chargement.
## Selon la qualité de l'image, on en dessine moins et moins loin (GraphicsQuality).

const GROUP: StringName = &"garden_plants"
const MODEL_PATH: String = "res://assets/models/garden/%s/%s.glb"
const MATERIAL: String = "res://world/materials/plants.tres"
const MATERIAL_LOW: String = "res://world/materials/plants_low.tres"
## Douze nombres pour la place, quatre pour la teinte (le format de MultiMesh.buffer).
const FLOATS_PER_PLANT: int = 16

@export var plant_id: String = ""
@export var buffer: PackedFloat32Array = PackedFloat32Array()
## Jusqu'où on la voit (m), en haute qualité ; 0 : toujours.
@export var reach: float = 0.0
## Une plante de remplissage : on en dessine moins aux qualités basses.
@export var filler: bool = false
## Sans trait d'encre (l'herbe, les feuilles mortes).
@export var low: bool = false
## Donne une ombre.
@export var shades: bool = true

## Les formes déjà lues, partagées par tous les coins du domaine.
static var _meshes: Dictionary[String, Mesh] = {}


func _ready() -> void:
	add_to_group(GROUP)
	var mesh := mesh_of(plant_id)
	if mesh == null:
		push_warning("Plante introuvable : %s" % plant_id)
		return
	var plants := MultiMesh.new()
	plants.transform_format = MultiMesh.TRANSFORM_3D
	plants.use_custom_data = true
	# En OpenGL, Godot ne lit la teinte au bon endroit que si chaque plante a aussi une couleur :
	# on lui en donne une blanche, qui ne change rien.
	var tinted := GraphicsQuality.is_compatibility()
	plants.use_colors = tinted
	plants.mesh = mesh
	plants.instance_count = get_count()
	plants.buffer = _with_white(buffer) if tinted else buffer
	multimesh = plants
	material_override = load(MATERIAL_LOW if low else MATERIAL) as Material
	if not Engine.is_editor_hint():
		apply_quality(GraphicsQuality.current)


## Glisse une couleur blanche entre la place et la teinte de chaque plante.
static func _with_white(source: PackedFloat32Array) -> PackedFloat32Array:
	var white := PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
	var result := PackedFloat32Array()
	for at: int in range(0, source.size(), FLOATS_PER_PLANT):
		result.append_array(source.slice(at, at + 12))
		result.append_array(white)
		result.append_array(source.slice(at + 12, at + FLOATS_PER_PLANT))
	return result


func get_count() -> int:
	return buffer.size() / FLOATS_PER_PLANT


## Les places sont mélangées : n'en dessiner que le début en enlève un peu partout.
func apply_quality(settings: Dictionary) -> void:
	if multimesh == null:
		return
	multimesh.visible_instance_count = ceili(get_count() * float(settings["plants"])) if filler else -1
	visibility_range_end = reach * float(settings["plant_range"])
	visibility_range_end_margin = GraphicsQuality.RANGE_MARGIN if reach > 0.0 else 0.0
	var allowed := shades and (reach <= 0.0 or bool(settings["small_shadows"]))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if allowed else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## La forme d'une plante (null si elle n'existe pas).
static func mesh_of(id: String) -> Mesh:
	if not _meshes.has(id):
		var path := MODEL_PATH % [id, id]
		if not ResourceLoader.exists(path):
			return null
		var scene := (load(path) as PackedScene).instantiate()
		var nodes := scene.find_children("*", "MeshInstance3D", true, false)
		if scene is MeshInstance3D:
			nodes.push_front(scene)
		_meshes[id] = (nodes[0] as MeshInstance3D).mesh if not nodes.is_empty() else null
		scene.free()
	return _meshes[id]


## Rien n'est gardé dans la scène enregistrée : la forme se relit au chargement.
func _validate_property(property: Dictionary) -> void:
	if property["name"] in ["multimesh", "material_override"]:
		property["usage"] = PROPERTY_USAGE_NONE
