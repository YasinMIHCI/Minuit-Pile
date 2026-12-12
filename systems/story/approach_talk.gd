class_name ApproachTalk
extends Node
## Un personnage vient parler au détective quand celui-ci s'approche (le photographe à la
## grille, par exemple). Une seule fois par boucle : le drapeau done_flag le retient.
## Conditions : l'heure (from_minute à to_minute), des drapeaux, et le joueur libre et proche.

@export var character_id: StringName = &""
## Repère du fichier .dialogue du personnage où commencer.
@export var cue: String = "start"
@export var radius: float = 4.0
@export_range(0, 915) var from_minute: int = 0
@export_range(0, 915) var to_minute: int = 915
@export var required_flags: Array[StringName] = []
@export var forbidden_flags: Array[StringName] = []
## Drapeau posé quand la conversation a eu lieu (une fois par boucle).
@export var done_flag: StringName = &""


func _physics_process(_delta: float) -> void:
	if not can_trigger():
		return
	var npc: Npc = Npc.get_all(get_tree()).get(character_id)
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	if npc == null or player == null or npc.is_lying():
		return
	if player.global_position.distance_to(npc.global_position) > radius:
		return
	WorldState.set_flag(done_flag, true, Clock.minute)
	player.talk(npc, cue)


## Vrai si l'heure et les drapeaux permettent la conversation (sans regarder les distances).
func can_trigger() -> bool:
	if Loop.is_ending or not Clock.running or Clock.is_waiting():
		return false
	if Clock.minute < from_minute or Clock.minute > to_minute:
		return false
	if done_flag != &"" and WorldState.is_flag_set(done_flag):
		return false
	for flag: StringName in required_flags:
		if not WorldState.is_flag_set(flag):
			return false
	for flag: StringName in forbidden_flags:
		if WorldState.is_flag_set(flag):
			return false
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	return player != null and player.state == Player.State.FREE
