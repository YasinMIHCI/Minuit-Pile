class_name Notebook
extends CanvasLayer
## Le carnet du détective (touche Tab), comme le journal de bord d'Outer Wilds : un schéma de fiches
## reliées par des flèches (l'enquête), et une frise de la journée (qui, où, à quelle heure). Il se
## remplit tout seul avec les souvenirs. Le texte n'apparaît que pour la fiche choisie, à droite.
## Ouvert, il met le jeu en pause : le temps ne passe pas pendant qu'on relit ses notes.

signal opened
signal closed

enum Tab { BOARD, DAY }

const GROUP: StringName = &"notebook"
const TAB_KEYS: PackedStringArray = ["NOTEBOOK_TAB_BOARD", "NOTEBOOK_TAB_DAY"]
## Défilement du texte d'une fiche (pixels).
const SCROLL_STEP: float = 70.0

var current_tab: Tab = Tab.BOARD

var _tab_buttons: Array[Button] = []
## Les souvenirs déjà vus dans le carnet (toute la partie ; le reste est « nouveau »).
static var _seen: Dictionary[StringName, bool] = {}
static var _seen_ready: bool = false

@onready var _page: PanelContainer = %Page
@onready var _title: Label = %Title
@onready var _tabs: HBoxContainer = %Tabs
@onready var _board: NotebookBoard = %Board
@onready var _day: NotebookDay = %Day
@onready var _empty: Label = %Empty
@onready var _detail: Control = %Detail
@onready var _legend: NotebookLegend = %Legend
@onready var _picture: TextureRect = %Picture
@onready var _card_title: Label = %CardTitle
@onready var _content: RichTextLabel = %Content
@onready var _hint: Label = %Hint


func _ready() -> void:
	add_to_group(GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_forget_unknown()
	_page.add_theme_stylebox_override(&"panel", DecoStyle.night_panel(30.0, 22.0))
	(_page.get_parent() as Control).theme = DecoStyle.get_theme()
	_title.add_theme_font_override(&"font", DecoStyle.display_font())
	_title.add_theme_color_override(&"font_color", DecoStyle.GOLD)
	_card_title.add_theme_font_override(&"font", DecoStyle.title_font())
	for label: Label in [_hint, _empty]:
		label.add_theme_font_override(&"font", DecoStyle.body_italic_font())
		label.add_theme_color_override(&"font_color", DecoStyle.MUTED)
	_content.add_theme_font_override(&"bold_font", DecoStyle.title_font())
	for i: int in TAB_KEYS.size():
		var button := Button.new()
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.add_theme_font_override(&"font", DecoStyle.title_font())
		button.add_theme_font_size_override(&"font_size", 24)
		button.pressed.connect(set_tab.bind(i))
		_tabs.add_child(button)
		_tab_buttons.append(button)
	_board.selected.connect(func(_id: String) -> void: _show_detail())
	_day.selected.connect(func(_id: String) -> void: _show_detail())
	Memory.memory_learned.connect(func(_id: StringName) -> void: if visible: refresh())
	Settings.changed.connect(func() -> void: if visible: refresh())


## Ce qu'on savait en chargeant la partie n'est pas « nouveau » ; ce qu'on a oublié (nouvelle partie)
## le redeviendra.
static func _forget_unknown() -> void:
	if not _seen_ready:
		_seen_ready = true
		for memory_id: StringName in Memory.get_known_ids():
			_seen[memory_id] = true
	for memory_id: StringName in _seen.keys():
		if not Memory.knows(memory_id):
			_seen.erase(memory_id)


func _input(event: InputEvent) -> void:
	if visible:
		var used := true
		if event.is_action_pressed(&"toggle_notebook") or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
			close()
		elif event.is_action_pressed(&"tab_next") or event.is_action_pressed(&"ui_page_down"):
			set_tab((int(current_tab) + 1) % TAB_KEYS.size())
		elif event.is_action_pressed(&"tab_previous") or event.is_action_pressed(&"ui_page_up"):
			set_tab((int(current_tab) + TAB_KEYS.size() - 1) % TAB_KEYS.size())
		elif event.is_action_pressed(&"ui_right", true):
			_canvas().move_selection(Vector2.RIGHT)
		elif event.is_action_pressed(&"ui_left", true):
			_canvas().move_selection(Vector2.LEFT)
		elif event.is_action_pressed(&"ui_down", true):
			_canvas().move_selection(Vector2.DOWN)
		elif event.is_action_pressed(&"ui_up", true):
			_canvas().move_selection(Vector2.UP)
		elif event.is_action_pressed(&"interact"):
			# Lire la suite d'une longue fiche.
			var bar := _content.get_v_scroll_bar()
			bar.value = 0.0 if bar.value + bar.page >= bar.max_value - 1.0 else bar.value + SCROLL_STEP * 2.0
		else:
			used = false
		if used:
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"toggle_notebook") and can_open():
		open()
		get_viewport().set_input_as_handled()


func _canvas() -> NotebookCanvas:
	return _board if current_tab == Tab.BOARD else _day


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
	_forget_unknown()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	refresh()
	_frame.call_deferred()
	UiMotion.appear(_page, 0.97, 0.2)
	UiFeel.play_paper()
	opened.emit()


## On ouvre sur ce qu'on vient d'apprendre, ou sur l'heure qu'il est (une fois la page à sa taille).
func _frame() -> void:
	_board.open_view()
	_day.open_view()


func close() -> void:
	if not visible:
		return
	visible = false
	for memory_id: StringName in Memory.get_known_ids():
		_seen[memory_id] = true
	get_tree().paused = false
	UiFeel.play_paper(-18.0)
	closed.emit()


func is_open() -> bool:
	return visible


func set_tab(tab: int) -> void:
	var changed := int(current_tab) != tab
	current_tab = tab as Tab
	refresh()
	if changed and visible:
		UiMotion.appear(_canvas(), 0.985, 0.18)
		UiFeel.play_paper(-15.0)


## Choisit une fiche du schéma (ou une étiquette de la frise).
func select(id: String) -> void:
	_canvas().select(id, true)


## Tout ce que montre l'onglet, en texte (pour les tests et le debug) : les fiches, les flèches et le
## détail de la fiche choisie.
func get_page_text() -> String:
	var lines := PackedStringArray()
	if current_tab == Tab.BOARD:
		for card: Dictionary in _board.get_cards():
			var mark := " ?" if int(card["state"]) == NotebookCards.State.RUMOR or bool(card["open"]) else ""
			lines.append(NotebookCards.get_title(card).to_upper() + mark)
		for link: Dictionary in _board.get_links():
			lines.append("%s -> %s" % [link["from"], link["to"]])
	else:
		for id: String in _day.get_places():
			var def := MemoryLibrary.get_def(StringName(id))
			lines.append("%s : %s" % [NotebookModel.describe_place_time(def), def.get_title()])
	if lines.is_empty():
		lines.append(_empty.text)
	if _detail.visible:
		lines.append(_card_title.text)
		lines.append(_content.get_parsed_text())
	return "\n".join(lines)


## Redessine le carnet (après un changement d'onglet ou de langue, ou un nouveau souvenir).
func refresh() -> void:
	_title.text = tr("NOTEBOOK_TITLE").to_upper()
	var pad := Gamepad.using_gamepad
	_hint.text = tr("NOTEBOOK_HINT_PAD" if pad else "NOTEBOOK_HINT") % InputLabels.get_action_label(&"toggle_notebook")
	for i: int in _tab_buttons.size():
		_tab_buttons[i].text = tr(TAB_KEYS[i]).to_upper()
		_tab_buttons[i].set_pressed_no_signal(i == int(current_tab))
	var known := Memory.get_known_ids()
	var fresh: Array[StringName] = []
	for memory_id: StringName in known:
		if not _seen.has(memory_id):
			fresh.append(memory_id)
	_board.visible = current_tab == Tab.BOARD
	_day.visible = current_tab == Tab.DAY
	_board.show_knowledge(known, fresh)
	_day.show_knowledge(known)
	_legend.refresh()
	_empty.text = tr("NOTEBOOK_EMPTY")
	_empty.visible = _canvas().get_places().is_empty()
	_show_detail()


## Le panneau de droite : l'image, le titre et ce qu'on sait, en quelques lignes.
func _show_detail() -> void:
	var id := _canvas().selection
	var card := _board.get_card(id) if current_tab == Tab.BOARD else NotebookCards.find_card(StringName(id))
	_detail.visible = not id.is_empty() and not card.is_empty()
	_legend.visible = not _detail.visible
	if not _detail.visible:
		return
	var color := NotebookCards.get_color(card)
	var facts: Array[StringName] = []
	var rumor := false
	if current_tab == Tab.BOARD:
		facts.assign(card["known"])
		rumor = int(card["state"]) == NotebookCards.State.RUMOR
		_card_title.text = NotebookCards.get_title(card)
	else:
		facts.append(StringName(id))
		_card_title.text = MemoryLibrary.get_title(StringName(id))
	_card_title.add_theme_color_override(&"font_color", color.lightened(0.25))
	_picture.texture = null if rumor or bool(card.get("open", false)) else NotebookCards.get_picture(String(card["id"]))
	_picture.modulate = Color.WHITE.lerp(color, 0.2)
	_picture.visible = _picture.texture != null
	var blocks := PackedStringArray()
	for fact: StringName in facts:
		var def := MemoryLibrary.get_def(fact)
		if def == null:
			continue
		if current_tab == Tab.DAY:
			blocks.append("[color=#%s]%s[/color]" % [DecoStyle.GOLD.to_html(false), NotebookModel.describe_place_time(def)])
			blocks.append(def.get_text())
		elif def.get_title() == _card_title.text:
			blocks.append(def.get_text())
		else:
			var news := "" if _seen.has(fact) else "  [font_size=16][color=#%s]%s[/color][/font_size]" % [DecoStyle.GOLD.lightened(0.25).to_html(false), tr("NOTEBOOK_NEW")]
			blocks.append("[color=#%s]%s[/color]%s\n%s" % [color.lightened(0.25).to_html(false), def.get_title(), news, def.get_text()])
	if rumor:
		blocks.append(_aside(tr("NOTEBOOK_RUMOR")))
	elif current_tab == Tab.BOARD:
		if bool(card["open"]):
			blocks.append(_aside(tr("NOTEBOOK_UNSOLVED")))
		elif int(card["missing"]) > 0:
			blocks.append(_aside(tr("NOTEBOOK_MORE_TO_FIND")))
	_content.text = "\n\n".join(blocks)
	_content.get_v_scroll_bar().set_deferred(&"value", 0.0)


func _aside(text: String) -> String:
	return "[i][color=#%s]%s[/color][/i]" % [DecoStyle.MUTED.to_html(false), text]
