class_name EventDirector
extends Node
## Le chef d'orchestre des événements du monde. À chaque minute de jeu, il regarde
## les événements dont l'heure est venue :
## - tous les participants sont là : l'événement a lieu, ses effets s'appliquent ;
## - un participant manque : selon sa règle, l'événement est reporté (on réessaie à chaque
##   minute, jusqu'au délai maximal) ou annulé tout de suite.
## Le résultat est écrit dans les drapeaux (« event.<id>.done » ou « event.<id>.cancelled »),
## avec sa minute : tout se recalcule à partir de (heure, drapeaux).
## Lors d'un saut dans le temps, il rejoue chaque minute sautée d'après les plans des personnages.

signal event_fired(event: WorldEvent, minute: int)
signal event_cancelled(event: WorldEvent, minute: int)
signal loop_end_requested(reason: LoopManager.EndReason)
signal ending_requested(ending_id: StringName)

enum Status { WAITING, PENDING, DONE, CANCELLED }

const GROUP: StringName = &"event_director"
## Nombre maximal de passes par minute (un événement peut en déclencher un autre).
const MAX_PASSES_PER_MINUTE: int = 5

@export var events: Array[WorldEvent] = []
## Faux dans les tests : une fin de boucle est seulement signalée, pas jouée.
@export var allow_loop_end: bool = true

## Qui est où. Callable(character_id: StringName, spot_query: String, minute: int, live: bool) -> bool.
## Par défaut : les personnages (Npc) de la scène.
var presence_resolver: Callable

var _sorted: Array[WorldEvent] = []
var _last_minute: int = -1
var _check_queued: bool = false


func _ready() -> void:
	add_to_group(GROUP)
	if not presence_resolver.is_valid():
		presence_resolver = _npc_presence
	_sorted.assign(events.filter(func(event: WorldEvent) -> bool: return event != null))
	# Tri stable : à la même minute, l'ordre de la liste est respecté (le tir passe avant le discours).
	var order: Dictionary[WorldEvent, int] = {}
	for i: int in _sorted.size():
		order[_sorted[i]] = i
	_sorted.sort_custom(func(a: WorldEvent, b: WorldEvent) -> bool:
		if a.trigger_minute != b.trigger_minute:
			return a.trigger_minute < b.trigger_minute
		return order[a] < order[b])
	Clock.minute_passed.connect(_on_minute_passed)
	Clock.time_jumped.connect(_on_time_jumped)
	WorldState.flag_changed.connect(_on_flag_changed)
	_last_minute = Clock.minute - 1
	_queue_check()


## Examine tous les événements à cette minute. live = vrai si c'est l'instant présent
## (on regarde où sont vraiment les personnages), faux pour une minute rejouée.
## Plusieurs passes : un événement peut en déclencher un autre à la même minute (un drapeau).
func process_minute(minute: int, live: bool) -> void:
	for _pass: int in MAX_PASSES_PER_MINUTE:
		var revision := WorldState.flags.revision
		for event: WorldEvent in _sorted:
			_process_event(event, minute, live)
		if WorldState.flags.revision == revision:
			break


## Rejoue toutes les minutes jusqu'à celle-ci (incluse).
func process_until(minute: int, live_last: bool) -> void:
	for m: int in range(_last_minute + 1, minute + 1):
		process_minute(m, live_last and m == minute)
	_last_minute = maxi(_last_minute, minute)


func get_status(event: WorldEvent) -> Status:
	if WorldState.has_flag(event.get_done_flag()):
		return Status.DONE
	if WorldState.has_flag(event.get_cancelled_flag()):
		return Status.CANCELLED
	var trigger := event.get_trigger_minute(WorldState.flags)
	if trigger >= 0 and trigger <= Clock.minute:
		return Status.PENDING
	return Status.WAITING


func get_event(event_id: StringName) -> WorldEvent:
	for event: WorldEvent in _sorted:
		if event.event_id == event_id:
			return event
	return null


func get_events() -> Array[WorldEvent]:
	return _sorted.duplicate()


## Utilisé par les effets : les drapeaux du monde (pour choisir une fin).
func get_flags() -> FlagSet:
	return WorldState.flags


## Utilisé par les effets : pose un drapeau à la minute de l'événement.
func set_world_flag(flag: StringName, value: Variant, minute: int) -> void:
	WorldState.set_flag(flag, value, minute)


## Utilisé par les effets : demande la fin de la boucle, tout de suite ou après
## delay_seconds secondes réelles (pour laisser jouer la scène : le coup de feu, la panique…).
func request_loop_end(reason: LoopManager.EndReason, delay_seconds: float = 0.0) -> void:
	loop_end_requested.emit(reason)
	if not allow_loop_end:
		return
	if delay_seconds > 0.0:
		await get_tree().create_timer(delay_seconds, false).timeout
	Loop.end_loop(reason)


## Utilisé par les effets : termine la partie sur une fin (« Minuit pile », « À suivre »…).
func request_ending(ending_id: StringName, delay_seconds: float = 0.0) -> void:
	ending_requested.emit(ending_id)
	if not allow_loop_end:
		return
	if delay_seconds > 0.0:
		await get_tree().create_timer(delay_seconds, false).timeout
	Loop.show_ending(ending_id)


func _process_event(event: WorldEvent, minute: int, live: bool) -> void:
	match event.decide(WorldState.flags, minute, presence_resolver.bind(live)):
		WorldEvent.Decision.FIRE:
			_fire(event, minute)
		WorldEvent.Decision.CANCEL:
			_cancel(event, minute)


func _fire(event: WorldEvent, minute: int) -> void:
	WorldState.set_flag(event.get_done_flag(), true, minute)
	for effect: EventEffect in event.effects:
		if effect != null:
			effect.apply(self, minute)
	event_fired.emit(event, minute)


func _cancel(event: WorldEvent, minute: int) -> void:
	WorldState.set_flag(event.get_cancelled_flag(), true, minute)
	event_cancelled.emit(event, minute)


func _npc_presence(character_id: StringName, spot_query: String, minute: int, live: bool) -> bool:
	var npc: Npc = Npc.get_all(get_tree()).get(character_id)
	if npc == null:
		return false
	if live:
		return npc.is_present(spot_query)
	return npc.is_present_at_minute(spot_query, float(minute))


func _on_minute_passed(minute: int) -> void:
	process_until(minute, true)


func _on_time_jumped(minute: int) -> void:
	if minute < _last_minute:
		# Retour en arrière (outil de debug) : ce qui a eu lieu reste écrit dans les drapeaux.
		_last_minute = minute - 1
	process_until(minute, false)


func _on_flag_changed(_flag: StringName, _value: Variant) -> void:
	_queue_check()


## Un drapeau vient de changer (verre renversé...) : on regarde à nouveau la minute actuelle.
func _queue_check() -> void:
	if _check_queued:
		return
	_check_queued = true
	_check_now.call_deferred()


func _check_now() -> void:
	_check_queued = false
	if not is_inside_tree():
		return
	if _last_minute < Clock.minute:
		process_until(Clock.minute, true)
	else:
		process_minute(Clock.minute, true)
