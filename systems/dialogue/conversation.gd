@tool
class_name Conversation
extends Resource
## Une conversation entre personnages, que le joueur peut écouter s'il est à portée.
## Elle commence à la minute où son drapeau de départ est posé (en général la fin
## d'un événement du monde : « event.test_tea_service.done »), puis avance réplique
## par réplique avec un minutage fixe, que le joueur soit là ou non.
## Tout se calcule à partir de (heure, drapeaux) : on peut arriver au milieu.
##
## Les répliques sont écrites dans un fichier .dialogue, sans choix :
##   test_butler: Il la laisse sur le [b]manteau de la cheminée[/b]. [#memory=key_on_mantel]
## [#memory=…] : entendre cette réplique apprend ce souvenir.
## [#duration=3] : durée de la réplique en minutes de jeu (sinon, selon sa longueur).
## [#range=24] : la voix porte plus loin (un micro, la radio), en mètres.
## Les mots en [b]gras[/b] restent lisibles derrière une porte.

## Durée d'une réplique, en minutes de jeu : une base, plus un peu par lettre.
const BASE_MINUTES: float = 1.0
const MINUTES_PER_LETTER: float = 1.0 / 28.0
const MIN_MINUTES: float = 1.5
const MAX_MINUTES: float = 4.5
## Petit silence entre deux répliques, en minutes de jeu.
const GAP_MINUTES: float = 0.3

@export var conversation_id: StringName = &""
## Le drapeau qui lance la conversation.
@export var start_flag: StringName = &""
## Le fichier des répliques.
@export var dialogue: DialogueResource
@export var cue: String = "start"

var _lines: Array[ConversationLine] = []
var _built: bool = false


## Les répliques, avec leur décalage depuis le début de la conversation.
func get_lines() -> Array[ConversationLine]:
	if not _built:
		_built = true
		_lines = build_lines(dialogue, cue)
	return _lines


## Durée totale, en minutes de jeu.
func get_duration() -> float:
	var lines := get_lines()
	if lines.is_empty():
		return 0.0
	var last := lines.back() as ConversationLine
	return last.offset + last.duration


## Les personnages qui parlent dans cette conversation.
func get_speakers() -> Array[StringName]:
	var speakers: Array[StringName] = []
	for line: ConversationLine in get_lines():
		if not speakers.has(line.speaker):
			speakers.append(line.speaker)
	return speakers


## Le drapeau posé quand le joueur interrompt la conversation (il retient quelqu'un).
func get_interrupted_flag() -> StringName:
	return StringName("conversation.%s.interrupted" % conversation_id)


## Minute de début, ou -1 si la conversation n'a pas (encore) commencé.
func get_start_minute(flags: FlagSet) -> int:
	if start_flag == &"" or not flags.is_flag_set(start_flag):
		return -1
	return flags.get_flag_minute(start_flag)


## Minute où elle se termine (à la fin des répliques, ou plus tôt si elle a été interrompue).
## -1 si elle n'a pas commencé.
func get_end_minute(flags: FlagSet) -> float:
	var start := get_start_minute(flags)
	if start < 0:
		return -1.0
	var end := float(start) + get_duration()
	var interrupted := flags.get_flag_minute(get_interrupted_flag())
	if interrupted >= start:
		end = minf(end, float(interrupted))
	return end


## L'index de la réplique en cours à cette minute, ou -1 (pas commencée, finie, entre deux répliques).
func get_line_index_at(flags: FlagSet, minute: float) -> int:
	var start := get_start_minute(flags)
	if start < 0 or minute < float(start) or minute >= get_end_minute(flags):
		return -1
	var elapsed := minute - float(start)
	var lines := get_lines()
	for i: int in lines.size():
		var line := lines[i]
		if elapsed >= line.offset and elapsed < line.offset + line.duration:
			return i
	return -1


## Lit les répliques d'un fichier .dialogue compilé, dans l'ordre, à partir d'un repère.
## Les choix et les conditions ne sont pas pris en compte : une conversation est linéaire.
static func build_lines(resource: DialogueResource, from_cue: String) -> Array[ConversationLine]:
	var result: Array[ConversationLine] = []
	if resource == null or not resource.cues.has(from_cue):
		return result
	var next_id := String(resource.cues[from_cue])
	var offset := 0.0
	var guard := 0
	while next_id != "" and next_id != "end" and next_id != "end!" and resource.lines.has(next_id) and guard < 500:
		guard += 1
		var data: Dictionary = resource.lines[next_id]
		match String(data.get(&"type", "")):
			"dialogue":
				var line := ConversationLine.new()
				line.line_id = next_id
				line.data = data
				line.speaker = StringName(String(data.get(&"character", "")))
				line.memory_id = StringName(_tag_value(data, "memory"))
				var range_text := _tag_value(data, "range")
				line.hearing_range = range_text.to_float() if range_text.is_valid_float() else 0.0
				var duration_text := _tag_value(data, "duration")
				line.duration = duration_text.to_float() if duration_text.is_valid_float() else estimate_minutes(String(data.get(&"text", "")))
				line.offset = offset
				offset += line.duration + GAP_MINUTES
				result.append(line)
			"response":
				push_warning("Conversation %s : les choix sont ignorés." % resource.resource_path)
				break
		next_id = String(data.get(&"next_id", ""))
	return result


## Durée de lecture d'un texte, en minutes de jeu (les balises [b]… ne comptent pas).
static func estimate_minutes(text: String) -> float:
	var plain := RegEx.create_from_string("\\[[^\\]]*\\]").sub(text, "", true)
	return clampf(BASE_MINUTES + plain.length() * MINUTES_PER_LETTER, MIN_MINUTES, MAX_MINUTES)


static func _tag_value(data: Dictionary, tag_name: String) -> String:
	var prefix := tag_name + "="
	for tag: Variant in data.get(&"tags", []):
		var text := String(tag)
		if text.begins_with(prefix):
			return text.substr(prefix.length()).strip_edges()
	return ""
