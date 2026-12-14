class_name NpcSeat
extends Marker3D
## Une place assise : chaise, fauteuil, banc, canapé, tabouret de piano…
## Posé au milieu de l'assise, à sa hauteur. Un personnage arrivé sur un spot qui a une place
## assise tout près s'assoit (CharacterAnimator) ; sans place, il reste debout.

const GROUP: StringName = &"npc_seats"
## Distance (horizontale) maximale entre un spot et la place où l'on s'assoit.
const NEAR_DISTANCE: float = 0.75
## Écart de hauteur toléré (pour ne pas prendre la chaise de l'étage du dessous).
const NEAR_HEIGHT: float = 0.9


func _enter_tree() -> void:
	add_to_group(GROUP)


## La place assise la plus proche d'un point, ou null s'il n'y en a pas assez près.
static func find_near(tree: SceneTree, point: Vector3) -> NpcSeat:
	var best: NpcSeat = null
	var best_distance := NEAR_DISTANCE
	for node: Node in tree.get_nodes_in_group(GROUP):
		var seat := node as NpcSeat
		if seat == null or not seat.is_inside_tree():
			continue
		var position := seat.global_position
		if absf(position.y - point.y) > NEAR_HEIGHT:
			continue
		var distance := Vector2(position.x - point.x, position.z - point.z).length()
		if distance < best_distance:
			best = seat
			best_distance = distance
	return best
