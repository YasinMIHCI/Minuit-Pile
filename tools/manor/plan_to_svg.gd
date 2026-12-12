extends SceneTree
## Dessine le plan du rez-de-chaussée (world/manor/manor_plan.gd) en image SVG : docs/plan_rdc.svg.
## Pièces, ouvertures, escaliers, spots (points) et meubles principaux, vus de dessus, nord en haut.
## Commande : <Godot_console.exe> --headless --path . -s res://tools/manor/plan_to_svg.gd

const OUTPUT: String = "res://docs/plan_rdc.svg"
## La zone dessinée (le manoir et ses abords), en mètres.
const VIEW: Rect2 = Rect2(-30.0, -30.0, 72.0, 40.0)
const SCALE: float = 16.0
const ROOM_COLORS: Dictionary[String, String] = {
	"hall": "#efe6cf", "salon": "#dfe8d6", "salle_a_manger": "#ecd3cd", "fumoir": "#cfdcd2",
	"bibliotheque": "#e4d4bf", "salle_de_bal": "#f6eccd", "loge": "#ecd6da", "serre": "#d6ecef",
	"couloir_service": "#e6e6e2", "office": "#e6e6e2", "cuisine": "#e6e6e2", "chambre_noire": "#d9a59c",
	"garage": "#d8d8d8",
}


func _initialize() -> void:
	var plan := ManorPlan.get_plan()
	var svg := PackedStringArray()
	var width := VIEW.size.x * SCALE
	var height := VIEW.size.y * SCALE
	svg.append('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d" font-family="sans-serif">' % [width, height, width, height])
	svg.append('<rect width="100%" height="100%" fill="#7a9a6a"/>')
	for zone: Dictionary in plan["zones"]:
		if String(zone["id"]) == "terrasse":
			svg.append(_rect(ManorBuilder.rect_of(zone), "#c9c2b0", "#8a8270", 1.0))
	for room: Dictionary in plan["rooms"]:
		var rect := ManorBuilder.rect_of(room)
		svg.append(_rect(rect, ROOM_COLORS.get(String(room["id"]), "#eeeeee"), "#2b2b2b", 3.0))
	for platform: Dictionary in plan["platforms"]:
		if float(platform["top"]) > 1.0:
			svg.append(_rect(ManorBuilder.rect_of(platform), "none", "#7a5a3a", 1.5, "6,4"))
	for flight: Dictionary in plan["stairs"]:
		var rect := ManorBuilder.rect_of(flight)
		svg.append(_rect(rect, "#b89a78", "#5a4028", 1.0))
	for opening: Dictionary in plan["openings"]:
		svg.append(_opening(opening))
	for spot: Dictionary in plan["spots"]:
		var point := _to_px(Vector2(float(spot["at"][0]), float(spot["at"][1])))
		if not VIEW.has_point(Vector2(float(spot["at"][0]), float(spot["at"][1]))):
			continue
		var upper := spot.has("y") and float(spot["y"]) > 1.0
		svg.append('<circle cx="%.1f" cy="%.1f" r="3" fill="%s"/>' % [point.x, point.y, "#2060c0" if upper else "#c03030"])
	for room: Dictionary in plan["rooms"]:
		var rect := ManorBuilder.rect_of(room)
		var center := _to_px(rect.get_center())
		var label := String(room["id"]).replace("_", " ")
		svg.append('<text x="%.1f" y="%.1f" font-size="13" text-anchor="middle" fill="#202020" font-weight="bold">%s</text>' % [center.x, center.y, label])
	svg.append('<text x="10" y="20" font-size="14" fill="#ffffff">Manoir des Aubiers : rez-de-chaussée (nord en haut, 1 carreau = 1 m). Points rouges : spots ; bleus : à l\'étage (palier, galerie).</text>')
	svg.append('<text x="10" y="%d" font-size="14" fill="#ffffff">Cour et grille au sud (en bas) ; terrasse et jardin au nord (en haut). Tirets : palier et galerie (4,5 m).</text>' % (height - 10))
	svg.append("</svg>")
	var file := FileAccess.open(OUTPUT, FileAccess.WRITE)
	file.store_string("\n".join(svg) + "\n")
	file.close()
	print("Plan dessiné : " + OUTPUT)
	quit(0)


func _to_px(point: Vector2) -> Vector2:
	return (point - VIEW.position) * SCALE


func _rect(rect: Rect2, fill: String, stroke: String, stroke_width: float, dash: String = "") -> String:
	var a := _to_px(rect.position)
	var dash_attribute := (' stroke-dasharray="%s"' % dash) if not dash.is_empty() else ""
	return '<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="%s" stroke="%s" stroke-width="%.1f"%s/>' % [a.x, a.y, rect.size.x * SCALE, rect.size.y * SCALE, fill, stroke, stroke_width, dash_attribute]


func _opening(opening: Dictionary) -> String:
	var at := Vector2(float(opening["at"][0]), float(opening["at"][1]))
	var width := float(opening.get("width", 1.5))
	var kind := String(opening.get("kind", "arch"))
	var upper := float(opening.get("sill", 0.0)) > 1.5 and kind != "window"
	if kind == "window" and float(opening.get("sill", 0.0)) > 1.5:
		return ""
	var color := {"door": "#8a5a2a", "arch": "#f0f0f0", "window": "#8ab8e0", "french": "#8ab8e0"}.get(kind, "#ffffff") as String
	if upper:
		color = "#2060c0"
	var door: Dictionary = opening.get("door", {})
	if bool(door.get("locked", false)):
		color = "#d02020"
	# Une ouverture est dessinée comme un petit trait épais posé sur le mur.
	var on_vertical_wall := absf(at.x - roundf(at.x * 2.0) / 2.0) < 0.01 and _is_vertical(opening)
	var a := at - (Vector2(0, width * 0.5) if on_vertical_wall else Vector2(width * 0.5, 0))
	var b := at + (Vector2(0, width * 0.5) if on_vertical_wall else Vector2(width * 0.5, 0))
	var pa := _to_px(a)
	var pb := _to_px(b)
	return '<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="%s" stroke-width="6"/>' % [pa.x, pa.y, pb.x, pb.y, color]


## Vrai si l'ouverture est sur un mur nord-sud (x constant) : son x tombe sur un bord de pièce.
func _is_vertical(opening: Dictionary) -> bool:
	var at := Vector2(float(opening["at"][0]), float(opening["at"][1]))
	for room: Dictionary in ManorPlan.get_plan()["rooms"]:
		var rect := ManorBuilder.rect_of(room)
		if (absf(at.x - rect.position.x) < 0.01 or absf(at.x - rect.end.x) < 0.01) and at.y > rect.position.y and at.y < rect.end.y:
			return true
	return false
