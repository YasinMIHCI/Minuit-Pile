@tool
class_name MemoryDef
extends Resource
## Un souvenir : une information utile que le détective garde d'une boucle à l'autre.
## Un fichier par souvenir dans data/memories/ (« key_on_mantel.tres »).
## Le carnet se remplit tout seul à partir de ces fiches.

enum Category {
	PERSON,  ## Ce qu'on sait d'une personne (onglet « Personnes »).
	PLACE_TIME,  ## Ce qui se passe où et quand (onglet « Lieux et heures »).
	MYSTERY,  ## Une question ouverte (onglet « Mystères »).
}

## Identifiant unique, le même que le nom du fichier.
@export var memory_id: StringName = &""
## Clé de traduction du titre court (« MEM_KEY_ON_MANTEL_TITLE »).
@export var title_key: String = ""
## Clé de traduction du texte complet.
@export var text_key: String = ""
@export var category: Category = Category.PLACE_TIME
## Les personnes concernées : le souvenir s'affiche aussi sur leur fiche.
@export var characters: Array[StringName] = []
## La pièce concernée (« salon »), ou vide.
@export var room: String = ""
## L'heure concernée, en minutes de jeu (0 = 9h00), ou -1.
@export_range(-1, 915) var minute: int = -1
## Les mystères auxquels ce souvenir répond.
@export var resolves: Array[StringName] = []


func get_title() -> String:
	return String(TranslationServer.translate(title_key))


func get_text() -> String:
	return String(TranslationServer.translate(text_key))
