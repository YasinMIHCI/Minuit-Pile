class_name VoiceSource
extends Node3D
## Une voix sans personnage : la radio de la salle de bal, un haut-parleur, un téléphone.
## Dans un fichier de conversation, la réplique « radio: … » sort d'ici si voice_id vaut radio.
## Le nom affiché vient de CharacterLibrary (NPC_RADIO pour la radio).

const GROUP: StringName = &"voice_source"

@export var voice_id: StringName = &""


func _enter_tree() -> void:
	add_to_group(GROUP)


## La voix de cet identifiant dans la scène, ou null.
static func find(tree: SceneTree, id: StringName) -> VoiceSource:
	if tree == null:
		return null
	for node: Node in tree.get_nodes_in_group(GROUP):
		var source := node as VoiceSource
		if source != null and source.voice_id == id:
			return source
	return null
