class_name FlagVisibility
extends Node
## Montre ou cache le nœud parent selon un drapeau.
## Exemple : le verre debout disparaît et la flaque apparaît quand « salon_glass_spilled » est posé.

@export var flag: StringName = &""
## Vrai : visible quand le drapeau est levé. Faux : visible quand il est baissé.
@export var visible_when_set: bool = true


func _ready() -> void:
	WorldState.flag_changed.connect(_on_flag_changed)
	WorldState.flags_reset.connect(_refresh)
	_refresh()


func _on_flag_changed(changed: StringName, _value: Variant) -> void:
	if changed == flag:
		_refresh()


func _refresh() -> void:
	var target := get_parent() as Node3D
	if target != null:
		target.visible = WorldState.is_flag_set(flag) == visible_when_set
