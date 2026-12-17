class_name LoadingScreen
extends Control
## L'écran de chargement : le manoir met plusieurs secondes à charger (plus sur un portable).
## Au lieu d'une image figée, la montre à gousset tourne et un conseil s'affiche, pendant que la
## scène se charge en arrière-plan (ResourceLoader, chargement en tâche de fond).
## La scène chargée reste gardée (Loop.kept_scenes) : les retours à 9h00, qui
## rechargent le manoir, sont ensuite presque instantanés.

## Les conseils affichés pendant le chargement (clés de traduction).
const TIP_KEYS: Array[String] = ["LOADING_TIP_1", "LOADING_TIP_2", "LOADING_TIP_3", "LOADING_TIP_4", "LOADING_TIP_5", "LOADING_TIP_6"]
## On laisse l'écran au moins ce temps-là (secondes), pour qu'il ne clignote pas.
const MINIMUM_TIME: float = 0.6
## Rayon de la montre (pixels, dans l'image de 1920 × 1080).
const WATCH_RADIUS: float = 110.0

## Émis quand la scène est chargée (juste avant d'y aller).
signal loaded(scene: PackedScene)

var _path: String = ""
## Faux pour les tests : on charge sans changer de scène.
var switch_scene: bool = true
var _elapsed: float = 0.0
var _progress: float = 0.0
var _label: Label
var _tip: Label
var _failed: bool = false


## Remplace la scène en cours par l'écran de chargement, qui ouvrira la scène path une fois
## chargée. Si elle est déjà en mémoire, on y va tout de suite.
static func go_to(tree: SceneTree, path: String) -> void:
	if path.is_empty():
		return
	if Loop.kept_scenes.has(path):
		tree.change_scene_to_packed(Loop.kept_scenes[path])
		return
	var screen := LoadingScreen.create(path)
	var old_scene := tree.current_scene
	tree.root.add_child(screen)
	tree.current_scene = screen
	if old_scene != null:
		old_scene.queue_free()


## Un écran de chargement pour la scène path (pas encore dans l'arbre).
static func create(path: String) -> LoadingScreen:
	var screen := LoadingScreen.new()
	screen._path = path
	return screen


func _ready() -> void:
	# Ajouté en code sous la fenêtre : on prend toute sa taille, et on la suit.
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	_fit_viewport()
	get_viewport().size_changed.connect(_fit_viewport)
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = DecoStyle.get_theme()
	var background := ColorRect.new()
	background.color = Color(0.031, 0.035, 0.059)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.show_behind_parent = true
	add_child(background)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_override(&"font", DecoStyle.title_font())
	_label.add_theme_font_size_override(&"font_size", 34)
	_label.add_theme_color_override(&"font_color", DecoStyle.GOLD)
	_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	add_child(_label)
	_tip = Label.new()
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.add_theme_font_override(&"font", DecoStyle.body_italic_font())
	_tip.add_theme_font_size_override(&"font_size", 26)
	_tip.add_theme_color_override(&"font_color", DecoStyle.CREAM)
	_tip.text = TIP_KEYS[randi() % TIP_KEYS.size()]
	add_child(_tip)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	if ResourceLoader.load_threaded_request(_path, "PackedScene", false) != OK:
		_failed = true
	_layout()
	resized.connect(_layout)


func _fit_viewport() -> void:
	position = Vector2.ZERO
	size = get_viewport_rect().size


func _layout() -> void:
	var center := size * Vector2(0.5, 0.42)
	_label.position = Vector2(0.0, center.y + WATCH_RADIUS + 60.0)
	_label.size = Vector2(size.x, 50.0)
	_tip.position = Vector2(size.x * 0.2, size.y - 170.0)
	_tip.size = Vector2(size.x * 0.6, 120.0)


func _process(delta: float) -> void:
	_elapsed += delta
	_label.text = tr("LOADING") % roundi(_progress * 100.0)
	queue_redraw()
	if _failed:
		_give_up()
		return
	var progress: Array = []
	var status := ResourceLoader.load_threaded_get_status(_path, progress)
	if not progress.is_empty():
		_progress = maxf(_progress, float(progress[0]))
	match status:
		ResourceLoader.THREAD_LOAD_LOADED:
			if _elapsed >= MINIMUM_TIME:
				var scene := ResourceLoader.load_threaded_get(_path) as PackedScene
				if scene == null:
					_give_up()
					return
				Loop.kept_scenes[_path] = scene
				set_process(false)
				loaded.emit(scene)
				if switch_scene:
					get_tree().change_scene_to_packed(scene)
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_give_up()


## Le chargement en tâche de fond a échoué : on charge à l'ancienne (l'image se fige un moment).
func _give_up() -> void:
	set_process(false)
	push_warning("Chargement en tâche de fond impossible : %s" % _path)
	get_tree().change_scene_to_file(_path)


## La montre : les aiguilles tournent comme une montre qu'on remonte, et l'anneau d'or se remplit.
func _draw() -> void:
	var center := size * Vector2(0.5, 0.42)
	WatchFace.draw_chain(self, center, WATCH_RADIUS)
	WatchFace.draw_crown(self, center, WATCH_RADIUS)
	WatchFace.draw_case(self, center, WATCH_RADIUS)
	WatchFace.draw_dial(self, center, WATCH_RADIUS)
	var turn := _elapsed * TAU * 0.6
	WatchFace.draw_hands(self, center, WATCH_RADIUS, turn / 12.0, turn, turn * 4.0)
	if _progress > 0.0:
		draw_arc(center, WATCH_RADIUS + 18.0, -PI / 2.0, -PI / 2.0 + TAU * _progress, 64, DecoStyle.GOLD, 4.0, true)
