extends SceneTree
## Dessine le plan du manoir (world/manor/manor_plan.gd) en images SVG, une par niveau :
## docs/plan_rdc.svg, docs/plan_etage.svg et docs/plan_cave.svg.
## Pièces, ouvertures, escaliers, spots (points) vus de dessus, nord en haut.
## Couleurs des ouvertures : porte en brun, porte fermée à clé en rouge, porte secrète en violet,
## arcade en blanc, fenêtre en bleu.
## Commande : <Godot_console.exe> --headless --path . -s res://tools/manor/plan_to_svg.gd

## La zone dessinée (le manoir et ses abords), en mètres.
const VIEW: Rect2 = Rect2(-30.0, -30.0, 72.0, 40.0)
const SCALE: float = 16.0
const OUTPUTS: Dictionary[String, String] = {
	"cave": "res://docs/plan_cave.svg",
	"rdc": "res://docs/plan_rdc.svg",
	"etage": "res://docs/plan_etage.svg",
}
const TITLES: Dictionary[String, String] = {
	"cave": "cave (sol à -3,2 m)",
	"rdc": "rez-de-chaussée (sol à 0)",
	"etage": "étage (sol à 4,5 m)",
}
const ROOM_COLORS: Dictionary[String, String] = {
	"hall": "#efe6cf", "salon": "#dfe8d6", "salle_a_manger": "#ecd3cd", "fumoir": "#cfdcd2",
	"bibliotheque": "#e4d4bf", "salle_de_bal": "#f6eccd", "loge": "#ecd6da", "serre": "#d6ecef",
	"couloir_service": "#e6e6e2", "office": "#e6e6e2", "cuisine": "#e6e6e2", "chambre_noire": "#d9a59c",
	"garage": "#d8d8d8", "bureau": "#e4d4bf", "couloir_famille": "#efe6cf", "couloir_etage": "#efe6cf",
	"cave": "#bfb6a8", "passage_bibliotheque": "#a08a70", "passage_office": "#a08a70",
	"escalier_service": "#d0c8b8", "descente_cave": "#bfb6a8",
}

var _plan: Dictionary


func _initialize() -> void:
	_plan = ManorPlan.get_plan()
	for level: Dictionary in _plan["levels"]:
		_draw_level(level)
	quit(0)


func _draw_level(level: Dictionary) -> void:
	var level_id := String(level["id"])
	var low := float(level["low"])
	var high := float(level["high"])
	var svg := PackedStringArray()
	var width := VIEW.size.x * SCALE
	var height := VIEW.size.y * SCALE
	svg.append('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d" font-family="sans-serif">' % [width, height, width, height])
	svg.append('<rect width="100%%" height="100%%" fill="%s"/>' % ("#6b5e4e" if level_id == "cave" else "#7a9a6a"))
	if level_id == "rdc":
		for zone: Dictionary in _plan["zones"]:
			if String(zone["id"]) == "terrasse":
				svg.append(_rect(ManorBuilder.rect_of(zone), "#c9c2b0", "#8a8270", 1.0))
	var shown: Array[Dictionary] = []
	for room: Dictionary in _plan["rooms"]:
		var floor_y := float(room.get("floor", 0.0))
		var top := floor_y + float(room["height"])
		if minf(top, high) - maxf(floor_y, low) <= 0.05:
			continue
		shown.append(room)
		for rect: Rect2 in ManorBuilder.rects_of(room):
			svg.append(_rect(rect, ROOM_COLORS.get(String(room["id"]), "#f2ede2"), "#2b2b2b", 3.0))
		# Les rectangles d'une même pièce : on efface le trait qui les sépare.
		for rect: Rect2 in ManorBuilder.rects_of(room):
			svg.append(_rect(rect.grow(-0.12), ROOM_COLORS.get(String(room["id"]), "#f2ede2"), "none", 0.0))
	for platform: Dictionary in _plan["platforms"]:
		var y := float(platform["top"])
		if y >= low and y < high and absf(y) > 0.7 and String(platform.get("room", "")) != "cour":
			svg.append(_rect(ManorBuilder.rect_of(platform), "none", "#7a5a3a", 1.5, "6,4"))
	for flight: Dictionary in _plan["stairs"]:
		if minf(float(flight["top"]), high) - maxf(float(flight.get("bottom", 0.0)), low) <= 0.0:
			continue
		svg.append(_rect(ManorBuilder.rect_of(flight), "#b89a78", "#5a4028", 1.0))
		svg.append(_stair_arrow(flight))
	for opening: Dictionary in _plan["openings"]:
		var y := _opening_bottom(opening)
		if y + 0.01 >= low and y + 0.01 < high:
			svg.append(_opening(opening, y))
	for spot: Dictionary in _plan["spots"]:
		var at := Vector2(float(spot["at"][0]), float(spot["at"][1]))
		if not VIEW.has_point(at):
			continue
		var room_id := String(spot["id"]).get_slice(".", 0)
		var y := float(spot["y"]) if spot.has("y") else _floor_of(room_id)
		if y < low or y >= high:
			continue
		var point := _to_px(at)
		svg.append('<circle cx="%.1f" cy="%.1f" r="3" fill="#c03030"/>' % [point.x, point.y])
	for room: Dictionary in shown:
		var rect := ManorBuilder.rect_of(room)
		var center := _to_px(rect.get_center())
		var label := String(room["id"]).replace("_", " ")
		var size := 13 if rect.size.x > 3.5 else 9
		svg.append('<text x="%.1f" y="%.1f" font-size="%d" text-anchor="middle" fill="#202020" font-weight="bold">%s</text>' % [center.x, center.y, size, label])
	svg.append('<text x="10" y="20" font-size="14" fill="#ffffff">Manoir des Aubiers : %s. Nord en haut, 1 m = %d px. Points rouges : spots. Flèches : sens de la montée.</text>' % [TITLES.get(level_id, level_id), int(SCALE)])
	svg.append('<text x="10" y="%d" font-size="14" fill="#ffffff">Portes : marron (rouge = fermée à clé) ; passages : blanc ; fenêtres : bleu. Tirets : paliers et galerie.</text>' % (height - 10))
	svg.append("</svg>")
	var path := OUTPUTS.get(level_id, "res://docs/plan_%s.svg" % level_id) as String
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("\n".join(svg) + "\n")
	file.close()
	print("Plan dessiné : " + path)


func _floor_of(room_id: String) -> float:
	for room: Dictionary in _plan["rooms"]:
		if String(room["id"]) == room_id:
			return float(room.get("floor", 0.0))
	for zone: Dictionary in _plan["zones"]:
		if String(zone["id"]) == room_id:
			return float(zone.get("floor", 0.0))
	return 0.0


## Comme ManorBuilder : le sol de la première pièce nommée, plus l'appui.
func _opening_bottom(opening: Dictionary) -> float:
	for room_id: Variant in opening.get("rooms", []):
		for room: Dictionary in _plan["rooms"]:
			if String(room["id"]) == String(room_id):
				return float(room.get("floor", 0.0)) + float(opening.get("sill", 0.0))
	return float(opening.get("sill", 0.0))


func _to_px(point: Vector2) -> Vector2:
	return (point - VIEW.position) * SCALE


func _rect(rect: Rect2, fill: String, stroke: String, stroke_width: float, dash: String = "") -> String:
	var a := _to_px(rect.position)
	var dash_attribute := (' stroke-dasharray="%s"' % dash) if not dash.is_empty() else ""
	return '<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="%s" stroke="%s" stroke-width="%.1f"%s/>' % [a.x, a.y, rect.size.x * SCALE, rect.size.y * SCALE, fill, stroke, stroke_width, dash_attribute]


## Une flèche du bas vers le haut de l'escalier.
func _stair_arrow(flight: Dictionary) -> String:
	var rect := ManorBuilder.rect_of(flight)
	var c := rect.get_center()
	var from := String(flight.get("from", "S"))
	var half := (rect.size.x if from in ["E", "W"] else rect.size.y) * 0.4
	var direction: Vector2 = {"S": Vector2(0, -1), "N": Vector2(0, 1), "E": Vector2(-1, 0), "W": Vector2(1, 0)}[from]
	var a := _to_px(c - direction * half)
	var b := _to_px(c + direction * half)
	var tip_left := b - (b - a).normalized().rotated(0.5) * 8.0
	var tip_right := b - (b - a).normalized().rotated(-0.5) * 8.0
	return '<polyline points="%.1f,%.1f %.1f,%.1f %.1f,%.1f %.1f,%.1f %.1f,%.1f" fill="none" stroke="#3a2a18" stroke-width="1.5"/>' % [a.x, a.y, b.x, b.y, tip_left.x, tip_left.y, b.x, b.y, tip_right.x, tip_right.y]


func _opening(opening: Dictionary, _bottom: float) -> String:
	var at := Vector2(float(opening["at"][0]), float(opening["at"][1]))
	var width := float(opening.get("width", 1.5))
	var kind := String(opening.get("kind", "arch"))
	var color := {"door": "#8a5a2a", "arch": "#f0f0f0", "window": "#8ab8e0", "french": "#8ab8e0"}.get(kind, "#ffffff") as String
	var door: Dictionary = opening.get("door", {})
	if bool(door.get("locked", false)):
		color = "#d02020"
	# Une porte secrète (on ne la voit qu'en connaissant son souvenir) : en violet.
	if door.has("memory"):
		color = "#8a3ab9"
	# Une ouverture est dessinée comme un petit trait épais posé sur le mur.
	var on_vertical_wall := _is_vertical(opening)
	var a := at - (Vector2(0, width * 0.5) if on_vertical_wall else Vector2(width * 0.5, 0))
	var b := at + (Vector2(0, width * 0.5) if on_vertical_wall else Vector2(width * 0.5, 0))
	var pa := _to_px(a)
	var pb := _to_px(b)
	return '<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="%s" stroke-width="6"/>' % [pa.x, pa.y, pb.x, pb.y, color]


## Vrai si l'ouverture est sur un mur nord-sud (x constant) : son x tombe sur un bord de pièce.
func _is_vertical(opening: Dictionary) -> bool:
	var at := Vector2(float(opening["at"][0]), float(opening["at"][1]))
	for room: Dictionary in _plan["rooms"]:
		for rect: Rect2 in ManorBuilder.rects_of(room):
			if (absf(at.x - rect.position.x) < 0.01 or absf(at.x - rect.end.x) < 0.01) and at.y > rect.position.y - 0.01 and at.y < rect.end.y + 0.01:
				return true
	return false
