class_name TitleScreen
extends Control
## L'écran-titre (étape 7.16) : « Minuit Pile », puis Continuer (si une partie existe),
## Nouvelle partie (on confirme si des souvenirs seraient effacés), Options, Fins vues, Quitter.
## Une partie scriptée (--debug-run) passe tout de suite au manoir.

const GAME_SCENE: String = "res://world/manor/manor.tscn"
const CREDITS_PATH: String = "res://assets/CREDITS.csv"
## Licence des fichiers faits pour le projet (pas cités dans les crédits).
const PROJECT_LICENSE: String = "propriété du projet"

var _column: VBoxContainer
var _continue_button: Button
var _new_button: Button
var _endings_label: Label
var _options: OptionsPanel
var _confirm_new: bool = false
var _credits: PanelContainer
var _credits_text: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = DecoStyle.get_theme()
	Clock.running = false
	get_tree().paused = false
	if Debug.scripted_run:
		start_game.call_deferred()
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build()
	_refresh()


func _build() -> void:
	var background := ColorRect.new()
	background.color = Color(0.03, 0.035, 0.06)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_column = VBoxContainer.new()
	_column.custom_minimum_size = Vector2(520, 0)
	_column.add_theme_constant_override(&"separation", 18)
	center.add_child(_column)
	var title := Label.new()
	title.text = "TITLE_GAME"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override(&"font", DecoStyle.display_font())
	title.add_theme_font_size_override(&"font_size", 96)
	title.add_theme_color_override(&"font_color", DecoStyle.GOLD)
	_column.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "TITLE_SUBTITLE"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_override(&"font", DecoStyle.body_italic_font())
	subtitle.add_theme_font_size_override(&"font_size", 26)
	subtitle.add_theme_color_override(&"font_color", DecoStyle.CREAM)
	_column.add_child(subtitle)
	_continue_button = _add_button("TITLE_CONTINUE", start_game)
	_new_button = _add_button("TITLE_NEW_GAME", _on_new_game)
	_add_button("TITLE_OPTIONS", _open_options)
	_add_button("TITLE_CREDITS", _open_credits)
	_add_button("TITLE_QUIT", func() -> void: get_tree().quit())
	_endings_label = Label.new()
	_endings_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_endings_label.add_theme_color_override(&"font_color", DecoStyle.MUTED)
	_column.add_child(_endings_label)
	var options_center := CenterContainer.new()
	options_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	options_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(options_center)
	_options = OptionsPanel.new()
	_options.visible = false
	_options.closed.connect(func() -> void:
		_column.visible = true
		_refresh())
	options_center.add_child(_options)
	_credits = PanelContainer.new()
	_credits.visible = false
	_credits.add_theme_stylebox_override(&"panel", DecoStyle.night_panel(36.0, 26.0))
	var credits_column := VBoxContainer.new()
	credits_column.add_theme_constant_override(&"separation", 16)
	_credits.add_child(credits_column)
	_credits_text = Label.new()
	_credits_text.custom_minimum_size = Vector2(900, 0)
	_credits_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_credits_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	credits_column.add_child(_credits_text)
	var back := Button.new()
	back.text = "OPTIONS_BACK"
	back.pressed.connect(func() -> void:
		_credits.visible = false
		_column.visible = true
		_refresh())
	credits_column.add_child(back)
	options_center.add_child(_credits)


func _add_button(key: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = key
	button.custom_minimum_size = Vector2(0, 58)
	button.add_theme_font_size_override(&"font_size", 28)
	button.pressed.connect(action)
	_column.add_child(button)
	return button


## Vrai s'il y a une partie à continuer (des souvenirs, ou au moins une boucle finie).
static func has_progress() -> bool:
	return Memory.get_count() > 0 or Loop.loop_number > 1


func _refresh() -> void:
	_continue_button.visible = has_progress()
	_new_button.text = "TITLE_NEW_GAME_CONFIRM" if _confirm_new else "TITLE_NEW_GAME"
	var seen := 0
	for ending_id: StringName in EndingRules.ENDINGS:
		if ending_id != &"taxi" and Save.endings_seen.has(String(ending_id)):
			seen += 1
	_endings_label.text = tr("TITLE_ENDINGS_SEEN") % [seen, EndingRules.ENDINGS.size() - 1]
	(_continue_button if _continue_button.visible else _new_button).grab_focus()


## Lance la soirée (au début de la boucle en cours, avec tous ses souvenirs).
func start_game() -> void:
	Loop.restart_current_loop()
	Clock.running = true
	get_tree().change_scene_to_file(GAME_SCENE)


func _on_new_game() -> void:
	# Une partie existe : un premier clic demande confirmation (les souvenirs seront effacés).
	if has_progress() and not _confirm_new:
		_confirm_new = true
		_refresh()
		return
	Save.delete_save()
	Save.save_game()
	start_game()


func _open_credits() -> void:
	_column.visible = false
	_credits_text.text = get_credits_text()
	_credits.visible = true


## Le texte des crédits : le jeu, puis chaque ressource extérieure (assets/CREDITS.csv).
static func get_credits_text() -> String:
	var text := TranslationServer.translate("TITLE_CREDITS_HEADER")
	var file := FileAccess.open(CREDITS_PATH, FileAccess.READ)
	if file == null:
		return text
	file.get_csv_line()
	# Une ligne par œuvre : les fichiers faits pour le projet ne sont pas cités, et les fichiers
	# d'une même œuvre (les 30 personnages tirés des mêmes corps de base) n'en font qu'une.
	var seen: Dictionary[String, bool] = {}
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() < 5 or row[0].is_empty() or row[4] == PROJECT_LICENSE:
			continue
		var line := "%s — %s (%s)" % [row[1], row[2], row[4]]
		if not seen.has(line):
			seen[line] = true
			text += "\n" + line
	return text


func _open_options() -> void:
	_column.visible = false
	_options.open()
