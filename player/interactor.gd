class_name Interactor
extends RayCast3D
## Le « regard » du joueur : un rayon partant de la caméra qui trouve l'objet interactif visé.
## Il ne touche que les couches 1 « monde » (les murs bloquent la vue) et 3 « interaction ».

## Émis quand l'objet visé change (null quand on ne vise plus rien).
signal target_changed(target: Interactable)

## Objet interactif visé, ou null.
var target: Interactable = null
## Désactivé, le rayon ne vise plus rien (pendant un examen, assis...).
var active: bool = true


func _physics_process(_delta: float) -> void:
	refresh_target()


## Recalcule l'objet visé à partir du dernier résultat du rayon.
func refresh_target() -> void:
	var found: Interactable = null
	if active and is_colliding():
		var collider := get_collider() as Interactable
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
