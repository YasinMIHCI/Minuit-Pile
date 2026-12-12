@tool
class_name WorldEvent
extends Resource
## Un événement du monde : « à 10h30, le majordome sert le thé à l'invitée dans le salon ».
## Il se déclenche à une heure, ou quand un drapeau est posé (ou les deux : le plus tard des deux).
## Il a lieu si ses conditions sont remplies et si ses participants sont là.
## Le meurtre de minuit est un événement comme les autres.

@export var event_id: StringName = &""
## Minute de déclenchement (0 = 9h00), ou -1 pour aucune heure.
@export_range(-1, 915) var trigger_minute: int = -1
## Drapeau déclencheur : l'événement part quand il est posé.
@export var trigger_flag: StringName = &""
## Drapeaux qui doivent être levés (sinon l'événement est annulé).
@export var required_flags: Array[StringName] = []
## Drapeaux qui doivent être baissés (sinon l'événement est annulé).
@export var forbidden_flags: Array[StringName] = []
@export var participants: Array[EventParticipant] = []
## Combien de minutes on attend un participant en retard avant d'annuler.
@export_range(0, 900) var max_delay_minutes: int = 15
@export var effects: Array[EventEffect] = []

## Ce qu'il faut faire de l'événement à une minute donnée.
enum Decision {
	NONE,  ## Pas encore déclenché, ou déjà joué.
	WAIT,  ## Reporté : un participant manque, on réessaie à la minute suivante.
	FIRE,  ## Il a lieu.
	CANCEL,  ## Il est annulé.
}


## Minute où l'événement se déclenche, ou -1 s'il n'est pas (encore) déclenché.
func get_trigger_minute(flags: FlagSet) -> int:
	var result := trigger_minute
	if trigger_flag != &"":
		if not flags.is_flag_set(trigger_flag):
			return -1
		result = maxi(result, flags.get_flag_minute(trigger_flag))
	return result


func conditions_met(flags: FlagSet, minute: int) -> bool:
	for flag: StringName in required_flags:
		if not flags.is_flag_set_at(flag, minute):
			return false
	for flag: StringName in forbidden_flags:
		if flags.is_flag_set_at(flag, minute):
			return false
	return true


## La règle de l'événement, la même en jeu et dans l'outil de chronologie.
## presence : Callable(character_id: StringName, spot_query: String, minute: int) -> bool.
func decide(flags: FlagSet, minute: int, presence: Callable) -> Decision:
	if flags.has_flag(get_done_flag()) or flags.has_flag(get_cancelled_flag()):
		return Decision.NONE
	var trigger := get_trigger_minute(flags)
	if trigger < 0 or trigger > minute:
		return Decision.NONE
	if not conditions_met(flags, minute):
		return Decision.CANCEL
	var waiting := false
	for participant: EventParticipant in participants:
		if participant == null:
			continue
		if presence.call(participant.character_id, participant.spot_query, minute):
			continue
		if participant.if_absent == EventParticipant.IfAbsent.CANCEL:
			return Decision.CANCEL
		waiting = true
	if waiting:
		# Reporté, sauf si le délai est dépassé.
		return Decision.CANCEL if minute >= trigger + max_delay_minutes else Decision.WAIT
	return Decision.FIRE


## Le drapeau posé quand l'événement a eu lieu.
func get_done_flag() -> StringName:
	return StringName("event.%s.done" % event_id)


## Le drapeau posé quand l'événement a été annulé.
func get_cancelled_flag() -> StringName:
	return StringName("event.%s.cancelled" % event_id)
