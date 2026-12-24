class_name ExamineView
extends CanvasLayer
## La vue d'examen : l'objet est montré en gros plan, sur le jeu assombri.
## On le tourne à la souris, on zoome à la molette, et on le repose avec E, Échap ou clic droit.
## L'objet est copié dans un petit monde 3D séparé (le SubViewport), l'original ne bouge pas.

## Émis quand on repose l'objet.
signal closed

## Taille de l'objet à l'écran (sa plus grande dimension, en unités de la vue).
const DISPLAY_SIZE: float = 1.0
const ROTATE_SPEED: float = 0.008
const ZOOM_STEP: float = 0.15
const MIN_DISTANCE: float = 1.2
const MAX_DISTANCE: float = 3.5
const DEFAULT_DISTANCE: float = 2.2
## Inclinaison de départ pour voir l'objet un peu par-dessus.
const START_TILT: float = 0.35

## L'arrivée de l'objet (secondes), et son élan quand on le lâche.
const APPEAR_TIME: float = 0.3
const SPIN_FRICTION: float = 3.5
const MAX_SPIN: float = 5.0

var is_open: bool = false
var _spin: Vector2 = Vector2.ZERO
var _grow: float = 1.0

## Manette : vitesse de rotation (radians par seconde) et de rapprochement (unités par seconde).
const PAD_ROTATE_SPEED: float = 3.0
const PAD_ZOOM_SPEED: float = 2.5

@onready var _camera: Camera3D = %ExamineCamera
@onready var _pivot: Node3D = %Pivot
@onready var _title: Label = %Title
@onready var _description: Label = %Description
@onready var _hint: Label = %Hint


func _ready() -> void:
	visible = false


## Montre une copie de visual en gros plan, tournée de start_rotation_degrees.
func open(visual: Node3D, title_key: String, description_key: String, start_rotation_degrees: Vector3 = Vector3.ZERO) -> void:
	_clear_pivot()
	var copy := visual.duplicate() as Node3D
	copy.transform = Transform3D(Basis.from_euler(start_rotation_degrees * (PI / 180.0)), Vector3.ZERO)
	# Boîte englobante dans le repère du support, pour centrer l'objet et l'agrandir.
	var bounds: AABB = copy.transform * compute_local_bounds(copy)
	var holder := Node3D.new()
	var largest := maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
	if largest > 0.0:
		holder.scale = Vector3.ONE * (DISPLAY_SIZE / largest)
	holder.add_child(copy)
	copy.position = -bounds.get_center()
	_pivot.add_child(holder)
	_pivot.transform = Transform3D(Basis(Vector3.RIGHT, START_TILT), Vector3.ZERO)
	_camera.position = Vector3(0.0, 0.0, DEFAULT_DISTANCE)
	_spin = Vector2.ZERO
	# L'objet arrive dans la main : il grandit et finit de tourner.
	_pivot.scale = Vector3.ONE * 0.55
	_grow = 0.0

	_title.text = tr(title_key)
	_description.text = tr(description_key)
	_hint.text = tr("EXAMINE_HINT_PAD" if Gamepad.using_gamepad else "EXAMINE_HINT") % InputLabels.get_action_label(&"interact")
	visible = true
	is_open = true


## Repose l'objet.
func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	_clear_pivot()
	closed.emit()


## Manette : le stick droit tourne l'objet, le stick gauche (ou la croix) le rapproche.
func _process(delta: float) -> void:
	if not is_open:
		return
	if _grow < 1.0:
		_grow = minf(_grow + delta / APPEAR_TIME, 1.0)
		var eased := 1.0 - pow(1.0 - _grow, 3.0)
		_pivot.scale = Vector3.ONE * lerpf(0.55, 1.0, eased)
		_pivot.rotate(Vector3.UP, (1.0 - eased) * 5.0 * delta)
	# Lancé, l'objet continue de tourner un peu puis s'arrête.
	if _spin.length_squared() > 0.0001:
		_pivot.rotate(Vector3.UP, _spin.x * delta)
		_pivot.rotate(Vector3.RIGHT, _spin.y * delta)
		_spin *= exp(-SPIN_FRICTION * delta)
	var stick := Gamepad.get_look_vector()
	if stick != Vector2.ZERO:
		_pivot.rotate(Vector3.UP, stick.x * PAD_ROTATE_SPEED * delta)
		_pivot.rotate(Vector3.RIGHT, stick.y * PAD_ROTATE_SPEED * delta)
	var zoom := Input.get_axis(&"ui_up", &"ui_down")
	if absf(zoom) > 0.2:
		_zoom(zoom * PAD_ZOOM_SPEED * delta)


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventMouseMotion:
		var motion := (event as InputEventMouseMotion).screen_relative
		_pivot.rotate(Vector3.UP, motion.x * ROTATE_SPEED)
		_pivot.rotate(Vector3.RIGHT, motion.y * ROTATE_SPEED)
		_spin = _spin.lerp((event as InputEventMouseMotion).screen_velocity * ROTATE_SPEED * 0.35, 0.3).limit_length(MAX_SPIN)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_WHEEL_UP:
				_zoom(-ZOOM_STEP)
			MOUSE_BUTTON_WHEEL_DOWN:
				_zoom(ZOOM_STEP)
			MOUSE_BUTTON_RIGHT:
				close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


## La boîte qui englobe tous les maillages de node, dans le repère de node.
## Fonctionne même si node n'est pas encore dans l'arbre de la scène.
static func compute_local_bounds(node: Node3D) -> AABB:
	var result := AABB()
	var found := false
	var stack: Array[Array] = [[node, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var entry: Array = stack.pop_back()
		var current := entry[0] as Node3D
		var current_transform: Transform3D = entry[1]
		var instance := current as VisualInstance3D
		if instance != null:
			var box: AABB = current_transform * instance.get_aabb()
			result = box if not found else result.merge(box)
			found = true
		for child: Node in current.get_children():
			var child_3d := child as Node3D
			if child_3d != null:
				stack.append([child_3d, current_transform * child_3d.transform])
	return result


func _zoom(amount: float) -> void:
	_camera.position.z = clampf(_camera.position.z + amount, MIN_DISTANCE, MAX_DISTANCE)


func _clear_pivot() -> void:
	for child: Node in _pivot.get_children():
		_pivot.remove_child(child)
		child.queue_free()
