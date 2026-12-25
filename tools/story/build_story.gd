extends SceneTree
## Fabrique les ressources du scénario à partir de data/story/story_plan.gd :
## - characters/<id>/<id>.tres (fiche, emploi du temps ; le dialogue characters/<id>/<id>.dialogue) ;
## - data/events/manor/<id>.tres et data/conversations/manor/<id>.tres ;
## - data/memories/<id>.tres et data/items/<id>.tres (seulement ceux listés dans le plan) ;
## - dans world/manor/manor.tscn : les personnages (nœud Characters), la liste des événements
##   (EventDirector) et celle des conversations (ConversationDirector).
## Les événements et conversations du manoir qui ne sont plus dans le plan sont effacés.
##
## Commande (depuis le dossier du projet) :
##   <Godot_console.exe> --headless --path . -s res://tools/story/build_story.gd

const MANOR_SCENE: String = "res://world/manor/manor.tscn"
const EVENTS_DIR: String = "res://data/events/manor/"
const CONVERSATIONS_DIR: String = "res://data/conversations/manor/"
const MEMORIES_DIR: String = "res://data/memories/"
const ITEMS_DIR: String = "res://data/items/"
const NPC_SCENE: String = "res://npc/npc.tscn"
## Le modèle 3D d'un personnage (fabriqué par tools/blender/make_characters.py).
const MODEL_PATH: String = "res://assets/models/characters/%s/%s.glb"
const APPROACH_SCRIPT: String = "res://systems/story/approach_talk.gd"
const PRESENCE_SCRIPT: String = "res://systems/story/player_presence.gd"
const DEDUCTION_SCRIPT: String = "res://systems/memory/deduction.gd"
const END_LOOP_SCRIPT: String = "res://systems/events/end_loop_effect.gd"
const ENDING_SCRIPT: String = "res://systems/events/ending_effect.gd"
const DAY_END_SCRIPT: String = "res://systems/events/day_end_effect.gd"
const LOOP_SCRIPT: String = "res://autoload/loop.gd"
## Le nœud du manoir où l'outil range les nœuds d'histoire du plan (refait à chaque fois).
const STORY_NODES_PARENT: String = "PlanStory"

var _errors: Array[String] = []
## Les fichiers à effacer à la fin (après la mise à jour du manoir, qui les référence encore).
var _to_remove: Array[Array] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var characters := _build_characters()
	var events := _build_events()
	var conversations := _build_conversations()
	_build_memories()
	_build_items()
	if _errors.is_empty():
		_update_manor(characters, events, conversations)
	if _errors.is_empty():
		for pair: Array in _to_remove:
			_remove_others(String(pair[0]), pair[1] as Array[String])
	for error: String in _errors:
		printerr("ERREUR : " + error)
	print("Personnages : %d, événements : %d, conversations : %d" % [characters.size(), events.size(), conversations.size()])
	quit(0 if _errors.is_empty() else 1)


# --- Personnages ---------------------------------------------------------------------------------

func _build_characters() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for data: Dictionary in StoryPlan.characters():
		var id := String(data["id"])
		var folder := "res://characters/%s/" % id
		var path := folder + id + ".tres"
		var def := CharacterDef.new()
		def.character_id = StringName(id)
		def.name_key = String(data.get("name", "NPC_" + id.to_upper()))
		def.cover_name_key = String(data.get("cover", ""))
		def.true_name_memory = StringName(String(data.get("true_name", "")))
		def.body_color = data.get("color", Color(0.6, 0.6, 0.6))
		def.voice_pitch = float(data.get("pitch", 1.0))
		def.walk_speed = float(data.get("speed", 2.6))
		def.is_staff = bool(data.get("staff", false))
		def.intro_memory = StringName(String(data.get("intro", "person_" + id)))
		def.dialogue_cue = String(data.get("cue", "start"))
		# Le modèle 3D : celui de la fiche, sinon celui fabriqué par tools/blender/make_characters.py.
		var model_path := String(data.get("model", MODEL_PATH % [id, id]))
		if ResourceLoader.exists(model_path):
			def.model = load(model_path) as PackedScene
		else:
			_errors.append("%s : pas de modèle %s" % [id, model_path])
		var dialogue_path := folder + id + ".dialogue"
		if ResourceLoader.exists(dialogue_path):
			def.dialogue = load(dialogue_path) as DialogueResource
		else:
			_errors.append("%s : pas de dialogue %s" % [id, dialogue_path])
		def.schedule = _make_schedule(id, data.get("schedule", []) as Array, data.get("deaths", []) as Array)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
		_save(def, path)
		result.append({"node": String(data.get("node", id.to_pascal_case())), "def": load(path)})
	return result


## Les morts : chaque ligne [heure, spot, drapeau] devient une ligne « dead » (requis : le drapeau),
## et le drapeau est ajouté aux interdits de toutes les lignes qui commencent plus tard.
func _make_schedule(id: String, lines: Array, deaths: Array = []) -> Schedule:
	var schedule := Schedule.new()
	var all_lines: Array = lines.duplicate(true)
	for death: Variant in deaths:
		var row := death as Array
		for line: Variant in all_lines:
			var other := line as Array
			if int(other[0]) > int(row[0]):
				while other.size() < 5:
					other.append([])
				(other[4] as Array).append(String(row[2]))
		all_lines.append([int(row[0]), String(row[1]), "dead", [String(row[2])]])
	for line: Variant in all_lines:
		var row := line as Array
		if row.size() < 3:
			_errors.append("%s : ligne d'emploi du temps incomplète %s" % [id, row])
			continue
		var entry := ScheduleEntry.new()
		entry.start_minute = int(row[0])
		entry.spot_id = StringName(String(row[1]))
		entry.activity = StringName(String(row[2]))
		if row.size() > 3:
			entry.required_flags = _names(row[3] as Array)
		if row.size() > 4:
			entry.forbidden_flags = _names(row[4] as Array)
		schedule.entries.append(entry)
	return schedule


# --- Événements ----------------------------------------------------------------------------------

func _build_events() -> Array[WorldEvent]:
	var result: Array[WorldEvent] = []
	var kept: Array[String] = []
	for data: Dictionary in StoryPlan.events():
		var id := String(data["id"])
		var event := WorldEvent.new()
		event.event_id = StringName(id)
		event.trigger_minute = int(data.get("at", -1))
		event.trigger_flag = StringName(String(data.get("on", "")))
		event.required_flags = _names(data.get("req", []) as Array)
		event.forbidden_flags = _names(data.get("forbid", []) as Array)
		event.max_delay_minutes = int(data.get("delay", 15))
		for who: Variant in data.get("who", []) as Array:
			var row := who as Array
			var participant := EventParticipant.new()
			participant.character_id = StringName(String(row[0]))
			participant.spot_query = String(row[1])
			if row.size() > 2 and String(row[2]) == "cancel":
				participant.if_absent = EventParticipant.IfAbsent.CANCEL
			event.participants.append(participant)
		for effect_data: Variant in data.get("effects", []) as Array:
			var effect := _make_effect(id, effect_data as Array)
			if effect != null:
				event.effects.append(effect)
		var path := EVENTS_DIR + id + ".tres"
		_save(event, path)
		kept.append(id + ".tres")
		result.append(load(path) as WorldEvent)
	_to_remove.append([EVENTS_DIR, kept])
	return result


func _make_effect(event_id: String, row: Array) -> EventEffect:
	match String(row[0]):
		"flag", "unflag":
			var effect := SetFlagEffect.new()
			effect.flag = StringName(String(row[1]))
			effect.value = String(row[0]) == "flag"
			return effect
		"end":
			# Lus pendant l'exécution : ces scripts parlent aux singletons, que l'outil n'a pas au démarrage.
			var effect := (load(END_LOOP_SCRIPT) as GDScript).new() as EventEffect
			var reasons: Dictionary = (load(LOOP_SCRIPT) as GDScript).get_script_constant_map()["EndReason"]
			var reason: Variant = reasons.get(String(row[1]).to_upper())
			if reason == null:
				_errors.append("%s : raison de fin inconnue %s" % [event_id, row[1]])
				return null
			effect.set(&"reason", int(reason))
			effect.set(&"delay_seconds", float(row[2]) if row.size() > 2 else 0.0)
			return effect
		"ending":
			var effect := (load(ENDING_SCRIPT) as GDScript).new() as EventEffect
			effect.set(&"ending_id", StringName(String(row[1])))
			effect.set(&"delay_seconds", float(row[2]) if row.size() > 2 else 0.0)
			return effect
		"day_end":
			var effect := (load(DAY_END_SCRIPT) as GDScript).new() as EventEffect
			effect.set(&"delay_seconds", float(row[1]) if row.size() > 1 else 0.0)
			return effect
	_errors.append("%s : effet inconnu %s" % [event_id, row])
	return null


# --- Conversations -------------------------------------------------------------------------------

func _build_conversations() -> Array[Conversation]:
	var result: Array[Conversation] = []
	var kept: Array[String] = []
	for data: Dictionary in StoryPlan.conversations():
		var id := String(data["id"])
		var dialogue_path := CONVERSATIONS_DIR + String(data.get("file", id)) + ".dialogue"
		if not ResourceLoader.exists(dialogue_path):
			_errors.append("conversation %s : pas de fichier %s" % [id, dialogue_path])
			continue
		var conversation := Conversation.new()
		conversation.conversation_id = StringName(id)
		conversation.start_flag = StringName(String(data["start"]))
		conversation.dialogue = load(dialogue_path) as DialogueResource
		conversation.cue = String(data.get("cue", "start"))
		var path := CONVERSATIONS_DIR + id + ".tres"
		_save(conversation, path)
		kept.append(id + ".tres")
		result.append(load(path) as Conversation)
	_to_remove.append([CONVERSATIONS_DIR, kept])
	return result


# --- Souvenirs et objets --------------------------------------------------------------------------

func _build_memories() -> void:
	const CATEGORIES: Dictionary[String, int] = {"person": 0, "place": 1, "mystery": 2}
	for data: Dictionary in StoryPlan.memories():
		var id := String(data["id"])
		var def := MemoryDef.new()
		def.memory_id = StringName(id)
		def.title_key = "MEM_%s_TITLE" % id.to_upper()
		def.text_key = "MEM_%s_TEXT" % id.to_upper()
		def.category = CATEGORIES.get(String(data.get("cat", "place")), 1) as MemoryDef.Category
		def.characters = _names(data.get("chars", []) as Array)
		def.room = String(data.get("room", ""))
		def.minute = int(data.get("at", -1))
		def.resolves = _names(data.get("resolves", []) as Array)
		_save(def, MEMORIES_DIR + id + ".tres")


func _build_items() -> void:
	for data: Dictionary in StoryPlan.items():
		var id := String(data["id"])
		var def := ItemDef.new()
		def.item_id = StringName(id)
		def.name_key = "ITEM_" + id.to_upper()
		def.owner_id = StringName(String(data.get("owner", "")))
		_save(def, ITEMS_DIR + id + ".tres")


# --- Le manoir -----------------------------------------------------------------------------------

func _update_manor(characters: Array[Dictionary], events: Array[WorldEvent], conversations: Array[Conversation]) -> void:
	var packed := load(MANOR_SCENE) as PackedScene
	var manor := packed.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	var cast := manor.get_node("Characters")
	for child: Node in cast.get_children():
		cast.remove_child(child)
		child.free()
	var npc_scene := load(NPC_SCENE) as PackedScene
	for data: Dictionary in characters:
		var npc := npc_scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		npc.name = String(data["node"])
		npc.set(&"character", data["def"])
		cast.add_child(npc)
		npc.owner = manor
	var event_director := manor.get_node("EventDirector")
	var typed_events: Array[WorldEvent] = []
	typed_events.assign(events)
	event_director.set(&"events", typed_events)
	var conversation_director := manor.get_node("ConversationDirector")
	var typed_conversations: Array[Conversation] = []
	typed_conversations.assign(conversations)
	conversation_director.set(&"conversations", typed_conversations)
	_update_story_nodes(manor)
	var result := PackedScene.new()
	var error := result.pack(manor)
	if error != OK:
		_errors.append("impossible d'emballer le manoir (%s)" % error_string(error))
	else:
		_save(result, MANOR_SCENE)
	manor.free()


func _update_story_nodes(manor: Node) -> void:
	var old := manor.get_node_or_null(STORY_NODES_PARENT)
	if old != null:
		manor.remove_child(old)
		old.free()
	var parent := Node.new()
	parent.name = STORY_NODES_PARENT
	manor.add_child(parent)
	parent.owner = manor
	for data: Dictionary in StoryPlan.story_nodes():
		var node: Node
		match String(data["type"]):
			"approach":
				node = Node.new()
				node.set_script(load(APPROACH_SCRIPT))
				node.set(&"character_id", StringName(String(data["character"])))
				node.set(&"cue", String(data.get("cue", "start")))
				node.set(&"radius", float(data.get("radius", 4.0)))
				node.set(&"from_minute", int(data.get("from", 0)))
				node.set(&"to_minute", int(data.get("to", 915)))
				node.set(&"required_flags", _names(data.get("req", []) as Array))
				node.set(&"forbidden_flags", _names(data.get("forbid", []) as Array))
				node.set(&"done_flag", StringName(String(data.get("done", ""))))
			"presence":
				node = Node.new()
				node.set_script(load(PRESENCE_SCRIPT))
				node.set(&"spot_id", StringName(String(data["spot"])))
				node.set(&"radius", float(data.get("radius", 2.0)))
				node.set(&"from_minute", int(data.get("from", 0)))
				node.set(&"to_minute", int(data.get("to", 915)))
				node.set(&"flag", StringName(String(data["flag"])))
			"deduction":
				node = Node.new()
				node.set_script(load(DEDUCTION_SCRIPT))
				node.set(&"clue_memories", _names(data["clues"] as Array))
				node.set(&"min_clues", int(data.get("min", 2)))
				node.set(&"memory_id", StringName(String(data["memory"])))
				node.set(&"mystery_memory_id", StringName(String(data.get("mystery", ""))))
			_:
				_errors.append("nœud d'histoire inconnu : %s" % data)
				continue
		node.name = String(data["name"])
		parent.add_child(node)
		node.owner = manor


# --- Outils --------------------------------------------------------------------------------------

func _save(resource: Resource, path: String) -> void:
	var error := ResourceSaver.save(resource, path)
	if error != OK:
		_errors.append("impossible d'enregistrer %s (%s)" % [path, error_string(error)])
	else:
		# Recharge depuis le disque au prochain load() : le manoir pointe vers le fichier.
		resource.take_over_path(path)


func _remove_others(dir_path: String, kept: Array[String]) -> void:
	for file: String in DirAccess.get_files_at(dir_path):
		if file.ends_with(".tres") and not kept.has(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(dir_path + file))
			print("Effacé : " + dir_path + file)


static func _names(values: Array) -> Array[StringName]:
	var result: Array[StringName] = []
	for value: Variant in values:
		result.append(StringName(String(value)))
	return result
