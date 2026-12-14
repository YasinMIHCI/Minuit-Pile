class_name PrivateZone
extends Area3D
## Une pièce où le détective n'a rien à faire (le bureau du maître, les cuisines…).
## Si un domestique, ou l'un des « owners » de la pièce, l'y voit un court instant, il le
## raccompagne poliment au salon : on y est ramené et on perd un peu de temps.
## Pas de jauge de suspicion. (Être pris sur le fait pour quelque chose de grave, comme
## fouiller ou voler, c'est autre chose : la couverture est grillée.)
## La zone est une Area3D qui détecte le joueur (couche 2) : sa forme couvre la pièce.

## Émis quand le joueur est raccompagné.
signal escorted(guard: Npc)

const GROUP: StringName = &"private_zones"
## Couche physique 2 « joueur » (valeur du bit : 2).
const PLAYER_LAYER: int = 2

@export var zone_id: StringName = &""
## Les personnages, en plus des domestiques, qui ne veulent pas du détective ici.
@export var owners: Array[StringName] = []
## Où le détective est raccompagné.
@export var escort_spot: StringName = &"salon.centre"
## Le message affiché (« %s te raccompagne poliment au salon. ») : il doit dire où l'on est ramené.
@export var escort_message_key: String = "ESCORTED_BY"
## Le temps perdu, en minutes de jeu.
@export var escort_minutes: int = 10
## Combien de temps (en secondes) il faut être vu avant d'être raccompagné.
@export var notice_seconds: float = 0.75

var _seen_time: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	collision_layer = 0
	collision_mask = PLAYER_LAYER
	monitoring = true
	monitorable = false


func _physics_process(delta: float) -> void:
	var player := get_player_inside()
	var normal_speed := Clock.running and Clock.get_effective_scale() <= 1.01 and not Loop.is_ending
	if player == null or not normal_speed or player.state != Player.State.FREE:
		_seen_time = 0.0
		return
	var guards := get_guards_seeing_player()
	if guards.is_empty():
		_seen_time = maxf(_seen_time - delta, 0.0)
		return
	_seen_time += delta
	if _seen_time >= notice_seconds:
		escort(player, guards[0])


## Le joueur s'il est dans la zone, sinon null.
func get_player_inside() -> Player:
	for body: Node3D in get_overlapping_bodies():
		if body is Player:
			return body as Player
	return null


## Vrai si ce personnage raccompagne le détective (domestique ou propriétaire des lieux).
func is_guard(npc: Npc) -> bool:
	return npc.character != null and (npc.character.is_staff or owners.has(npc.get_character_id()))


## Les gardiens qui voient le joueur en ce moment.
func get_guards_seeing_player() -> Array[Npc]:
	return Witnesses.who_sees_player(get_tree(), is_guard)


## Raccompagne le détective au salon : il y est ramené et perd un peu de temps.
func escort(player: Player, guard: Npc) -> void:
	_seen_time = 0.0
	var spot := Spot.find_in_tree(get_tree(), escort_spot)
	if spot != null:
		player.teleport_to(spot.global_transform)
	Clock.set_minute(mini(Clock.minute + escort_minutes, GameClock.END_MINUTE - 1))
	player.show_message(tr(escort_message_key) % CharacterLibrary.get_display_name(guard.get_character_id()))
	escorted.emit(guard)
