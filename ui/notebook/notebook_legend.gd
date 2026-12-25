class_name NotebookLegend
extends VBoxContainer
## La légende du schéma, montrée à droite quand aucune fiche n'est choisie : la couleur de chaque fil
## de l'enquête, et ce que veulent dire les petits signes.

const GROUP_KEYS: Dictionary[String, String] = {
	"truth": "LEGEND_TRUTH", "shot": "LEGEND_SHOT", "poison": "LEGEND_POISON",
	"plot": "LEGEND_PLOT", "victor": "LEGEND_VICTOR", "house": "LEGEND_HOUSE",
}
const SIGNS: Array[PackedStringArray] = [["?", "LEGEND_RUMOR"], ["…", "LEGEND_MORE"], ["★", "LEGEND_NEW"]]


func _init() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_theme_constant_override(&"separation", 14)


## Réécrit la légende (la langue a pu changer).
func refresh() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_add_text(tr("LEGEND_TITLE"), DecoStyle.title_font(), 26, DecoStyle.GOLD, self)
	for group: String in GROUP_KEYS:
		var line := HBoxContainer.new()
		line.add_theme_constant_override(&"separation", 16)
		add_child(line)
		var patch := ColorRect.new()
		patch.color = NotebookCards.COLORS[group]
		patch.custom_minimum_size = Vector2(34, 20)
		patch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(patch)
		_add_text(tr(GROUP_KEYS[group]), DecoStyle.body_font(), 24, DecoStyle.CREAM, line)
	var space := Control.new()
	space.custom_minimum_size.y = 10.0
	add_child(space)
	for sign: PackedStringArray in SIGNS:
		var line := HBoxContainer.new()
		line.add_theme_constant_override(&"separation", 16)
		add_child(line)
		var mark: Control
		if sign[0] == "★":
			mark = _Star.new()
			mark.custom_minimum_size = Vector2(34, 26)
		else:
			mark = _add_text(sign[0], DecoStyle.display_font(), 26, DecoStyle.GOLD, line)
			mark.custom_minimum_size.x = 34.0
			(mark as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if mark.get_parent() == null:
			line.add_child(mark)
		_add_text(tr(sign[1]), DecoStyle.body_font(), 24, DecoStyle.CREAM, line)


func _add_text(text: String, font: Font, font_size: int, color: Color, parent: Node) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override(&"font", font)
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	parent.add_child(label)
	return label


## La même étoile que sur les fiches.
class _Star extends Control:
	func _draw() -> void:
		draw_colored_polygon(NotebookBoard.star_points(size * 0.5, 12.0), DecoStyle.GOLD.lightened(0.25))
