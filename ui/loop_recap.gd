class_name LoopRecap
extends VBoxContainer
## Entre deux boucles (étape 8.7 bis) : ce que le détective vient d'apprendre, et la question qui le
## tracasse. C'est elle qui donne envie de recommencer. On passe avec E, Entrée ou un clic.

const MAX_LINES: int = 6
const LINE_STEP: float = 0.16
const HOLD_BASE: float = 2.2
const HOLD_PER_LINE: float = 0.35
const FADE_TIME: float = 0.35

var _skip: bool = false


## Ce qu'il y a à dire : { loop, lines: titres des souvenirs, more: combien d'autres, known, total,
## solved: titres des mystères éclaircis, lead: la question ouverte à suivre }.
static func build(loop_number: int, learned: Array[StringName], known: Array[StringName]) -> Dictionary:
	var lines := PackedStringArray()
	var solved := PackedStringArray()
	var lead := ""
	for memory_id: StringName in learned:
		var def := MemoryLibrary.get_def(memory_id)
		if def == null or MemoryLibrary.is_question(memory_id):
			continue
		lines.append(def.get_title())
	for mystery: Dictionary in NotebookModel.get_mysteries(known):
		var def := mystery[&"def"] as MemoryDef
		if not MemoryLibrary.is_question(def.memory_id):
			continue
		var answers: Array[MemoryDef] = []
		answers.assign(mystery[&"solved_by"])
		if answers.is_empty():
			# La question la plus fraîche d'abord : celle qu'on vient de se poser.
			if lead.is_empty() or learned.has(def.memory_id):
				lead = def.get_title()
		elif answers.all(func(answer: MemoryDef) -> bool: return learned.has(answer.memory_id)):
			solved.append(def.get_title())
	var more := maxi(lines.size() - MAX_LINES, 0)
	return {
		"loop": loop_number, "lines": lines.slice(0, MAX_LINES), "more": more, "solved": solved, "lead": lead,
		"known": known.size(), "total": MemoryLibrary.get_all().size(),
	}


## Vrai s'il y a quelque chose à montrer.
static func has_content(data: Dictionary) -> bool:
	return not (data["lines"] as PackedStringArray).is_empty() or not String(data["lead"]).is_empty()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_CENTER
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_theme_constant_override(&"separation", 14)


func _input(event: InputEvent) -> void:
	var click := event is InputEventMouseButton and (event as InputEventMouseButton).pressed
	if click or event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept"):
		_skip = true


## Montre le bilan, attend (ou qu'on passe), puis l'efface.
func play(data: Dictionary) -> void:
	_add(tr("RECAP_TITLE") % data["loop"], DecoStyle.display_font(), 46, DecoStyle.GOLD)
	var lines := data["lines"] as PackedStringArray
	_add(tr("RECAP_LEARNED") if not lines.is_empty() else tr("RECAP_NOTHING"), DecoStyle.body_italic_font(), 28, DecoStyle.MUTED)
	for line: String in lines:
		_add("— " + line, DecoStyle.hand_font(), 36, DecoStyle.CREAM)
	if int(data["more"]) > 0:
		_add(tr("RECAP_MORE") % data["more"], DecoStyle.hand_font(), 30, DecoStyle.MUTED)
	for title: String in data["solved"] as PackedStringArray:
		_add(tr("RECAP_SOLVED") % title, DecoStyle.title_font(), 28, DecoStyle.GOLD)
	if not String(data["lead"]).is_empty():
		_add(tr("RECAP_LEAD"), DecoStyle.body_italic_font(), 28, DecoStyle.MUTED, 26)
		_add(String(data["lead"]), DecoStyle.hand_font(), 44, DecoStyle.CREAM)
	_add(tr("RECAP_COUNT") % [data["known"], data["total"]], DecoStyle.title_font(), 20, DecoStyle.GOLD_DARK, 26)
	var items := get_children()
	UiMotion.cascade(items, LINE_STEP, 0.4)
	UiFeel.play(&"pen")
	var hold := LINE_STEP * items.size() + HOLD_BASE + HOLD_PER_LINE * items.size()
	var passed := 0.0
	while passed < hold and not (_skip and passed > 0.4):
		await get_tree().process_frame
		passed += get_process_delta_time()
	var fade := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	fade.tween_property(self, ^"modulate:a", 0.0, FADE_TIME)
	await fade.finished


func _add(text: String, font: Font, font_size: int, color: Color, space_above: int = 0) -> void:
	if space_above > 0:
		var gap := Control.new()
		gap.custom_minimum_size.y = space_above
		add_child(gap)
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override(&"font", font)
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	add_child(label)
