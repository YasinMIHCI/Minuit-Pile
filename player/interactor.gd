class_name Interactor
extends RayCast3D
## Le « regard » du joueur : un rayon partant de la caméra qui trouve l'objet interactif visé.
## Il touche les couches 1 « monde » et 6 « portes » (les murs et les portes fermées bloquent
## la vue) et 3 « interaction ».

## Émis quand l'objet visé change (null quand on ne vise plus rien).
signal target_changed(target: Interactable)

## Objet interactif visé, ou null.
var target: Interactable = null
## Désactivé, le rayon ne vise plus rien (pendant un examen, assis...).
var active: bool = true

## Objets indisponibles que le rayon peut traverser (une porte de secrétaire fermée devant
## le document qu'elle cache, par exemple). Les murs, eux, arrêtent toujours le rayon.
const MAX_PASS_THROUGH: int = 3


func _physics_process(_delta: float) -> void:
	refresh_target()


## Recalcule l'objet visé à partir du dernier résultat du rayon.
func refresh_target() -> void:
	var found: Interactable = null
	if active and is_colliding():
		var collider := get_collider() as Interactable
		var skipped: Array[Interactable] = []
		while collider != null and not collider.is_available() and skipped.size() < MAX_PASS_THROUGH:
			# Un objet indisponible ne doit pas cacher celui qui est juste derrière.
			skipped.append(collider)
			add_exception(collider)
			force_raycast_update()
			collider = get_collider() as Interactable if is_colliding() else null
		for item: Interactable in skipped:
			remove_exception(item)
		if collider != null and collider.is_available():
			found = collider
	if found != target:
		target = found
		target_changed.emit(target)


## Agit sur l'objet visé. Renvoie false si rien n'est visé.
func try_interact(interactor_owner: Node) -> bool:
	if target == null or not target.is_available():
		return false
	target.interact(interactor_owner)
	return true


## Fait la deuxième action de l'objet visé (touche F). Renvoie false s'il n'y en a pas.
func try_alt_interact(interactor_owner: Node) -> bool:
	if target == null or not target.is_available() or target.alt_action_key.is_empty():
		return false
	target.alt_interact(interactor_owner)
	return true
