class_name DialogueBalloon
extends CanvasLayer
## La bulle de conversation, habillée aux couleurs des années 30 (noir, or, crème).
## Elle lit un dialogue de Dialogue Manager ligne par ligne : le texte s'écrit lettre
## par lettre, puis les réponses apparaissent (touches 1 à 9 ou clic).
## Le temps de jeu continue de passer pendant la conversation.
##
## « Parler de… » : une réponse marquée [#topics] ouvre la liste des souvenirs dont
## ce personnage peut parler, c'est-à-dire ceux qui ont un repère « ~ topic_<souvenir> »
## dans son fichier .dialogue. Elle est cachée tant qu'il n'y a aucun sujet.

## Émis quand la conversation est finie (fin du dialogue, ou fermée de force).
signal finished
## Émis à chaque nouvelle ligne affichée (pour les tests et le debug).
signal line_shown(line: DialogueLine)
## Émis quand la ligne est entièrement écrite.
signal typing_finished

enum ChoiceKind {
	RESPONSE,  ## Une réponse écrite dans le fichier .dialogue.
	TOPICS,  ## Ouvre la liste « Parler de… ».
	TOPIC,  ## Parle d'un souvenir.
	BACK,  ## Revient aux réponses de la ligne.
}

## Le marqueur d'une réponse « Parler de… » dans un fichier .dialogue.
const TOPICS_TAG: String = "topics"
## Le début du nom d'un repère de sujet : « ~ topic_test_invitation ».
const TOPIC_CUE_PREFIX: String = "topic_"
## Vitesse d'écriture du texte, en secondes par lettre.
const SECONDS_PER_LETTER: float = 0.018
const MAX_KEY_CHOICES: int = 9

var _resource: DialogueResource
var _context: DialogueContext
var _line: DialogueLine
var _is_open: bool = false
var _waiting_for_next: bool = false
var _in_topics: bool = false
## Chaque choix : { text, kind, target, key }.
var _choices: Array[Dictionary] = []
## Réponses déjà choisies pendant cette conversation (affichées en plus pâle).
var _picked: Dictionary[String, bool] = {}
## Numéro de la dernière ligne demandée : une réponse arrivée trop tard est ignorée.
var _request: int = 0

@onready var _root: Control = %Root
@onready var _name_plate: PanelContainer = %NamePlate
@onready var _name_label: Label = %NameLabel
@onready var _panel: PanelContainer = %Panel
@onready var _text_label: DialogueLabel = %TextLabel
@onready var _responses: VBoxContainer = %Responses
@onready var _hint: Label = %Hint


func _ready() -> void:
	_root.theme = DecoStyle.get_theme()
	_panel.add_theme_stylebox_override(&"panel", DecoStyle.night_panel(44.0, 30.0))
	_name_plate.add_theme_stylebox_override(&"panel", DecoStyle.name_plate())
	_name_label.add_theme_font_override(&"font", DecoStyle.title_font())
	_name_label.add_theme_color_override(&"font_color", DecoStyle.INK)
	_text_label.add_theme_font_override(&"normal_font", DecoStyle.body_font())
	_text_label.add_theme_font_override(&"italics_font", DecoStyle.body_italic_font())
	_text_label.add_theme_font_override(&"bold_font", DecoStyle.body_bold_font())
	_text_label.add_theme_font_size_override(&"bold_font_size", 30)
	_text_label.add_theme_color_override(&"default_color", DecoStyle.CREAM)
	_hint.add_theme_color_override(&"font_color", DecoStyle.MUTED)
	_text_label.seconds_per_step = SECONDS_PER_LETTER
	_text_label.finished_typing.connect(_on_finished_typing)
	hide()


func is_open() -> bool:
	return _is_open


## Ouvre la conversation à partir d'un repère du fichier .dialogue (« start »).
func open(resource: DialogueResource, cue: String, context: DialogueContext = null) -> void:
	_resource = resource
	_context = context if context != null else DialogueContext.new()
	_is_open = true
	_picked.clear()
	_clear_choices()
	_text_label.text = ""
	_name_plate.visible = false
	show()
	UiMotion.appear(_panel, 0.97)
	_go_to(cue)


## Ferme la conversation (fin normale, ou interruption : fin de boucle, téléportation...).
func close() -> void:
	if not _is_open:
		return
	_is_open = false
	_waiting_for_next = false
	_in_topics = false
	_line = null
	_request += 1
	_clear_choices()
	hide()
	finished.emit()


## Passe à la suite : finit d'écrire le texte, passe à la ligne suivante,
## ou choisit une réponse (index à partir de 0).
func advance(choice: int = -1) -> void:
	if not _is_open or _line == null:
		return
	if choice < 0:
		if _text_label.is_typing:
			_text_label.skip_typing()
		elif _waiting_for_next:
			_go_to(_line.next_id)
		return
	if _text_label.is_typing:
		_text_label.skip_typing()
	if choice < _choices.size():
		_pick(choice)


## Vrai pendant que le texte s'écrit.
func is_typing() -> bool:
	return _is_open and _text_label.is_typing


## Le texte des choix proposés en ce moment (pour les tests et la console).
func get_choice_texts() -> PackedStringArray:
	var texts := PackedStringArray()
	for choice: Dictionary in _choices:
		texts.append(String(choice.text))
	return texts


## La ligne affichée en ce moment, ou null.
func get_current_line() -> DialogueLine:
	return _line


## Les souvenirs dont ce personnage peut parler (connus, avec un repère « topic_… »).
func get_available_topics() -> Array[StringName]:
	var topics: Array[StringName] = []
	if _resource == null:
		return topics
	for memory_id: StringName in Memory.get_known_ids():
		if _resource.cues.has(TOPIC_CUE_PREFIX + String(memory_id)):
			topics.append(memory_id)
	return topics


# --- Interne ------------------------------------------------------------------

func _go_to(next_id: String) -> void:
	_waiting_for_next = false
	_in_topics = false
	_clear_choices()
	_request += 1
	var request := _request
	var line: DialogueLine = await DialogueManager.get_next_dialogue_line(_resource, next_id, [_context])
	if request != _request or not _is_open:
		return  # Fermée ou passée à autre chose pendant l'attente.
	_show_line(line)


func _show_line(line: DialogueLine) -> void:
	_line = line
	if line == null:
		close()
		return
	var speaker := StringName(line.character)
	_name_plate.visible = speaker != &""
	var speaker_name := CharacterLibrary.get_display_name(speaker).to_upper()
	if _name_label.text != speaker_name:
		_name_label.text = speaker_name
		UiMotion.appear(_name_plate, 0.85, 0.16)
	# Options : vitesse d'écriture, fond opaque.
	_text_label.seconds_per_step = SECONDS_PER_LETTER / maxf(Settings.text_speed, 0.1)
	if Settings.subtitle_background:
		var style := DecoStyle.night_panel(44.0, 30.0)
		if style is StyleBoxFlat:
			(style as StyleBoxFlat).bg_color = Color(0.0, 0.0, 0.0, 1.0)
		_panel.add_theme_stylebox_override(&"panel", style)
	_text_label.dialogue_line = line
	_text_label.type_out()
	_build_line_choices()
	_waiting_for_next = _choices.is_empty()
	_responses.visible = false
	_hint.text = ""
	line_shown.emit(line)


## Les choix de la ligne : ses réponses autorisées, sans « Parler de… » s'il n'y a aucun sujet.
func _build_line_choices() -> void:
	_clear_choices()
	var has_topics := not get_available_topics().is_empty()
	for response: Variant in _line.responses:
		var choice := response as DialogueResponse
		if choice == null or not choice.is_allowed:
			continue
		if choice.has_tag(TOPICS_TAG):
			if has_topics:
				_add_choice(choice.text, ChoiceKind.TOPICS, choice.next_id, "")
			continue
		_add_choice(choice.text, ChoiceKind.RESPONSE, choice.next_id, _line.id + "/" + choice.id)


func _show_topics() -> void:
	_clear_choices()
	_in_topics = true
	for memory_id: StringName in get_available_topics():
		var cue := TOPIC_CUE_PREFIX + String(memory_id)
		_add_choice(MemoryLibrary.get_title(memory_id), ChoiceKind.TOPIC, cue, cue)
	_add_choice(tr("DIALOGUE_BACK"), ChoiceKind.BACK, "", "")
	_refresh_choices_visibility()


func _pick(index: int) -> void:
	var choice := _choices[index]
	var key := String(choice.key)
	if not key.is_empty():
		_picked[key] = true
	match int(choice.kind):
		ChoiceKind.RESPONSE, ChoiceKind.TOPIC:
			_go_to(String(choice.target))
		ChoiceKind.TOPICS:
			_show_topics()
		ChoiceKind.BACK:
			_in_topics = false
			_build_line_choices()
			_refresh_choices_visibility()


func _add_choice(text: String, kind: ChoiceKind, target: String, key: String) -> void:
	var number := _choices.size() + 1
	_choices.append({ text = text, kind = kind, target = target, key = key })
	var button := Button.new()
	button.text = "%s.  %s" % [DecoStyle.roman(number), text]
	# Focus : la croix directionnelle et A (ou les flèches et Entrée) choisissent aussi.
	button.focus_mode = Control.FOCUS_ALL
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.add_theme_font_size_override(&"font_size", 26)
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if kind == ChoiceKind.TOPICS or kind == ChoiceKind.BACK:
		button.add_theme_color_override(&"font_color", DecoStyle.GOLD)
	elif _picked.has(key):
		button.add_theme_color_override(&"font_color", DecoStyle.MUTED)
	button.pressed.connect(advance.bind(_choices.size() - 1))
	_responses.add_child(button)


func _clear_choices() -> void:
	_choices.clear()
	for child: Node in _responses.get_children():
		_responses.remove_child(child)
		child.queue_free()


func _refresh_choices_visibility() -> void:
	var were_visible := _responses.visible
	_responses.visible = not _choices.is_empty()
	if _responses.visible and not were_visible:
		UiMotion.cascade(_responses.get_children())
	if _waiting_for_next:
		_hint.text = tr("DIALOGUE_NEXT_HINT") % InputLabels.get_action_label(&"interact")
	elif not _choices.is_empty():
		_hint.text = tr("DIALOGUE_CHOOSE_HINT_PAD" if Gamepad.using_gamepad else "DIALOGUE_CHOOSE_HINT")
		_focus_first_choice()
	else:
		_hint.text = ""


## Met le focus sur la première réponse (si aucune ne l'a déjà).
func _focus_first_choice() -> void:
	if not _responses.visible or _responses.get_child_count() == 0:
		return
	var focused := _root.get_viewport().gui_get_focus_owner()
	if focused != null and _responses.is_ancestor_of(focused):
		return
	for child: Node in _responses.get_children():
		var button := child as Button
		if button != null and not button.is_queued_for_deletion():
			button.grab_focus()
			return


func _on_finished_typing() -> void:
	typing_finished.emit()
	if _is_open:
		_refresh_choices_visibility()


func _unhandled_input(event: InputEvent) -> void:
	if not _is_open:
		return
	var mouse := event as InputEventMouseButton
	var click := mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept") or click:
		if _text_label.is_typing or _waiting_for_next:
			get_viewport().set_input_as_handled()
			advance()
		return
	if event.is_action_pressed(&"ui_cancel") and _in_topics and not _choices.is_empty():
		# Échap dans « Parler de… » : retour aux réponses.
		get_viewport().set_input_as_handled()
		_pick(_choices.size() - 1)
		return
	# Touches 1 à 9 (rangée du haut, quelle que soit la disposition du clavier).
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and not _text_label.is_typing:
		var index := int(key.physical_keycode) - int(KEY_1)
		if index >= 0 and index < mini(_choices.size(), MAX_KEY_CHOICES):
			get_viewport().set_input_as_handled()
			advance(index)
