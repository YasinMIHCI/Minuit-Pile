class_name TutorialHints
extends PanelContainer
## Les premiers pas : de petits conseils sur les commandes, chacun montré une seule fois
## (Settings.hints_seen, gardé avec la sauvegarde), au bon moment :
## se déplacer dès qu'on peut marcher, agir au premier objet visé, courir et s'accroupir après
## un peu de marche, la montre après une minute, le carnet au premier souvenir.
## Les touches affichées suivent l'appareil utilisé (clavier ou manette).

## Les conseils, dans l'ordre où ils peuvent venir.
const MOVE: String = "move"
const INTERACT: String = "interact"
const SPRINT: String = "sprint"
const WATCH: String = "watch"
const NOTEBOOK: String = "notebook"
## Durée d'affichage d'un conseil (secondes réelles) et fondu.
const HOLD_TIME: float = 7.0
const FADE_TIME: float = 0.4
## Délais (secondes de jeu libre) avant les conseils qui viennent avec le temps.
const MOVE_DELAY: float = 1.5
const SPRINT_DELAY: float = 25.0
const WATCH_DELAY: float = 60.0

var _player: Player
var _label: Label
## Les conseils qui attendent leur tour.
var _queue: Array[String] = []
var _current: String = ""
var _time_left: float = 0.0
## Secondes passées libre de ses mouvements (pas figé, pas dans un menu).
var _free_time: float = 0.0
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override(&"panel", DecoStyle.night_panel(18.0, 12.0))
	_label = Label.new()
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size = Vector2(460, 0)
	_label.add_theme_color_override(&"font_color", DecoStyle.CREAM)
	_label.add_theme_font_size_override(&"font_size", 24)
	add_child(_label)
	modulate.a = 0.0
	visible = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 32)
	_player = _find_player()
	Memory.memory_learned.connect(func(_id: StringName) -> void: request(NOTEBOOK))
	Gamepad.device_changed.connect(func(_pad: bool) -> void: _refresh_text())
	Settings.changed.connect(func() -> void:
		if not Settings.show_hints:
			_hide_now())


func _find_player() -> Player:
	var node := get_parent()
	while node != null:
		if node is Player:
			return node as Player
		node = node.get_parent()
	return null


func _process(delta: float) -> void:
	if not Settings.show_hints or Debug.scripted_run:
		return
	if _player_is_free():
		_free_time += delta
		if _free_time >= MOVE_DELAY:
			request(MOVE)
		if _free_time >= SPRINT_DELAY:
			request(SPRINT)
		if _free_time >= WATCH_DELAY:
			request(WATCH)
		if _player != null and not _player.get_hud().get_prompt().is_empty():
			request(INTERACT)
	if not _current.is_empty():
		# Le conseil reste affiché tant qu'un menu est ouvert (on le lira en revenant).
		if not get_tree().paused:
			_time_left -= delta
		if _time_left <= 0.0:
			_finish_current()
	elif not _queue.is_empty() and _player_is_free():
		_show(_queue.pop_front())


func _player_is_free() -> bool:
	return _player != null and not _player.frozen and _player.state == Player.State.FREE \
		and not get_tree().paused and not Loop.is_ending


## Demande un conseil : il passera s'il n'a jamais été vu.
func request(hint: String) -> void:
	if not Settings.show_hints or Settings.hints_seen.has(hint) or _queue.has(hint) or _current == hint:
		return
	_queue.append(hint)


## Le conseil affiché en ce moment, ou "".
func get_current_hint() -> String:
	return _current


func _show(hint: String) -> void:
	_current = hint
	_time_left = HOLD_TIME
	_refresh_text()
	visible = true
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, ^"modulate:a", 1.0, FADE_TIME)


func _finish_current() -> void:
	if not Settings.hints_seen.has(_current):
		Settings.hints_seen.append(_current)
		Settings.changed.emit()
	_current = ""
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, ^"modulate:a", 0.0, FADE_TIME)
	_tween.tween_callback(func() -> void: visible = not _current.is_empty())


func _hide_now() -> void:
	_queue.clear()
	_current = ""
	modulate.a = 0.0
	visible = false


func _refresh_text() -> void:
	if not _current.is_empty():
		_label.text = get_hint_text(_current)


## Le texte d'un conseil, avec les touches (ou les boutons) du joueur.
static func get_hint_text(hint: String) -> String:
	var pad := Gamepad.using_gamepad
	match hint:
		MOVE:
			var move: String = TranslationServer.translate(&"HINT_LEFT_STICK") if pad else "%s %s %s %s" % [
				InputLabels.get_action_label(&"move_forward"), InputLabels.get_action_label(&"move_left"),
				InputLabels.get_action_label(&"move_back"), InputLabels.get_action_label(&"move_right")]
			var look: String = TranslationServer.translate(&"HINT_RIGHT_STICK" if pad else &"HINT_MOUSE")
			return TranslationServer.translate(&"HINT_MOVE") % [move, look]
		INTERACT:
			return TranslationServer.translate(&"HINT_INTERACT") % [InputLabels.get_action_label(&"interact"), InputLabels.get_action_label(&"interact_alt")]
		SPRINT:
			return TranslationServer.translate(&"HINT_SPRINT") % [InputLabels.get_action_label(&"sprint"), InputLabels.get_action_label(&"crouch")]
		WATCH:
			return TranslationServer.translate(&"HINT_WATCH") % [InputLabels.get_action_label(&"toggle_watch"), InputLabels.get_action_label(&"rewind")]
		NOTEBOOK:
			return TranslationServer.translate(&"HINT_NOTEBOOK") % InputLabels.get_action_label(&"toggle_notebook")
	return ""
