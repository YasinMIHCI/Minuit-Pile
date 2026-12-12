@tool
class_name ConversationLine
extends RefCounted
## Une réplique d'une conversation entre personnages.

## Identifiant de la ligne dans le fichier .dialogue.
var line_id: String = ""
## Qui parle (identifiant du personnage).
var speaker: StringName = &""
## Décalage depuis le début de la conversation, en minutes de jeu.
var offset: float = 0.0
## Durée, en minutes de jeu.
var duration: float = 2.0
## Souvenir appris en entendant la réplique (vide si aucun).
var memory_id: StringName = &""
## Portée de la voix en mètres ([#range=24] : un micro, la radio), 0 = la portée normale.
var hearing_range: float = 0.0
## Les données compilées par Dialogue Manager (texte, clé de traduction, marqueurs).
var data: Dictionary = {}


## Le texte dans la langue du jeu (même traduction que les dialogues : clé [ID:…]).
func get_text() -> String:
	var text := String(data.get(&"text", ""))
	var static_id := String(data.get(&"static_id", ""))
	if not static_id.is_empty() and static_id != text:
		var translated := String(TranslationServer.translate(static_id, &"dialogue"))
		# Pas encore traduite : on garde le texte d'origine plutôt que la clé.
		return text if translated == static_id else translated
	return String(TranslationServer.translate(text, &"dialogue"))
