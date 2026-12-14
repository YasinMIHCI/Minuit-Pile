class_name FlagSwitch
extends Node
## « Faire quelque chose » : lève des drapeaux du monde quand le joueur agit (armer les
## détonateurs, échanger un disque…). À placer en enfant d'un Interactable.
## Si un objet de la poche est demandé, il faut l'avoir ; il peut être consommé.

## Les drapeaux levés.
@export var flags: Array[StringName] = []
## Objet de la poche nécessaire (vide : aucun).
@export var needed_item: StringName = &""
## Vrai : l'objet quitte la poche.
@export var consume_item: bool = false
## Message affiché quand c'est fait (clé de traduction).
@export var message_key: String = ""
## Message quand il manque l'objet (clé de traduction).
@export var missing_key: String = ""
## Souvenirs appris en le faisant.
@export var memories: Array[StringName] = []


func _ready() -> void:
	var interactable := get_parent() as Interactable
	if interactable == null:
		push_error("FlagSwitch doit être l'enfant d'un Interactable : %s" % get_path())
		return
	interactable.interacted.connect(_on_interacted)


## Fait l'action ; renvoie vrai si les drapeaux ont été levés.
func activate(player: Player = null) -> bool:
	if needed_item != &"" and not Pocket.has_item(needed_item):
		if player != null and missing_key != "":
			player.show_message(tr(missing_key))
		return false
	for flag: StringName in flags:
		WorldState.set_flag(flag, true)
	if consume_item and needed_item != &"":
		WorldState.set_flag(Pocket.get_flag(needed_item), false)
	for memory_id: StringName in memories:
		Memory.learn(memory_id)
	if player != null and message_key != "":
		player.show_message(tr(message_key))
	return true


func _on_interacted(interactor_owner: Node) -> void:
	activate(interactor_owner as Player)
