class_name MemoryNote
extends Control
## La note manuscrite qui apparaît quand on apprend un souvenir : une petite fiche de papier,
## un peu de travers, en haut à droite (« Noté dans le carnet » + titre + texte).
## Si plusieurs souvenirs arrivent d'un coup, ils passent l'un après l'autre.

const SLIDE_DISTANCE: float = 60.0
const FADE_IN_TIME: float = 0.35
const FADE_OUT_TIME: float = 0.5
## Durée d'affichage : une base, plus un peu par lettre du texte.
const HOLD_BASE_TIME: float = 3.0
const HOLD_TIME_PER_LETTER: float = 0.03
const HOLD_MAX_TIME: float = 7.0
const TILT_DEGREES: float = -1.8
const WRITE_TIME: float = 0.7
## Place de la fiche : marge depuis le bord droit et le haut de l'écran.
const MARGIN_RIGHT: float = 56.0
const MARGIN_TOP: float = 48.0

var _queue: Array[StringName] = []
var _shown: StringName = &""
var _tween: Tween

@onready var _card: PanelContainer = %Card
@onready var _header: Label = %Header
@onready var _title: Label = %Title
@onready var _text: Label = %Text


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_theme_stylebox_override(&"panel", DecoStyle.paper_panel(24.0))
	_header.add_theme_font_override(&"font", DecoStyle.title_font())
	_header.add_theme_color_override(&"font_color", DecoStyle.BURGUNDY)
	_title.add_theme_font_override(&"font", DecoStyle.hand_font())
	_title.add_theme_color_override(&"font_color", DecoStyle.INK)
	_text.add_theme_font_override(&"font", DecoStyle.hand_font())
	_text.add_theme_color_override(&"font_color", Color(DecoStyle.INK, 0.85))
	_card.rotation_degrees = TILT_DEGREES
	_card.resized.connect(func() -> void: _card.pivot_offset = _card.size / 2.0)
	_card.modulate.a = 0.0
	_card.visible = false
	Memory.memory_learned.connect(show_memory)


## Montre la note d'un souvenir (ou l'ajoute à la file s'il y en a déjà une).
func show_memory(memory_id: StringName) -> void:
	if memory_id == _shown or _queue.has(memory_id):
		return
	_queue.append(memory_id)
	if _shown == &"":
		_show_next()


## Le titre du mystère que ce souvenir vient d'éclaircir ("" s'il n'y en a pas, ou s'il l'était déjà).
static func get_solved_mystery(memory_id: StringName, known: Array[StringName]) -> String:
	var def := MemoryLibrary.get_def(memory_id)
	if def == null:
		return ""
	for mystery_id: StringName in def.resolves:
		if not known.has(mystery_id):
			continue
		var already := MemoryLibrary.get_answers(mystery_id).any(func(answer: MemoryDef) -> bool: return answer.memory_id != memory_id and known.has(answer.memory_id))
		if not already:
			return MemoryLibrary.get_title(mystery_id)
	return ""


## Le souvenir affiché en ce moment (vide s'il n'y en a pas).
func get_shown_memory() -> StringName:
	return _shown


## Nombre de notes qui attendent leur tour.
func get_queue_size() -> int:
	return _queue.size()


func get_shown_title() -> String:
	return _title.text


## Retire tout de suite toutes les notes (fin de boucle, tests).
func clear() -> void:
	_queue.clear()
	_shown = &""
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_card.modulate.a = 0.0
	_card.visible = false


func _show_next() -> void:
	if _queue.is_empty():
		_shown = &""
		_card.visible = false
		return
	_shown = _queue.pop_front()
	var def := MemoryLibrary.get_def(_shown)
	var solved := get_solved_mystery(_shown, Memory.get_known_ids())
	var is_question := def != null and MemoryLibrary.is_question(_shown)
	var header := tr("MEMORY_NOTE_MYSTERY") if is_question else tr("MEMORY_NOTE_HEADER")
	if not solved.is_empty():
		header = tr("MEMORY_NOTE_SOLVED") % solved
	_header.text = header.to_upper()
	# Le titre s'écrit sous les yeux du joueur ; un mystère éclairci sonne plus fort.
	_title.visible_ratio = 0.0
	UiFeel.play(&"pen")
	UiFeel.play(&"solve" if not solved.is_empty() else &"memory")
	_title.text = def.get_title() if def != null else String(_shown)
	_text.text = def.get_text() if def != null else ""
	_text.visible = not _text.text.is_empty()
	_card.visible = true
	_card.size = Vector2(_card.custom_minimum_size.x, 0.0)
	_card.reset_size.call_deferred()
	var rest := Vector2(size.x - _card.size.x - MARGIN_RIGHT, MARGIN_TOP)
	_card.position = rest + Vector2(SLIDE_DISTANCE, 0.0)
	_card.modulate.a = 0.0
	var hold := clampf(HOLD_BASE_TIME + _text.text.length() * HOLD_TIME_PER_LETTER, HOLD_BASE_TIME, HOLD_MAX_TIME)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(_card, ^"modulate:a", 1.0, FADE_IN_TIME)
	_tween.tween_property(_card, ^"position", rest, FADE_IN_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_title, ^"visible_ratio", 1.0, WRITE_TIME).set_delay(FADE_IN_TIME * 0.5)
	_card.rotation_degrees = TILT_DEGREES + 5.0
	_tween.tween_property(_card, ^"rotation_degrees", TILT_DEGREES, FADE_IN_TIME * 1.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.chain().tween_interval(hold)
	_tween.chain().tween_property(_card, ^"modulate:a", 0.0, FADE_OUT_TIME)
	_tween.chain().tween_callback(_show_next)
