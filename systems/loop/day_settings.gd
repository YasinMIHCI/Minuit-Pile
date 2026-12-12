class_name DaySettings
extends Node
## Les réglages de la journée d'un manoir : l'heure où commence chaque boucle, et ce que le
## détective sait dès le début de la première (sa mission, la première page de son carnet...).
## À placer en premier enfant de la scène du manoir : il règle l'horloge avant que les
## personnages et les événements ne la lisent.

## Minute où commence chaque boucle (0 = 9h00, 540 = 18h00).
@export_range(0, 899) var start_minute: int = 0
## Souvenirs connus dès la première boucle (le carnet du détective n'est jamais vide).
@export var starting_memories: Array[StringName] = []


# Dans _ready et pas _enter_tree : au lancement du jeu, Godot fait entrer toute la scène dans
# l'arbre avant le _ready des singletons ; la sauvegarde relue effacerait alors ces souvenirs.
# Premier enfant du manoir, ce nœud est prêt avant les personnages et les événements.
func _ready() -> void:
	Clock.configure_day(start_minute)
	for memory_id: StringName in starting_memories:
		Memory.learn(memory_id)
