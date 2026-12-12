class_name CharacterAnimator
extends Node
## Fait jouer les animations du modèle 3D d'un personnage selon ce qu'il fait :
## marcher, attendre, parler, ou son activité (« polish », « read »…) si le modèle en a une.
## Npc l'ajoute tout seul quand la fiche du personnage a un modèle.
## Les noms d'animations changent d'un modèle à l'autre (« Walk », « CharacterArmature|Walk »…) :
## on cherche un nom qui contient le mot voulu, sans tenir compte des majuscules.

## Durée du fondu entre deux animations, en secondes.
const BLEND_TIME: float = 0.25
## Mots cherchés pour chaque état, dans l'ordre de préférence.
const WORDS: Dictionary[StringName, PackedStringArray] = {
	&"walk": ["walk", "run"],
	&"idle": ["idle", "stand"],
	&"talk": ["talk", "idle", "stand"],
}
## Mots cherchés pour certaines activités (les autres cherchent leur propre nom).
const ACTIVITY_WORDS: Dictionary[StringName, PackedStringArray] = {
	&"dead": ["death", "die", "dead"],
	&"collapsed": ["death", "die", "dead"],
	&"panic": ["run", "walk"],
	&"dance": ["dance", "idle"],
}
## Activités jouées une seule fois (on reste sur la dernière image).
const ONE_SHOT_ACTIVITIES: Array[StringName] = [&"dead", &"collapsed"]

var _player: AnimationPlayer
var _current: StringName = &""


## Prend le premier AnimationPlayer trouvé dans le modèle. Renvoie faux s'il n'y en a pas.
func setup(model: Node) -> bool:
	var players := model.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return false
	_player = players[0] as AnimationPlayer
	return true


## L'animation en cours (son nom dans le modèle), vide s'il n'y en a pas.
func get_current() -> StringName:
	return _current


## Choisit et lance l'animation qui va avec l'état du personnage.
func play_for(state: Npc.State, activity: StringName) -> void:
	if _player == null:
		return
	var wanted := &""
	match state:
		Npc.State.WALK:
			wanted = find_animation(_player, WORDS[&"walk"])
		Npc.State.TALK:
			wanted = find_animation(_player, WORDS[&"talk"])
		Npc.State.ACTIVITY:
			wanted = find_animation(_player, ACTIVITY_WORDS.get(activity, PackedStringArray([String(activity)])))
	if wanted.is_empty():
		wanted = find_animation(_player, WORDS[&"idle"])
	if wanted.is_empty() or wanted == _current:
		return
	_current = wanted
	var animation := _player.get_animation(wanted)
	if animation != null:
		var one_shot := state == Npc.State.ACTIVITY and ONE_SHOT_ACTIVITIES.has(activity)
		animation.loop_mode = Animation.LOOP_NONE if one_shot else Animation.LOOP_LINEAR
	_player.play(wanted, BLEND_TIME)


## Vrai si le modèle sait tomber (une animation de mort).
func has_lying_animation() -> bool:
	return _player != null and not find_animation(_player, ACTIVITY_WORDS[&"dead"]).is_empty()


## Le nom de la première animation qui contient un des mots (dans l'ordre des mots).
static func find_animation(player: AnimationPlayer, words: PackedStringArray) -> StringName:
	var names := player.get_animation_list()
	for word: String in words:
		if word.is_empty():
			continue
		# D'abord un nom qui finit par le mot (« Armature|Walk »), puis un nom qui le contient.
		for animation_name: String in names:
			if animation_name.to_lower().get_slice("|", animation_name.count("|")) == word:
				return StringName(animation_name)
		for animation_name: String in names:
			if animation_name.to_lower().contains(word):
				return StringName(animation_name)
	return &""
