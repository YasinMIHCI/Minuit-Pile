class_name Examinable
extends Node
## Comportement « Examiner » : l'objet s'affiche en gros plan et on le tourne à la souris.
## À placer en enfant d'un Interactable.

## Clé de traduction du nom de l'objet.
@export var title_key: String = ""
## Clé de traduction de la description.
@export var description_key: String = ""
## Ce qu'on montre en gros plan (en général le nœud « Visual » de l'objet).
@export var visual: Node3D
## Orientation de départ en gros plan, en degrés (ex. 90 en X pour redresser une carte posée à plat).
@export var examine_rotation_degrees: Vector3 = Vector3.ZERO
## Souvenir appris en examinant l'objet (vide si aucun).
@export var memory_id: StringName = &""


func _ready() -> void:
	var interactable := get_parent() as Interactable
	if interactable == null:
		push_error("Examinable doit être l'enfant d'un Interactable : %s" % get_path())
		return
	interactable.interacted.connect(_on_interacted)


func _on_interacted(interactor_owner: Node) -> void:
	if interactor_owner.has_method(&"examine"):
		interactor_owner.call(&"examine", self)
	if memory_id != &"":
		Memory.learn(memory_id)
