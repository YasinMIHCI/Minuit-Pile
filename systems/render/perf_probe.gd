class_name PerfProbe
extends RefCounted
## Mesure les performances pendant quelques secondes (outil de debug : commandes « perf » et « bench »).
## Par défaut, la synchronisation verticale et la limite d'images sont coupées : on voit ce que la
## machine peut vraiment faire. Résultat : un dictionnaire de moyennes (millisecondes), de pires
## images et de compteurs de dessin.
##
## Attention : ne pas écouter RenderingServer.frame_pre_draw / frame_post_draw pour chronométrer le
## dessin. Le simple fait de s'y brancher fait attendre le jeu à chaque image (des à-coups de 15 ms
## qui n'existent pas sans la mesure).

## Un chronomètre posé dans l'arbre : il passe en premier (ou en dernier) dans les _process et les
## _physics_process de chaque image, et appelle « stamp » à ce moment-là.
class Stamp extends Node:
	var stamp: Callable

	func _process(_delta: float) -> void:
		if stamp.is_valid():
			stamp.call(false)

	func _physics_process(_delta: float) -> void:
		if stamp.is_valid():
			stamp.call(true)


var _tree: SceneTree
var _first: Stamp
var _last: Stamp
var _process_begin: int = -1
var _physics_begin: int = -1
var _script_physics: float = 0.0
var _scripts: PackedFloat32Array = []
var _script_frame_worst: float = 0.0
var _viewport_rid: RID
var _physics_start: int = -1
var _last_frame: int = 0
var _frames: PackedFloat32Array = []
var _physics: PackedFloat32Array = []
var _gpu: PackedFloat32Array = []
var _render_cpu: PackedFloat32Array = []
## Le pire temps des _process de chaque seconde (le moteur ne donne que ça).
var _process_worst: PackedFloat32Array = []
var _draw_calls: float = 0.0
var _objects: float = 0.0
var _primitives: float = 0.0


func _init(tree: SceneTree) -> void:
	_tree = tree
	_viewport_rid = tree.root.get_viewport_rid()


## Mesure pendant « seconds » secondes et renvoie les résultats. Avec keep_vsync, la synchronisation
## verticale et la limite d'images restent celles du joueur (pour voir les à-coups qu'il verrait).
func run(seconds: float, keep_vsync: bool = false) -> Dictionary:
	var old_max_fps := Engine.max_fps
	var old_vsync := DisplayServer.window_get_vsync_mode()
	if not keep_vsync:
		Engine.max_fps = 0
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(_viewport_rid, true)
	# Deux images pour que le changement de synchronisation prenne effet.
	await _tree.process_frame
	await _tree.process_frame
	_tree.physics_frame.connect(_on_physics_frame)
	_tree.process_frame.connect(_on_process_frame)
	_first = _add_stamp(-1000000, _on_first)
	_last = _add_stamp(1000000, _on_last)
	_last_frame = 0
	var compilations_before := pipeline_compilations()
	var start := Time.get_ticks_usec()
	var next_second := start + 1000000
	while Time.get_ticks_usec() - start < int(seconds * 1000000.0):
		await _tree.process_frame
		if Time.get_ticks_usec() >= next_second:
			next_second += 1000000
			_process_worst.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	_tree.physics_frame.disconnect(_on_physics_frame)
	_tree.process_frame.disconnect(_on_process_frame)
	for stamp: Stamp in [_first, _last]:
		stamp.stamp = Callable()
		stamp.queue_free()
	if not keep_vsync:
		Engine.max_fps = old_max_fps
		DisplayServer.window_set_vsync_mode(old_vsync)
	var result := _results()
	var compilations_after := pipeline_compilations()
	for key: String in compilations_after:
		result["compile_" + key] = int(compilations_after[key]) - int(compilations_before.get(key, 0))
	return result


## Le nombre de compilations de « pipelines » (shaders prêts pour la carte graphique) depuis le
## lancement, selon leur cause. Celles faites au moment de dessiner (« draw ») font des à-coups.
static func pipeline_compilations() -> Dictionary:
	return {
		"canvas": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS),
		"mesh": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH),
		"surface": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE),
		"draw": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW),
		"specialization": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION),
	}


func _add_stamp(priority: int, callback: Callable) -> Stamp:
	var stamp := Stamp.new()
	stamp.process_priority = priority
	stamp.process_physics_priority = priority
	stamp.process_mode = Node.PROCESS_MODE_ALWAYS
	stamp.stamp = callback
	_tree.root.add_child(stamp)
	return stamp


func _on_first(physics: bool) -> void:
	if physics:
		_physics_begin = Time.get_ticks_usec()
	else:
		_process_begin = Time.get_ticks_usec()


## Fin des scripts de l'étape : temps des _physics_process (cumulé sur l'image) ou des _process.
func _on_last(physics: bool) -> void:
	var now := Time.get_ticks_usec()
	if physics:
		if _physics_begin >= 0:
			_script_physics += (now - _physics_begin) / 1000.0
		return
	if _process_begin < 0:
		return
	var total := (now - _process_begin) / 1000.0 + _script_physics
	_scripts.append(total)
	_script_frame_worst = maxf(_script_frame_worst, total)
	_script_physics = 0.0


func _on_physics_frame() -> void:
	if _physics_start < 0:
		_physics_start = Time.get_ticks_usec()


## Une image entière s'est écoulée depuis le dernier passage : on note sa durée et ses compteurs.
func _on_process_frame() -> void:
	var now := Time.get_ticks_usec()
	_physics.append((now - _physics_start) / 1000.0 if _physics_start >= 0 else 0.0)
	_physics_start = -1
	if _last_frame > 0:
		_frames.append((now - _last_frame) / 1000.0)
		_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(_viewport_rid))
		_render_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(_viewport_rid))
		_draw_calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		_objects += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		_primitives += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	_last_frame = now


func _results() -> Dictionary:
	var count := maxi(_frames.size(), 1)
	var sorted := _frames.duplicate()
	sorted.sort()
	var frame_ms := _average(_frames)
	return {
		"frames": _frames.size(),
		"fps": 1000.0 / maxf(frame_ms, 0.001),
		"frame_ms": frame_ms,
		# Le 99e centile : 1 image sur 100 est plus lente que ça (les à-coups).
		"p99_ms": sorted[mini(int(sorted.size() * 0.99), sorted.size() - 1)] if not sorted.is_empty() else 0.0,
		"worst_ms": sorted[sorted.size() - 1] if not sorted.is_empty() else 0.0,
		"physics_ms": _average(_physics),
		"process_worst_ms": _average(_process_worst),
		# Les scripts (_process et _physics_process de tous les nœuds) : moyenne et pire image.
		"scripts_ms": _average(_scripts),
		"scripts_worst_ms": _script_frame_worst,
		"render_cpu_ms": _average(_render_cpu),
		"gpu_ms": _average(_gpu),
		"draw_calls": _draw_calls / count,
		"objects": _objects / count,
		"primitives": _primitives / count,
	}


static func _average(values: PackedFloat32Array) -> float:
	if values.is_empty():
		return 0.0
	var total := 0.0
	for value: float in values:
		total += value
	return total / values.size()
