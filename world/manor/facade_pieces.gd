@tool
class_name FacadePieces
extends MultiMeshInstance3D
## Un morceau de la façade (corniche, encadrement de fenêtre…) répété plusieurs fois, dessiné d'un
## seul coup. FacadeBuilder décide où les poser.
## La scène ne garde que le nom du morceau et ses places : la forme est lue dans le .glb au
## chargement (sinon elle serait recopiée en entier dans building.tscn).

## Les fichiers des morceaux : les pierres vues de près (dessinées par make_facade_stone.py), puis les
## toits et le fronton à horloge (découpés dans le modèle de manoir par make_facade.py).
const MODEL_PATHS: Array[String] = [
	"res://assets/models/building/manor_facade/manor_facade_stone.glb",
	"res://assets/models/building/manor_facade/manor_facade.glb",
]

## Le nom du morceau dans le fichier (« window », « cornice », « roof »…).
@export var piece: String = ""
## Où le poser (une place par exemplaire).
@export var places: Array[Transform3D] = []

## Les formes déjà lues, partagées par tous les morceaux.
static var _meshes: Dictionary[String, Mesh] = {}


func _ready() -> void:
	var mesh := mesh_of(piece)
	if mesh == null:
		push_warning("Morceau de façade introuvable : %s" % piece)
		return
	var copies := MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	copies.mesh = mesh
	copies.instance_count = places.size()
	for i: int in places.size():
		copies.set_instance_transform(i, places[i])
	multimesh = copies


## La forme d'un morceau (null s'il n'existe pas).
static func mesh_of(piece_name: String) -> Mesh:
	if _meshes.is_empty():
		for path: String in MODEL_PATHS:
			if not ResourceLoader.exists(path):
				continue
			var scene := (load(path) as PackedScene).instantiate()
			for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
				if not _meshes.has(String(node.name)):
					_meshes[String(node.name)] = (node as MeshInstance3D).mesh
			scene.free()
	return _meshes.get(piece_name)


## Rien n'est gardé dans la scène enregistrée : la forme se relit au chargement.
func _validate_property(property: Dictionary) -> void:
	if property["name"] == "multimesh":
		property["usage"] = PROPERTY_USAGE_NONE
