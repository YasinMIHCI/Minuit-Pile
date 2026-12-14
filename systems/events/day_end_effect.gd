@tool
class_name DayEndEffect
extends EventEffect
## Effet : la journée devient définitive (docs/mystere.md §4.1). La fin se choisit d'après les
## drapeaux du monde (EndingRules.pick) ; si aucune fin ne s'applique (le porteur de la balise
## est mort et le lien n'est pas rompu), la boucle repart à 9h00.

## Secondes réelles avant l'écran de fin (pour laisser jouer la scène).
@export var delay_seconds: float = 0.0


func apply(context: Object, _minute: int) -> void:
	var flags: FlagSet = context.call(&"get_flags")
	var ending_id := EndingRules.pick(flags)
	if ending_id == &"":
		context.call(&"request_loop_end", EndingRules.rewind_reason(flags), delay_seconds)
	else:
		context.call(&"request_ending", ending_id, delay_seconds)


func describe() -> String:
	return "day_end"
