class_name PauseMenu
extends CanvasLayer
## Le menu pause (touche Échap) : le jeu et l'horloge s'arrêtent.

@onready var _resume_button: Button = %Resume


func _ready() -> void:
	visible = false
	_resume_button.pressed.connect(resume)
	(%Quit as Button).pressed.connect(_on_quit_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"pause"):
		return
	if visible:
		resume()
	else:
		open()
	get_viewport().set_input_as_handled()


func open() -> void:
	if Loop.is_ending or get_tree().paused:
		return
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_resume_button.grab_focus()


func resume() -> void:
	visible = false
	get_tree().paused = false


func _on_quit_pressed() -> void:
	get_tree().quit()
