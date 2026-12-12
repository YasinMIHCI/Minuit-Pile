class_name Talkable
extends Node
## Comportement « on peut lui parler », à placer sous l'Interactable d'un personnage.
## Le joueur reçoit l'appel talk(npc) et ouvre la conversation.

@export var npc: Npc


func _ready() -> void:
	var interactable := get_parent() as Interactable
	if interactable == null:
		push_error("Talkable doit être l'enfant d'un Interactable : %s" % get_path())
		return
	interactable.interacted.connect(_on_interacted)


func _on_interacted(interactor_owner: Node) -> void:
	if npc != null and interactor_owner.has_method(&"talk"):
		interactor_owner.call(&"talk", npc)
