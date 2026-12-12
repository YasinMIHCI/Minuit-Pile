class_name DialogueContext
extends RefCounted
## Petites fonctions utilisables dans les fichiers .dialogue, en plus des singletons :
##   if knows("test_invitation")      → le joueur connaît ce souvenir
##   do learn("key_on_mantel")        → apprendre un souvenir
##   if flag("salon_glass_spilled")   → un drapeau de la boucle est levé
##   do set_flag("butler_warned")     → poser un drapeau (à la minute actuelle)
##   if before("10:30")               → il est plus tôt que 10h30
##   if has_item("speech_draft")      → l'objet est dans la poche
##   if alone()                       → personne d'autre ne voit la conversation
##   if loop() >= 2                   → numéro de la boucle en cours
##   do end_loop("beacon_broken")     → finir la boucle (une raison de LoopManager.EndReason)
##   do ending("minuit_pile")         → une fin de la partie
## Le personnage à qui l'on parle est dans npc_id.

## Le personnage à qui le joueur parle (vide pour une conversation sans personnage).
var npc_id: StringName = &""


func _init(talking_to: StringName = &"") -> void:
	npc_id = talking_to


func knows(memory_id: String) -> bool:
	return Memory.knows(StringName(memory_id))


func learn(memory_id: String) -> void:
	Memory.learn(StringName(memory_id))


func flag(flag_name: String) -> bool:
	return WorldState.is_flag_set(StringName(flag_name))


func set_flag(flag_name: String, value: Variant = true) -> void:
	WorldState.set_flag(StringName(flag_name), value)


## Vrai s'il est plus tôt que cette heure (« 14:30 »).
func before(time_text: String) -> bool:
	var target := GameClock.parse_time(time_text)
	return target >= 0 and Clock.minute < target


## Vrai si cette heure est passée.
func after(time_text: String) -> bool:
	var target := GameClock.parse_time(time_text)
	return target >= 0 and Clock.minute >= target


## Vrai si l'objet est dans la poche.
func has_item(item_id: String) -> bool:
	return Pocket.has_item(StringName(item_id))


## Vrai si personne d'autre que le personnage à qui l'on parle ne voit le joueur.
func alone() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return true
	for witness: Npc in Witnesses.who_sees_player(tree):
		if witness.character != null and witness.character.character_id != npc_id:
			return false
	return true


## Le numéro de la boucle en cours (1 = la première).
func loop() -> int:
	return Loop.loop_number


## Termine la boucle. reason : un nom de LoopManager.EndReason (« BEACON_BROKEN »...).
func end_loop(reason: String) -> void:
	var value: Variant = LoopManager.EndReason.get(reason.to_upper())
	Loop.end_loop(int(value) if value != null else LoopManager.EndReason.MANUAL)


## Une fin de la partie (« minuit_pile »...).
func ending(ending_id: String) -> void:
	Loop.show_ending(StringName(ending_id))
