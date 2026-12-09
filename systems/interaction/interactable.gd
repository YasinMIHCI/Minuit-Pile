class_name Interactable
extends Area3D
## Zone qu'on peut viser pour agir sur un objet (« E : Examiner »).
## On lui ajoute en enfant un comportement (Examinable, Seat...) qui réagit au signal interacted.
## Il lui faut aussi une CollisionShape3D un peu plus grande que l'objet.

## Émis quand le joueur agit sur l'objet. interactor_owner est le joueur.
signal interacted(interactor_owner: Node)

## Couche physique 3 « interaction » (valeur du bit : 4).
const INTERACTION_LAYER: int = 4

## Clé de traduction du verbe affiché : ACTION_EXAMINE, ACTION_SIT...
@export var action_key: String = "ACTION_EXAMINE"
## Désactivé, l'objet ne peut plus être visé.
@export var enabled: bool = true


func _ready() -> void:
	collision_layer = INTERACTION_LAYER
	collision_mask = 0
	monitoring = false


func is_available() -> bool:
	return enabled


## Le texte de l'invite, par exemple « E : Examiner ».
func get_prompt_text() -> String:
	return tr("UI_PROMPT") % [InputLabels.get_action_label(&"interact"), tr(action_key)]


func interact(interactor_owner: Node) -> void:
	if enabled:
		interacted.emit(interactor_owner)
