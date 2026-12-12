class_name TaxiIntro
extends Node3D
## L'intro en taxi, à la première boucle seulement (docs/conception.md §2).
## D'abord le titre, le lieu et la date sur fond noir ; puis le taxi de Gégène remonte l'avenue
## de nuit, vu de dehors, et Gégène bavarde. La montre de
## l'Agence n'est pas encore armée : l'heure ne tourne pas tant que le détective n'est pas
## descendu. Deux sorties : descendre (le jeu commence), ou faire demi-tour (fin « Le Taxi »).

## Émis quand le détective est descendu du taxi.
signal got_out

const GROUP: StringName = &"taxi_intro"
## Drapeau posé quand le détective est descendu (pour la boucle en cours).
const GOT_OUT_FLAG: StringName = &"intro.got_out"
## Vitesse du taxi quand il finit sa course après le dialogue (mètres par seconde réelle).
const FINAL_STOP_SPEED: float = 12.0
const TITLE_FONT: String = "res://assets/fonts/limelight/Limelight-Regular.ttf"
const SUBTITLE_FONT: String = "res://assets/fonts/eb_garamond/EBGaramond-Italic-Variable.ttf"
const TITLE_COLOR: Color = Color(0.86, 0.72, 0.42)

@export var dialogue: DialogueResource
## Faux dans les tests : l'intro ne se lance que si on appelle start().
@export var autostart: bool = true
## Durée du carton d'ouverture (titre, lieu et date) avant que Gégène parle.
@export var title_seconds: float = 4.2
@export var start_position: Vector3 = Vector3(1.3, -0.6, 112.0)
@export var stop_position: Vector3 = Vector3(1.3, -0.6, 49.5)
@export var drive_seconds: float = 20.0
## Où le détective pose le pied en descendant, et la direction de son regard (0 = vers le manoir).
@export var exit_position: Vector3 = Vector3(-0.4, -0.6, 48.6)
@export var exit_yaw_degrees: float = 0.0

## Vrai pendant l'intro.
var active: bool = false

var _taxi: Node3D
var _camera: Camera3D
var _engine: AudioStreamPlayer3D
var _drive: Tween
var _player: Player
var _title_layer: CanvasLayer


func _ready() -> void:
	add_to_group(GROUP)
	# Les parties de test automatiques la lancent elles-mêmes (commande « intro »).
	if autostart and Loop.loop_number == 1 and not Debug.scripted_run:
		start.call_deferred()


func _process(_delta: float) -> void:
	# La montre n'est pas armée : le temps ne tourne pas (même si la boucle vient de le relancer).
	if active and Clock.running:
		Clock.running = false


## Lance l'intro : le taxi, la caméra, la conversation avec Gégène.
func start() -> void:
	_player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	if active or _player == null:
		return
	active = true
	Clock.running = false
	_build_taxi()
	_player.teleport_to(Transform3D(Basis(Vector3.UP, deg_to_rad(exit_yaw_degrees)), exit_position))
	_player.set_frozen(true)
	_player.get_hud().visible = false
	_camera.make_current()
	_taxi.position = start_position
	_drive = create_tween()
	_drive.tween_property(_taxi, ^"position", stop_position, drive_seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_engine.play()
	_show_title()
	await get_tree().create_timer(title_seconds).timeout
	if not active:
		return
	var balloon := _player.get_dialogue_balloon()
	if not balloon.finished.is_connected(_on_dialogue_finished):
		balloon.finished.connect(_on_dialogue_finished)
	_player.start_dialogue(dialogue, "start", DialogueContext.new(&"taxi_driver"))


## Le détective descend : on lui rend la main, la montre s'arme, le taxi repart.
func get_out() -> void:
	if not active:
		return
	active = false
	if _drive != null and _drive.is_running():
		_drive.kill()
		_taxi.position = stop_position
	_player.set_frozen(false)
	_player.get_hud().visible = true
	_player.make_camera_current()
	WorldState.set_flag(GOT_OUT_FLAG, true, Clock.minute)
	Clock.running = true
	_player.show_message(tr("INTRO_WATCH_ARMED"))
	got_out.emit()
	# Le taxi fait demi-tour et s'en va.
	var leave := create_tween()
	leave.tween_property(_taxi, ^"rotation:y", PI, 2.5).set_trans(Tween.TRANS_SINE)
	leave.parallel().tween_property(_taxi, ^"position:x", -1.3, 2.5)
	leave.tween_property(_taxi, ^"position:z", 128.0, 11.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	leave.tween_callback(_taxi.queue_free)


func _on_dialogue_finished() -> void:
	if not active or Loop.is_ending:
		return
	if not WorldState.is_flag_set(GOT_OUT_FLAG) and not WorldState.is_flag_set(&"intro.wants_out"):
		# Fermée sans choisir (Échap) : Gégène reprend où il en était.
		_player.start_dialogue.call_deferred(dialogue, "again", DialogueContext.new(&"taxi_driver"))
		return
	if _drive != null and _drive.is_running():
		# Le détective a choisi : le taxi finit sa course sans traîner.
		_drive.kill()
		var remaining := _taxi.position.distance_to(stop_position)
		_drive = create_tween()
		_drive.tween_property(_taxi, ^"position", stop_position, maxf(1.2, remaining / FINAL_STOP_SPEED)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		await _drive.finished
	get_out()


## Le carton d'ouverture : « Minuit Pile », puis le lieu et la date ; le noir s'ouvre sur l'avenue.
func _show_title() -> void:
	if _title_layer != null:
		return
	_title_layer = CanvasLayer.new()
	_title_layer.layer = 80
	add_child(_title_layer)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_layer.add_child(black)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override(&"separation", 18)
	_title_layer.add_child(box)
	box.add_child(_make_title_label(tr("INTRO_TITLE"), TITLE_FONT, 92))
	var place := _make_title_label(tr("INTRO_PLACE_DATE"), SUBTITLE_FONT, 30)
	place.modulate.a = 0.0
	box.add_child(place)
	var tween := create_tween()
	tween.tween_property(place, ^"modulate:a", 1.0, title_seconds * 0.2).set_delay(title_seconds * 0.15)
	tween.tween_interval(title_seconds * 0.25)
	tween.tween_property(box, ^"modulate:a", 0.0, title_seconds * 0.2)
	tween.tween_property(black, ^"color:a", 0.0, title_seconds * 0.3)
	tween.tween_callback(_title_layer.queue_free)


func _make_title_label(text: String, font_path: String, size: int) -> Label:
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override(&"font", load(font_path) as Font)
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", TITLE_COLOR)
	return label


func _build_taxi() -> void:
	if _taxi != null:
		return
	var builder := ManorBuilder.new()
	_taxi = BlockProps.make(builder, "car", {"mat": "car_black", "trim": "car_cream"})
	_taxi.name = &"Taxi"
	add_child(_taxi)
	# Pas de collision : le taxi ne fait que passer.
	(_taxi as CollisionObject3D).collision_layer = 0
	# Gégène, sa casquette, et les phares.
	var driver := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.24
	capsule.height = 0.9
	driver.mesh = capsule
	driver.material_override = ToonMaterial.make(Color(0.25, 0.22, 0.2))
	driver.position = Vector3(-0.4, 1.2, 0.1)
	_taxi.add_child(driver)
	for side: float in [-1.0, 1.0]:
		var beam := SpotLight3D.new()
		beam.position = Vector3(side * 0.55, 0.95, -2.3)
		beam.rotation_degrees = Vector3(-6, 0, 0)
		beam.light_color = Color(1.0, 0.9, 0.7)
		beam.light_energy = 3.0
		beam.spot_range = 26.0
		beam.spot_angle = 28.0
		_taxi.add_child(beam)
	# La caméra suit le taxi, derrière lui, un peu de côté : on voit le manoir approcher.
	_camera = Camera3D.new()
	_camera.position = Vector3(2.6, 2.1, 6.5)
	_camera.fov = 60.0
	_taxi.add_child(_camera)
	_camera.look_at_from_position(_camera.position, Vector3(-0.6, 1.6, -14.0))
	_engine = AudioStreamPlayer3D.new()
	_engine.stream = SfxSynth.engine_idle()
	_engine.volume_db = -14.0
	_engine.unit_size = 6.0
	_taxi.add_child(_engine)
