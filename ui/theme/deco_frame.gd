@tool
class_name DecoFrame
extends Control
## Ornements Art déco dessinés par-dessus un panneau : double filet doré,
## coins en gradins et petit chevron au milieu du bord haut.
## À placer en enfant du panneau : il dessine sur tout le cadre de son parent,
## marges comprises, et ne capte pas la souris.

@export var color: Color = DecoStyle.GOLD
## Écart entre le bord du panneau et le filet intérieur.
@export var inset: float = 7.0
## Taille des gradins dans les coins.
@export var corner_size: float = 22.0
@export var show_top_chevron: bool = true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	item_rect_changed.connect(queue_redraw)
	var parent := get_parent() as Control
	if parent != null:
		parent.resized.connect(queue_redraw)


func _draw() -> void:
	# Le cadre du parent, exprimé dans notre repère (un PanelContainer nous place dans ses marges).
	var parent := get_parent() as Control
	var outer := Rect2(-position, parent.size) if parent != null else Rect2(Vector2.ZERO, size)
	var rect := outer.grow(-inset)
	if rect.size.x <= corner_size * 2.0 or rect.size.y <= corner_size * 2.0:
		return
	# Filet intérieur, interrompu aux coins.
	var c := corner_size
	var p := rect.position
	var e := rect.end
	var thin := Color(color, 0.7)
	draw_line(Vector2(p.x + c, p.y), Vector2(e.x - c, p.y), thin, 1.0)
	draw_line(Vector2(p.x + c, e.y), Vector2(e.x - c, e.y), thin, 1.0)
	draw_line(Vector2(p.x, p.y + c), Vector2(p.x, e.y - c), thin, 1.0)
	draw_line(Vector2(e.x, p.y + c), Vector2(e.x, e.y - c), thin, 1.0)
	# Coins en gradins (trois marches), orientés vers l'intérieur.
	_draw_steps(p, Vector2(1, 1))
	_draw_steps(Vector2(e.x, p.y), Vector2(-1, 1))
	_draw_steps(Vector2(p.x, e.y), Vector2(1, -1))
	_draw_steps(e, Vector2(-1, -1))
	if show_top_chevron:
		var middle := Vector2(outer.get_center().x, p.y)
		var w := 14.0
		draw_colored_polygon(PackedVector2Array([middle + Vector2(-w, 0), middle + Vector2(0, w * 0.7), middle + Vector2(w, 0)]), color)
		draw_line(middle + Vector2(-w * 3.0, -3.0), middle + Vector2(w * 3.0, -3.0), color, 2.0)


## Trois marches d'escalier depuis le coin origin, dans la direction dir (±1, ±1).
func _draw_steps(origin: Vector2, dir: Vector2) -> void:
	var step := corner_size / 3.0
	var points := PackedVector2Array()
	points.append(origin + Vector2(corner_size, 0) * dir)
	for i: int in 3:
		var a := float(i) * step
		var b := float(i + 1) * step
		points.append(origin + Vector2(corner_size - a, b) * dir)
		points.append(origin + Vector2(corner_size - b, b) * dir)
	points.append(origin + Vector2(0, corner_size) * dir)
	draw_polyline(points, color, 1.5, true)
	draw_rect(Rect2(origin + Vector2(2, 2) * dir - Vector2(2, 2), Vector2(4, 4)), color)
