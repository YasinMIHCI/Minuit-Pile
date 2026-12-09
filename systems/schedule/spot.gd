class_name Spot
extends Marker3D
## Point de passage nommé, par exemple « salon.fauteuil_2 ».
## Les emplois du temps viseront des spots, jamais des coordonnées (étape 2.1).
## Pour l'instant ils servent à la commande de debug « tp ».
## La flèche -Z du marqueur indique la direction du regard.

const GROUP: StringName = &"spots"

## Identifiant unique : « pièce.endroit ».
@export var spot_id: StringName = &""


func _enter_tree() -> void:
	add_to_group(GROUP)


## Cherche un spot par son identifiant exact, sinon le premier spot de la pièce
## (« salon » trouve « salon.centre »). Renvoie null si rien ne correspond.
static func find_in_tree(tree: SceneTree, query: String) -> Spot:
	var room_match: Spot = null
	for node: Node in tree.get_nodes_in_group(GROUP):
		var spot := node as Spot
		if spot == null:
			continue
		var id := String(spot.spot_id)
		if id == query:
			return spot
		if room_match == null and id.begins_with(query + "."):
			room_match = spot
	return room_match


## Tous les identifiants de spots présents dans la scène.
static func get_all_ids(tree: SceneTree) -> PackedStringArray:
	var ids := PackedStringArray()
	for node: Node in tree.get_nodes_in_group(GROUP):
		var spot := node as Spot
		if spot != null:
			ids.append(String(spot.spot_id))
	return ids
