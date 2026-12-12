class_name FlagAction
extends Node
## Comportement « agir pose un drapeau », à placer sous un Interactable.
## Exemple : renverser le verre pose « salon_glass_spilled ».
## Avec once, l'objet n'est plus utilisable une fois le drapeau posé (même par la console).

@export var flag: StringName = &""
@export var once: bool = true

var _interactable: Interactable


func _ready() -> void:
	_interactable = get_parent() as Interactable
	if _interactable == null:
		push_error("FlagAction doit être l'enfant d'un Interactable : %s" % get_path())
		return
	_interactable.interacted.connect(_on_interacted)
	WorldState.flag_changed.connect(_on_flag_changed)
	_refresh()


func _on_interacted(_interactor_owner: Node) -> void:
	if flag != &"":
		WorldState.set_flag(flag, true)


func _on_flag_changed(changed: StringName, _value: Variant) -> void:
	if changed == flag:
		_refresh()


func _refresh() -> void:
	if once:
		_interactable.enabled = not WorldState.is_flag_set(flag)
