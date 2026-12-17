@tool
class_name AmbientZone
extends Node3D
## La lumière d'ambiance d'une pièce du manoir : une boîte (centrée sur le nœud), une couleur et
## une force. Dans la boîte, l'ambiance de la pièce remplace celle du ciel (les coins sans lampe
## restent lisibles et chauds) ; dehors, la nuit reste bleue.
##
## Avant, chaque pièce avait une sonde de reflet (ReflectionProbe) : 37 sondes réservaient environ
## 500 Mo de mémoire vidéo et se calculaient sur chaque pixel. Maintenant, toutes les boîtes sont
## dessinées dans une petite image vue de dessus (une couche par niveau : cave, rez-de-chaussée,
## étage), que le cel-shading lit en un seul accès (shaders/toon_common.gdshaderinc).

const GROUP: StringName = &"ambient_zones"
## Les paramètres globaux des shaders (déclarés dans project.godot, section shader_globals).
const TEXTURE_PARAMETER: StringName = &"ambient_zones"
## x, z du coin de l'image ; taille d'une case (m) ; 0 s'il n'y a aucune pièce.
const GRID_PARAMETER: StringName = &"ambient_zones_grid"
## Haut de la cave, haut du rez-de-chaussée, bas et haut de la zone couverte (m).
const LEVELS_PARAMETER: StringName = &"ambient_zones_levels"
## Taille d'une case de l'image (m). Les murs du plan tombent sur des multiples de 25 cm.
const CELL_SIZE: float = 0.25
## Les limites des niveaux (ManorPlan : le jardin à -0,6, le plafond du rez-de-chaussée à 4,3).
const LEVEL_TOPS: Array[float] = [-0.6, 4.3]
const LEVEL_COUNT: int = 3
## Une pièce ne compte dans un niveau que si elle y monte d'au moins autant (m) : la boîte d'une
## pièce du rez-de-chaussée dépasse un peu dans le plancher de l'étage, sans en faire partie.
const LEVEL_MIN_OVERLAP: float = 0.5

@export var size: Vector3 = Vector3.ONE
## La couleur de la lumière d'ambiance (comme celle d'un environnement : en sRGB).
@export var color: Color = Color(0.62, 0.5, 0.38)
@export var energy: float = 0.4

static var _rebuild_pending: bool = false
## Les boîtes des pièces dessinées en dernier (pour savoir, côté processeur, si un point est dedans).
static var _boxes: Array[AABB] = []


func _enter_tree() -> void:
	add_to_group(GROUP)
	_schedule_rebuild(get_tree())


func _exit_tree() -> void:
	_schedule_rebuild(get_tree())


## La boîte de la pièce, dans le monde.
func get_box() -> AABB:
	var center := global_position if is_inside_tree() else position
	return AABB(center - size * 0.5, size)


## Redessine l'image des pièces une seule fois, à la fin de l'image (le manoir en ajoute 37 d'un coup).
static func _schedule_rebuild(tree: SceneTree) -> void:
	if tree == null or _rebuild_pending:
		return
	_rebuild_pending = true
	(func() -> void:
		_rebuild_pending = false
		if is_instance_valid(tree):
			apply(tree)
	).call_deferred()


## Dessine les pièces présentes dans l'arbre et les donne aux shaders.
static func apply(tree: SceneTree) -> void:
	var zones: Array[AmbientZone] = []
	for node: Node in tree.get_nodes_in_group(GROUP):
		if node is AmbientZone and node.is_inside_tree():
			zones.append(node as AmbientZone)
	var baked := bake(zones)
	_boxes.clear()
	for zone: AmbientZone in zones:
		_boxes.append(zone.get_box())
	RenderingServer.global_shader_parameter_set(GRID_PARAMETER, baked["grid"])
	RenderingServer.global_shader_parameter_set(LEVELS_PARAMETER, baked["levels"])
	if baked["texture"] != null:
		RenderingServer.global_shader_parameter_set(TEXTURE_PARAMETER, baked["texture"])


## Vrai si ce point est dans une pièce (comme le voit le cel-shading).
static func contains(point: Vector3) -> bool:
	for box: AABB in _boxes:
		if box.has_point(point):
			return true
	return false


## L'image des pièces (une couche par niveau, aussi rendue à part dans « images ») et ses repères.
## Sans pièce : une grille vide (taille de case 0), que le shader comprend comme « partout dehors ».
static func bake(zones: Array[AmbientZone]) -> Dictionary:
	if zones.is_empty():
		return {"texture": null, "images": [] as Array[Image], "grid": Vector4.ZERO, "levels": Vector4.ZERO}
	var bounds := zones[0].get_box()
	for zone: AmbientZone in zones:
		bounds = bounds.merge(zone.get_box())
	# Une case de marge tout autour : le bord de l'image est toujours « dehors ».
	var origin := Vector2(floorf(bounds.position.x / CELL_SIZE) - 1.0, floorf(bounds.position.z / CELL_SIZE) - 1.0) * CELL_SIZE
	var width := int(ceilf((bounds.end.x - origin.x) / CELL_SIZE)) + 1
	var depth := int(ceilf((bounds.end.z - origin.y) / CELL_SIZE)) + 1
	var images: Array[Image] = []
	for level: int in LEVEL_COUNT:
		images.append(Image.create_empty(width, depth, false, Image.FORMAT_RGBAH))
	for zone: AmbientZone in zones:
		var box := zone.get_box()
		# Couleur en valeurs linéaires (comme le moteur pour l'ambiance d'un environnement), déjà
		# multipliée par la force ; alpha 1 = dedans.
		var linear := zone.color.srgb_to_linear() * zone.energy
		var fill := Color(linear.r, linear.g, linear.b, 1.0)
		var x0 := int(roundf((box.position.x - origin.x) / CELL_SIZE))
		var z0 := int(roundf((box.position.z - origin.y) / CELL_SIZE))
		var x1 := int(roundf((box.end.x - origin.x) / CELL_SIZE))
		var z1 := int(roundf((box.end.z - origin.y) / CELL_SIZE))
		var cells := Rect2i(x0, z0, x1 - x0, z1 - z0)
		for level: int in LEVEL_COUNT:
			if _overlaps_level(box, level):
				images[level].fill_rect(cells, fill)
	var texture := Texture2DArray.new()
	texture.create_from_images(images)
	return {
		"texture": texture,
		"images": images,
		"grid": Vector4(origin.x, origin.y, CELL_SIZE, 0.0),
		"levels": Vector4(LEVEL_TOPS[0], LEVEL_TOPS[1], bounds.position.y, bounds.end.y),
	}


## Le niveau (0 cave, 1 rez-de-chaussée, 2 étage) où tombe une hauteur.
static func level_at(y: float) -> int:
	if y < LEVEL_TOPS[0]:
		return 0
	return 1 if y < LEVEL_TOPS[1] else 2


static func _overlaps_level(box: AABB, level: int) -> bool:
	var low := -INF if level == 0 else LEVEL_TOPS[level - 1]
	var high := INF if level == LEVEL_COUNT - 1 else LEVEL_TOPS[level]
	return minf(box.end.y, high) - maxf(box.position.y, low) >= LEVEL_MIN_OVERLAP
