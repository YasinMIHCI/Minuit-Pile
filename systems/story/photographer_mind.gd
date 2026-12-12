class_name PhotographerMind
extends Node
## Ce dont se souvient le photographe, l'ennemi qui revit la journée en secret (docs/mystere.md §5).
## C'est la seule exception à la règle « l'état d'un personnage se calcule à partir de l'heure
## et des drapeaux » : il lit aussi la boucle en cours et les souvenirs du joueur.
## Il ne sait que ce qu'il a vu ou ce qu'on lui a dit. Les souvenirs du joueur servent d'archive :
## ce que le joueur lui a raconté (told_photographer_<sujet>) et ce qu'ils ont vu ensemble
## (le coup de feu de minuit : il est toujours dans la salle de bal à cette heure-là).
## Ce nœud traduit cela en drapeaux du monde, au début de chaque boucle, puis dès que le joueur
## lui raconte quelque chose. Son emploi du temps et ses dialogues ne lisent que ces drapeaux.
##
## Drapeaux posés :
##   photographer.relives         → dès la boucle 2 : il revit la soirée (et le cache)
##   photographer.saw_shot        → dès la boucle 2, s'il a vu le coup de feu de minuit
##   photographer.knows_<sujet>   → le joueur lui a parlé de ce sujet (souvenir told_photographer_<sujet>)
## Les dialogues posent eux-mêmes photographer.told_<sujet> : « déjà dit dans cette boucle-ci ».

const RELIVES_FLAG: StringName = &"photographer.relives"
const SAW_SHOT_FLAG: StringName = &"photographer.saw_shot"
## Le souvenir du joueur qui prouve que le coup de feu de minuit a eu lieu dans une boucle passée.
const SHOT_MEMORY: StringName = &"shot_from_gallery"
const TOLD_PREFIX: String = "told_photographer_"
const KNOWS_PREFIX: String = "photographer.knows_"


# Dans _ready : au lancement du jeu, la sauvegarde (souvenirs, numéro de boucle) n'est relue
# qu'après l'entrée de la scène dans l'arbre, et la boucle remet alors les drapeaux à zéro.
func _ready() -> void:
	# Ce qu'il savait en se réveillant vaut depuis le début de la journée (minute 0) :
	# son emploi du temps en tient compte dès le départ (la grille au lieu de l'allée).
	refresh(0)
	if not Memory.memory_learned.is_connected(_on_memory_learned):
		Memory.memory_learned.connect(_on_memory_learned)


func _exit_tree() -> void:
	if Memory.memory_learned.is_connected(_on_memory_learned):
		Memory.memory_learned.disconnect(_on_memory_learned)


## Pose les drapeaux qui découlent de la boucle et des souvenirs (à la minute donnée).
static func refresh(at_minute: int) -> void:
	if Loop.loop_number >= 2:
		_raise(RELIVES_FLAG, at_minute)
		# Le coup de feu appris pendant cette boucle-ci ne compte pas : il compte au réveil suivant.
		if Memory.knows(SHOT_MEMORY):
			_raise(SAW_SHOT_FLAG, at_minute)
	for memory_id: StringName in Memory.get_known_ids():
		var flag := get_flag_for(memory_id)
		if flag != &"":
			_raise(flag, at_minute)


## Le drapeau qui correspond à un souvenir « told_photographer_<sujet> », ou vide.
static func get_flag_for(memory_id: StringName) -> StringName:
	var text := String(memory_id)
	if not text.begins_with(TOLD_PREFIX):
		return &""
	return StringName(KNOWS_PREFIX + text.trim_prefix(TOLD_PREFIX))


static func _raise(flag: StringName, at_minute: int) -> void:
	if not WorldState.is_flag_set(flag):
		WorldState.set_flag(flag, true, at_minute)


func _on_memory_learned(memory_id: StringName) -> void:
	var flag := get_flag_for(memory_id)
	if flag != &"":
		_raise(flag, Clock.minute)
