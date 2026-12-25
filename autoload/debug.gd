class_name DebugTools
extends Node
## Outils de développement (singleton « Debug ») :
## - la console : touche ² (ou F1). « help » liste les commandes ;
## - l'affichage de debug : touche F3 ;
## - des commandes lancées au démarrage, séparées par « ; » :
##   Godot.exe --path <projet> -- --debug-run="time 14:00; tp salon; state"
## Tout est désactivé dans la version exportée du jeu.

const RUN_ARG_PREFIX: String = "--debug-run="
const MAX_LOG_LINES: int = 300
const OVERLAY_REFRESH: float = 0.25

## Les commandes et la clé de traduction de leur aide, dans l'ordre d'affichage.
const COMMAND_HELP: Dictionary[String, String] = {
	"help": "DBG_HELP_HELP",
	"time": "DBG_HELP_TIME",
	"speed": "DBG_HELP_SPEED",
	"tp": "DBG_HELP_TP",
	"look": "DBG_HELP_LOOK",
	"walk": "DBG_HELP_WALK",
	"pos": "DBG_HELP_POS",
	"interact": "DBG_HELP_INTERACT",
	"alt": "DBG_HELP_ALT",
	"talk": "DBG_HELP_TALK",
	"say": "DBG_HELP_SAY",
	"waituntil": "DBG_HELP_WAITUNTIL",
	"learn": "DBG_HELP_LEARN",
	"memories": "DBG_HELP_MEMORIES",
	"pocket": "DBG_HELP_POCKET",
	"notebook": "DBG_HELP_NOTEBOOK",
	"watch": "DBG_HELP_WATCH",
	"flag": "DBG_HELP_FLAG",
	"flags": "DBG_HELP_FLAGS",
	"npc": "DBG_HELP_NPC",
	"hold": "DBG_HELP_HOLD",
	"events": "DBG_HELP_EVENTS",
	"conv": "DBG_HELP_CONV",
	"navpath": "DBG_HELP_NAVPATH",
	"rewind": "DBG_HELP_REWIND",
	"save": "DBG_HELP_SAVE",
	"lang": "DBG_HELP_LANG",
	"style": "DBG_HELP_STYLE",
	"state": "DBG_HELP_STATE",
	"perf": "DBG_HELP_PERF",
	"bench": "DBG_HELP_BENCH",
	"vram": "DBG_HELP_VRAM",
	"quality": "DBG_HELP_QUALITY",
	"hint": "DBG_HELP_HINT",
	"hud": "DBG_HELP_HUD",
	"window": "DBG_HELP_WINDOW",
	"overlay": "DBG_HELP_OVERLAY",
	"sleep": "DBG_HELP_SLEEP",
	"capture": "DBG_HELP_CAPTURE",
	"use": "DBG_HELP_USE",
	"code": "DBG_HELP_CODE",
	"read": "DBG_HELP_READ",
	"intro": "DBG_HELP_INTRO",
	"endings": "DBG_HELP_ENDINGS",
	"quit": "DBG_HELP_QUIT",
}

var console_open: bool = false
var overlay_visible: bool = false
## Vrai si le jeu a été lancé avec --debug-run : on ne capture alors pas la souris.
var scripted_run: bool = false
## La sauvegarde des parties scriptées (--debug-run), séparée de la vraie partie.
const DEBUG_SAVE_PATH: String = "user://debug_run_save.json"

var _layer: CanvasLayer
var _console: PanelContainer
var _log: RichTextLabel
var _input_line: LineEdit
var _overlay: Label
var _commands: Dictionary[String, Callable] = {}
var _history: PackedStringArray = []
var _history_index: int = 0
var _paused_by_console: bool = false
var _overlay_timer: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.is_debug_build():
		set_process(false)
		set_process_input(false)
		return
	_register_commands()
	_build_ui()
	# Dès maintenant (et pas en différé) : la scène du manoir le lit dans son _ready
	# (l'intro en taxi ne se lance pas toute seule dans une partie scriptée).
	scripted_run = not _get_startup_script().is_empty()
	if scripted_run:
		_use_debug_save()
	_run_startup_script.call_deferred()


## Une partie scriptée ne touche jamais la vraie sauvegarde : elle a la sienne, qui survit
## d'un lancement à l'autre (on peut ainsi jouer la boucle 2 en relançant le même scénario).
func _use_debug_save() -> void:
	Save.save_path = DEBUG_SAVE_PATH
	if not Save.load_game():
		Save.delete_save()


func _process(delta: float) -> void:
	if not overlay_visible:
		return
	_overlay_timer -= delta
	if _overlay_timer <= 0.0:
		_overlay_timer = OVERLAY_REFRESH
		_overlay.text = "\n".join(_build_state_lines())


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_console"):
		set_console_open(not console_open)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"debug_overlay"):
		set_overlay_visible(not overlay_visible)
		get_viewport().set_input_as_handled()
	elif console_open and event is InputEventKey and (event as InputEventKey).pressed:
		match (event as InputEventKey).keycode:
			KEY_ESCAPE:
				set_console_open(false)
				get_viewport().set_input_as_handled()
			KEY_UP:
				_browse_history(-1)
				get_viewport().set_input_as_handled()
			KEY_DOWN:
				_browse_history(1)
				get_viewport().set_input_as_handled()


## Ouvre ou ferme la console. Le jeu est en pause tant qu'elle est ouverte.
func set_console_open(open: bool) -> void:
	if open == console_open or _console == null:
		return
	console_open = open
	_console.visible = open
	if open:
		if not get_tree().paused:
			get_tree().paused = true
			_paused_by_console = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_input_line.clear()
		_input_line.grab_focus.call_deferred()
	else:
		_input_line.release_focus()
		if _paused_by_console:
			get_tree().paused = false
			_paused_by_console = false


func set_overlay_visible(show_overlay: bool) -> void:
	if _overlay == null:
		return
	overlay_visible = show_overlay
	_overlay.visible = show_overlay
	_overlay_timer = 0.0


## Exécute une ligne de commande, par exemple « time 14:30 ».
func execute(command_line: String) -> void:
	var parts := command_line.strip_edges().split(" ", false)
	if parts.is_empty():
		return
	log_line("> " + command_line.strip_edges())
	var command_name := parts[0].to_lower()
	if not _commands.has(command_name):
		log_line(tr("DBG_UNKNOWN_COMMAND") % command_name)
		return
	await _commands[command_name].call(parts.slice(1))


## Écrit une ligne dans la console et dans la sortie de Godot.
func log_line(text: String, to_stdout: bool = true) -> void:
	if to_stdout:
		print("[debug] ", text)
	if _log == null:
		return
	_log.add_text(text + "\n")
	while _log.get_paragraph_count() > MAX_LOG_LINES:
		_log.remove_paragraph(0)


# --- Commandes ---------------------------------------------------------------

func _register_commands() -> void:
	_commands = {
		"help": _cmd_help,
		"time": _cmd_time,
		"speed": _cmd_speed,
		"tp": _cmd_tp,
		"look": _cmd_look,
		"walk": _cmd_walk,
		"pos": _cmd_pos,
		"interact": _cmd_interact,
		"alt": _cmd_alt,
		"talk": _cmd_talk,
		"say": _cmd_say,
		"waituntil": _cmd_waituntil,
		"learn": _cmd_learn,
		"memories": _cmd_memories,
		"pocket": _cmd_pocket,
		"notebook": _cmd_notebook,
		"watch": _cmd_watch,
		"flag": _cmd_flag,
		"flags": _cmd_flags,
		"npc": _cmd_npc,
		"hold": _cmd_hold,
		"events": _cmd_events,
		"conv": _cmd_conv,
		"navpath": _cmd_navpath,
		"rewind": _cmd_rewind,
		"save": _cmd_save,
		"lang": _cmd_lang,
		"style": _cmd_style,
		"state": _cmd_state,
		"perf": _cmd_perf,
		"bench": _cmd_bench,
		"vram": _cmd_vram,
		"quality": _cmd_quality,
		"hint": _cmd_hint,
		"hud": _cmd_hud,
		"window": _cmd_window,
		"overlay": _cmd_overlay,
		"sleep": _cmd_sleep,
		"capture": _cmd_capture,
		"use": _cmd_use,
		"code": _cmd_code,
		"read": _cmd_read,
		"intro": _cmd_intro,
		"endings": _cmd_endings,
		"quit": _cmd_quit,
	}


func _cmd_help(_args: PackedStringArray) -> void:
	log_line(tr("DBG_HELP_HEADER"))
	for command_name: String in COMMAND_HELP:
		log_line("  " + tr(COMMAND_HELP[command_name]))


func _cmd_time(args: PackedStringArray) -> void:
	if args.is_empty():
		log_line(tr("DBG_TIME_NOW") % GameClock.format_time(Clock.minute))
		return
	var target := GameClock.parse_time(args[0])
	if target < 0:
		log_line(tr("DBG_BAD_TIME") % args[0])
		return
	Clock.set_minute(target)
	# On laisse une image passer : les personnages se replacent après les événements rejoués.
	await get_tree().process_frame
	log_line(tr("DBG_TIME_SET") % GameClock.format_time(Clock.minute))


func _cmd_speed(args: PackedStringArray) -> void:
	if args.is_empty() or not args[0].is_valid_float():
		log_line(tr("DBG_SPEED_NOW") % _format_number(Clock.speed_multiplier))
		return
	Clock.speed_multiplier = clampf(args[0].to_float(), 0.0, 1000.0)
	log_line(tr("DBG_SPEED_SET") % _format_number(Clock.speed_multiplier))


func _cmd_tp(args: PackedStringArray) -> void:
	if args.is_empty():
		log_line(tr("DBG_SPOTS_LIST") % _join_or_none(Spot.get_all_ids(get_tree())))
		return
	var player := _get_player()
	if player == null:
		log_line(tr("DBG_NO_PLAYER"))
		return
	# « tp x y z » : téléportation à des coordonnées, en gardant la direction du regard.
	if args.size() >= 3 and args[0].is_valid_float() and args[1].is_valid_float() and args[2].is_valid_float():
		var target := Vector3(args[0].to_float(), args[1].to_float(), args[2].to_float())
		player.teleport_to(Transform3D(player.global_basis, target))
		log_line(tr("DBG_TELEPORTED") % _format_vector(target))
		return
	var spot := Spot.find_in_tree(get_tree(), args[0])
	if spot != null:
		player.teleport_to(spot.global_transform)
		log_line(tr("DBG_TELEPORTED") % String(spot.spot_id))
		return
	# « tp test_butler » : face à un personnage, à 1,6 m de lui.
	var npc: Npc = Npc.get_all(get_tree()).get(StringName(args[0]))
	if npc == null:
		log_line(tr("DBG_SPOT_NOT_FOUND") % args[0])
		return
	var target := _find_free_spot_near(npc)
	var look := npc.global_position - target
	look.y = 0.0
	player.teleport_to(Transform3D(Basis.looking_at(look), target))
	log_line(tr("DBG_TELEPORTED") % args[0])


## Une place libre à 1,6 m d'un personnage, sur la zone de marche et sans mur entre les deux.
## On essaie d'abord devant lui, puis tout autour.
func _find_free_spot_near(npc: Npc) -> Vector3:
	var world := npc.get_world_3d()
	var space := world.direct_space_state
	var front := -npc.global_basis.z
	front.y = 0.0
	front = front.normalized() if front.length() > 0.01 else Vector3.FORWARD
	for step: int in 8:
		var candidate := npc.global_position + front.rotated(Vector3.UP, step * TAU / 8.0) * 1.6
		if NavPaths.is_ready(world):
			var on_mesh := NavigationServer3D.map_get_closest_point(world.navigation_map, candidate)
			if on_mesh.distance_to(candidate) > 0.25:
				continue
		var eye := Vector3.UP * 1.5
		var query := PhysicsRayQueryParameters3D.create(npc.global_position + eye, candidate + eye, 1)
		if space.intersect_ray(query).is_empty():
			return candidate
	return npc.global_position + front * 1.6


func _cmd_npc(_args: PackedStringArray) -> void:
	var npcs := Npc.get_all(get_tree())
	if npcs.is_empty():
		log_line(tr("DBG_NO_NPC"))
	for npc_id: StringName in npcs:
		log_line(_npc_line(npcs[npc_id]))


func _cmd_hold(args: PackedStringArray) -> void:
	if args.is_empty():
		log_line(tr("DBG_BAD_ARGS") % "hold <test_butler> [minutes]")
		return
	var npc: Npc = Npc.get_all(get_tree()).get(StringName(args[0]))
	if npc == null:
		log_line(tr("DBG_NPC_NOT_FOUND") % args[0])
		return
	var minutes := 30
	if args.size() > 1 and args[1].is_valid_int():
		minutes = args[1].to_int()
	npc.hold_for(minutes)
	log_line(tr("DBG_HELD") % [args[0], minutes])


func _cmd_events(_args: PackedStringArray) -> void:
	var director := get_tree().get_first_node_in_group(&"event_director") as EventDirector
	if director == null:
		log_line(tr("DBG_NO_DIRECTOR"))
		return
	for event: WorldEvent in director.get_events():
		log_line(_event_line(director, event))


func _cmd_navpath(args: PackedStringArray) -> void:
	if args.size() < 2:
		log_line(tr("DBG_BAD_ARGS") % "navpath <hall.entree> <salon.fauteuil_2>")
		return
	var spots := Spot.get_all(get_tree())
	var from: Spot = spots.get(StringName(args[0]))
	var to: Spot = spots.get(StringName(args[1]))
	if from == null or to == null:
		log_line(tr("DBG_SPOT_NOT_FOUND") % (args[0] if from == null else args[1]))
		return
	var world := get_tree().root.get_world_3d()
	if not NavPaths.is_ready(world):
		log_line(tr("DBG_NAV_NOT_READY"))
		return
	var path := NavPaths.find_path(world, from.global_position, to.global_position)
	var end_gap := to.global_position.distance_to(path[path.size() - 1]) if not path.is_empty() else -1.0
	log_line(tr("DBG_NAVPATH") % [args[0], args[1], NavPaths.get_length(path), path.size(), end_gap])


func _cmd_walk(args: PackedStringArray) -> void:
	var seconds := 1.0
	if not args.is_empty() and args[0].is_valid_float():
		seconds = clampf(args[0].to_float(), 0.0, 30.0)
	var directions: Dictionary[String, StringName] = {
		"forward": &"move_forward",
		"back": &"move_back",
		"left": &"move_left",
		"right": &"move_right",
	}
	var action: StringName = directions.get(args[1].to_lower() if args.size() > 1 else "forward", &"move_forward")
	Input.action_press(action)
	await get_tree().create_timer(seconds, true, false, true).timeout
	Input.action_release(action)


func _cmd_pos(args: PackedStringArray) -> void:
	if args.is_empty():
		log_line(tr("DBG_BAD_ARGS") % "pos <Hall/Vase>")
		return
	var scene := get_tree().current_scene
	var node: Node3D = null
	if scene != null:
		node = scene.get_node_or_null(NodePath(args[0])) as Node3D
	if node == null:
		log_line(tr("DBG_NODE_NOT_FOUND") % args[0])
		return
	log_line(tr("DBG_POSITION") % [args[0], _format_vector(node.global_position)])


func _cmd_waituntil(args: PackedStringArray) -> void:
	var target := GameClock.parse_time(args[0]) if not args.is_empty() else -1
	if target < 0 or not Clock.wait_until(target):
		log_line(tr("DBG_WAIT_REFUSED") % (args[0] if not args.is_empty() else "?"))
		return
	log_line(tr("DBG_STATE_WAIT") % GameClock.format_time(target))


func _cmd_look(args: PackedStringArray) -> void:
	if args.size() < 2 or not args[0].is_valid_float() or not args[1].is_valid_float():
		log_line(tr("DBG_BAD_ARGS") % "look <yaw> <pitch>")
		return
	var player := _get_player()
	if player == null:
		log_line(tr("DBG_NO_PLAYER"))
		return
	player.set_look_degrees(args[0].to_float(), args[1].to_float())


func _cmd_interact(_args: PackedStringArray) -> void:
	var player := _get_player()
	if player == null:
		log_line(tr("DBG_NO_PLAYER"))
		return
	if not player.debug_interact():
		log_line(tr("DBG_NOTHING_TO_INTERACT"))


func _cmd_alt(_args: PackedStringArray) -> void:
	var player := _get_player()
	if player == null:
		log_line(tr("DBG_NO_PLAYER"))
		return
	if not player.debug_alt_interact():
		log_line(tr("DBG_NOTHING_TO_INTERACT"))


## « notebook » ouvre ou ferme le carnet ; « notebook 2 » l'ouvre au 2e onglet, « notebook 1 ring » sur une fiche.
func _cmd_notebook(args: PackedStringArray) -> void:
	var notebook := get_tree().get_first_node_in_group(Notebook.GROUP) as Notebook
	if notebook == null:
		log_line(tr("DBG_NO_PLAYER"))
		return
	if not args.is_empty() and args[0].is_valid_int():
		notebook.open()
		notebook.set_tab(clampi(args[0].to_int() - 1, 0, Notebook.TAB_KEYS.size() - 1))
		if args.size() > 1:
			notebook.select(args[1])
	elif notebook.is_open():
		notebook.close()
	else:
		notebook.open()
	if notebook.is_open():
		log_line(notebook.get_page_text())


## Sortir ou ranger la montre à gousset.
func _cmd_watch(_args: PackedStringArray) -> void:
	var watch := get_tree().root.find_child("PocketWatch", true, false) as PocketWatch
	if watch == null:
		log_line(tr("DBG_NO_PLAYER"))
		return
	watch.toggle()


## L'état des conversations entre personnages.
func _cmd_conv(_args: PackedStringArray) -> void:
	var director := get_tree().get_first_node_in_group(ConversationDirector.GROUP) as ConversationDirector
	if director == null or director.conversations.is_empty():
		log_line(tr("DBG_NO_CONVERSATIONS"))
		return
	for conversation: Conversation in director.conversations:
		log_line("%s : %s" % [conversation.conversation_id, director.describe(conversation)])


func _cmd_talk(args: PackedStringArray) -> void:
	var player := _get_player()
	if player == null:
		log_line(tr("DBG_NO_PLAYER"))
		return
	if args.is_empty():
		log_line(tr("DBG_BAD_ARGS") % "talk <test_butler>")
		return
	var npc: Npc = Npc.get_all(get_tree()).get(StringName(args[0]))
	if npc == null:
		log_line(tr("DBG_NPC_NOT_FOUND") % args[0])
		return
	player.talk(npc)
	await _log_dialogue(player.get_dialogue_balloon())


## « say » : continue la conversation. « say 2 » : choisit la 2e réponse.
func _cmd_say(args: PackedStringArray) -> void:
	var player := _get_player()
	var balloon := player.get_dialogue_balloon() if player != null else null
	if balloon == null or not balloon.is_open():
		log_line(tr("DBG_NO_DIALOGUE"))
		return
	var choice := args[0].to_int() - 1 if not args.is_empty() and args[0].is_valid_int() else -1
	var before := balloon.get_current_line()
	if balloon.is_typing():
		balloon.advance()
	balloon.advance(choice)
	await _log_dialogue(balloon, before)


## Attend que la ligne change puis l'écrit dans la console, avec les choix proposés.
func _log_dialogue(balloon: DialogueBalloon, previous: DialogueLine = null) -> void:
	for i: int in 30:
		await get_tree().process_frame
		var current := balloon.get_current_line()
		if not balloon.is_open() or (current != null and current != previous):
			break
	if not balloon.is_open():
		log_line(tr("DBG_DIALOGUE_ENDED"))
		return
	var line := balloon.get_current_line()
	if line != null:
		log_line("%s : %s" % [CharacterLibrary.get_display_name(StringName(line.character)), line.text])
	var number := 1
	for choice: String in balloon.get_choice_texts():
		log_line("  %d. %s" % [number, choice])
		number += 1


func _cmd_learn(args: PackedStringArray) -> void:
	if args.is_empty():
		log_line(tr("DBG_BAD_ARGS") % "learn <id>")
		return
	if Memory.learn(StringName(args[0])):
		log_line(tr("DBG_LEARNED") % args[0])
	else:
		log_line(tr("DBG_ALREADY_KNOWN") % args[0])


## « pocket » montre la poche ; « pocket add <objet> » ou « pocket remove <objet> » la change.
func _cmd_pocket(args: PackedStringArray) -> void:
	if args.size() >= 2:
		var item_id := StringName(args[1])
		match args[0].to_lower():
			"add":
				if not Pocket.add_item(item_id):
					log_line(tr("POCKET_FULL"))
			"remove":
				Pocket.remove_item(item_id)
			_:
				log_line(tr("DBG_BAD_ARGS") % "pocket [add|remove <id>]")
				return
	var names := PackedStringArray()
	for id: StringName in Pocket.get_items():
		names.append("%s (%s)" % [id, ItemLibrary.get_display_name(id)])
	log_line(tr("DBG_POCKET") % [Pocket.get_items().size(), Pocket.CAPACITY, _join_or_none(names)])


func _cmd_memories(_args: PackedStringArray) -> void:
	log_line(_memories_line())


func _cmd_flag(args: PackedStringArray) -> void:
	var usage := "flag set <name> [value] | flag clear <name>"
	if args.size() < 2:
		log_line(tr("DBG_BAD_ARGS") % usage)
		return
	var flag := StringName(args[1])
	match args[0].to_lower():
		"set":
			var value: Variant = _parse_value(args[2]) if args.size() > 2 else true
			WorldState.set_flag(flag, value)
			log_line(tr("DBG_FLAG_SET") % [args[1], str(value)])
		"clear":
			WorldState.clear_flag(flag)
			log_line(tr("DBG_FLAG_CLEARED") % args[1])
		_:
			log_line(tr("DBG_BAD_ARGS") % usage)


func _cmd_flags(_args: PackedStringArray) -> void:
	log_line(_flags_line())


func _cmd_rewind(_args: PackedStringArray) -> void:
	log_line(tr("DBG_REWIND"))
	Loop.end_loop(LoopManager.EndReason.MANUAL)


func _cmd_save(args: PackedStringArray) -> void:
	if not args.is_empty() and args[0].to_lower() == "wipe":
		Loop.start_new_game()
		# On laisse la nouvelle scène se construire avant la commande suivante.
		for i: int in 5:
			await get_tree().process_frame
		log_line(tr("DBG_SAVE_WIPED"))
	elif Save.save_game():
		log_line(tr("DBG_SAVED"))


func _cmd_style(args: PackedStringArray) -> void:
	if args.size() < 2:
		log_line(tr("DBG_BAD_ARGS") % "style outline|hatch on|off, style thickness <px>")
		return
	var tree := get_tree()
	match args[0]:
		"outline":
			InkOutline.show_all(tree, args[1] == "on")
		"hatch":
			InkOutline.set_all(tree, &"hatching", args[1] == "on")
		"thickness":
			InkOutline.set_all(tree, &"thickness", args[1].to_float())
		_:
			log_line(tr("DBG_BAD_ARGS") % "style outline|hatch on|off, style thickness <px>")
			return
	log_line(tr("DBG_STYLE_SET") % [args[0], args[1]])


func _cmd_lang(args: PackedStringArray) -> void:
	if args.is_empty() or not GameSettings.SUPPORTED_LOCALES.has(args[0].to_lower()):
		log_line(tr("DBG_BAD_ARGS") % "lang <%s>" % "|".join(GameSettings.SUPPORTED_LOCALES))
		return
	Settings.locale = args[0].to_lower()
	Settings.apply()
	log_line(tr("DBG_LANG_SET") % Settings.locale)


## « quality 0 » à « quality 3 » : minimale, basse, moyenne, haute (comme dans les options).
func _cmd_quality(args: PackedStringArray) -> void:
	if args.is_empty() or not args[0].is_valid_int() or not range(GraphicsQuality.MINIMAL, GraphicsQuality.HIGH + 1).has(args[0].to_int()):
		log_line(tr("DBG_BAD_ARGS") % "quality <0|1|2|3>")
		return
	Settings.quality = args[0].to_int()
	Settings.quality_chosen = true
	Settings.apply()
	log_line(tr("DBG_QUALITY_SET") % Settings.quality)


## hint <conseil> : montre un conseil des premiers pas tout de suite ; hint reset : les remontre tous.
func _cmd_hint(args: PackedStringArray) -> void:
	if args.is_empty():
		log_line(tr("DBG_BAD_ARGS") % "hint <move|interact|sprint|watch|notebook|reset>")
		return
	if args[0] == "reset":
		Settings.hints_seen.clear()
		Settings.changed.emit()
		log_line(tr("DBG_HINTS_RESET"))
		return
	var player := _get_player()
	if player == null:
		log_line(tr("DBG_NO_PLAYER"))
		return
	for node: Node in player.get_hud().get_children():
		if node is TutorialHints:
			(node as TutorialHints)._show(args[0])
			log_line(TutorialHints.get_hint_text(args[0]))
			return


## hud <on|off> : montre ou cache l'interface (pour les captures de la page Steam).
func _cmd_hud(args: PackedStringArray) -> void:
	var player := _get_player()
	if player == null:
		log_line(tr("DBG_NO_PLAYER"))
		return
	player.get_hud().visible = args.is_empty() or args[0] != "off"


## window <largeur> <hauteur> : une fenêtre sans bord de cette taille, en haut à gauche de
## l'écran (pour des captures en 1920 x 1080 même si la barre des tâches prend de la place).
func _cmd_window(args: PackedStringArray) -> void:
	if args.size() < 2 or not args[0].is_valid_int() or not args[1].is_valid_int():
		log_line(tr("DBG_BAD_ARGS") % "window <largeur> <hauteur>")
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_position(DisplayServer.screen_get_position())
	DisplayServer.window_set_size(Vector2i(args[0].to_int(), args[1].to_int()))
	await get_tree().process_frame
	await get_tree().process_frame
	log_line("%d × %d" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y])


func _cmd_state(_args: PackedStringArray) -> void:
	for line: String in _build_state_lines():
		log_line(line)


## Mesure les performances pendant quelques secondes (2 par défaut) : images par seconde,
## temps du processeur (physique, scripts, rendu) et de la carte graphique, objets dessinés.
## « perf 5 vsync » : mesure avec la synchronisation verticale du joueur (les à-coups qu'il verrait).
func _cmd_perf(args: PackedStringArray) -> void:
	var seconds := 2.0
	if not args.is_empty() and args[0].is_valid_float():
		seconds = clampf(args[0].to_float(), 0.5, 30.0)
	var result: Dictionary = await PerfProbe.new(get_tree()).run(seconds, args.has("vsync"))
	log_line(tr("DBG_PERF_FRAMES") % [result["fps"], result["frame_ms"], result["p99_ms"], result["worst_ms"]])
	log_line(tr("DBG_PERF_CPU") % [result["scripts_ms"], result["scripts_worst_ms"], result["physics_ms"], result["render_cpu_ms"]])
	log_line(tr("DBG_PERF_GPU") % result["gpu_ms"])
	log_line(tr("DBG_PERF_DRAWS") % [result["draw_calls"], result["objects"], float(result["primitives"]) / 1000.0])
	log_line(tr("DBG_PERF_NODES") % [Performance.get_monitor(Performance.OBJECT_NODE_COUNT), get_tree().get_nodes_in_group(&"npcs").size()])
	log_line(tr("DBG_PERF_PIPELINES") % [result["compile_draw"], result["compile_specialization"], result["compile_surface"] + result["compile_mesh"], result["compile_canvas"]])
	log_line(tr("DBG_PERF_MEMORY") % [Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])


## vram : ce qui occupe la mémoire de la carte graphique (images et tampons).
func _cmd_vram(_args: PackedStringArray) -> void:
	log_line(tr("DBG_VRAM_TOTAL") % [Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0])


## Les points de vue du banc d'essai : un spot, puis la direction du regard (degrés : cap, hauteur).
const BENCH_VIEWS: Array[Array] = [
	["hall.centre", 0.0, -5.0],
	["salon.centre", 90.0, -5.0],
	["salle_de_bal.piste", 0.0, -5.0],
	["salle_a_manger.table_bout", -90.0, -10.0],
	["cuisine.table", 90.0, -10.0],
	["couloir_etage.milieu", 90.0, -5.0],
	["cour.allee", 0.0, 2.0],
	["jardin.fontaine", 180.0, 2.0],
]


## bench [secondes] [fichier.csv] : mesure les performances en plusieurs endroits du manoir
## (2 secondes chacun par défaut) et écrit le résultat dans un fichier si on le demande.
func _cmd_bench(args: PackedStringArray) -> void:
	var seconds := 2.0
	var csv_path := ""
	for arg: String in args:
		if arg.is_valid_float():
			seconds = clampf(arg.to_float(), 0.5, 30.0)
		else:
			csv_path = arg
	var player := _get_player()
	if player == null:
		log_line(tr("DBG_NO_PLAYER"))
		return
	var lines := PackedStringArray(["view,fps,frame_ms,p99_ms,worst_ms,scripts_ms,scripts_worst_ms,physics_ms,render_cpu_ms,gpu_ms,draw_calls,objects,primitives"])
	var total_ms := 0.0
	var worst_view := ""
	var worst_ms := 0.0
	for view: Array in BENCH_VIEWS:
		var spot := Spot.find_in_tree(get_tree(), String(view[0]))
		if spot == null:
			continue
		player.teleport_to(spot.global_transform)
		player.set_look_degrees(float(view[1]), float(view[2]))
		# Le temps que les personnages proches se mettent en place et que tout soit chargé.
		await get_tree().create_timer(1.0, true, false, true).timeout
		var result: Dictionary = await PerfProbe.new(get_tree()).run(seconds)
		log_line(tr("DBG_BENCH_VIEW") % [String(view[0]), result["fps"], result["frame_ms"], result["scripts_ms"],
			result["scripts_worst_ms"], result["physics_ms"], result["render_cpu_ms"], result["gpu_ms"], result["draw_calls"],
			float(result["primitives"]) / 1000.0])
		lines.append("%s,%.1f,%.3f,%.2f,%.2f,%.3f,%.2f,%.3f,%.3f,%.3f,%.0f,%.0f,%.0f" % [String(view[0]), result["fps"],
			result["frame_ms"], result["p99_ms"], result["worst_ms"], result["scripts_ms"], result["scripts_worst_ms"],
			result["physics_ms"], result["render_cpu_ms"], result["gpu_ms"], result["draw_calls"], result["objects"], result["primitives"]])
		total_ms += float(result["frame_ms"])
		if float(result["frame_ms"]) > worst_ms:
			worst_ms = float(result["frame_ms"])
			worst_view = String(view[0])
	var average := total_ms / maxf(BENCH_VIEWS.size(), 1.0)
	log_line(tr("DBG_BENCH_DONE") % [average, 1000.0 / maxf(average, 0.001), worst_view, worst_ms])
	if not csv_path.is_empty():
		var file := FileAccess.open(csv_path, FileAccess.WRITE)
		if file != null:
			file.store_string("\n".join(lines) + "\n")
			log_line(tr("DBG_BENCH_SAVED") % csv_path)


func _cmd_overlay(_args: PackedStringArray) -> void:
	set_overlay_visible(not overlay_visible)


func _cmd_sleep(args: PackedStringArray) -> void:
	var seconds := 1.0
	if not args.is_empty() and args[0].is_valid_float():
		seconds = maxf(args[0].to_float(), 0.0)
	await get_tree().create_timer(seconds, true, false, true).timeout


func _cmd_capture(args: PackedStringArray) -> void:
	var path := args[0] if not args.is_empty() else "user://capture.png"
	_layer.visible = false
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	_layer.visible = true
	if image == null or image.is_empty():
		log_line(tr("DBG_CAPTURE_FAILED") % path)
		return
	var error := image.save_png(path)
	if error != OK:
		log_line(tr("DBG_CAPTURE_FAILED") % path)
		return
	log_line(tr("DBG_CAPTURED") % path)


func _cmd_quit(_args: PackedStringArray) -> void:
	get_tree().quit()


# --- État affiché ------------------------------------------------------------

func _build_state_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	lines.append(tr("DBG_STATE_TIME") % [GameClock.format_time(Clock.minute), Loop.loop_number, _format_number(Clock.get_effective_scale())])
	if Clock.is_waiting():
		lines.append(tr("DBG_STATE_WAIT") % GameClock.format_time(Clock.get_wait_target()))
	var player := _get_player()
	if player != null:
		lines.append(tr("DBG_STATE_PLAYER") % [_format_vector(player.global_position), player.get_state_name()])
	for npc: Npc in Npc.get_all(get_tree()).values():
		lines.append(_npc_line(npc))
	lines.append(_flags_line())
	lines.append(_memories_line())
	lines.append(tr("DBG_STATE_FPS") % Engine.get_frames_per_second())
	return lines


func _flags_line() -> String:
	var flags := WorldState.get_all()
	var parts := PackedStringArray()
	for flag: StringName in flags:
		parts.append("%s=%s@%s" % [flag, str(flags[flag]), GameClock.format_time(WorldState.get_flag_minute(flag))])
	return tr("DBG_FLAGS") % [flags.size(), _join_or_none(parts)]


func _memories_line() -> String:
	var parts := PackedStringArray()
	for memory_id: StringName in Memory.get_known_ids():
		parts.append(String(memory_id))
	return tr("DBG_MEMORIES") % [parts.size(), _join_or_none(parts)]


func _npc_line(npc: Npc) -> String:
	return tr("DBG_NPC_LINE") % [npc.get_character_id(), npc.get_state_name(), npc.get_activity(), npc.get_spot_id(), npc.get_mode_name(), _format_vector(npc.global_position)]


func _event_line(director: EventDirector, event: WorldEvent) -> String:
	var trigger := GameClock.format_time(event.trigger_minute) if event.trigger_minute >= 0 else String(event.trigger_flag)
	var status := String(EventDirector.Status.find_key(director.get_status(event)))
	for flag: StringName in [event.get_done_flag(), event.get_cancelled_flag()]:
		if WorldState.has_flag(flag):
			status += " @ " + GameClock.format_time(WorldState.get_flag_minute(flag))
	return tr("DBG_EVENT_LINE") % [event.event_id, trigger, status]


# --- Outils internes ---------------------------------------------------------

## « use HallClock » : agit sur un objet nommé, sans avoir à le viser (parties de test).
## « use Sketch alt » : sa deuxième action (touche F), par exemple prendre le document lu.
func _cmd_use(args: PackedStringArray) -> void:
	var player := _get_player()
	if player == null or args.is_empty():
		log_line(tr("DBG_BAD_ARGS") % "use <nom>")
		return
	var scene := get_tree().current_scene
	# « use chambre_madame/ChestDrawersDrawer2 » : seulement dans cette pièce.
	var wanted := args[0].get_slice("/", args[0].get_slice_count("/") - 1)
	var root: Node = scene
	if scene != null and args[0].contains("/"):
		root = scene.find_child(args[0].get_slice("/", 0).to_pascal_case(), true, false)
	var found := root.find_children(wanted, "Interactable", true, false) if root != null else []
	if found.is_empty():
		log_line(tr("DBG_NOTHING_TO_INTERACT"))
		return
	var interactable := found[0] as Interactable
	if not interactable.is_available():
		log_line(tr("DBG_NOT_AVAILABLE") % args[0])
		return
	if args.size() > 1 and args[1] == "alt":
		if interactable.alt_action_key.is_empty():
			log_line(tr("DBG_NOTHING_TO_INTERACT"))
			return
		interactable.alt_interact(player)
	else:
		interactable.interact(player)
	await get_tree().process_frame
	_log_open_view(player)


## « code 1206 » : compose un code sur la serrure ouverte.
func _cmd_code(args: PackedStringArray) -> void:
	var player := _get_player()
	var view := player.get_code_lock_view() if player != null else null
	if view == null or not view.is_open or args.is_empty():
		log_line(tr("DBG_NO_LOCK"))
		return
	log_line(tr("DBG_CODE_RESULT") % [args[0], tr("DBG_YES") if view.submit_code(args[0]) else tr("DBG_NO")])


## « read » : écrit le document ouvert dans la console.
func _cmd_read(_args: PackedStringArray) -> void:
	var player := _get_player()
	if player == null or not player.get_document_view().is_open:
		log_line(tr("DBG_NO_DOCUMENT"))
		return
	_log_open_view(player)


## « intro » : lance l'intro en taxi (elle ne se lance pas toute seule pendant une partie de test).
func _cmd_intro(_args: PackedStringArray) -> void:
	var intro := get_tree().get_first_node_in_group(TaxiIntro.GROUP) as TaxiIntro
	if intro == null:
		log_line(tr("DBG_NO_INTRO"))
		return
	intro.start()
	var player := _get_player()
	if player == null:
		return
	# On attend la fin du carton-titre : Gégène commence à parler.
	var balloon := player.get_dialogue_balloon()
	for i: int in 100:
		if balloon.is_open() and balloon.get_current_line() != null:
			break
		await get_tree().create_timer(0.1).timeout
	await _log_dialogue(balloon)


func _cmd_endings(_args: PackedStringArray) -> void:
	log_line(tr("DBG_ENDINGS") % _join_or_none(PackedStringArray(Save.endings_seen)))


func _log_open_view(player: Player) -> void:
	var document := player.get_document_view()
	if document.is_open:
		log_line("%s — %s" % [document.get_title(), document.get_text().replace("\n", " ")])
	elif player.get_code_lock_view().is_open:
		log_line(tr("DBG_LOCK_OPEN"))


func _get_player() -> Player:
	return get_tree().get_first_node_in_group(Player.GROUP) as Player


func _join_or_none(parts: PackedStringArray) -> String:
	if parts.is_empty():
		return tr("DBG_NONE")
	return ", ".join(parts)


static func _format_vector(value: Vector3) -> String:
	return "%.2f, %.2f, %.2f" % [value.x, value.y, value.z]


static func _format_number(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return str(int(roundf(value)))
	return "%.2f" % value


static func _parse_value(text: String) -> Variant:
	match text.to_lower():
		"true":
			return true
		"false":
			return false
	if text.is_valid_int():
		return text.to_int()
	if text.is_valid_float():
		return text.to_float()
	return text


func _browse_history(direction: int) -> void:
	if _history.is_empty():
		return
	_history_index = clampi(_history_index + direction, 0, _history.size())
	_input_line.text = _history[_history_index] if _history_index < _history.size() else ""
	_input_line.caret_column = _input_line.text.length()


func _on_text_submitted(text: String) -> void:
	_input_line.clear()
	if text.strip_edges().is_empty():
		return
	_history.append(text)
	_history_index = _history.size()
	execute(text)


## Les commandes passées en ligne de commande (--debug-run="…"), ou vide.
func _get_startup_script() -> String:
	var script_text := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(RUN_ARG_PREFIX):
			script_text = arg.substr(RUN_ARG_PREFIX.length())
	return script_text


func _run_startup_script() -> void:
	var script_text := _get_startup_script()
	if script_text.is_empty():
		return
	scripted_run = true
	# On laisse la scène du manoir se charger avant de lancer les commandes (l'écran-titre
	# passe tout de suite au manoir pendant une partie scriptée).
	for i: int in 5:
		await get_tree().process_frame
	# Le manoir passe par l'écran de chargement : on l'attend (une minute au plus).
	var deadline := Time.get_ticks_msec() + 60000
	while get_tree().get_first_node_in_group(Player.GROUP) == null and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	for command: String in script_text.split(";", false):
		await execute(command)


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 100
	add_child(_layer)

	_overlay = Label.new()
	_overlay.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_overlay.position = Vector2(16.0, 12.0)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var overlay_settings := LabelSettings.new()
	overlay_settings.font_size = 18
	overlay_settings.outline_size = 6
	overlay_settings.outline_color = Color(0.0, 0.0, 0.0, 0.9)
	_overlay.label_settings = overlay_settings
	_overlay.visible = false
	_layer.add_child(_overlay)

	_console = PanelContainer.new()
	_console.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_console.offset_bottom = 440.0
	_console.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.08, 0.92)
	style.set_content_margin_all(12.0)
	_console.add_theme_stylebox_override(&"panel", style)
	_layer.add_child(_console)

	var box := VBoxContainer.new()
	_console.add_child(box)

	_log = RichTextLabel.new()
	_log.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_log.bbcode_enabled = false
	_log.scroll_following = true
	_log.selection_enabled = true
	_log.focus_mode = Control.FOCUS_NONE
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.add_theme_font_size_override(&"normal_font_size", 18)
	box.add_child(_log)

	_input_line = LineEdit.new()
	_input_line.placeholder_text = "DBG_CONSOLE_PLACEHOLDER"
	_input_line.add_theme_font_size_override(&"font_size", 18)
	_input_line.text_submitted.connect(_on_text_submitted)
	box.add_child(_input_line)

	log_line(tr("DBG_CONSOLE_WELCOME"), false)
