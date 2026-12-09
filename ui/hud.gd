class_name Hud
extends CanvasLayer
## L'interface en jeu : point de visée, invite d'action (« E : Examiner »),
## montre à gousset et petite note quand on apprend un souvenir.

const TOAST_FADE_TIME: float = 0.3
const TOAST_HOLD_TIME: float = 2.5

## Vrai si la montre a été sortie automatiquement par une attente.
var _watch_shown_by_wait: bool = false
var _toast_tween: Tween

@onready var _crosshair: Control = %Crosshair
@onready var _prompt: Label = %Prompt
@onready var _toast: Label = %MemoryToast
@onready var _watch: PocketWatch = %PocketWatch


func _ready() -> void:
	_prompt.text = ""
	_toast.modulate.a = 0.0
	Memory.memory_learned.connect(_on_memory_learned)
	Clock.wait_started.connect(_on_wait_started)
	Clock.wait_ended.connect(_on_wait_ended)


func set_prompt(text: String) -> void:
	_prompt.text = text


func get_prompt() -> String:
	return _prompt.text


func set_crosshair_visible(crosshair_visible: bool) -> void:
	_crosshair.visible = crosshair_visible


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


func _on_memory_learned(_memory_id: StringName) -> void:
	# Note provisoire : la note manuscrite viendra à l'étape 3.3.
	_toast.text = tr("MEMORY_LEARNED")
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, ^"modulate:a", 1.0, TOAST_FADE_TIME)
	_toast_tween.tween_interval(TOAST_HOLD_TIME)
	_toast_tween.tween_property(_toast, ^"modulate:a", 0.0, TOAST_FADE_TIME * 2.0)


func _on_wait_started(_target_minute: int) -> void:
	if not _watch.is_out:
		_watch.show_watch()
		_watch_shown_by_wait = true


func _on_wait_ended(_reached: bool) -> void:
	if _watch_shown_by_wait:
		_watch_shown_by_wait = false
		_watch.hide_watch()
