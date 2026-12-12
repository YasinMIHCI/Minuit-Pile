@tool
class_name EndingEffect
extends EventEffect
## Effet : la partie arrive à une fin (« À suivre », « Minuit pile »…).
## L'écran de fin propose ensuite de revenir à la dernière boucle, en gardant ses souvenirs.

@export var ending_id: StringName = &""
## Secondes réelles avant l'écran de fin (pour laisser jouer la scène).
@export var delay_seconds: float = 0.0


func apply(context: Object, _minute: int) -> void:
	context.call(&"request_ending", ending_id, delay_seconds)


func describe() -> String:
	return "ending %s" % ending_id
