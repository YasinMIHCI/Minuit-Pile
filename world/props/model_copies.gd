@tool
class_name ModelCopies
extends MultiMeshInstance3D
## Un même modèle répété dans une pièce (pilastres, couverts…), dessiné d'un seul coup : c'est
## bien plus léger qu'un nœud par exemplaire. Posé par ManorBuilder._share_copies.
## La scène ne garde que le nom du modèle et ses places : la forme est lue dans le .glb au
## chargement (sinon elle serait recopiée en entier dans building.tscn).

## Le nom du modèle dans assets/models/props/ (« pilaster_deco »).
@export var model_id: String = ""
## Où le poser (une place par exemplaire).
@export var places: Array[Transform3D] = []


func _ready() -> void:
	var source := source_of(model_id)
	if source == null:
		push_warning("Modèle à répéter introuvable : %s" % model_id)
		return
	var copies := MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	copies.mesh = source.mesh
	copies.instance_count = places.size()
	for i: int in places.size():
		copies.set_instance_transform(i, places[i] * source.transform)
	cast_shadow = source.cast_shadow
	multimesh = copies
	source.free()


## Le maillage d'un modèle fait d'un seul morceau (null sinon). À libérer après usage.
static func source_of(id: String) -> MeshInstance3D:
	var path := BlockProps.MODEL_PATH % [id, id]
	if not ResourceLoader.exists(path):
		return null
	var scene := (load(path) as PackedScene).instantiate() as Node3D
	var meshes := scene.find_children("*", "MeshInstance3D", true, false)
	if scene is MeshInstance3D:
		meshes.push_front(scene)
	var result: MeshInstance3D = null
	if meshes.size() == 1:
		result = (meshes[0] as MeshInstance3D).duplicate() as MeshInstance3D
	scene.free()
	return result


## Rien n'est gardé dans la scène enregistrée : la forme se relit au chargement.
func _validate_property(property: Dictionary) -> void:
	if property["name"] == "multimesh":
		property["usage"] = PROPERTY_USAGE_NONE
