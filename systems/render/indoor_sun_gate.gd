class_name IndoorSunGate
extends Node
## Aux qualités basses, la lune et le soleil n'éclairent que dehors (le cel-shading les coupe dans
## les pièces, voir toon_common.gdshaderinc). Quand la caméra est à l'intérieur, leur ombre ne
## sert donc à rien : ce nœud, posé sous la lumière, l'éteint. Elle se rallume dès qu'on sort.
## C'est la plus grosse économie pour un petit PC : l'ombre de la lune redessine tout le manoir
## (jusqu'à 1 800 appels de dessin par image dans le hall).

const NODE_NAME: StringName = &"IndoorSunGate"
## Toutes les combien de secondes on regarde où est la caméra.
const CHECK_INTERVAL: float = 0.2

var _light: DirectionalLight3D
var _wait: float = 0.0


## Pose le nœud sous la lumière (une seule fois) et met l'ombre à jour tout de suite.
static func attach(light: DirectionalLight3D) -> void:
	var gate := light.get_node_or_null(NodePath(String(NODE_NAME))) as IndoorSunGate
	if gate == null:
		gate = IndoorSunGate.new()
		gate.name = NODE_NAME
		light.add_child(gate)
	gate.refresh()


func _ready() -> void:
	_light = get_parent() as DirectionalLight3D
	refresh()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = CHECK_INTERVAL
	refresh()


## Allume ou éteint l'ombre selon la qualité et la place de la caméra.
func refresh() -> void:
	if _light == null:
		_light = get_parent() as DirectionalLight3D
	if _light == null:
		return
	# On retient l'ombre d'origine avant d'y toucher (GraphicsQuality le fait aussi).
	if not _light.has_meta(GraphicsQuality.SHADOW_META):
		_light.set_meta(GraphicsQuality.SHADOW_META, _light.shadow_enabled)
	var had_shadow := bool(_light.get_meta(GraphicsQuality.SHADOW_META))
	var wanted := had_shadow
	if had_shadow and not bool(GraphicsQuality.current["sun_indoors"]) and is_inside_tree():
		var camera := get_viewport().get_camera_3d()
		wanted = camera == null or not AmbientZone.contains(camera.global_position)
	if _light.shadow_enabled != wanted:
		_light.shadow_enabled = wanted
