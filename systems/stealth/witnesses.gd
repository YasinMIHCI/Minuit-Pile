class_name Witnesses
## Qui voit le joueur ? Un personnage voit ce qui est devant lui (cône de 120°), à moins
## de 10 mètres, sans mur ni porte fermée entre ses yeux et ce qu'il regarde.
## Pas de jauge de suspicion : on est vu ou on ne l'est pas.

const SIGHT_RANGE: float = 10.0
## Moitié de l'angle du cône de vue.
const SIGHT_HALF_ANGLE_DEGREES: float = 60.0
const EYE_HEIGHT: float = 1.6
## Ce qui arrête le regard : couches 1 « monde » et 6 « portes ».
const BLOCKING_MASK: int = 1 | 32


## Vrai si ce personnage voit le point target (en général la tête du joueur).
static func can_see(npc: Npc, target: Vector3) -> bool:
	# Un mort, ou quelqu'un qui n'est pas au manoir, ne voit rien.
	if npc.is_lying() or npc.is_away():
		return false
	var eye := npc.global_position + Vector3.UP * EYE_HEIGHT
	var to_target := target - eye
	if to_target.length() > SIGHT_RANGE:
		return false
	var flat := Vector3(to_target.x, 0.0, to_target.z)
	var forward := -npc.global_basis.z
	forward.y = 0.0
	if flat.length() > 0.3 and forward.length() > 0.01:
		if rad_to_deg(forward.angle_to(flat)) > SIGHT_HALF_ANGLE_DEGREES:
			return false
	var query := PhysicsRayQueryParameters3D.create(eye, target, BLOCKING_MASK)
	return npc.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Les personnages qui voient ce point. filter (facultatif) : Callable(npc) -> bool.
static func who_sees(tree: SceneTree, target: Vector3, filter: Callable = Callable()) -> Array[Npc]:
	var result: Array[Npc] = []
	for npc: Npc in Npc.get_all(tree).values():
		if filter.is_valid() and not filter.call(npc):
			continue
		if can_see(npc, target):
			result.append(npc)
	return result


## Les personnages qui voient le joueur en ce moment (vide s'il n'y a pas de joueur).
static func who_sees_player(tree: SceneTree, filter: Callable = Callable()) -> Array[Npc]:
	var player := tree.get_first_node_in_group(Player.GROUP) as Player
	if player == null:
		return []
	return who_sees(tree, player.get_eye_position(), filter)


## Le joueur est pris sur le fait : le premier témoin est nommé à l'écran, puis la boucle
## se termine (couverture grillée).
static func blow_cover(tree: SceneTree, witness: Npc) -> void:
	var player := tree.get_first_node_in_group(Player.GROUP) as Player
	if player != null and witness != null:
		player.show_message(TranslationServer.translate(&"CAUGHT_BY") % CharacterLibrary.get_display_name(witness.get_character_id()))
	Loop.end_loop(LoopManager.EndReason.COVER_BLOWN)
