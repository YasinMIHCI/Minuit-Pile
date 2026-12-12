@tool
class_name ItemDef
extends Resource
## Un objet qu'on peut mettre dans sa poche (une clé, une lettre…).
## Un fichier par objet dans data/items/ (« study_key.tres »).

## Identifiant unique, le même que le nom du fichier.
@export var item_id: StringName = &""
## Clé de traduction du nom (« ITEM_STUDY_KEY »).
@export var name_key: String = ""
## À qui il appartient (identifiant d'un personnage), ou vide.
## Prendre sous les yeux de quelqu'un un objet qui appartient à un personnage, c'est un vol :
## la couverture est grillée.
@export var owner_id: StringName = &""


func get_display_name() -> String:
	return String(TranslationServer.translate(name_key))
