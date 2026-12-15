class_name Readable
extends Node
## « Lire » : un document qu'on lit en gros plan (une lettre, un croquis, une notice…).
## À placer en enfant d'un Interactable. La lecture apprend des souvenirs.

## Clé de traduction du titre du document.
@export var title_key: String = ""
## Clé de traduction du texte (les mots importants entre [b] et [/b]).
@export var text_key: String = ""
## Souvenirs appris en lisant le document.
@export var memories: Array[StringName] = []
## Vrai : écrit à la main (police manuscrite). Faux : imprimé ou tapé à la machine.
@export var handwritten: bool = false
## Vrai : lire, c'est fouiller dans les affaires de quelqu'un. Vu, la couverture est grillée.
@export var suspicious: bool = false


func _ready() -> void:
	var interactable := get_parent() as Interactable
	if interactable == null:
		push_error("Readable doit être l'enfant d'un Interactable : %s" % get_path())
		return
	interactable.interacted.connect(_on_interacted)


## Apprend les souvenirs du document (appelé quand le joueur l'ouvre).
func learn_memories() -> void:
	for memory_id: StringName in memories:
		Memory.learn(memory_id)


func _on_interacted(interactor_owner: Node) -> void:
	var player := interactor_owner as Player
	if player == null:
		return
	if suspicious:
		var witnesses := Witnesses.who_sees_player(get_tree())
		if not witnesses.is_empty():
			Witnesses.blow_cover(get_tree(), witnesses[0])
			return
	Sfx.play_at(self, &"paper", Sfx.position_of(self), -10.0)
	player.read(self)
