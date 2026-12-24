class_name Interactable
extends Area3D
## Zone qu'on peut viser pour agir sur un objet (« E : Examiner »).
## On lui ajoute en enfant un comportement (Examinable, Seat...) qui réagit au signal interacted.
## Il lui faut aussi une CollisionShape3D un peu plus grande que l'objet.
## Une deuxième action, facultative, se fait avec F (« F : Verrouiller »).

## Émis quand le joueur agit sur l'objet. interactor_owner est le joueur.
signal interacted(interactor_owner: Node)
## Émis pour la deuxième action (touche F).
signal alt_interacted(interactor_owner: Node)

## Couche physique 3 « interaction » (valeur du bit : 4).
const INTERACTION_LAYER: int = 4

## Clé de traduction du verbe affiché : ACTION_EXAMINE, ACTION_SIT...
@export var action_key: String = "ACTION_EXAMINE"
## Clé du verbe de la deuxième action (vide : pas de deuxième action).
@export var alt_action_key: String = ""
## Désactivé, l'objet ne peut plus être visé.
@export var enabled: bool = true
## Si ce n'est pas vide, l'objet n'est visible (visable) que si le joueur connaît ce souvenir.
## C'est ainsi qu'on trouve un passage secret : rien à l'écran tant qu'on ne sait pas.
@export var required_memory: StringName = &""
## Si ce n'est pas vide, l'objet n'est utilisable que si ce drapeau est levé (le secrétaire ouvert…).
@export var required_flag: StringName = &""
## L'objet n'est plus utilisable dès qu'un de ces drapeaux est levé (l'arme déjà reprise…).
@export var forbidden_flags: Array[StringName] = []


func _ready() -> void:
	collision_layer = INTERACTION_LAYER
	collision_mask = 0
	monitoring = false


func is_available() -> bool:
	if not enabled or not is_visible_in_tree():
		return false
	if required_memory != &"" and not Memory.knows(required_memory):
		return false
	if required_flag != &"" and not WorldState.is_flag_set(required_flag):
		return false
	for flag: StringName in forbidden_flags:
		if WorldState.is_flag_set(flag):
			return false
	return true


## Le texte de l'invite, par exemple « E : Examiner ».
func get_prompt_text() -> String:
	return tr("UI_PROMPT") % [InputLabels.get_action_label(&"interact"), tr(action_key)]


## Le texte de la deuxième action (« F : Verrouiller »), ou "" s'il n'y en a pas.
func get_alt_prompt_text() -> String:
	if alt_action_key.is_empty():
		return ""
	return tr("UI_PROMPT") % [InputLabels.get_action_label(&"interact_alt"), tr(alt_action_key)]


## Les actions possibles, pour l'invite : [touche, verbe] chacune.
func get_actions() -> Array[PackedStringArray]:
	var actions: Array[PackedStringArray] = [PackedStringArray([InputLabels.get_action_label(&"interact"), tr(action_key)])]
	if not alt_action_key.is_empty():
		actions.append(PackedStringArray([InputLabels.get_action_label(&"interact_alt"), tr(alt_action_key)]))
	return actions


func interact(interactor_owner: Node) -> void:
	if is_available():
		interacted.emit(interactor_owner)


func alt_interact(interactor_owner: Node) -> void:
	if is_available() and not alt_action_key.is_empty():
		alt_interacted.emit(interactor_owner)
