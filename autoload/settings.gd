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
## Champ de vision de la caméra, en degrés.
var field_of_view: float = 72.0
## Accessibilité (étape 7.18) : taille des sous-titres et des dialogues (1 = normale),
## secousses de l'image, flashs lumineux (le flash du photographe à minuit).
var text_scale: float = 1.0
var camera_shake: bool = true
var flashes: bool = true
## Un fond opaque derrière les sous-titres et les dialogues.
var subtitle_background: bool = false
## Un viseur plus gros et plus visible.
var large_crosshair: bool = false
## Une flèche dans les sous-titres quand la voix vient de la gauche ou de la droite.
var voice_direction: bool = true
## Vitesse d'écriture des dialogues (1 = normale, 4 = presque instantané).
var text_speed: float = 1.0
## Qualité de l'image : 0 basse, 1 moyenne, 2 haute (résolution du rendu 3D).
var quality: int = 2
## Touches modifiées : action -> code physique de la touche (le reste garde les touches d'origine).
var key_bindings: Dictionary[String, int] = {}

## Les actions qu'on peut changer de touche dans les options.
const REBINDABLE_ACTIONS: Array[String] = [
	"move_forward", "move_back", "move_left", "move_right", "sprint", "crouch",
	"interact", "interact_alt", "toggle_notebook", "toggle_watch", "rewind",
]
const QUALITY_SCALES: Array[float] = [0.67, 0.85, 1.0]
var _default_keys: Dictionary[String, Array] = {}


func _ready() -> void:
	apply()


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
		get_tree().root.scaling_3d_scale = QUALITY_SCALES[clampi(quality, 0, QUALITY_SCALES.size() - 1)]
	# Taille de l'interface (sous-titres, dialogues, carnet…) : tout le 2D grandit ensemble.
	if is_inside_tree():
		get_tree().root.content_scale_factor = clampf(text_scale, 0.75, 1.5)
	if DisplayServer.get_name() != "headless":
		var wanted := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != wanted and (fullscreen or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN):
			DisplayServer.window_set_mode(wanted)
	changed.emit()


## Les réglages sous forme de dictionnaire, pour la sauvegarde.
func to_dict() -> Dictionary:
	return {
		"real_seconds_per_game_hour": real_seconds_per_game_hour,
		"wait_time_scale": wait_time_scale,
		"mouse_sensitivity": mouse_sensitivity,
		"invert_mouse_y": invert_mouse_y,
		"locale": locale,
		"master_volume": master_volume,
		"music_volume": music_volume,
		"effects_volume": effects_volume,
		"ambience_volume": ambience_volume,
		"voices_volume": voices_volume,
		"fullscreen": fullscreen,
		"field_of_view": field_of_view,
		"text_scale": text_scale,
		"camera_shake": camera_shake,
		"flashes": flashes,
		"subtitle_background": subtitle_background,
		"large_crosshair": large_crosshair,
		"voice_direction": voice_direction,
		"text_speed": text_speed,
		"quality": quality,
		"key_bindings": key_bindings.duplicate(),
	}


## Relit les réglages depuis la sauvegarde. Une valeur absente ou invalide
## garde sa valeur actuelle.
func from_dict(data: Dictionary) -> void:
	real_seconds_per_game_hour = _read_float(data, "real_seconds_per_game_hour", real_seconds_per_game_hour, 1.0, 3600.0)
	wait_time_scale = _read_float(data, "wait_time_scale", wait_time_scale, 1.0, 1000.0)
	mouse_sensitivity = _read_float(data, "mouse_sensitivity", mouse_sensitivity, 0.0001, 0.05)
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
	camera_shake = _read_bool(data, "camera_shake", camera_shake)
	flashes = _read_bool(data, "flashes", flashes)
	subtitle_background = _read_bool(data, "subtitle_background", subtitle_background)
	large_crosshair = _read_bool(data, "large_crosshair", large_crosshair)
	voice_direction = _read_bool(data, "voice_direction", voice_direction)
	text_speed = _read_float(data, "text_speed", text_speed, 0.5, 4.0)
	quality = int(_read_float(data, "quality", quality, 0.0, 2.0))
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
	return InputLabels.get_action_label(StringName(action))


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
