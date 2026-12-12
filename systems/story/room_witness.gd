class_name RoomWitness
extends Node
## Le détective apprend un souvenir en voyant quelque chose dans une pièce : le corps de
## Simone dans la chambre noire, la journaliste qui cache le dossier au vestiaire du hall.
## Condition : le drapeau flag est levé, le joueur est dans la pièce room, et (si
## max_delay_minutes >= 0) il y arrive au plus tard max_delay_minutes après le drapeau.
## Conditions en plus, facultatives : connaître un souvenir (required_memory), et qu'aucun
## drapeau de forbidden_flags ne soit levé. Exemple : le corps de Simone apprend « Victor savait
## déjà » si on lui avait parlé du dossier dans une autre boucle, mais pas dans celle-ci.
## Rien n'est retenu entre deux boucles : le drapeau et l'heure suffisent.

## La pièce où il faut être (« chambre_noire »), d'après le plan du manoir.
@export var room: String = ""
@export var flag: StringName = &""
@export var memory_id: StringName = &""
## Combien de minutes de jeu la scène reste visible après le drapeau (-1 : toujours).
@export_range(-1, 900) var max_delay_minutes: int = -1
## Si ce n'est pas vide, le joueur doit connaître ce souvenir.
@export var required_memory: StringName = &""
## La scène ne compte pas si un de ces drapeaux est levé.
@export var forbidden_flags: Array[StringName] = []


func _physics_process(_delta: float) -> void:
	if can_see_now() and not Memory.knows(memory_id):
		Memory.learn(memory_id)


## Vrai si la scène est visible en ce moment (sans regarder où est le joueur).
func is_visible_now() -> bool:
	if Loop.is_ending or flag == &"" or not WorldState.is_flag_set(flag):
		return false
	if max_delay_minutes >= 0 and Clock.minute > WorldState.get_flag_minute(flag) + max_delay_minutes:
		return false
	if required_memory != &"" and not Memory.knows(required_memory):
		return false
	for forbidden: StringName in forbidden_flags:
		if WorldState.is_flag_set(forbidden):
			return false
	return true


## Vrai si la scène est visible et que le joueur est dans la pièce.
func can_see_now() -> bool:
	if not is_visible_now():
		return false
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	return player != null and ManorPlan.room_at(player.global_position) == room
