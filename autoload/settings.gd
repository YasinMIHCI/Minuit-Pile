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


func _ready() -> void:
	apply()


## Applique les réglages (langue...) et prévient les autres systèmes.
func apply() -> void:
	if not SUPPORTED_LOCALES.has(locale):
		locale = "fr"
	TranslationServer.set_locale(locale)
	changed.emit()


## Les réglages sous forme de dictionnaire, pour la sauvegarde.
func to_dict() -> Dictionary:
	return {
		"real_seconds_per_game_hour": real_seconds_per_game_hour,
		"wait_time_scale": wait_time_scale,
		"mouse_sensitivity": mouse_sensitivity,
		"invert_mouse_y": invert_mouse_y,
		"locale": locale,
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
	var saved_locale: Variant = data.get("locale", locale)
	if saved_locale is String:
		locale = saved_locale
	apply()


static func _read_float(data: Dictionary, key: String, fallback: float, min_value: float, max_value: float) -> float:
	var value: Variant = data.get(key, fallback)
	if value is float or value is int:
		return clampf(float(value), min_value, max_value)
	return fallback
