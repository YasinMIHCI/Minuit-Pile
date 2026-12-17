class_name Hud
extends CanvasLayer
## L'interface en jeu : point de visée, invite d'action (« E : Examiner »),
## montre à gousset, note manuscrite quand on apprend un souvenir (MemoryNote),
## court message au centre (« Ta poche est pleine ») et contenu de la poche.

const MESSAGE_FADE_TIME: float = 0.3
const MESSAGE_HOLD_TIME: float = 2.5

## Vrai si la montre a été sortie automatiquement par une attente.
var _watch_shown_by_wait: bool = false
var _message_tween: Tween

@onready var _crosshair: Control = %Crosshair
@onready var _prompt: Label = %Prompt
@onready var _watch: PocketWatch = %PocketWatch
@onready var _memory_note: MemoryNote = %MemoryNote
@onready var _message: Label = %Message
@onready var _pocket: PanelContainer = %Pocket
@onready var _pocket_label: Label = %PocketLabel


func _ready() -> void:
	_prompt.text = ""
	_message.text = ""
	_message.modulate.a = 0.0
	_pocket.add_theme_stylebox_override(&"panel", DecoStyle.paper_panel(14.0))
	_pocket_label.add_theme_font_override(&"font", DecoStyle.hand_font())
	_pocket_label.add_theme_color_override(&"font_color", DecoStyle.INK)
	Clock.wait_started.connect(_on_wait_started)
	Clock.wait_ended.connect(_on_wait_ended)
	WorldState.flag_changed.connect(_on_flag_changed)
	WorldState.flags_reset.connect(refresh_pocket)
	Settings.changed.connect(_apply_settings)
	_apply_settings()
	Settings.changed.connect(refresh_pocket)
	refresh_pocket()
	# Les premiers pas (conseils sur les commandes, une seule fois chacun).
	add_child(TutorialHints.new())


func set_prompt(text: String) -> void:
	_prompt.text = text


func get_prompt() -> String:
	return _prompt.text


## Accessibilité : un viseur plus gros, cerclé de noir, se voit sur tous les fonds.
func _apply_settings() -> void:
	var half := 6.0 if Settings.large_crosshair else 3.0
	_crosshair.offset_left = -half
	_crosshair.offset_top = -half
	_crosshair.offset_right = half
	_crosshair.offset_bottom = half
	(_crosshair as ColorRect).color = Color(1.0, 0.9, 0.4, 1.0) if Settings.large_crosshair else Color(1, 1, 1, 0.75)


func set_crosshair_visible(crosshair_visible: bool) -> void:
	_crosshair.visible = crosshair_visible


func get_memory_note() -> MemoryNote:
	return _memory_note


## Affiche un court message au milieu de l'écran, qui s'efface tout seul.
func show_message(text: String) -> void:
	_message.text = text
	if _message_tween != null and _message_tween.is_valid():
		_message_tween.kill()
	_message_tween = create_tween()
	_message_tween.tween_property(_message, ^"modulate:a", 1.0, MESSAGE_FADE_TIME)
	_message_tween.tween_interval(MESSAGE_HOLD_TIME)
	_message_tween.tween_property(_message, ^"modulate:a", 0.0, MESSAGE_FADE_TIME * 2.0)


func get_message() -> String:
	return _message.text if _message.modulate.a > 0.0 or (_message_tween != null and _message_tween.is_running()) else ""


## Le texte affiché pour la poche (vide si elle est vide).
func get_pocket_text() -> String:
	return _pocket_label.text if _pocket.visible else ""


## Met à jour l'étiquette de la poche (« Poche : Clé du bureau »).
func refresh_pocket() -> void:
	var names := PackedStringArray()
	for item_id: StringName in Pocket.get_items():
		names.append(ItemLibrary.get_display_name(item_id))
	_pocket.visible = not names.is_empty()
	_pocket_label.text = tr("POCKET_CONTENT") % [names.size(), Pocket.CAPACITY, " · ".join(names)]
	_pocket.reset_size()


func is_watch_out() -> bool:
	return _watch.is_out


func toggle_watch() -> void:
	_watch_shown_by_wait = false
	_watch.toggle()


func show_watch() -> void:
	_watch.show_watch()


func hide_watch() -> void:
	_watch_shown_by_wait = false
	_watch.hide_watch()


func _on_flag_changed(flag: StringName, _value: Variant) -> void:
	if String(flag).begins_with(Pocket.FLAG_PREFIX):
		refresh_pocket()


func _on_wait_started(_target_minute: int) -> void:
	if not _watch.is_out:
		_watch.show_watch()
		_watch_shown_by_wait = true


func _on_wait_ended(_reached: bool) -> void:
	if _watch_shown_by_wait:
		_watch_shown_by_wait = false
		_watch.hide_watch()
