class_name CodeLock
extends Node
## Une serrure à code (le secrétaire du maître) : à placer en enfant d'un Interactable.
## Le bon code lève le drapeau open_flag (pour la boucle en cours) : ce qu'il y a dedans
## devient accessible (Interactable.required_flag). Être vu en train de composer le code,
## c'est être pris en train de fouiller : la couverture est grillée.

## Émis quand le bon code est composé.
signal opened

@export var code: String = "0000"
## Drapeau levé quand la serrure est ouverte.
@export var open_flag: StringName = &""
## Souvenir appris en l'ouvrant (le code lui-même, en général).
@export var memory_id: StringName = &""
## Clé de traduction du message à l'ouverture.
@export var opened_message_key: String = "LOCK_OPENED"

var _interactable: Interactable


func _ready() -> void:
	_interactable = get_parent() as Interactable
	if _interactable == null:
		push_error("CodeLock doit être l'enfant d'un Interactable : %s" % get_path())
		return
	_interactable.interacted.connect(_on_interacted)


func is_open() -> bool:
	return WorldState.is_flag_set(open_flag)


func get_digit_count() -> int:
	return code.length()


## Essaie un code. Renvoie true s'il est bon (et ouvre la serrure).
func try_code(attempt: String) -> bool:
	if is_open():
		return true
	if attempt != code:
		return false
	var witnesses := Witnesses.who_sees_player(get_tree())
	if not witnesses.is_empty():
		Witnesses.blow_cover(get_tree(), witnesses[0])
		return false
	WorldState.set_flag(open_flag, true, Clock.minute)
	if memory_id != &"":
		Memory.learn(memory_id)
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	if player != null:
		player.show_message(tr(opened_message_key))
	opened.emit()
	return true


func _on_interacted(interactor_owner: Node) -> void:
	var player := interactor_owner as Player
	if player != null and not is_open():
		player.enter_code(self)
