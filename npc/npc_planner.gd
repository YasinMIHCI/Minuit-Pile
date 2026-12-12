@tool
class_name NpcPlanner
extends RefCounted
## Calcule où doit être un personnage à une minute donnée, à partir de (heure, drapeaux).
## Il rejoue la journée : chaque étape de l'emploi du temps lance un trajet depuis l'endroit
## où le personnage se trouvait à ce moment-là. Les drapeaux « retenu » et « relâché »
## (posés quand le joueur lui parle) ajoutent un arrêt puis un trajet pressé.
## Les drapeaux « enfermé » et « libéré » (une porte verrouillée sur lui) le font attendre
## près de la porte, quoi que dise son emploi du temps, puis reprendre en se dépêchant.
## Rien n'est caché : tout se recalcule à partir de l'heure et des drapeaux.

## Vitesse quand il rattrape son retard, après avoir été retenu.
const HURRY_FACTOR: float = 1.5
## L'activité d'un personnage enfermé.
const LOCKED_ACTIVITY: StringName = &"locked_in"

enum Kind { STEP, HOLD, RELEASE, LOCK, FREE }

var character: CharacterDef
var flags: FlagSet
## Callable(spot_id: StringName) -> Variant : le Transform3D du spot, ou null s'il n'existe pas.
var spot_resolver: Callable
## Callable(from: Vector3, to: Vector3) -> PackedVector3Array : le chemin à suivre.
var path_resolver: Callable

## Un événement de la journée du personnage : [minute, type, entrée ou position].
var _events: Array[Array] = []
var _legs: Array[NpcLeg] = []
var _cache_minute: int = -1
var _cache_revision: int = -1
var _warned_spots: Dictionary[StringName, bool] = {}
## Les entrées fabriquées pour « enfermé », une par spot (toujours la même pour le cache).
var _lock_entries: Dictionary[StringName, ScheduleEntry] = {}


func _init(def: CharacterDef = null, flag_set: FlagSet = null, spots: Callable = Callable(), paths: Callable = Callable()) -> void:
	character = def
	flags = flag_set
	spot_resolver = spots
	path_resolver = paths


## À appeler quand les chemins changent (carte de navigation prête, décor modifié).
func invalidate() -> void:
	_events.clear()
	_legs.clear()
	_cache_minute = -1


## Le plan à cette minute (avec sa fraction, pour un mouvement fluide).
func get_plan(minute: float) -> NpcPlan:
	var plan := NpcPlan.new()
	_update_legs(floori(minute))
	if _legs.is_empty():
		return plan
	var leg := _legs.back() as NpcLeg
	plan.entry = leg.entry
	plan.held = leg.held
	plan.speed = 0.0 if leg.held else leg.speed
	plan.position = leg.get_position_at(minute)
	plan.forward = leg.get_forward_at(minute)
	plan.arrived = leg.is_arrived_at(minute) and not leg.held
	var target: Variant = _resolve_spot(leg.entry.spot_id if leg.entry != null else &"")
	if target is Transform3D:
		var spot_transform := target as Transform3D
		plan.target_position = spot_transform.origin
		plan.target_forward = _flat_forward(spot_transform.basis)
	else:
		plan.target_position = leg.get_end()
		plan.target_forward = leg.final_forward
	return plan


## Vrai si le personnage est à ce spot (ou dans cette pièce) à cette minute, et libre.
func is_at(spot_query: String, minute: float) -> bool:
	var plan := get_plan(minute)
	return plan.arrived and not plan.held and Spot.matches(plan.get_spot_id(), spot_query)


## Vrai si le joueur le retient en ce moment (d'après les drapeaux).
func is_held_now() -> bool:
	if character == null or flags == null:
		return false
	return flags.has_flag(character.get_held_flag()) and not flags.has_flag(character.get_released_flag())


## Vrai s'il est enfermé en ce moment (d'après les drapeaux).
func is_locked_now() -> bool:
	if character == null or flags == null:
		return false
	return flags.has_flag(character.get_locked_flag()) and not flags.has_flag(character.get_freed_flag())


## Les étapes de la journée telles que le planificateur les voit (pour le debug et les tests).
func get_legs() -> Array[NpcLeg]:
	return _legs.duplicate()


func _update_legs(minute: int) -> void:
	if minute == _cache_minute and flags.revision == _cache_revision:
		return
	_cache_minute = minute
	_cache_revision = flags.revision
	var events := _build_events(minute)
	# On garde les trajets déjà calculés tant que le début de la journée n'a pas changé.
	var keep := 0
	while keep < events.size() and keep < _events.size() and keep < _legs.size() and _same_event(events[keep], _events[keep]):
		keep += 1
	_legs.resize(keep)
	_events = events
	for i: int in range(keep, events.size()):
		_legs.append(_build_leg(i))


func _build_events(minute: int) -> Array[Array]:
	var events: Array[Array] = []
	if character == null or character.schedule == null:
		return events
	for step: ScheduleStep in character.schedule.build_itinerary(minute, flags):
		events.append([step.start_minute, Kind.STEP, step.entry])
	var held_flag := character.get_held_flag()
	var released_flag := character.get_released_flag()
	var held_minute := flags.get_flag_minute(held_flag)
	if held_minute >= 0 and held_minute <= minute:
		events.append([held_minute, Kind.HOLD, flags.get_flag(held_flag)])
		var released_minute := flags.get_flag_minute(released_flag)
		if released_minute >= held_minute and released_minute <= minute:
			events.append([released_minute, Kind.RELEASE, flags.get_flag(released_flag)])
	var locked_flag := character.get_locked_flag()
	var freed_flag := character.get_freed_flag()
	var locked_minute := flags.get_flag_minute(locked_flag)
	if locked_minute >= 0 and locked_minute <= minute:
		events.append([locked_minute, Kind.LOCK, StringName(str(flags.get_flag(locked_flag, "")))])
		var freed_minute := flags.get_flag_minute(freed_flag)
		if freed_minute >= locked_minute and freed_minute <= minute:
			events.append([freed_minute, Kind.FREE, flags.get_flag(freed_flag)])
	# Tri par minute ; à minute égale : étape, arrêt, départ, enfermé, libéré.
	events.sort_custom(func(a: Array, b: Array) -> bool:
		if a[0] != b[0]:
			return int(a[0]) < int(b[0])
		return int(a[1]) < int(b[1]))
	return events


func _build_leg(index: int) -> NpcLeg:
	var event := _events[index]
	var minute := float(event[0])
	var kind: int = event[1]
	var previous: NpcLeg = _legs[index - 1] if index > 0 else null
	var from := previous.get_position_at(minute) if previous != null else Vector3.ZERO
	var scheduled: ScheduleEntry = previous.scheduled_entry if previous != null else null
	var lock_entry: ScheduleEntry = previous.entry if previous != null and previous.locked else null
	var held: bool = previous.held if previous != null else false
	var locked: bool = previous.locked if previous != null else false
	var speed := character.walk_speed
	match kind:
		Kind.STEP:
			scheduled = event[2] as ScheduleEntry
			if previous == null:
				# Début de la journée : il est déjà à son premier spot.
				from = _spot_position(scheduled, Vector3.ZERO)
		Kind.HOLD:
			held = true
			if event[2] is Vector3:
				from = event[2]
		Kind.RELEASE:
			held = false
			speed *= HURRY_FACTOR
			if event[2] is Vector3:
				from = event[2]
		Kind.LOCK:
			locked = true
			lock_entry = _get_lock_entry(event[2] as StringName)
		Kind.FREE:
			locked = false
			speed *= HURRY_FACTOR
			if event[2] is Vector3:
				from = event[2]
	var target_entry := lock_entry if locked else scheduled
	var points := PackedVector3Array([from])
	if not held:
		points = _make_path(from, _spot_position(target_entry, from))
	var leg := NpcLeg.new(minute, points, speed)
	leg.entry = target_entry
	leg.scheduled_entry = scheduled
	leg.held = held
	leg.locked = locked
	leg.final_forward = _spot_forward(target_entry, previous.final_forward if previous != null else Vector3.FORWARD)
	return leg


## L'entrée « enfermé, attend à ce spot ». Spot vide : il reste où il est.
func _get_lock_entry(spot_id: StringName) -> ScheduleEntry:
	if not _lock_entries.has(spot_id):
		var entry := ScheduleEntry.new()
		entry.spot_id = spot_id
		entry.activity = LOCKED_ACTIVITY
		_lock_entries[spot_id] = entry
	return _lock_entries[spot_id]


func _make_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	if from.distance_to(to) < 0.01:
		return PackedVector3Array([from])
	var path := PackedVector3Array()
	if path_resolver.is_valid():
		path = path_resolver.call(from, to)
	if path.is_empty():
		return PackedVector3Array([from, to])
	# Le chemin commence et finit exactement aux bons endroits (un fauteuil est hors de la
	# zone de marche : le dernier pas va du bord de la zone jusqu'au spot).
	if path[0].distance_to(from) > 0.05:
		path.insert(0, from)
	if path[path.size() - 1].distance_to(to) > 0.05:
		path.append(to)
	return path


func _spot_position(entry: ScheduleEntry, fallback: Vector3) -> Vector3:
	if entry == null:
		return fallback
	var spot: Variant = _resolve_spot(entry.spot_id)
	if spot is Transform3D:
		return (spot as Transform3D).origin
	return fallback


func _spot_forward(entry: ScheduleEntry, fallback: Vector3) -> Vector3:
	if entry == null:
		return fallback
	var spot: Variant = _resolve_spot(entry.spot_id)
	if spot is Transform3D:
		return _flat_forward((spot as Transform3D).basis)
	return fallback


func _resolve_spot(spot_id: StringName) -> Variant:
	if spot_id == &"" or not spot_resolver.is_valid():
		return null
	var result: Variant = spot_resolver.call(spot_id)
	if result == null and not _warned_spots.has(spot_id):
		_warned_spots[spot_id] = true
		push_warning("Spot introuvable pour %s : %s" % [character.character_id, spot_id])
	return result


static func _flat_forward(basis: Basis) -> Vector3:
	var forward := -basis.z
	forward.y = 0.0
	return forward.normalized() if forward.length() > 0.001 else Vector3.FORWARD


static func _same_event(a: Array, b: Array) -> bool:
	if a[0] != b[0] or a[1] != b[1]:
		return false
	if a[2] is Vector3 and b[2] is Vector3:
		return (a[2] as Vector3).is_equal_approx(b[2] as Vector3)
	return is_same(a[2], b[2])
