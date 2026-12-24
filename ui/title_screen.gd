class_name TitleScreen
extends Control
## L'écran-titre (étape 7.16) : « Minuit Pile », puis Continuer (si une partie existe),
## Nouvelle partie (on confirme si des souvenirs seraient effacés), Options, Fins vues, Quitter.
## Une partie scriptée (--debug-run) passe tout de suite au manoir.

const GAME_SCENE: String = "res://world/manor/manor.tscn"
const CREDITS_PATH: String = "res://assets/CREDITS.csv"
## La licence de Dialogue Manager (exportée avec le jeu, voir export_presets.cfg).
const DIALOGUE_MANAGER_LICENSE: String = "res://addons/dialogue_manager/LICENSE"
## Défilement des crédits au stick droit (pixels par seconde).
const STICK_SCROLL_SPEED: float = 900.0
const MUSIC_PATH: String = "res://assets/audio/music/radio_gymnopedie.ogg"
const MUSIC_VOLUME_DB: float = -14.0
const MUSIC_FADE: float = 3.0
## Licence des fichiers faits pour le projet (pas cités dans les crédits).
const PROJECT_LICENSE: String = "propriété du projet"

var _music: AudioStreamPlayer
var _column: VBoxContainer
var _continue_button: Button
var _new_button: Button
var _endings_label: Button
var _endings_panel: PanelContainer
var _endings_text: RichTextLabel
var _warning: PanelContainer
var _options: OptionsPanel
var _confirm_new: bool = false
var _credits: PanelContainer
var _credits_text: RichTextLabel
var _licenses_button: Button
var _showing_licenses: bool = false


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
	# Premier lancement : l'avertissement (flashs, fiction) avant le menu.
	if not Settings.warning_seen:
		_show_warning()
	else:
		UiMotion.cascade(_column.get_children(), 0.09, 0.5)


func _build() -> void:
	add_child(TitleBackdrop.new())
	_play_music()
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
	# Les fins découvertes : un bouton qui ouvre la galerie des fins vues.
	_endings_label = Button.new()
	_endings_label.flat = true
	_endings_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_endings_label.add_theme_color_override(&"font_color", DecoStyle.MUTED)
	_endings_label.pressed.connect(_open_endings)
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
	_credits_text = RichTextLabel.new()
	_credits_text.custom_minimum_size = Vector2(1000, 720)
	_credits_text.bbcode_enabled = false
	_credits_text.scroll_active = true
	_credits_text.selection_enabled = false
	_credits_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_credits_text.add_theme_font_size_override(&"normal_font_size", 20)
	credits_column.add_child(_credits_text)
	_licenses_button = Button.new()
	_licenses_button.pressed.connect(func() -> void: _show_credits_page(not _showing_licenses))
	credits_column.add_child(_licenses_button)
	var back := Button.new()
	back.text = "OPTIONS_BACK"
	back.pressed.connect(func() -> void:
		_credits.visible = false
		_column.visible = true
		_refresh())
	credits_column.add_child(back)
	options_center.add_child(_credits)
	_endings_panel = _make_text_panel(options_center)
	_endings_text = _endings_panel.get_child(0).get_child(0) as RichTextLabel
	# Le numéro de version, en bas à droite.
	var version := Label.new()
	version.text = tr("TITLE_VERSION") % get_version()
	version.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	version.add_theme_color_override(&"font_color", DecoStyle.MUTED)
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(version)


func _add_button(key: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = key
	button.custom_minimum_size = Vector2(0, 58)
	button.add_theme_font_size_override(&"font_size", 28)
	button.pressed.connect(action)
	_column.add_child(button)
	return button


## La musique du titre, tout bas : elle monte en douceur et s'éteint quand la soirée commence.
func _play_music() -> void:
	_music = AudioStreamPlayer.new()
	_music.stream = load(MUSIC_PATH) as AudioStream
	_music.bus = AudioBuses.MUSIC if AudioServer.get_bus_index(AudioBuses.MUSIC) >= 0 else &"Master"
	_music.volume_db = -50.0
	add_child(_music)
	_music.play()
	_music.finished.connect(_music.play)
	create_tween().tween_property(_music, ^"volume_db", MUSIC_VOLUME_DB, MUSIC_FADE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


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
	LoadingScreen.go_to(get_tree(), GAME_SCENE)


func _on_new_game() -> void:
	# Une partie existe : un premier clic demande confirmation (les souvenirs seront effacés).
	if has_progress() and not _confirm_new:
		_confirm_new = true
		_refresh()
		return
	Save.delete_save()
	Save.save_game()
	start_game()


## Un panneau de texte qui défile, avec un bouton Retour (la galerie des fins).
func _make_text_panel(parent: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.visible = false
	panel.add_theme_stylebox_override(&"panel", DecoStyle.night_panel(36.0, 26.0))
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 16)
	panel.add_child(column)
	var text := RichTextLabel.new()
	text.custom_minimum_size = Vector2(1000, 720)
	text.bbcode_enabled = true
	text.scroll_active = true
	text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.add_theme_font_size_override(&"normal_font_size", 24)
	text.add_theme_font_size_override(&"bold_font_size", 30)
	text.add_theme_font_override(&"bold_font", DecoStyle.title_font())
	text.add_theme_color_override(&"default_color", DecoStyle.CREAM)
	column.add_child(text)
	var back := Button.new()
	back.text = "OPTIONS_BACK"
	back.pressed.connect(func() -> void:
		panel.visible = false
		_column.visible = true
		_refresh())
	column.add_child(back)
	parent.add_child(panel)
	return panel


## La galerie des fins : le titre et l'épilogue des fins vues, « ? » pour les autres.
func _open_endings() -> void:
	_column.visible = false
	_endings_text.text = get_endings_text()
	_endings_text.scroll_to_line(0)
	_endings_panel.visible = true
	(_endings_panel.get_child(0).get_child(1) as Button).grab_focus()


static func get_endings_text() -> String:
	var parts := PackedStringArray()
	for ending_id: StringName in EndingRules.ENDINGS:
		var key := "ENDING_" + String(ending_id).to_upper()
		if Save.endings_seen.has(String(ending_id)):
			parts.append("[b]%s[/b]\n%s" % [TranslationServer.translate(key + "_TITLE"), TranslationServer.translate(key + "_TEXT")])
		else:
			parts.append("[b]? ? ?[/b]\n[i]%s[/i]" % TranslationServer.translate(&"TITLE_ENDING_UNKNOWN"))
	return "\n\n".join(parts)


## L'avertissement du premier lancement : flashs lumineux, coup de feu, œuvre de fiction.
## On peut couper tout de suite les flashs et les secousses (réglables ensuite dans les options).
func _show_warning() -> void:
	_column.visible = false
	_warning = PanelContainer.new()
	_warning.add_theme_stylebox_override(&"panel", DecoStyle.night_panel(40.0, 30.0))
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 22)
	column.custom_minimum_size = Vector2(980, 0)
	_warning.add_child(column)
	var title := Label.new()
	title.text = "WARNING_TITLE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override(&"font", DecoStyle.display_font())
	title.add_theme_font_size_override(&"font_size", 48)
	title.add_theme_color_override(&"font_color", DecoStyle.GOLD)
	column.add_child(title)
	var text := Label.new()
	text.text = "WARNING_TEXT"
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override(&"font_size", 26)
	column.add_child(text)
	var keep := Button.new()
	keep.text = "WARNING_CONTINUE"
	keep.pressed.connect(func() -> void: _close_warning(false))
	column.add_child(keep)
	var calm := Button.new()
	calm.text = "WARNING_NO_FLASHES"
	calm.pressed.connect(func() -> void: _close_warning(true))
	column.add_child(calm)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.add_child(_warning)
	add_child(center)
	keep.grab_focus()


func _close_warning(no_flashes: bool) -> void:
	if no_flashes:
		Settings.flashes = false
		Settings.camera_shake = false
	Settings.warning_seen = true
	Settings.apply()
	_warning.get_parent().queue_free()
	_warning = null
	_column.visible = true
	_refresh()


func _open_credits() -> void:
	_column.visible = false
	_show_credits_page(false)
	_credits.visible = true
	_licenses_button.grab_focus()


## Les crédits, ou les licences (celles de Godot et des bibliothèques qu'il contient).
func _show_credits_page(licenses: bool) -> void:
	_showing_licenses = licenses
	_credits_text.text = get_licenses_text() if licenses else get_credits_text()
	_credits_text.scroll_to_line(0)
	_licenses_button.text = "TITLE_CREDITS" if licenses else "TITLE_LICENSES"


## Les crédits défilent au stick droit.
func _process(delta: float) -> void:
	if _credits == null or not _credits.visible:
		return
	var stick := Gamepad.get_look_vector()
	if absf(stick.y) > 0.0:
		var bar := _credits_text.get_v_scroll_bar()
		bar.value = clampf(bar.value + stick.y * STICK_SCROLL_SPEED * delta, bar.min_value, bar.max_value)


## Le numéro de version du jeu (réglage du projet).
static func get_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "?"))


## Les licences : Godot (MIT), les bibliothèques qu'il contient, puis Dialogue Manager.
static func get_licenses_text() -> String:
	var lines := PackedStringArray()
	lines.append(TranslationServer.translate("TITLE_LICENSES_HEADER"))
	lines.append("")
	lines.append("Godot Engine — https://godotengine.org/license")
	lines.append(Engine.get_license_text())
	lines.append("")
	var dialogue_manager := FileAccess.get_file_as_string(DIALOGUE_MANAGER_LICENSE)
	if not dialogue_manager.is_empty():
		lines.append("Dialogue Manager — https://github.com/nathanhoad/godot_dialogue_manager")
		lines.append(dialogue_manager.strip_edges())
		lines.append("")
	lines.append(TranslationServer.translate("TITLE_LICENSES_THIRD_PARTY"))
	for component: Dictionary in Engine.get_copyright_info():
		lines.append("")
		lines.append(String(component.get("name", "")))
		for part: Dictionary in component.get("parts", []):
			for holder: String in part.get("copyright", PackedStringArray()):
				lines.append("  © " + holder)
			lines.append("  " + String(part.get("license", "")))
	var texts: Dictionary = Engine.get_license_info()
	for license_name: String in texts:
		lines.append("")
		lines.append("— %s —" % license_name)
		lines.append(String(texts[license_name]))
	return "\n".join(lines)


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
