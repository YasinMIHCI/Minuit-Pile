class_name Door
extends Node3D
## Une porte qu'on ouvre et ferme (E), et qu'on verrouille avec la bonne clé en poche (F).
## Son état est dans les drapeaux : « door.<id>.open » et « door.<id>.locked » (sans drapeau,
## c'est l'état de départ). Tout revient donc comme au début à chaque boucle.
##
## Fermée, elle arrête le joueur et étouffe les voix (couche physique 6 « portes »).
## Les personnages ne sont pas arrêtés : la porte s'ouvre toute seule devant eux (les gens de
## la maison ont leurs clés). Une porte secrète ne s'ouvre pas pour eux.
##
## Bruitages (Sfx) : elle grince ou claque quand elle s'ouvre et se ferme (pour un personnage
## aussi), la poignée résiste si elle est verrouillée, la serrure claque quand on tourne la clé.
##
## Enfermer : verrouiller la porte quand un personnage est dans la pièce (inside_room)
## l'y retient (drapeau « npc.<id>.locked_in ») jusqu'à ce qu'on la rouvre.
## Le planificateur le fait alors attendre au spot inside_spot.

signal state_changed

const GROUP: StringName = &"doors"
## Couche physique 6 « portes » (valeur du bit : 32).
const DOOR_LAYER: int = 32
const OPEN_ANGLE_DEGREES: float = 100.0
const SWING_SPEED: float = 5.0
## Un personnage plus près que ça ouvre la porte en passant.
const NPC_OPEN_DISTANCE: float = 1.6
## Écart de hauteur au-delà duquel un personnage est à un autre étage (le palier est à 4,5 m).
const NPC_OPEN_HEIGHT: float = 1.5
## En dessous de cet angle (radians), la porte est fermée (pour les bruitages).
const CLOSED_ANGLE: float = 0.02
const SOUND_VOLUME_DB: float = -6.0

@export var door_id: StringName = &""
@export var starts_open: bool = false
@export var starts_locked: bool = false
## L'objet de la poche qui verrouille et déverrouille la porte (vide : pas de serrure).
@export var key_item: StringName = &""
## La pièce de l'autre côté (« bureau ») : y verrouiller quelqu'un l'enferme.
@export var inside_room: String = ""
## Où attend un personnage enfermé (près de la porte, à l'intérieur).
@export var inside_spot: StringName = &""
## Faux pour un passage secret : les personnages ne l'ouvrent pas en passant.
@export var opens_for_npcs: bool = true
## Sens d'ouverture : 1 ou -1.
@export var swing_direction: float = 1.0
## Pour un passage secret : on ne peut viser la porte qu'une fois ce souvenir connu.
@export var required_memory: StringName = &""
## Pour un panneau secret : la matière du panneau, celle du mur où il se cache (vide : celle de la scène).
@export var panel_material: Material = null

var _angle: float = 0.0

@onready var _hinge: Node3D = $Hinge
@onready var _interactable: Interactable = $Hinge/Panel/Interactable


func _ready() -> void:
	add_to_group(GROUP)
	if required_memory != &"":
		_interactable.required_memory = required_memory
	var panel_mesh := get_node_or_null(^"Hinge/Panel/Mesh") as MeshInstance3D
	if panel_material != null and panel_mesh != null:
		panel_mesh.material_override = panel_material
	_interactable.interacted.connect(_on_interacted)
	_interactable.alt_interacted.connect(_on_alt_interacted)
	WorldState.flag_changed.connect(_on_flag_changed)
	WorldState.flags_reset.connect(_refresh)
	_refresh()
	_angle = _target_angle()
	_apply_angle()


func _physics_process(delta: float) -> void:
	_update_prompts()
	var target := _target_angle()
	if is_equal_approx(_angle, target):
		return
	var was_closed := _angle <= CLOSED_ANGLE
	_angle = move_toward(_angle, target, SWING_SPEED * delta)
	_apply_angle()
	if was_closed and _angle > CLOSED_ANGLE:
		play_sound(&"door_creak" if _is_secret() else &"door_open")
	elif not was_closed and _angle <= CLOSED_ANGLE:
		play_sound(&"door_creak" if _is_secret() else &"door_close")


# --- État ------------------------------------------------------------------------

func get_open_flag() -> StringName:
	return StringName("door.%s.open" % door_id)


func get_locked_flag() -> StringName:
	return StringName("door.%s.locked" % door_id)


func is_open() -> bool:
	var flag := get_open_flag()
	return FlagSet.is_truthy(WorldState.get_flag(flag)) if WorldState.has_flag(flag) else starts_open


func is_locked() -> bool:
	var flag := get_locked_flag()
	return FlagSet.is_truthy(WorldState.get_flag(flag)) if WorldState.has_flag(flag) else starts_locked


## Vrai si la porte est vraiment ouverte en ce moment (par le joueur ou par un personnage).
func is_swung_open() -> bool:
	return _angle > 0.3


# --- Actions -----------------------------------------------------------------------

## Ouvre ou ferme la porte. Sans effet si elle est verrouillée.
func toggle_open() -> bool:
	if is_locked():
		return false
	WorldState.set_flag(get_open_flag(), not is_open())
	return true


## Verrouille ou déverrouille la porte (il faut la clé en poche). Une porte ouverte se ferme d'abord.
func toggle_lock() -> bool:
	if not can_use_lock():
		return false
	if is_locked():
		WorldState.set_flag(get_locked_flag(), false)
		# Un drapeau positif, pour les emplois du temps (« si le joueur a ouvert la cave »).
		WorldState.set_flag(get_unlocked_flag(), true)
		_free_locked_in()
	else:
		if is_open():
			WorldState.set_flag(get_open_flag(), false)
		WorldState.set_flag(get_locked_flag(), true)
		WorldState.set_flag(get_unlocked_flag(), false)
		_lock_in_present_characters()
	return true


## Drapeau levé quand le joueur a déverrouillé la porte (« door.<id>.unlocked »).
func get_unlocked_flag() -> StringName:
	return StringName("door.%s.unlocked" % door_id)


## Vrai si le joueur peut verrouiller ou déverrouiller la porte (il a la clé).
func can_use_lock() -> bool:
	return key_item != &"" and Pocket.has_item(key_item)


# --- Interne -------------------------------------------------------------------------

## Joue un bruitage de la porte, à sa hauteur de poignée.
func play_sound(set_name: StringName) -> void:
	Sfx.play_at(self, set_name, global_position + Vector3.UP * 1.0, SOUND_VOLUME_DB)


func _is_secret() -> bool:
	return required_memory != &""


func _on_interacted(_interactor_owner: Node) -> void:
	if not toggle_open():
		play_sound(&"door_locked")


func _on_alt_interacted(_interactor_owner: Node) -> void:
	if toggle_lock():
		play_sound(&"lock")


## Enferme les personnages qui sont dans la pièce en ce moment.
func _lock_in_present_characters() -> void:
	if inside_room.is_empty():
		return
	for npc: Npc in Npc.get_all(get_tree()).values():
		if npc.is_in_room(inside_room):
			npc.lock_in(inside_spot)


## Libère les personnages enfermés derrière cette porte.
func _free_locked_in() -> void:
	for npc: Npc in Npc.get_all(get_tree()).values():
		var wait_spot := StringName(str(WorldState.get_flag(npc.character.get_locked_flag(), "")))
		if npc.is_locked_in() and wait_spot == inside_spot:
			npc.free_from_lock()


func _target_angle() -> float:
	if is_open():
		return deg_to_rad(OPEN_ANGLE_DEGREES)
	if opens_for_npcs and _npc_nearby():
		return deg_to_rad(OPEN_ANGLE_DEGREES)
	return 0.0


## Vrai si un personnage libre passe tout près, au même étage (un personnage enfermé n'ouvre pas ;
## un invité du salon n'ouvre pas la porte de la chambre juste au-dessus).
func _npc_nearby() -> bool:
	for node: Node in get_tree().get_nodes_in_group(Npc.GROUP):
		var npc := node as Npc
		if npc == null or npc.is_locked_in():
			continue
		if absf(npc.global_position.y - global_position.y) > NPC_OPEN_HEIGHT:
			continue
		if Vector2(npc.global_position.x - global_position.x, npc.global_position.z - global_position.z).length() < NPC_OPEN_DISTANCE:
			return true
	return false


func _apply_angle() -> void:
	_hinge.rotation.y = _angle * signf(swing_direction)


func _update_prompts() -> void:
	if is_locked():
		_interactable.action_key = "ACTION_LOCKED"
	else:
		_interactable.action_key = "ACTION_CLOSE" if is_open() else "ACTION_OPEN"
	if can_use_lock():
		_interactable.alt_action_key = "ACTION_UNLOCK" if is_locked() else "ACTION_LOCK"
	else:
		_interactable.alt_action_key = ""


func _on_flag_changed(flag: StringName, _value: Variant) -> void:
	if flag == get_open_flag() or flag == get_locked_flag():
		_refresh()


func _refresh() -> void:
	_update_prompts()
	state_changed.emit()
