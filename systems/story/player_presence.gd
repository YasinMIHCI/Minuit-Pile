class_name PlayerPresence
extends Node
## Lève un drapeau quand le joueur se tient près d'un spot pendant un moment de la soirée
## (par exemple : au pied de l'estrade pendant les douze coups, pour la fin « Le Sacrifice »).
## Le drapeau vit dans WorldState : il disparaît au retour à 9h, comme tout le reste.

## Le spot à surveiller (« salle_de_bal.pied_estrade_2 »).
@export var spot_id: StringName = &""
## Distance (en mètres) jusqu'à laquelle le joueur est « près » du spot.
@export var radius: float = 2.0
@export_range(0, 915) var from_minute: int = 0
@export_range(0, 915) var to_minute: int = 915
## Le drapeau levé.
@export var flag: StringName = &""

var _spot: Spot


func _physics_process(_delta: float) -> void:
	if flag == &"" or WorldState.is_flag_set(flag):
		return
	if Clock.minute < from_minute or Clock.minute > to_minute:
		return
	if _spot == null:
		_spot = Spot.find_in_tree(get_tree(), String(spot_id))
		if _spot == null:
			return
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	if player == null:
		return
	if is_near(player.global_position, _spot.global_position, radius):
		WorldState.set_flag(flag, true, Clock.minute)


## Vrai si la position est à moins de « distance » du spot (à plat, sans compter la hauteur).
static func is_near(position: Vector3, spot_position: Vector3, distance: float) -> bool:
	return Vector2(position.x, position.z).distance_to(Vector2(spot_position.x, spot_position.z)) <= distance
