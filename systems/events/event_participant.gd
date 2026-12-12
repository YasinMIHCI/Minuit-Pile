@tool
class_name EventParticipant
extends Resource
## Un personnage dont un événement a besoin, à un endroit précis, avec sa règle s'il manque.

enum IfAbsent {
	POSTPONE,  ## On attend qu'il arrive (jusqu'au délai maximal de l'événement).
	CANCEL,  ## L'événement est annulé tout de suite.
}

@export var character_id: StringName = &""
## Spot exact (« salon.cheminee ») ou pièce entière (« salon »).
@export var spot_query: String = ""
@export var if_absent: IfAbsent = IfAbsent.POSTPONE
