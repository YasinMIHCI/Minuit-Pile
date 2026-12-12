class_name Searchable
extends Node
## « Fouiller » : à placer sous un Interactable (un tiroir, un secrétaire…).
## On y trouve un souvenir. Être vu en train de fouiller est grave : la couverture est
## grillée et la boucle se termine (et on n'a rien eu le temps de lire).

enum Result { FOUND, NOTHING_MORE, CAUGHT }

## Le souvenir qu'on trouve en fouillant.
@export var memory_id: StringName = &""

var _interactable: Interactable


func _ready() -> void:
	_interactable = get_parent() as Interactable
	if _interactable == null:
		push_error("Searchable doit être l'enfant d'un Interactable : %s" % get_path())
		return
	_interactable.interacted.connect(func(_owner: Node) -> void: search())


func search() -> Result:
	var witnesses := Witnesses.who_sees_player(get_tree())
	if not witnesses.is_empty():
		Witnesses.blow_cover(get_tree(), witnesses[0])
		return Result.CAUGHT
	if Memory.learn(memory_id):
		return Result.FOUND
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	if player != null:
		player.show_message(tr("SEARCH_NOTHING_MORE"))
	return Result.NOTHING_MORE
