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
	"waituntil": "DBG_HELP_WAITUNTIL",
	"learn": "DBG_HELP_LEARN",
	"memories": "DBG_HELP_MEMORIES",
	"flag": "DBG_HELP_FLAG",
	"flags": "DBG_HELP_FLAGS",
	"rewind": "DBG_HELP_REWIND",
	"save": "DBG_HELP_SAVE",
	"state": "DBG_HELP_STATE",
	"overlay": "DBG_HELP_OVERLAY",
	"sleep": "DBG_HELP_SLEEP",
	"capture": "DBG_HELP_CAPTURE",
	"quit": "DBG_HELP_QUIT",
}

var console_open: bool = false
var overlay_visible: bool = false
## Vrai si le jeu a été lancé avec --debug-run : on ne capture alors pas la souris.
var scripted_run: bool = false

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
	_run_startup_script.call_deferred()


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
		"waituntil": _cmd_waituntil,
		"learn": _cmd_learn,
		"memories": _cmd_memories,
		"flag": _cmd_flag,
		"flags": _cmd_flags,
		"rewind": _cmd_rewind,
		"save": _cmd_save,
		"state": _cmd_state,
		"overlay": _cmd_overlay,
		"sleep": _cmd_sleep,
		"capture": _cmd_capture,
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
	if spot == null:
		log_line(tr("DBG_SPOT_NOT_FOUND") % args[0])
		return
	player.teleport_to(spot.global_transform)
	log_line(tr("DBG_TELEPORTED") % String(spot.spot_id))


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


func _cmd_learn(args: PackedStringArray) -> void:
	if args.is_empty():
		log_line(tr("DBG_BAD_ARGS") % "learn <id>")
		return
	if Memory.learn(StringName(args[0])):
		log_line(tr("DBG_LEARNED") % args[0])
	else:
		log_line(tr("DBG_ALREADY_KNOWN") % args[0])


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
		Save.delete_save()
		log_line(tr("DBG_SAVE_WIPED"))
	elif Save.save_game():
		log_line(tr("DBG_SAVED"))


func _cmd_state(_args: PackedStringArray) -> void:
	for line: String in _build_state_lines():
		log_line(line)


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
	lines.append(_flags_line())
	lines.append(_memories_line())
	lines.append(tr("DBG_STATE_FPS") % Engine.get_frames_per_second())
	return lines


func _flags_line() -> String:
	var flags := WorldState.get_all()
	var parts := PackedStringArray()
	for flag: StringName in flags:
		parts.append("%s=%s" % [flag, str(flags[flag])])
	return tr("DBG_FLAGS") % [flags.size(), _join_or_none(parts)]


func _memories_line() -> String:
	var parts := PackedStringArray()
	for memory_id: StringName in Memory.get_known_ids():
		parts.append(String(memory_id))
	return tr("DBG_MEMORIES") % [parts.size(), _join_or_none(parts)]


# --- Outils internes ---------------------------------------------------------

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


func _run_startup_script() -> void:
	var script_text := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(RUN_ARG_PREFIX):
			script_text = arg.substr(RUN_ARG_PREFIX.length())
	if script_text.is_empty():
		return
	scripted_run = true
	# On laisse la scène du manoir se charger avant de lancer les commandes.
	for i: int in 5:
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
