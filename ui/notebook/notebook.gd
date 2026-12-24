class_name Notebook
extends CanvasLayer
## Le carnet du détective (touche Tab) : trois onglets qui se remplissent tout seuls
## avec les souvenirs (Personnes, Lieux et heures, Mystères).
## Ouvert, il met le jeu en pause : le temps ne passe pas pendant qu'on relit ses notes.

signal opened
signal closed

const GROUP: StringName = &"notebook"
const TAB_KEYS: PackedStringArray = ["NOTEBOOK_TAB_PEOPLE", "NOTEBOOK_TAB_PLACES", "NOTEBOOK_TAB_MYSTERIES"]

var current_tab: NotebookModel.Tab = NotebookModel.Tab.PEOPLE

var _tab_buttons: Array[Button] = []

## Défilement de la page : un cran (croix, flèches) et le stick droit (pixels par seconde).
const SCROLL_STEP: float = 60.0
const STICK_SCROLL_SPEED: float = 900.0

@onready var _page: PanelContainer = %Page
@onready var _title: Label = %Title
@onready var _tabs: HBoxContainer = %Tabs
@onready var _content: RichTextLabel = %Content
@onready var _hint: Label = %Hint


func _ready() -> void:
	add_to_group(GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_page.add_theme_stylebox_override(&"panel", DecoStyle.paper_panel(48.0))
	(_page.get_parent() as Control).theme = DecoStyle.get_theme()
	_title.add_theme_font_override(&"font", DecoStyle.display_font())
	_title.add_theme_color_override(&"font_color", DecoStyle.BURGUNDY)
	_hint.add_theme_font_override(&"font", DecoStyle.body_italic_font())
	_hint.add_theme_color_override(&"font_color", DecoStyle.GOLD_DARK)
	_content.add_theme_font_override(&"normal_font", DecoStyle.hand_font())
	_content.add_theme_font_override(&"bold_font", DecoStyle.title_font())
	_content.add_theme_font_override(&"italics_font", DecoStyle.body_italic_font())
	_content.add_theme_color_override(&"default_color", DecoStyle.INK)
	for i: int in TAB_KEYS.size():
		var button := Button.new()
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.add_theme_font_override(&"font", DecoStyle.title_font())
		button.add_theme_font_size_override(&"font_size", 24)
		button.add_theme_color_override(&"font_color", DecoStyle.GOLD_DARK)
		button.add_theme_color_override(&"font_pressed_color", DecoStyle.BURGUNDY)
		button.add_theme_color_override(&"font_hover_color", DecoStyle.BURGUNDY)
		button.add_theme_color_override(&"font_hover_pressed_color", DecoStyle.BURGUNDY)
		button.pressed.connect(set_tab.bind(i))
		_tabs.add_child(button)
		_tab_buttons.append(button)
	Memory.memory_learned.connect(func(_id: StringName) -> void: if visible: refresh())
	Settings.changed.connect(func() -> void: if visible: refresh())


func _input(event: InputEvent) -> void:
	if visible:
		if event.is_action_pressed(&"toggle_notebook") or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
			close()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"tab_next"):
			set_tab((int(current_tab) + 1) % TAB_KEYS.size())
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed(&"ui_down", true):
			_scroll_page(SCROLL_STEP)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed(&"ui_up", true):
			_scroll_page(-SCROLL_STEP)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"tab_previous"):
			set_tab((int(current_tab) + TAB_KEYS.size() - 1) % TAB_KEYS.size())
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"toggle_notebook") and can_open():
		open()
		get_viewport().set_input_as_handled()


## La page défile au stick droit de la manette.
func _process(delta: float) -> void:
	if not visible:
		return
	var stick := Gamepad.get_look_vector()
	if absf(stick.y) > 0.0:
		_scroll_page(stick.y * STICK_SCROLL_SPEED * delta)


## Fait défiler la page de amount pixels (vers le bas si positif).
func _scroll_page(amount: float) -> void:
	var bar := _content.get_v_scroll_bar()
	if bar != null:
		bar.value = clampf(bar.value + amount, bar.min_value, bar.max_value)


## Vrai si on peut ouvrir le carnet maintenant (pas pendant une conversation, un examen,
## la pause ou la fin de la boucle).
func can_open() -> bool:
	if Loop.is_ending or get_tree().paused:
		return false
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	return player == null or player.state == Player.State.FREE or player.state == Player.State.SEATED


func open() -> void:
	if visible:
		return
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	refresh()
	UiMotion.deal(_page, -3.0, 0.0)
	UiFeel.play_paper()
	opened.emit()


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	UiFeel.play_paper(-18.0)
	closed.emit()


func is_open() -> bool:
	return visible


func set_tab(tab: int) -> void:
	var changed := int(current_tab) != tab
	current_tab = tab as NotebookModel.Tab
	refresh()
	# On tourne la page.
	if changed and visible:
		UiMotion.appear(_content, 0.985, 0.18)
		UiFeel.play_paper(-15.0)


## Le texte de l'onglet affiché, sans mise en forme (pour les tests et le debug).
func get_page_text() -> String:
	return _content.get_parsed_text()


## Redessine la page (après un changement d'onglet ou de langue, ou un nouveau souvenir).
func refresh() -> void:
	_title.text = tr("NOTEBOOK_TITLE").to_upper()
	_hint.text = tr("NOTEBOOK_HINT") % InputLabels.get_action_label(&"toggle_notebook")
	for i: int in _tab_buttons.size():
		_tab_buttons[i].text = tr(TAB_KEYS[i]).to_upper()
		_tab_buttons[i].set_pressed_no_signal(i == int(current_tab))
	var known := Memory.get_known_ids()
	var text := ""
	match current_tab:
		NotebookModel.Tab.PEOPLE:
			text = _people_text(known)
		NotebookModel.Tab.PLACES:
			text = _places_text(known)
		NotebookModel.Tab.MYSTERIES:
			text = _mysteries_text(known)
	if text.is_empty():
		text = "[i][color=#%s]%s[/color][/i]" % [DecoStyle.MUTED.darkened(0.3).to_html(false), tr("NOTEBOOK_EMPTY")]
	_content.text = text
	# Après la mise en page du nouveau texte : retour en haut de la page.
	_content.get_v_scroll_bar().set_deferred(&"value", 0.0)


func _people_text(known: Array[StringName]) -> String:
	var blocks := PackedStringArray()
	for person: Dictionary in NotebookModel.get_people(known):
		var lines := PackedStringArray()
		lines.append("[font_size=30][b]%s[/b][/font_size]" % CharacterLibrary.get_display_name(person[&"character_id"]).to_upper())
		for def: MemoryDef in person[&"memories"]:
			lines.append(_entry(def))
		if person[&"more_to_find"]:
			lines.append(_aside(tr("NOTEBOOK_MORE_TO_FIND")))
		blocks.append("\n".join(lines))
	return "\n\n".join(blocks)


func _places_text(known: Array[StringName]) -> String:
	var lines := PackedStringArray()
	for def: MemoryDef in NotebookModel.get_places(known):
		var where := NotebookModel.describe_place_time(def)
		if where.is_empty():
			where = tr("NOTEBOOK_NO_TIME")
		lines.append("[font_size=22][b]%s[/b][/font_size]\n%s" % [where.to_upper(), _entry(def)])
	return "\n\n".join(lines)


func _mysteries_text(known: Array[StringName]) -> String:
	var blocks := PackedStringArray()
	for mystery: Dictionary in NotebookModel.get_mysteries(known):
		var def := mystery[&"def"] as MemoryDef
		var solved_by: Array[MemoryDef] = []
		solved_by.assign(mystery[&"solved_by"])
		var lines := PackedStringArray()
		var title := def.get_title()
		if not solved_by.is_empty():
			title = "[s]%s[/s]" % title
		lines.append("[font_size=30]%s[/font_size]" % title)
		lines.append(def.get_text())
		if solved_by.is_empty():
			lines.append(_aside(tr("NOTEBOOK_UNSOLVED")))
		else:
			var answers := PackedStringArray()
			for answer: MemoryDef in solved_by:
				answers.append(answer.get_title())
			lines.append("[color=#%s]%s[/color]" % [DecoStyle.BURGUNDY.to_html(false), tr("NOTEBOOK_SOLVED") % ", ".join(answers)])
		blocks.append("\n".join(lines))
	return "\n\n".join(blocks)


func _entry(def: MemoryDef) -> String:
	return "[color=#%s]%s[/color] — %s" % [DecoStyle.BURGUNDY.to_html(false), def.get_title(), def.get_text()]


func _aside(text: String) -> String:
	return "[i][color=#%s]%s[/color][/i]" % [DecoStyle.GOLD_DARK.to_html(false), text]
