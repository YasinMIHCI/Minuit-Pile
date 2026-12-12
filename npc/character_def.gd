@tool
class_name CharacterDef
extends Resource
## La fiche d'un personnage : son identifiant, son nom, son emploi du temps, son dialogue.
## Une fiche par personnage, dans characters/<identifiant>/.

## Identifiant unique (« test_butler »). Sert dans les drapeaux et les événements.
@export var character_id: StringName = &""
## Clé de traduction du nom affiché (« NPC_TEST_BUTLER »).
@export var name_key: String = ""
## S'il se présente sous un faux nom : sa clé de traduction (vide sinon). Le jeu affiche ce
## faux nom tant que le joueur ne connaît pas le souvenir true_name_memory.
@export var cover_name_key: String = ""
## Le souvenir qui révèle son vrai nom.
@export var true_name_memory: StringName = &""
## Modèle 3D du personnage (dans assets/models/characters/), avec ses animations.
## Sans modèle, le personnage est une capsule de la couleur body_color.
@export var model: PackedScene
## Couleur de la capsule quand il n'a pas de modèle.
@export var body_color: Color = Color(0.6, 0.6, 0.6)
## Vitesse de marche, en mètres par minute de jeu (2,6 m/min = 1,3 m/s avec 1 h = 2 min).
## Elle est fixée en temps de jeu pour que la chronologie ne dépende pas du réglage de vitesse.
@export_range(0.5, 10.0) var walk_speed: float = 2.6
@export var schedule: Schedule
## Le dialogue quand le joueur lui parle.
@export var dialogue: DialogueResource
@export var dialogue_cue: String = "start"
## Souvenir appris à la première conversation (sa fiche dans le carnet).
@export var intro_memory: StringName = &""
## Hauteur de sa voix pour le murmure des conversations (1 = moyenne, plus grand = plus aigu).
@export_range(0.5, 2.0) var voice_pitch: float = 1.0
## Un domestique : il raccompagne le joueur hors des zones privées.
@export var is_staff: bool = false


## Le drapeau posé quand le joueur retient ce personnage (sa valeur : la position).
func get_held_flag() -> StringName:
	return StringName("npc.%s.held" % character_id)


## Le drapeau posé quand le joueur le relâche (sa valeur : la position).
func get_released_flag() -> StringName:
	return StringName("npc.%s.released" % character_id)


## Le drapeau posé quand on l'enferme dans une pièce (sa valeur : le spot où il attend).
func get_locked_flag() -> StringName:
	return StringName("npc.%s.locked_in" % character_id)


## Le drapeau posé quand on le libère (sa valeur : la position).
func get_freed_flag() -> StringName:
	return StringName("npc.%s.freed" % character_id)
