class_name SteamBridge
extends RefCounted
## Le lien avec Steam, s'il est là. Le jeu marche sans : la bibliothèque GodotSteam (extension
## GDExtension, à ajouter dans addons/ au moment de publier sur Steam) crée un singleton « Steam ».
## Sans elle, ou si Steam n'est pas lancé, tout ici ne fait rien.
## Tout passe par call() : le code se compile même sans GodotSteam.

## Émis quand le joueur ouvre ou ferme la surcouche Steam (Maj+Tab).
signal overlay_toggled(active: bool)

var _steam: Object = null
var available: bool = false


## Démarre Steam si GodotSteam est installé et que le jeu a été lancé depuis Steam.
func start() -> void:
	if not Engine.has_singleton(&"Steam"):
		return
	_steam = Engine.get_singleton(&"Steam")
	if not _steam.has_method(&"steamInitEx"):
		_steam = null
		return
	var result: Variant = _steam.call(&"steamInitEx")
	# steamInitEx renvoie { status: 0 si tout va bien, verbal: message }.
	var status := -1
	if result is Dictionary:
		status = int((result as Dictionary).get("status", -1))
	elif result is bool:
		status = 0 if result else -1
	available = status == 0
	if not available:
		push_warning("Steam n'a pas démarré : %s" % str(result))
		return
	if _steam.has_signal(&"overlay_toggled"):
		_steam.connect(&"overlay_toggled", func(active: bool, _user_initiated: bool = true, _app_id: int = 0) -> void:
			overlay_toggled.emit(active))


## À appeler à chaque image : Steam répond aux demandes du jeu.
func poll() -> void:
	if available and _steam.has_method(&"run_callbacks"):
		_steam.call(&"run_callbacks")


## Débloque un succès sur Steam (nom d'API, comme dans Steamworks).
func set_achievement(api_name: String) -> void:
	if not available:
		return
	_steam.call(&"setAchievement", api_name)


## Envoie les succès débloqués aux serveurs de Steam.
func store() -> void:
	if available:
		_steam.call(&"storeStats")
