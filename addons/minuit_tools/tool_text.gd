@tool
class_name ToolText
extends RefCounted
## Les textes des outils de l'éditeur, lus dans les traductions du jeu (data/translations).
## Dans l'éditeur, tr() cherche dans les traductions de l'éditeur, pas dans celles du jeu :
## on lit donc directement le bon fichier, selon la langue de l'éditeur.

const TRANSLATION_FILES: Dictionary[String, String] = {
	"fr": "res://data/translations/ui.fr.translation",
	"en": "res://data/translations/ui.en.translation",
}

static var _translation: Translation = null


## Le texte d'une clé (« TIMELINE_TITLE »), ou la clé elle-même si elle manque.
static func text(key: String) -> String:
	if _translation == null:
		_translation = load(TRANSLATION_FILES[get_language()]) as Translation
	if _translation == null:
		return key
	var message := String(_translation.get_message(StringName(key)))
	return message if not message.is_empty() else key


## « fr » ou « en » : la langue de l'éditeur (ou du jeu, hors éditeur).
static func get_language() -> String:
	var locale := TranslationServer.get_tool_locale() if Engine.is_editor_hint() else TranslationServer.get_locale()
	return "en" if locale.begins_with("en") else "fr"


## Une heure de jeu (« 14h30 », « minuit ») dans la langue de l'outil.
static func format_time(minute: int) -> String:
	if minute == GameClock.MIDNIGHT:
		return text("TIME_MIDNIGHT")
	return text("FMT_TIME") % [GameClock.get_hour(minute) % 24, minute % GameClock.MINUTES_PER_HOUR]


## Oublie la traduction chargée (après un changement de langue ou de fichier).
static func clear() -> void:
	_translation = null
