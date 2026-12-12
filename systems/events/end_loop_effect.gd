@tool
class_name EndLoopEffect
extends EventEffect
## Effet : terminer la boucle (par exemple le meurtre de minuit).

@export var reason: LoopManager.EndReason = LoopManager.EndReason.TARGET_DIED
## Secondes réelles avant le fondu (pour laisser jouer la scène).
@export var delay_seconds: float = 0.0


func apply(context: Object, _minute: int) -> void:
	if delay_seconds > 0.0:
		context.call(&"request_loop_end", reason, delay_seconds)
	else:
		context.call(&"request_loop_end", reason)


func describe() -> String:
	return "end_loop %s" % LoopManager.EndReason.find_key(reason)
