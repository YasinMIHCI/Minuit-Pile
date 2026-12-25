class_name OpeningProps
extends RefCounted
## Les meubles qui s'ouvrent, côté générateur : pose sous un meuble le nœud OpenableFurniture et ce
## qu'on trouve dedans, et construit les placards en blocs, creux, avec leurs portes.
##
## Une trouvaille se décrit dans le plan du manoir (ManorPlan.find) : la partie du meuble ("Drawer1",
## "DoorLeft"…), l'étagère pour un placard, l'allure (OpeningProps._look) et les réglages des indices
## (StoryProps._clue : "read", "pick", "show", "req"…).

const NODE_NAME: String = "Openings"
## Lu pendant l'exécution (comme les scripts de StoryProps) : il parle aux singletons du jeu, que
## l'outil n'a pas encore quand Godot le compile.
const OPENABLE_SCRIPT: String = "res://world/props/openable_furniture.gd"
## Une trouvaille se vise de loin comme de près : sa zone remplit le tiroir ou l'étagère.
const DOOR_ZONE: float = 0.05
const BOARD: float = 0.025


## Rend un meuble ouvrable. instance : le modèle posé (BlockProps.model) ; front : le devant de sa
## collision ; finds : les trouvailles (tableau de dictionnaires).
static func add_model(b: ManorBuilder, body: Node3D, instance: Node3D, model_id: String, front: float, params: Dictionary) -> void:
	var parts := FurnitureParts.parts_of(model_id)
	if instance == null or parts.is_empty():
		return
	var openings := _node(body, front, params)
	openings.set(&"model_id", model_id)
	openings.set(&"model", instance)
	_add_finds(b, openings, parts, params)


## Un placard en blocs : un caisson creux de la taille du meuble, et ses portes en façade.
## options : "mat" (le bois), "front" (le panneau des portes), "doors" (nombre), "low" et "high"
## (le bas et le haut des portes), "shelves", "fillet" (un filet doré autour des panneaux).
static func add_cupboard(b: ManorBuilder, body: Node3D, visual: Node3D, size: Vector3, options: Dictionary, params: Dictionary) -> void:
	var wood := String(options.get("mat", "wood_dark"))
	var low := float(options.get("low", 0.08))
	var high := float(options.get("high", size.y - 0.04))
	var half := size * 0.5
	b.add_box(visual, "Back", Vector3(0, size.y * 0.5, half.z - BOARD * 0.5), Vector3(size.x, size.y, BOARD), wood)
	for side: float in [-1.0, 1.0]:
		b.add_box(visual, "Side", Vector3(side * (half.x - BOARD * 0.5), size.y * 0.5, 0), Vector3(BOARD, size.y, size.z), wood)
	b.add_box(visual, "Bottom", Vector3(0, low * 0.5, 0), Vector3(size.x - BOARD, low, size.z - 0.01), wood)
	b.add_box(visual, "Ceiling", Vector3(0, (high + size.y) * 0.5, 0), Vector3(size.x - BOARD, size.y - high, size.z), wood)
	var shelves: Array = options.get("shelves", [])
	for y: float in shelves:
		b.add_box(visual, "Shelf", Vector3(0, y - 0.01, 0.02), Vector3(size.x - BOARD, 0.02, size.z - 0.06), wood)
	var split := Node3D.new()
	split.name = &"Split"
	visual.add_child(split)
	var parts: Array[Dictionary] = []
	var count := int(options.get("doors", 2))
	var width := (size.x - 0.02) / count
	for i: int in count:
		# De gauche à droite pour celui qui regarde le meuble (la gauche est vers +X). La charnière est
		# du côté le plus proche du bord ; au milieu, à gauche.
		var x1 := half.x - 0.01 - width * i
		var part := {"name": "Door%d" % (i + 1), "kind": "door", "panel": [x1 - width + 0.004, x1 - 0.004, low + 0.003, high - 0.003, -half.z - 0.02, -half.z],
			"hinge": 1 if i < count * 0.5 else -1, "slab": [-half.z, -half.z + 0.002], "depth": size.z - 0.04, "angle": 100.0, "shelves": shelves}
		parts.append(part)
		_cupboard_door(b, split, part, wood, options)
	var openings := _node(body, -half.z, params)
	openings.set(&"parts", parts)
	openings.set(&"split", split)
	if options.has("fill") and not params.has("fill"):
		var fill := {}
		for part: Dictionary in parts:
			fill[part["name"]] = options["fill"]
		openings.set(&"fill", fill)
	_add_finds(b, openings, parts, params)


static func _cupboard_door(b: ManorBuilder, split: Node3D, part: Dictionary, wood: String, options: Dictionary) -> void:
	var door := Node3D.new()
	door.name = StringName(String(part["name"]))
	door.position = FurnitureParts.origin_of(part)
	split.add_child(door)
	var panel := FurnitureParts.panel_box(part)
	var center := panel.get_center() - door.position
	b.add_box(door, "Leaf", center, panel.size, wood)
	if bool(options.get("fillet", false)):
		b.add_box(door, "Fillet", center + Vector3(0, 0, -panel.size.z * 0.5 - 0.002), Vector3(panel.size.x - 0.05, panel.size.y - 0.05, 0.008), "gold")
	b.add_box(door, "Panel", center + Vector3(0, 0, -panel.size.z * 0.5 - 0.005), Vector3(panel.size.x - 0.08, panel.size.y - 0.08, 0.01), String(options.get("front", "wood_mid")))
	var edge := -float(part["hinge"]) * (panel.size.x * 0.5 - 0.055)
	b.add_sphere(door, "Knob", center + Vector3(edge, 0, -panel.size.z * 0.5 - 0.022), 0.02, "brass")


static func _node(body: Node3D, front: float, params: Dictionary) -> Node3D:
	var openings := Node3D.new()
	openings.set_script(load(OPENABLE_SCRIPT))
	openings.name = StringName(NODE_NAME)
	openings.set(&"front", front)
	openings.set(&"fill", params.get("fill", {}))
	body.add_child(openings)
	return openings


# --- Les trouvailles ------------------------------------------------------------------------

static func _add_finds(b: ManorBuilder, openings: Node3D, parts: Array, params: Dictionary) -> void:
	for find: Dictionary in params.get("finds", []):
		var part := {}
		for candidate: Dictionary in parts:
			if candidate["name"] == find["part"]:
				part = candidate
		if part.is_empty():
			b.warnings.append("Trouvaille sans tiroir : %s" % find["part"])
			continue
		var shelf := int(find.get("shelf", 0))
		var holder := Node3D.new()
		holder.name = StringName(FurnitureParts.INSIDE_PREFIX + String(part["name"]))
		holder.set_meta(&"shelf", shelf)
		openings.add_child(holder)
		var spot := FurnitureFiller.find_box(part, shelf)
		var whole := FurnitureParts.content_box(part, shelf)
		var at := Vector3(spot.get_center().x, spot.position.y, spot.position.z + minf(spot.size.z * 0.5, 0.13))
		var zone := AABB(whole.position, Vector3(whole.size.x, maxf(minf(whole.size.y, 0.12), 0.07) + 0.03, whole.size.z))
		if part["kind"] == "door":
			# Le meuble a une collision pleine : la zone est devant, dans l'ouverture.
			zone = AABB(Vector3(whole.position.x, whole.position.y, float(openings.get(&"front")) - DOOR_ZONE), Vector3(whole.size.x, whole.size.y, DOOR_ZONE))
		var clue := find.duplicate(true)
		var center := zone.get_center() - at
		clue["zone"] = [[center.x, center.y, center.z], [zone.size.x, zone.size.y, zone.size.z]]
		clue["zone_name"] = String(find["name"])
		var node := StoryProps.make(b, "clue", clue)
		node.name = StringName(String(find["name"]) + "Find")
		node.position = at
		holder.add_child(node)
		_look(b, node.get_node(^"Look") as Node3D, String(find.get("kind", "sheet")), minf(spot.size.x, 0.3))


## L'allure d'une trouvaille, posée à plat ; room : la largeur libre.
static func _look(b: ManorBuilder, look: Node3D, kind: String, room: float) -> void:
	var pose := Node3D.new()
	pose.name = &"Pose"
	look.add_child(pose)
	match kind:
		"letters":
			for i: int in 4:
				b.add_box(pose, "Letter", Vector3(0.003 * (i % 2), 0.005 + 0.009 * i, 0), Vector3(0.15, 0.008, 0.1), "paper").rotation_degrees.y = 2.0 * (i % 3) - 2.0
			b.add_box(pose, "Ribbon", Vector3(0, 0.02, 0), Vector3(0.156, 0.042, 0.012), "velvet_red")
			b.add_box(pose, "Ribbon2", Vector3(0, 0.02, 0), Vector3(0.012, 0.042, 0.106), "velvet_red")
			b.add_box(pose, "Bow", Vector3(0.012, 0.044, 0.004), Vector3(0.05, 0.006, 0.022), "velvet_red").rotation_degrees.y = 32.0
			b.add_box(pose, "Bow2", Vector3(-0.012, 0.044, -0.004), Vector3(0.05, 0.006, 0.022), "velvet_red").rotation_degrees.y = -32.0
			pose.rotation_degrees.y = 14.0
		"letter":
			b.add_box(pose, "Envelope", Vector3(0.02, 0.003, 0.03), Vector3(0.16, 0.005, 0.105), "cloth_white").rotation_degrees.y = -12.0
			_written(b, pose, Vector3(-0.01, 0.007, -0.01), Vector2(0.14, 0.18), 7, "ink")
			pose.rotation_degrees.y = 6.0
		"photo":
			b.add_box(pose, "Frame", Vector3(0, 0.006, 0), Vector3(0.15, 0.012, 0.19), "gold")
			b.add_box(pose, "Mount", Vector3(0, 0.0125, 0), Vector3(0.132, 0.002, 0.172), "paper")
			b.add_box(pose, "Picture", Vector3(0, 0.014, 0), Vector3(0.105, 0.002, 0.14), "wood_mid")
			b.add_box(pose, "Groom", Vector3(0.018, 0.0155, -0.012), Vector3(0.026, 0.002, 0.085), "ink")
			b.add_box(pose, "Bride", Vector3(-0.016, 0.0155, -0.018), Vector3(0.036, 0.002, 0.075), "cloth_white")
			for x: float in [0.018, -0.016]:
				b.add_cylinder(pose, "Head", Vector3(x, 0.0155, 0.042), 0.011, 0.011, 0.002, "paper", 10)
			pose.rotation_degrees.y = -9.0
		"notebook":
			b.add_box(pose, "Cover", Vector3(0, 0.004, 0), Vector3(0.13, 0.006, 0.18), "ink")
			b.add_box(pose, "Pages", Vector3(-0.002, 0.014, 0), Vector3(0.12, 0.016, 0.172), "paper")
			b.add_box(pose, "Cover2", Vector3(0, 0.024, 0), Vector3(0.13, 0.005, 0.18), "ink")
			b.add_box(pose, "Label", Vector3(0, 0.0272, 0.03), Vector3(0.07, 0.0015, 0.04), "paper")
			b.add_box(pose, "Strap", Vector3(-0.045, 0.015, 0), Vector3(0.009, 0.0285, 0.183), "velvet_red")
			pose.rotation_degrees.y = 12.0
		"card":
			b.add_box(pose, "Card", Vector3(0, 0.003, 0), Vector3(0.105, 0.004, 0.07), "paper")
			b.add_box(pose, "Stripe", Vector3(0, 0.0055, 0.018), Vector3(0.105, 0.0015, 0.012), "velvet_red")
			b.add_box(pose, "Portrait", Vector3(0.03, 0.0055, -0.012), Vector3(0.028, 0.0015, 0.034), "slate")
			for i: int in 3:
				b.add_box(pose, "Line", Vector3(-0.016, 0.0055, -0.002 - 0.01 * i), Vector3(0.048, 0.0015, 0.003), "ink")
			pose.rotation_degrees.y = -15.0
		"key":
			var tag := b.add_box(pose, "Tag", Vector3(0.045, 0.003, 0.01), Vector3(0.05, 0.004, 0.03), "paper")
			tag.rotation_degrees.y = 25.0
			var key := Node3D.new()
			key.name = &"Key"
			key.position = Vector3(-0.01, 0.006, -0.01)
			key.rotation_degrees = Vector3(-90, 40, 0)
			pose.add_child(key)
			if BlockProps.model(key, "key_brass") == null:
				b.add_box(key, "Bar", Vector3.ZERO, Vector3(0.02, 0.09, 0.008), "brass")
		"form":
			_written(b, pose, Vector3(0, 0.003, 0), Vector2(minf(room * 0.8, 0.2), 0.24), 9, "ink")
			b.add_box(pose, "Stamp", Vector3(-0.05, 0.0068, -0.08), Vector3(0.045, 0.0015, 0.03), "velvet_red").rotation_degrees.y = 14.0
			pose.rotation_degrees.y = -7.0
		_:
			_written(b, pose, Vector3(0, 0.003, 0), Vector2(minf(room * 0.75, 0.19), 0.24), 8, "ink")
			pose.rotation_degrees.y = 9.0


## Une feuille écrite.
static func _written(b: ManorBuilder, parent: Node3D, center: Vector3, size: Vector2, lines: int, ink: String) -> void:
	b.add_box(parent, "Sheet", center, Vector3(size.x, 0.004, size.y), "paper")
	for i: int in lines:
		var width := size.x * (0.74 if i % 3 != 2 else 0.5)
		b.add_box(parent, "Line", center + Vector3((size.x * 0.76 - width) * 0.5, 0.0025, size.y * (0.36 - 0.72 * i / float(maxi(lines - 1, 1)))), Vector3(width, 0.0015, 0.0035), ink)
