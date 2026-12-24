class_name GameSettings
extends Node
## Réglages du joueur (singleton « Settings »).
## Ils survivent à la boucle et sont enregistrés avec la partie.

## Émis après chaque application des réglages.
signal changed

## Langues proposées. Le français est la langue source.
const SUPPORTED_LOCALES: PackedStringArray = ["fr", "en"]

## Secondes réelles pour une heure de jeu (120 = 1 h de jeu dure 2 min).
var real_seconds_per_game_hour: float = 120.0
## Accélération du temps pendant l'attente (x30 : 1 h de jeu passe en 4 s).
var wait_time_scale: float = 30.0
## Sensibilité de la souris, en radians par pixel.
var mouse_sensitivity: float = 0.0025
## Inverser l'axe vertical de la souris.
var invert_mouse_y: bool = false
## Vitesse du regard au stick droit de la manette, en degrés par seconde (stick poussé à fond).
var gamepad_look_speed: float = 150.0
## Langue du jeu.
var locale: String = "fr"
## Volumes, de 0 à 1 (étape 7.17) : tout, la musique, les bruitages, l'ambiance, les voix.
var master_volume: float = 1.0
var music_volume: float = 0.8
var effects_volume: float = 1.0
var ambience_volume: float = 0.8
var voices_volume: float = 1.0
## Plein écran.
var fullscreen: bool = false
## Taille de la fenêtre (hors plein écran), en pixels.
var window_size: Vector2i = Vector2i(1280, 720)
## Synchronisation verticale (pas de déchirure de l'image).
var vsync: bool = true
## Limite d'images par seconde (0 : pas de limite).
var max_fps: int = 0
## Luminosité de l'image (1 = normale).
var brightness: float = 1.0
## Champ de vision de la caméra, en degrés.
var field_of_view: float = 72.0
## Accessibilité (étape 7.18) : taille des sous-titres et des dialogues (1 = normale),
## secousses de l'image, flashs lumineux (le flash du photographe à minuit).
var text_scale: float = 1.0
var camera_shake: bool = true
## Les mouvements de la caméra en marchant et en courant (0 = aucun, contre le mal des transports).
var camera_motion: float = 1.0
var flashes: bool = true
## Un fond opaque derrière les sous-titres et les dialogues.
var subtitle_background: bool = false
## Un viseur plus gros et plus visible.
var large_crosshair: bool = false
## Une flèche dans les sous-titres quand la voix vient de la gauche ou de la droite.
var voice_direction: bool = true
## Les conseils des premiers pas (TutorialHints), et ceux déjà vus.
var show_hints: bool = true
var hints_seen: Array[String] = []
## Vrai quand le joueur a lu l'avertissement du premier lancement (flashs, fiction).
var warning_seen: bool = false
## Mettre le jeu en pause quand on passe à une autre fenêtre.
var pause_on_focus_loss: bool = true
## Vitesse d'écriture des dialogues (1 = normale, 4 = presque instantané).
var text_speed: float = 1.0
## Qualité de l'image : 0 minimale, 1 basse, 2 moyenne, 3 haute (GraphicsQuality). Au premier
## lancement, elle dépend de la carte graphique (basse sur un portable à puce intégrée).
var quality: int = GraphicsQuality.HIGH
## Vrai quand le joueur a choisi la qualité lui-même (Options). Sinon, elle est choisie à chaque
## lancement selon la carte graphique (une ancienne sauvegarde ne l'impose pas).
var quality_chosen: bool = false
## La qualité la plus haute permise en mode automatique : QualityWatch la baisse quand le jeu rame
## (et elle reste baissée aux lancements suivants).
var quality_cap: int = GraphicsQuality.HIGH
## Qualité automatique (Options) : l'inverse de « choisie par le joueur ». La rallumer remet la
## qualité conseillée pour cette machine.
var auto_quality: bool:
	get:
		return not quality_chosen
	set(value):
		quality_chosen = not value
		if value:
			quality = recommended_quality()
## Mode compatibilité (OpenGL, pour les vieux PC). Il n'est pas dans la sauvegarde : Godot doit le
## lire avant de démarrer, il est rangé à part (RendererChoice). Prend effet au prochain lancement.
var compatibility_mode: bool:
	get:
		return RendererChoice.is_compatibility_chosen()
	set(value):
		RendererChoice.choose_compatibility(value)
## Touches modifiées : action -> code physique de la touche (le reste garde les touches d'origine).
var key_bindings: Dictionary[String, int] = {}

## Les limites d'images par seconde proposées (0 : pas de limite).
const FPS_CHOICES: Array[int] = [0, 30, 60, 90, 120, 144]
## Les tailles de fenêtre proposées (celles plus grandes que l'écran sont sautées).
const WINDOW_SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]

## Les actions qu'on peut changer de touche dans les options.
const REBINDABLE_ACTIONS: Array[String] = [
	"move_forward", "move_back", "move_left", "move_right", "sprint", "crouch",
	"interact", "interact_alt", "toggle_notebook", "toggle_watch", "rewind",
]
var _default_keys: Dictionary[String, Array] = {}


var _quality_pending: bool = false
## La taille de fenêtre déjà appliquée (on ne la réapplique que si le réglage change : le joueur
## peut aussi agrandir la fenêtre à la main).
var _applied_window_size: Vector2i = Vector2i.ZERO


func _ready() -> void:
	# Le lancement précédent a planté en démarrant : on repart en mode compatibilité.
	if RendererChoice.guard_enabled() and RendererChoice.check_boot(RendererChoice.is_running_compatibility()):
		RendererChoice.relaunch(get_tree())
		return
	# Alt+Entrée et F11 marchent aussi dans les menus (jeu en pause).
	process_mode = Node.PROCESS_MODE_ALWAYS
	quality = recommended_quality()
	locale = default_locale()
	# Une nouvelle scène (l'écran-titre, le manoir) reçoit les réglages de qualité.
	get_tree().node_added.connect(_on_node_added)
	# La qualité automatique : baisse d'un cran si le jeu rame.
	add_child(QualityWatch.new())
	apply()


## On quitte proprement : le démarrage n'a pas planté.
func _exit_tree() -> void:
	if RendererChoice.guard_enabled():
		RendererChoice.boot_succeeded()


## Alt+Entrée ou F11 : plein écran ou fenêtre, partout dans le jeu.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_F11 or (key.alt_pressed and (key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER)):
		fullscreen = not fullscreen
		apply()
		get_viewport().set_input_as_handled()


## La qualité du mode automatique : celle conseillée pour la carte graphique, sans dépasser le
## plafond posé par QualityWatch.
func recommended_quality() -> int:
	return mini(GraphicsQuality.default_level(), quality_cap)


## La langue au premier lancement (avant toute sauvegarde) : celle de Windows si le jeu la
## parle, l'anglais sinon. Sans écran (tests), le français, langue source.
static func default_locale() -> String:
	if DisplayServer.get_name() == "headless":
		return "fr"
	var system := OS.get_locale_language()
	return system if SUPPORTED_LOCALES.has(system) else "en"


## Applique les réglages (langue...) et prévient les autres systèmes.
func apply() -> void:
	if not SUPPORTED_LOCALES.has(locale):
		locale = "fr"
	TranslationServer.set_locale(locale)
	AudioBuses.set_volume(&"Master", master_volume)
	AudioBuses.set_volume(AudioBuses.MUSIC, music_volume)
	AudioBuses.set_volume(AudioBuses.EFFECTS, effects_volume)
	AudioBuses.set_volume(AudioBuses.AMBIENCE, ambience_volume)
	AudioBuses.set_volume(AudioBuses.VOICES, voices_volume)
	_apply_key_bindings()
	if is_inside_tree():
		GraphicsQuality.apply(get_tree(), quality)
	# Taille de l'interface (sous-titres, dialogues, carnet…) : tout le 2D grandit ensemble.
	if is_inside_tree():
		get_tree().root.content_scale_factor = clampf(text_scale, 0.75, 1.5)
	Engine.max_fps = max_fps
	if is_inside_tree():
		apply_brightness(get_tree().current_scene)
	if DisplayServer.get_name() != "headless":
		# Le titre de la fenêtre suit la langue (« Minuit Pile », « Midnight Sharp »).
		DisplayServer.window_set_title(TranslationServer.translate(&"TITLE_GAME"))
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
		# Une partie scriptée (--debug-run) garde la fenêtre de la ligne de commande
		# (--resolution, --fullscreen) : c'est elle qui fait les captures d'écran.
		if not _is_scripted_run():
			var wanted := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
			if DisplayServer.window_get_mode() != wanted and (fullscreen or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN):
				DisplayServer.window_set_mode(wanted)
			_apply_window_size()
	changed.emit()


static func _is_scripted_run() -> bool:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--debug-run"):
			return true
	return false


## La luminosité dans les réglages d'image de la scène (WorldEnvironment).
func apply_brightness(scene: Node) -> void:
	if scene == null:
		return
	for node: Node in scene.find_children("*", "WorldEnvironment", true, false):
		var environment := (node as WorldEnvironment).environment
		if environment != null:
			environment.adjustment_enabled = not is_equal_approx(brightness, 1.0)
			environment.adjustment_brightness = brightness


## Les tailles de fenêtre qui tiennent sur l'écran.
static func get_window_sizes() -> Array[Vector2i]:
	var screen := DisplayServer.screen_get_usable_rect().size if DisplayServer.get_name() != "headless" else Vector2i(1920, 1080)
	var sizes: Array[Vector2i] = []
	for size: Vector2i in WINDOW_SIZES:
		if size.x <= screen.x and size.y <= screen.y:
			sizes.append(size)
	if sizes.is_empty():
		sizes.append(WINDOW_SIZES[0])
	return sizes


## En fenêtre : la taille choisie, centrée sur l'écran (seulement si elle a changé).
func _apply_window_size() -> void:
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return
	if window_size == _applied_window_size:
		return
	_applied_window_size = window_size
	if DisplayServer.window_get_size() == window_size:
		return
	DisplayServer.window_set_size(window_size)
	var screen := DisplayServer.screen_get_usable_rect()
	DisplayServer.window_set_position(screen.position + (screen.size - window_size) / 2)


func _on_node_added(node: Node) -> void:
	if node is WorldEnvironment and not _quality_pending:
		_quality_pending = true
		_apply_quality_later.call_deferred()


func _apply_quality_later() -> void:
	_quality_pending = false
	GraphicsQuality.apply(get_tree(), quality)
	apply_brightness(get_tree().current_scene)


## Les réglages sous forme de dictionnaire, pour la sauvegarde.
func to_dict() -> Dictionary:
	return {
		"real_seconds_per_game_hour": real_seconds_per_game_hour,
		"wait_time_scale": wait_time_scale,
		"mouse_sensitivity": mouse_sensitivity,
		"invert_mouse_y": invert_mouse_y,
		"gamepad_look_speed": gamepad_look_speed,
		"locale": locale,
		"master_volume": master_volume,
		"music_volume": music_volume,
		"effects_volume": effects_volume,
		"ambience_volume": ambience_volume,
		"voices_volume": voices_volume,
		"fullscreen": fullscreen,
		"window_size": [window_size.x, window_size.y],
		"vsync": vsync,
		"show_hints": show_hints,
		"hints_seen": hints_seen.duplicate(),
		"pause_on_focus_loss": pause_on_focus_loss,
		"warning_seen": warning_seen,
		"max_fps": max_fps,
		"brightness": brightness,
		"field_of_view": field_of_view,
		"text_scale": text_scale,
		"camera_shake": camera_shake,
		"camera_motion": camera_motion,
		"flashes": flashes,
		"subtitle_background": subtitle_background,
		"large_crosshair": large_crosshair,
		"voice_direction": voice_direction,
		"text_speed": text_speed,
		"quality": quality,
		"quality_chosen": quality_chosen,
		"quality_cap": quality_cap,
		# Depuis la qualité « minimale », il y a 4 niveaux (avant : 0 basse, 1 moyenne, 2 haute).
		"quality_levels": GraphicsQuality.LEVELS.size(),
		"key_bindings": key_bindings.duplicate(),
	}


## Relit les réglages depuis la sauvegarde. Une valeur absente ou invalide
## garde sa valeur actuelle.
func from_dict(data: Dictionary) -> void:
	real_seconds_per_game_hour = _read_float(data, "real_seconds_per_game_hour", real_seconds_per_game_hour, 1.0, 3600.0)
	wait_time_scale = _read_float(data, "wait_time_scale", wait_time_scale, 1.0, 1000.0)
	mouse_sensitivity = _read_float(data, "mouse_sensitivity", mouse_sensitivity, 0.0001, 0.05)
	gamepad_look_speed = _read_float(data, "gamepad_look_speed", gamepad_look_speed, 30.0, 400.0)
	var invert: Variant = data.get("invert_mouse_y", invert_mouse_y)
	if invert is bool:
		invert_mouse_y = invert
	master_volume = _read_float(data, "master_volume", master_volume, 0.0, 1.0)
	music_volume = _read_float(data, "music_volume", music_volume, 0.0, 1.0)
	effects_volume = _read_float(data, "effects_volume", effects_volume, 0.0, 1.0)
	ambience_volume = _read_float(data, "ambience_volume", ambience_volume, 0.0, 1.0)
	voices_volume = _read_float(data, "voices_volume", voices_volume, 0.0, 1.0)
	field_of_view = _read_float(data, "field_of_view", field_of_view, 60.0, 100.0)
	text_scale = _read_float(data, "text_scale", text_scale, 0.75, 1.5)
	fullscreen = _read_bool(data, "fullscreen", fullscreen)
	vsync = _read_bool(data, "vsync", vsync)
	show_hints = _read_bool(data, "show_hints", show_hints)
	pause_on_focus_loss = _read_bool(data, "pause_on_focus_loss", pause_on_focus_loss)
	warning_seen = _read_bool(data, "warning_seen", warning_seen)
	var seen: Variant = data.get("hints_seen", null)
	if seen is Array:
		hints_seen.clear()
		for hint: Variant in seen as Array:
			if hint is String and not hints_seen.has(hint as String):
				hints_seen.append(hint as String)
	max_fps = int(_read_float(data, "max_fps", max_fps, 0.0, 1000.0))
	if not FPS_CHOICES.has(max_fps):
		max_fps = 0
	brightness = _read_float(data, "brightness", brightness, 0.6, 1.5)
	var size: Variant = data.get("window_size", null)
	if size is Array and (size as Array).size() == 2:
		window_size = Vector2i(clampi(int((size as Array)[0]), 640, 7680), clampi(int((size as Array)[1]), 360, 4320))
	camera_shake = _read_bool(data, "camera_shake", camera_shake)
	camera_motion = _read_float(data, "camera_motion", camera_motion, 0.0, 1.0)
	flashes = _read_bool(data, "flashes", flashes)
	subtitle_background = _read_bool(data, "subtitle_background", subtitle_background)
	large_crosshair = _read_bool(data, "large_crosshair", large_crosshair)
	voice_direction = _read_bool(data, "voice_direction", voice_direction)
	text_speed = _read_float(data, "text_speed", text_speed, 0.5, 4.0)
	quality_chosen = _read_bool(data, "quality_chosen", false)
	quality_cap = int(_read_float(data, "quality_cap", GraphicsQuality.HIGH, GraphicsQuality.MINIMAL, GraphicsQuality.HIGH))
	if quality_chosen:
		var saved := int(_read_float(data, "quality", quality, GraphicsQuality.MINIMAL, GraphicsQuality.HIGH))
		# Une sauvegarde d'avant la qualité minimale : ses niveaux sont décalés d'un cran.
		if not data.has("quality_levels"):
			saved = mini(saved + 1, GraphicsQuality.HIGH)
		quality = saved
	else:
		quality = recommended_quality()
	var bindings: Variant = data.get("key_bindings", null)
	if bindings is Dictionary:
		key_bindings.clear()
		for action: Variant in bindings:
			var code: Variant = bindings[action]
			if action is String and REBINDABLE_ACTIONS.has(action) and (code is int or code is float):
				key_bindings[action] = int(code)
	var saved_locale: Variant = data.get("locale", locale)
	if saved_locale is String:
		locale = saved_locale
	apply()


## Donne une touche à une action (elle remplace ses touches du clavier), et l'applique.
func bind_key(action: String, physical_keycode: int) -> void:
	if not REBINDABLE_ACTIONS.has(action):
		return
	key_bindings[action] = physical_keycode
	apply()


## Remet toutes les touches d'origine.
func reset_key_bindings() -> void:
	key_bindings.clear()
	apply()


## Le nom de la touche d'une action (« Z », « Maj »…), tel que l'affiche le clavier du joueur.
static func get_key_name(action: String) -> String:
	return InputLabels.get_action_label(StringName(action), true)


func _apply_key_bindings() -> void:
	for action: String in REBINDABLE_ACTIONS:
		if not InputMap.has_action(action):
			continue
		if not _default_keys.has(action):
			_default_keys[action] = InputMap.action_get_events(action).duplicate()
		InputMap.action_erase_events(action)
		if key_bindings.has(action):
			var key := InputEventKey.new()
			key.physical_keycode = key_bindings[action] as Key
			InputMap.action_add_event(action, key)
			# Les touches qui ne sont pas du clavier (manette, souris) restent.
			for event: InputEvent in _default_keys[action]:
				if not event is InputEventKey:
					InputMap.action_add_event(action, event)
		else:
			for event: InputEvent in _default_keys[action]:
				InputMap.action_add_event(action, event)


static func _read_bool(data: Dictionary, key: String, fallback: bool) -> bool:
	var value: Variant = data.get(key, fallback)
	return value if value is bool else fallback


static func _read_float(data: Dictionary, key: String, fallback: float, min_value: float, max_value: float) -> float:
	var value: Variant = data.get(key, fallback)
	if value is float or value is int:
		return clampf(float(value), min_value, max_value)
	return fallback
