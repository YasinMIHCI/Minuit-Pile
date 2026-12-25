class_name Openable
extends Interactable
## Un tiroir ou une porte de meuble qu'on ouvre et qu'on referme (« E : Ouvrir », « E : Fermer »).
## Créé par OpenableFurniture, une zone par partie mobile. L'état est un drapeau de WorldState : tout
## se referme donc tout seul au retour à 9h00. Ouvrir n'est pas suspect ; lire ou prendre ce qu'il y
## a dedans peut l'être (Readable.suspicious, Pickup).

## La zone dépasse un peu du meuble, pour que le rayon du joueur la touche avant la collision.
const REACH: float = 0.012

## La description de la partie (FurnitureParts).
var part: Dictionary = {}
## Le drapeau levé quand la partie est ouverte.
var flag: StringName = &""
## 0 : fermée ; 1 : grande ouverte.
var amount: float = 0.0

var _leaf: CollisionShape3D
var _leaf_center: Vector3


## front : le devant (en Z) de la collision du meuble. with_hole : viser l'intérieur d'un placard
## ouvert permet aussi de le refermer (inutile si on y trouve quelque chose à lire ou à prendre).
func setup(new_part: Dictionary, new_flag: StringName, front: float, with_hole: bool) -> void:
	part = new_part
	flag = new_flag
	action_key = "ACTION_OPEN"
	var panel := FurnitureParts.panel_box(part)
	var first := (panel.position.z if bool(part.get("recessed", false)) else minf(panel.position.z, front)) - REACH
	var box := AABB(Vector3(panel.position.x, panel.position.y, first), Vector3(panel.size.x, panel.size.y, panel.end.z - first))
	_leaf = _add_shape(box.size)
	_leaf_center = box.get_center() - FurnitureParts.origin_of(part)
	if with_hole:
		_add_shape(Vector3(box.size.x, box.size.y, 0.02)).position = Vector3(box.get_center().x, box.get_center().y, front - 0.01)
	place(0.0)


func is_open() -> bool:
	return WorldState.is_flag_set(flag)


## Place la zone de la partie (l'animation est faite par OpenableFurniture).
func place(new_amount: float) -> void:
	amount = new_amount
	var at := FurnitureParts.place_of(part, amount)
	_leaf.transform = Transform3D(at.basis, at * _leaf_center)


func _add_shape(size: Vector3) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	add_child(shape)
	return shape
