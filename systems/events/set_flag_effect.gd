@tool
class_name SetFlagEffect
extends EventEffect
## Effet : poser (ou baisser) un drapeau.

@export var flag: StringName = &""
@export var value: bool = true


func apply(context: Object, minute: int) -> void:
	context.call(&"set_world_flag", flag, value, minute)


func describe() -> String:
	return "%s = %s" % [flag, value]
