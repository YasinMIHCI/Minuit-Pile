class_name Spot
extends Marker3D
## Point de passage nommé, par exemple « salon.fauteuil_2 ».
## Les emplois du temps visent des spots, jamais des coordonnées : on peut déplacer un meuble
## sans rien casser. La flèche -Z du marqueur indique la direction du regard.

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


## Vrai si le spot correspond à la recherche : identifiant exact, ou pièce (« salon »).
static func matches(spot_id: StringName, query: String) -> bool:
	var id := String(spot_id)
	return not query.is_empty() and (id == query or id.begins_with(query + "."))


## La pièce d'un spot : « salon » pour « salon.fauteuil_2 ».
static func get_room(spot_id: StringName) -> String:
	return String(spot_id).get_slice(".", 0)


## Tous les spots de la scène, rangés par identifiant.
static func get_all(tree: SceneTree) -> Dictionary[StringName, Spot]:
	var result: Dictionary[StringName, Spot] = {}
	for node: Node in tree.get_nodes_in_group(GROUP):
		var spot := node as Spot
		if spot != null:
			result[spot.spot_id] = spot
	return result
