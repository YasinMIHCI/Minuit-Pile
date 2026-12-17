class_name QualityWatch
extends Node
## Qualité automatique : pendant qu'on joue, si le jeu rame (moins de 27 images par seconde pendant
## plusieurs secondes), la qualité de l'image baisse d'un cran, et un petit message le dit. Elle reste
## baissée aux lancements suivants (Settings.quality_cap). Jamais si le joueur a choisi la qualité
## lui-même dans les options ; jamais en dessous de « minimale ».
## Posé par Settings sous lui-même : il vit tout le temps du jeu.
##
## Déjà en qualité minimale et le jeu rame encore : il conseille (une fois) le mode compatibilité.
## Il dit aussi au joueur quand le jeu est passé tout seul en mode compatibilité après un plantage,
## et signale à RendererChoice que le démarrage a réussi (quelques secondes dans le manoir).

## En dessous de ce nombre d'images par seconde, le jeu « rame ».
const MIN_FPS: float = 27.0
## Durée de chaque mesure (secondes de jeu sans pause).
const WINDOW_SECONDS: float = 5.0
## Temps laissé au jeu après un chargement ou un changement de qualité avant de mesurer
## (les premières images, plus lentes, ne comptent pas).
const GRACE_SECONDS: float = 8.0

var _frames: PackedFloat32Array = []
var _window: float = 0.0
var _grace: float = GRACE_SECONDS
var _last_ticks: int = 0
var _player: Node = null
## Secondes passées dans le manoir depuis le lancement (pour le filet de sécurité du démarrage).
var _boot_time: float = 0.0
var _compatibility_suggested: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		set_process(false)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var frame_ms := (now - _last_ticks) / 1000.0 if _last_ticks > 0 else 0.0
	_last_ticks = now
	_watch_boot(frame_ms / 1000.0)
	if not _is_measuring():
		_reset(GRACE_SECONDS)
		return
	if _grace > 0.0:
		_grace -= frame_ms / 1000.0
		return
	_frames.append(frame_ms)
	_window += frame_ms / 1000.0
	if _window < WINDOW_SECONDS:
		return
	var too_slow := is_too_slow(_frames, Engine.max_fps)
	_reset(0.0)
	if too_slow:
		lower_quality()


## Vrai si ces durées d'images (ms) montrent un jeu qui rame : la médiane (les à-coups isolés ne
## comptent pas) est plus lente que MIN_FPS, ou que la limite d'images choisie si elle est plus basse.
static func is_too_slow(frames_ms: PackedFloat32Array, max_fps: int) -> bool:
	if frames_ms.is_empty():
		return false
	var sorted := frames_ms.duplicate()
	sorted.sort()
	var median := sorted[sorted.size() / 2]
	var target := MIN_FPS
	if max_fps > 0:
		target = minf(target, max_fps * 0.85)
	return median > 1000.0 / target


## Baisse la qualité d'un cran (si c'est encore possible) et le dit au joueur. Déjà au plus bas :
## conseille une fois le mode compatibilité (s'il n'est pas déjà en marche).
func lower_quality() -> void:
	if Settings.quality <= GraphicsQuality.MINIMAL:
		if not _compatibility_suggested and not RendererChoice.is_running_compatibility() \
				and not Settings.compatibility_mode:
			_compatibility_suggested = true
			_show_message(tr("QUALITY_TRY_COMPATIBILITY"))
		return
	Settings.quality -= 1
	Settings.quality_cap = Settings.quality
	Settings.apply()
	_show_message(tr("QUALITY_LOWERED") % tr("QUALITY_NAME_%d" % Settings.quality))
	_reset(GRACE_SECONDS)


func _show_message(text: String) -> void:
	var player := _get_player()
	if player != null and player.has_method(&"show_message"):
		player.call(&"show_message", text)


## Le démarrage a réussi après quelques secondes dans le manoir ; et si le jeu vient de passer
## tout seul en mode compatibilité, on le dit au joueur à son arrivée.
func _watch_boot(seconds: float) -> void:
	if _boot_time >= RendererChoice.BOOT_OK_SECONDS or _get_player() == null or get_tree().paused:
		return
	if RendererChoice.switched_after_crash:
		RendererChoice.switched_after_crash = false
		_show_message(tr("RENDERER_SWITCHED_AFTER_CRASH"))
	_boot_time += minf(seconds, 0.1)  # une longue image de chargement ne compte pas
	if _boot_time >= RendererChoice.BOOT_OK_SECONDS and RendererChoice.guard_enabled():
		RendererChoice.boot_succeeded()


func _reset(grace: float) -> void:
	_frames.clear()
	_window = 0.0
	_grace = maxf(_grace, grace) if grace > 0.0 else 0.0


## On ne mesure que pendant le jeu : manoir chargé, pas en pause, fenêtre active, temps normal,
## qualité automatique, et pas dans une partie scriptée (mesures et captures du debug).
func _is_measuring() -> bool:
	if Settings.quality_chosen or Debug.scripted_run:
		return false
	var tree := get_tree()
	if tree.paused or not get_window().has_focus():
		return false
	if Clock.is_waiting():
		return false
	return _get_player() != null


func _get_player() -> Node:
	if _player == null or not is_instance_valid(_player) or not _player.is_inside_tree():
		_player = get_tree().get_first_node_in_group(Player.GROUP)
	return _player
