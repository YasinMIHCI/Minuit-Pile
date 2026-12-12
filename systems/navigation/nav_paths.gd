class_name NavPaths
extends RefCounted
## Chemins sur la carte de navigation du monde (celle que la NavigationRegion3D du manoir remplit).
## Tant que la carte n'est pas prête, on renvoie un chemin vide : l'appelant va alors en ligne droite.


## Vrai si la carte de navigation de ce monde est prête à répondre.
static func is_ready(world: World3D) -> bool:
	return world != null and NavigationServer3D.map_get_iteration_id(world.navigation_map) > 0


## Le chemin entre deux points, ou un tableau vide si la carte n'est pas prête.
static func find_path(world: World3D, from: Vector3, to: Vector3) -> PackedVector3Array:
	if not is_ready(world):
		return PackedVector3Array()
	return NavigationServer3D.map_get_path(world.navigation_map, from, to, true)


## Longueur d'un chemin, en mètres.
static func get_length(path: PackedVector3Array) -> float:
	var length := 0.0
	for i: int in range(1, path.size()):
		length += path[i - 1].distance_to(path[i])
	return length
