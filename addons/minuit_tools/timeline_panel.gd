@tool
class_name TimelinePanel
extends VBoxContainer
## Le panneau « Chronologie » en bas de l'éditeur : une barre d'outils (recharger, actions du
## joueur à cocher avec leur heure) et le diagramme de la journée.

var _model: TimelineModel = TimelineModel.new()
var _view: TimelineView
var _flags_box: HBoxContainer
var _summary: Label
## Pour chaque action du joueur : sa case à cocher et son heure.
var _flag_checks: Dictionary[StringName, CheckBox] = {}
var _flag_minutes: Dictionary[StringName, SpinBox] = {}
var _flag_time_labels: Dictionary[StringName, Label] = {}


func _ready() -> void:
	if Engine.is_editor_hint() and is_part_of_edited_scene():
		return
	custom_minimum_size = Vector2(0, 260)
	var toolbar := HBoxContainer.new()
	add_child(toolbar)
	var reload := Button.new()
	reload.text = ToolText.text("TIMELINE_RELOAD")
	reload.pressed.connect(reload_data)
	toolbar.add_child(reload)
	var flags_title := Label.new()
	flags_title.text = ToolText.text("TIMELINE_PLAYER_FLAGS")
	toolbar.add_child(flags_title)
	_flags_box = HBoxContainer.new()
	toolbar.add_child(_flags_box)
	_summary = Label.new()
	_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	toolbar.add_child(_summary)
	var legend := Label.new()
	legend.text = ToolText.text("TIMELINE_LEGEND")
	legend.modulate = Color(1, 1, 1, 0.7)
	add_child(legend)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	_view = TimelineView.new()
	scroll.add_child(_view)
	reload_data()


## Relit les fichiers du jeu (personnages, événements, manoir) et recalcule.
func reload_data() -> void:
	ToolText.clear()
	_model.load_project()
	_rebuild_flag_controls()
	_simulate()


func _rebuild_flag_controls() -> void:
	var previous: Dictionary[StringName, int] = _model.player_flags.duplicate()
	for child: Node in _flags_box.get_children():
		child.queue_free()
	_flag_checks.clear()
	_flag_minutes.clear()
	_flag_time_labels.clear()
	_model.player_flags.clear()
	for flag: StringName in _model.get_player_flag_names():
		var check := CheckBox.new()
		check.text = String(flag)
		check.button_pressed = previous.has(flag)
		check.toggled.connect(_on_flag_changed.unbind(1))
		_flags_box.add_child(check)
		var minute := SpinBox.new()
		minute.min_value = 0
		minute.max_value = GameClock.END_MINUTE
		minute.step = 5
		minute.value = previous.get(flag, _model.day_start_minute + 30)
		minute.tooltip_text = ToolText.text("TIMELINE_FLAG_MINUTE_TIP")
		minute.value_changed.connect(_on_flag_changed.unbind(1))
		_flags_box.add_child(minute)
		var time_label := Label.new()
		_flags_box.add_child(time_label)
		_flag_checks[flag] = check
		_flag_minutes[flag] = minute
		_flag_time_labels[flag] = time_label
		if check.button_pressed:
			_model.player_flags[flag] = int(minute.value)


func _on_flag_changed() -> void:
	_model.player_flags.clear()
	for flag: StringName in _flag_checks:
		if _flag_checks[flag].button_pressed:
			_model.player_flags[flag] = int(_flag_minutes[flag].value)
	_simulate()


func _simulate() -> void:
	_model.simulate()
	for flag: StringName in _flag_time_labels:
		_flag_time_labels[flag].text = ToolText.format_time(int(_flag_minutes[flag].value))
	var done := 0
	var cancelled := 0
	for mark: TimelineModel.EventMark in _model.get_event_marks():
		if mark.done:
			done += 1
		elif mark.cancelled:
			cancelled += 1
	_summary.text = ToolText.text("TIMELINE_SUMMARY") % [_model.characters.size(), done, cancelled]
	_view.model = _model
