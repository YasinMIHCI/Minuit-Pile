@tool
class_name TimelineModel
extends RefCounted
## Le contenu de la chronologie : la journée de chaque personnage et le sort de chaque
## événement, calculés à partir des données du jeu, sans lancer le jeu.
## On utilise le même planificateur (NpcPlanner) et la même règle d'événement (WorldEvent.decide)
## que le jeu. Seule simplification : dans l'éditeur, les trajets vont en ligne droite d'un spot
## à l'autre (pas de zone de marche), donc les heures d'arrivée sont un peu optimistes.
## Tout vient de la scène du manoir : ses personnages, son chef d'orchestre des événements,
## ses spots et l'heure où commence sa journée (DaySettings).

const DEFAULT_SCENE: String = "res://world/manor/manor.tscn"
const SPOT_SCRIPT: Script = preload("res://systems/schedule/spot.gd")
const EVENT_DIRECTOR_PATH: String = "res://systems/events/event_director.gd"
const DAY_SETTINGS_PATH: String = "res://systems/loop/day_settings.gd"
## Nombre maximal de passes par minute (un événement peut en déclencher un autre).
const MAX_PASSES_PER_MINUTE: int = 5


## Un morceau de la journée d'un personnage : le trajet vers un spot, puis l'activité sur place.
class Bar:
	extends RefCounted
	var start: float = 0.0  ## Départ vers le spot.
	var arrival: float = 0.0  ## Arrivée au spot.
	var end: float = 0.0  ## Départ suivant (ou minuit).
	var spot_id: StringName = &""
	var activity: StringName = &""
	var entry: ScheduleEntry = null


## Le sort d'un événement dans la journée simulée.
class EventMark:
	extends RefCounted
	var event: WorldEvent = null
	var trigger: int = -1  ## Minute de déclenchement, -1 s'il ne s'est jamais déclenché.
	var minute: int = -1  ## Minute où il a eu lieu (ou a été annulé), -1 sinon.
	var done: bool = false
	var cancelled: bool = false


## La scène lue (le vrai manoir, ou la maquette de test pour les tests).
var scene_path: String = DEFAULT_SCENE
## Minute où commence la journée de ce manoir (18h00 pour la tranche verticale).
var day_start_minute: int = 0
var characters: Array[CharacterDef] = []
var events: Array[WorldEvent] = []
var spots: Dictionary[StringName, Transform3D] = {}
## Les actions du joueur cochées dans l'outil : drapeau -> minute où il le pose.
var player_flags: Dictionary[StringName, int] = {}
## Les drapeaux à la fin de la journée simulée (avec leur minute).
var flags: FlagSet = FlagSet.new()
## Minute où la boucle se termine (meurtre de minuit...), -1 si jamais.
var loop_end_minute: int = -1
## La fin atteinte (« voix_de_la_france »…), vide si la journée n'est pas devenue définitive.
var ending_id: StringName = &""
## La raison de la fin de boucle (LoopManager.EndReason), -1 si aucune.
var loop_end_reason: int = -1

var _planners: Dictionary[StringName, NpcPlanner] = {}
var _current_minute: int = 0


## Lit les personnages, les événements, les spots et l'heure de départ du manoir.
func load_project() -> void:
	characters.clear()
	events.clear()
	spots.clear()
	day_start_minute = 0
	var packed := load(scene_path) as PackedScene
	if packed == null:
		return
	var manor := packed.instantiate()
	_read_scene(manor, Transform3D.IDENTITY)
	manor.free()
	characters.sort_custom(func(a: CharacterDef, b: CharacterDef) -> bool: return String(a.character_id) < String(b.character_id))
	events.sort_custom(func(a: WorldEvent, b: WorldEvent) -> bool: return a.trigger_minute < b.trigger_minute)


## Simule la journée de 9h à minuit avec les actions du joueur cochées.
func simulate() -> void:
	flags = FlagSet.new()
	loop_end_minute = -1
	ending_id = &""
	loop_end_reason = -1
	for flag: StringName in player_flags:
		flags.set_flag(flag, true, player_flags[flag])
	_planners.clear()
	for def: CharacterDef in characters:
		_planners[def.character_id] = NpcPlanner.new(def, flags, _resolve_spot, Callable())
	var presence := Callable(self, &"is_present")
	for minute: int in range(GameClock.END_MINUTE + 1):
		_current_minute = minute
		for _pass: int in MAX_PASSES_PER_MINUTE:
			var revision := flags.revision
			for event: WorldEvent in events:
				match event.decide(flags, minute, presence):
					WorldEvent.Decision.FIRE:
						flags.set_flag(event.get_done_flag(), true, minute)
						for effect: EventEffect in event.effects:
							if effect != null:
								effect.apply(self, minute)
					WorldEvent.Decision.CANCEL:
						flags.set_flag(event.get_cancelled_flag(), true, minute)
			if flags.revision == revision:
				break


## Les morceaux de la journée d'un personnage.
func get_bars(character_id: StringName) -> Array[Bar]:
	var bars: Array[Bar] = []
	var planner: NpcPlanner = _planners.get(character_id)
	if planner == null:
		return bars
	var day_end := float(GameClock.END_MINUTE)
	planner.get_plan(day_end)
	var legs := planner.get_legs()
	for i: int in legs.size():
		var leg := legs[i]
		var bar := Bar.new()
		bar.start = leg.start_minute
		bar.end = legs[i + 1].start_minute if i + 1 < legs.size() else day_end
		bar.arrival = clampf(leg.get_arrival_minute(), bar.start, bar.end)
		bar.entry = leg.entry
		if leg.entry != null:
			bar.spot_id = leg.entry.spot_id
			bar.activity = leg.entry.activity
		bars.append(bar)
	return bars


## Le sort de chaque événement.
func get_event_marks() -> Array[EventMark]:
	var marks: Array[EventMark] = []
	for event: WorldEvent in events:
		var mark := EventMark.new()
		mark.event = event
		mark.trigger = event.get_trigger_minute(flags)
		mark.done = flags.has_flag(event.get_done_flag())
		mark.cancelled = flags.has_flag(event.get_cancelled_flag())
		if mark.done:
			mark.minute = flags.get_flag_minute(event.get_done_flag())
		elif mark.cancelled:
			mark.minute = flags.get_flag_minute(event.get_cancelled_flag())
		marks.append(mark)
	return marks


## Les drapeaux que seul le joueur peut poser (utilisés dans des conditions,
## mais posés par aucun événement) : ce sont les cases à cocher de l'outil.
func get_player_flag_names() -> Array[StringName]:
	var produced: Array[StringName] = []
	for event: WorldEvent in events:
		produced.append(event.get_done_flag())
		produced.append(event.get_cancelled_flag())
		for effect: EventEffect in event.effects:
			if effect is SetFlagEffect:
				produced.append((effect as SetFlagEffect).flag)
	var result: Array[StringName] = []
	var used: Array[StringName] = []
	for def: CharacterDef in characters:
		if def.schedule != null:
			used.append_array(def.schedule.get_condition_flags())
	for event: WorldEvent in events:
		used.append_array(event.required_flags)
		used.append_array(event.forbidden_flags)
		if not event.trigger_flag.is_empty():
			used.append(event.trigger_flag)
	for flag: StringName in used:
		if not produced.has(flag) and not result.has(flag):
			result.append(flag)
	result.sort()
	return result


## Le personnage est-il à ce spot (ou dans cette pièce) à cette minute ? (même règle qu'en jeu)
func is_present(character_id: StringName, spot_query: String, minute: int) -> bool:
	var planner: NpcPlanner = _planners.get(character_id)
	return planner != null and planner.is_at(spot_query, float(minute))


## Appelé par les effets d'événement (SetFlagEffect).
func set_world_flag(flag: StringName, value: Variant, minute: int) -> void:
	flags.set_flag(flag, value, minute)


## Appelé par les effets d'événement (EndingEffect) : une fin arrête aussi la journée.
func request_ending(new_ending_id: StringName, _delay_seconds: float = 0.0) -> void:
	if loop_end_minute < 0:
		loop_end_minute = _current_minute
		ending_id = new_ending_id


## Appelé par les effets d'événement (EndLoopEffect).
func request_loop_end(reason: int, _delay_seconds: float = 0.0) -> void:
	if loop_end_minute < 0:
		loop_end_minute = _current_minute
		loop_end_reason = reason


## Appelé par les effets d'événement (DayEndEffect).
func get_flags() -> FlagSet:
	return flags


func _resolve_spot(spot_id: StringName) -> Variant:
	if spots.has(spot_id):
		return spots[spot_id]
	return null


## Parcourt la scène sans l'ajouter à l'arbre : on calcule nous-mêmes la position globale.
## On y trouve les spots, les personnages (leur fiche), les événements et l'heure de départ.
func _read_scene(node: Node, parent: Transform3D) -> void:
	var xform := parent
	var node_3d := node as Node3D
	if node_3d != null:
		xform = parent * node_3d.transform
	var script := node.get_script() as Script
	var script_path := script.resource_path if script != null else ""
	if script == SPOT_SCRIPT:
		spots[StringName(node.get(&"spot_id"))] = xform
	elif script_path == DAY_SETTINGS_PATH:
		day_start_minute = int(node.get(&"start_minute"))
	elif script_path == EVENT_DIRECTOR_PATH:
		for event: Variant in node.get(&"events"):
			if event is WorldEvent and not events.has(event):
				events.append(event)
	var def := node.get(&"character") as CharacterDef
	if def != null and def.schedule != null and not characters.has(def):
		characters.append(def)
	for child: Node in node.get_children():
		_read_scene(child, xform)
