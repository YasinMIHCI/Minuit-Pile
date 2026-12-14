class_name EndingScreen
extends CanvasLayer
## L'écran d'une fin (« À suivre », « Minuit pile »…) : fondu au noir, un titre, un texte,
## puis deux choix : revenir à la dernière boucle (on garde ses souvenirs) ou quitter.
## Le jeu est en pause pendant l'écran.

signal choice_made(back_to_loop: bool)

const FADE_TIME: float = 1.6

var _black: ColorRect
var _column: VBoxContainer
var _title: Label
var _text: Label
var _back_button: Button
var _quit_button: Button


func _init() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	_black = ColorRect.new()
	_black.color = Color(0.0, 0.0, 0.0, 0.0)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_black)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_column = VBoxContainer.new()
	_column.custom_minimum_size = Vector2(900, 0)
	_column.add_theme_constant_override(&"separation", 26)
	_column.modulate.a = 0.0
	center.add_child(_column)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_override(&"font", DecoStyle.display_font())
	_title.add_theme_font_size_override(&"font_size", 64)
	_title.add_theme_color_override(&"font_color", DecoStyle.GOLD)
	_column.add_child(_title)
	_text = Label.new()
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_override(&"font", DecoStyle.body_font())
	_text.add_theme_font_size_override(&"font_size", 28)
	_text.add_theme_color_override(&"font_color", DecoStyle.CREAM)
	_column.add_child(_text)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override(&"separation", 30)
	_column.add_child(buttons)
	_back_button = Button.new()
	_back_button.theme = DecoStyle.get_theme()
	_back_button.pressed.connect(func() -> void: choice_made.emit(true))
	buttons.add_child(_back_button)
	_quit_button = Button.new()
	_quit_button.theme = DecoStyle.get_theme()
	_quit_button.pressed.connect(func() -> void: choice_made.emit(false))
	buttons.add_child(_quit_button)


## Montre la fin, attend le choix du joueur. Renvoie true pour revenir à la dernière boucle.
func play(ending_id: StringName) -> bool:
	var key := "ENDING_" + String(ending_id).to_upper()
	_title.text = tr(key + "_TITLE")
	_text.text = tr(key + "_TEXT") + get_epilogue_text(ending_id, WorldState.flags)
	_back_button.text = tr("ENDING_BACK_TO_LOOP")
	_quit_button.text = tr("ENDING_QUIT")
	var tween := create_tween()
	tween.tween_property(_black, ^"color:a", 1.0, FADE_TIME)
	tween.tween_property(_column, ^"modulate:a", 1.0, FADE_TIME)
	await tween.finished
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_back_button.grab_focus()
	if Debug.scripted_run:
		# Partie de test automatique : on revient tout seul à la boucle.
		get_tree().create_timer(1.0, true, false, true).timeout.connect(func() -> void: choice_made.emit(true))
	var back: bool = await choice_made
	return back


## Les lignes d'épilogue (le sort des autres personnages), à la suite du texte de la fin.
static func get_epilogue_text(ending_id: StringName, flags: FlagSet) -> String:
	var text := ""
	for key: String in EndingRules.epilogue_keys(ending_id, flags):
		text += "\n\n" + TranslationServer.translate(key)
	return text


func get_title() -> String:
	return _title.text
