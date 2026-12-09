class_name Seat
extends Node
## Comportement « S'asseoir » : le joueur s'installe et peut attendre (étape 1.4).
## À placer en enfant d'un Interactable.

## Position des yeux une fois assis. Son axe -Z indique la direction du regard.
@export var seat_point: Marker3D


func _ready() -> void:
	var interactable := get_parent() as Interactable
	if interactable == null:
		push_error("Seat doit être l'enfant d'un Interactable : %s" % get_path())
		return
	interactable.interacted.connect(_on_interacted)


## Position et orientation des yeux du joueur assis.
func get_seat_transform() -> Transform3D:
	return seat_point.global_transform


func _on_interacted(interactor_owner: Node) -> void:
	if interactor_owner.has_method(&"sit"):
		interactor_owner.call(&"sit", self)
