class_name Pickup
extends Node
## « Prendre » : à placer sous un Interactable. L'objet va dans la poche (drapeau
## « pocket.<objet> ») et disparaît du décor ; il revient à sa place à la boucle suivante.
## Prendre sous les yeux de quelqu'un un objet qui appartient à un personnage, c'est un vol :
## la couverture est grillée et la boucle se termine.

enum Result { TAKEN, ALREADY_TAKEN, POCKET_FULL, CAUGHT }

@export var item_id: StringName = &""
## Le décor à cacher quand l'objet est dans la poche (souvent la racine de l'objet).
@export var visual: Node3D
## Vrai : on prend l'objet avec la deuxième action (F), la première servant à le lire.
@export var use_alt_action: bool = false
## Vrai : l'objet qui disparaît ne désactive pas la zone (elle sert encore à autre chose).
@export var keep_interactable: bool = false

var _interactable: Interactable


func _ready() -> void:
	_interactable = get_parent() as Interactable
	if _interactable == null:
		push_error("Pickup doit être l'enfant d'un Interactable : %s" % get_path())
		return
	if use_alt_action:
		_interactable.alt_interacted.connect(func(_owner: Node) -> void: take())
	else:
		_interactable.interacted.connect(func(_owner: Node) -> void: take())
	WorldState.flag_changed.connect(_on_flag_changed)
	WorldState.flags_reset.connect(_refresh)
	_refresh()


## Essaie de prendre l'objet.
func take() -> Result:
	if Pocket.has_item(item_id):
		return Result.ALREADY_TAKEN
	if Pocket.is_full():
		var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
		if player != null:
			player.show_message(tr("POCKET_FULL"))
		return Result.POCKET_FULL
	var def := ItemLibrary.get_def(item_id)
	if def != null and def.owner_id != &"":
		var witnesses := Witnesses.who_sees_player(get_tree())
		if not witnesses.is_empty():
			Witnesses.blow_cover(get_tree(), witnesses[0])
			return Result.CAUGHT
	PickupFlight.play(visual, get_viewport().get_camera_3d())
	Pocket.add_item(item_id)
	Sfx.play_at(self, &"pickup", Sfx.position_of(self), -8.0)
	Gamepad.rumble(0.15, 0.25, 0.08)
	return Result.TAKEN


func _on_flag_changed(flag: StringName, _value: Variant) -> void:
	if flag == Pocket.get_flag(item_id):
		_refresh()


func _refresh() -> void:
	var taken := Pocket.has_item(item_id)
	if visual != null:
		visual.visible = not taken
	if _interactable != null and not keep_interactable:
		_interactable.enabled = not taken
