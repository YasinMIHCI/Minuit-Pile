class_name FurnitureFiller
## Ce qui traîne dans les tiroirs et les placards : linge plié, habits sur leurs cintres, vaisselle,
## bocaux, dossiers… Du décor seulement (les trouvailles sont posées par OpeningProps), fabriqué par
## le code à la première ouverture du meuble : rien à charger ni à enregistrer. Une même graine donne
## toujours le même rangement ; un tiroir ne change donc pas d'une boucle à l'autre.

const WHITE: Color = Color(0.93, 0.91, 0.86)
const CREAM: Color = Color(0.9, 0.84, 0.7)
const PAPER: Color = Color(0.92, 0.88, 0.76)
const SILVER: Color = Color(0.72, 0.74, 0.77)
const IRON: Color = Color(0.32, 0.33, 0.36)
const GOLD: Color = Color(0.83, 0.65, 0.3)
const WOOD: Color = Color(0.5, 0.33, 0.2)
const DARK: Color = Color(0.14, 0.13, 0.15)
const LINEN: Array[Color] = [Color(0.93, 0.91, 0.86), Color(0.78, 0.84, 0.9), Color(0.9, 0.76, 0.74), Color(0.88, 0.83, 0.68), Color(0.72, 0.8, 0.72)]
const SUITS: Array[Color] = [Color(0.16, 0.18, 0.27), Color(0.14, 0.13, 0.15), Color(0.42, 0.14, 0.19), Color(0.2, 0.33, 0.29), Color(0.55, 0.45, 0.32), Color(0.35, 0.33, 0.37)]
const GLASS: Array[Color] = [Color(0.18, 0.33, 0.22), Color(0.45, 0.25, 0.1), Color(0.3, 0.14, 0.2)]
const JAMS: Array[Color] = [Color(0.6, 0.16, 0.16), Color(0.85, 0.53, 0.18), Color(0.4, 0.5, 0.22), Color(0.86, 0.76, 0.5)]
const FOLDERS: Array[Color] = [Color(0.86, 0.77, 0.56), Color(0.86, 0.77, 0.56), Color(0.55, 0.65, 0.52), Color(0.8, 0.55, 0.48)]

## La place laissée à une trouvaille : la moitié du tiroir ou de l'étagère, à droite pour celui qui
## regarde le meuble (la droite est vers -X).
const FIND_SHARE: float = 0.56

var _tools: Dictionary[Color, SurfaceTool] = {}
var _rng := RandomNumberGenerator.new()


## Ce que contient d'habitude un meuble.
static func default_kind(model_id: String, part_name: String) -> String:
	match model_id:
		"nightstand":
			return "night"
		"chest_drawers":
			return "linen"
		"wardrobe":
			return "clothes" if part_name == "DoorLeft" else "linen"
		"desk_minister", "phone_table":
			return "papers"
		"filing_cabinet":
			return "files"
		"writing_desk":
			return "papers" if part_name == "Drawer" else "stationery"
		"map_cabinet":
			return "maps"
		"dresser_kitchen":
			if part_name.begins_with("Drawer"):
				return "cutlery" if part_name in ["Drawer1", "Drawer2"] else "linen"
			return "jars" if part_name in ["Door1", "Door2"] else "dishes"
		"icebox":
			return "ice" if part_name == "DoorTop" else "food"
		"workbench_garage":
			return "tools"
		"dressing_table":
			return "cosmetics"
		"sideboard_deco":
			return "bottles" if part_name == "Door4" else "dishes"
	return ""


## Fabrique le décor d'une partie. find_shelf : l'étagère de la trouvaille (0 pour un tiroir), -1 sans.
static func make(kind: String, part: Dictionary, find_shelf: int, random_seed: int) -> Node3D:
	var filler := FurnitureFiller.new()
	filler._rng.seed = random_seed
	var shelves := FurnitureParts.shelf_levels(part).size() if part["kind"] == "door" else 1
	for shelf: int in shelves:
		var box := FurnitureParts.content_box(part, shelf)
		if shelf == find_shelf:
			var kept := box.size.x * FIND_SHARE
			box = AABB(box.position + Vector3(kept, 0, 0), box.size - Vector3(kept, 0, 0))
		filler._fill(kind, box, shelf, shelf == shelves - 1 and shelves > 1)
	return filler._commit()


## La place d'une trouvaille : l'autre moitié.
static func find_box(part: Dictionary, shelf: int) -> AABB:
	var box := FurnitureParts.content_box(part, shelf)
	return AABB(box.position, Vector3(box.size.x * FIND_SHARE, box.size.y, box.size.z))


func _fill(kind: String, box: AABB, shelf: int, is_top: bool) -> void:
	match kind:
		"linen":
			_linen(box, LINEN)
		"towels":
			_linen(box, [WHITE, WHITE, LINEN[1]])
		"clothes":
			if is_top:
				_hats(box)
			else:
				_clothes(box)
		"night":
			_night(box)
		"papers":
			_papers(box)
		"stationery":
			_stationery(box)
		"files":
			_files(box)
		"maps":
			_maps(box)
		"cutlery":
			_cutlery(box)
		"dishes":
			_dishes(box)
		"jars":
			_jars(box)
		"bottles":
			_bottles(box)
		"ice":
			_ice(box)
		"food":
			_food(box, shelf)
		"tools":
			_tools_mess(box)
		"cosmetics":
			_cosmetics(box)


# --- Les rangements -------------------------------------------------------------------------

## Des piles de linge plié, en rangs.
func _linen(box: AABB, colors: Array) -> void:
	var columns := maxi(1, floori(box.size.x / 0.23))
	var rows := maxi(1, floori(box.size.z / 0.26))
	for column: int in columns:
		for row: int in mini(rows, 2):
			var center := Vector3(box.position.x + box.size.x * (column + 0.5) / columns, box.position.y, box.position.z + box.size.z * (row + 0.5) / mini(rows, 2))
			var width := minf(0.2, box.size.x / columns * 0.88)
			var depth := minf(0.24, box.size.z / mini(rows, 2) * 0.88)
			var color: Color = colors[_rng.randi_range(0, colors.size() - 1)]
			var height := 0.0
			var limit := minf(box.size.y * 0.8, 0.17)
			for i: int in _rng.randi_range(2, 5):
				var thick := _rng.randf_range(0.018, 0.028)
				if height + thick > limit:
					break
				if _rng.randf() < 0.3:
					color = colors[_rng.randi_range(0, colors.size() - 1)]
				var tint := color.darkened(_rng.randf_range(0.0, 0.09))
				_box(tint, center + Vector3(_rng.randf_range(-0.006, 0.006), height + thick * 0.5, _rng.randf_range(-0.006, 0.006)),
					Vector3(width, thick * 0.86, depth), _rng.randf_range(-4.0, 4.0))
				# Le pli, sur le devant.
				_box(tint.darkened(0.12), center + Vector3(0, height + thick * 0.5, -depth * 0.5), Vector3(width * 0.97, thick * 0.2, 0.004))
				height += thick


## Des habits sur leurs cintres, et des souliers dessous.
func _clothes(box: AABB) -> void:
	var rail := box.end.y - 0.07
	var middle_z := box.get_center().z
	_cylinder(GOLD, Vector3(box.get_center().x, rail, middle_z), 0.011, 0.011, box.size.x, Vector3(0, 0, 90))
	var count := maxi(2, floori(box.size.x / 0.078))
	for i: int in count:
		var x := box.position.x + box.size.x * (i + 0.5) / count
		var color := SUITS[_rng.randi_range(0, SUITS.size() - 1)]
		var length := _rng.randf_range(0.62, 0.98)
		var half := minf(0.21, box.size.z * 0.48)
		var top := rail - 0.05
		_cylinder(IRON, Vector3(x, rail - 0.02, middle_z), 0.003, 0.003, 0.06)
		# La silhouette d'un vêtement vu de côté : les épaules tombent, le bas s'évase un peu.
		var outline := PackedVector2Array([Vector2(-0.045, top), Vector2(0.045, top), Vector2(half, top - 0.075), Vector2(half * 0.93, top - 0.4),
			Vector2(half * 0.98, top - length), Vector2(-half * 0.98, top - length), Vector2(-half * 0.93, top - 0.4), Vector2(-half, top - 0.075)])
		_extrude_side(color, outline, x, _rng.randf_range(0.032, 0.05), middle_z)
		_box(color.darkened(0.25), Vector3(x, top - length * 0.45, middle_z - half * 0.965), Vector3(0.006, length * 0.5, 0.006))
	var pairs := maxi(1, floori(box.size.x / 0.2))
	for i: int in pairs:
		var x := box.position.x + box.size.x * (i + 0.5) / pairs
		var color := DARK if _rng.randf() < 0.6 else Color(0.36, 0.2, 0.12)
		for side: float in [-1.0, 1.0]:
			_box(color, Vector3(x + side * 0.047, box.position.y + 0.028, middle_z), Vector3(0.075, 0.034, 0.25))
			_box(color, Vector3(x + side * 0.047, box.position.y + 0.06, middle_z + 0.07), Vector3(0.07, 0.05, 0.11))
			_box(DARK, Vector3(x + side * 0.047, box.position.y + 0.008, middle_z + 0.09), Vector3(0.07, 0.016, 0.06))


## Un carton à chapeau, ou un chapeau.
func _hats(box: AABB) -> void:
	var center := box.get_center()
	center.y = box.position.y
	var radius := minf(0.15, box.size.x * 0.42)
	if _rng.randf() < 0.5:
		var color := LINEN[_rng.randi_range(1, 4)]
		_cylinder(color, center + Vector3(0, 0.065, 0), radius, radius, 0.13)
		_cylinder(color.darkened(0.2), center + Vector3(0, 0.137, 0), radius * 1.04, radius * 1.04, 0.03)
	else:
		var color := SUITS[_rng.randi_range(0, SUITS.size() - 1)]
		_cylinder(color, center + Vector3(0, 0.006, 0), radius, radius, 0.012)
		_cylinder(color, center + Vector3(0, 0.07, 0), radius * 0.52, radius * 0.6, 0.12)
		_cylinder(color.darkened(0.45), center + Vector3(0, 0.03, 0), radius * 0.615, radius * 0.62, 0.03)


## Une table de nuit : un livre, un mouchoir, un tube de comprimés.
func _night(box: AABB) -> void:
	var color := SUITS[_rng.randi_range(2, 4)]
	var y := box.position.y
	var book := Vector3(box.end.x - minf(0.09, box.size.x * 0.5), y, box.position.z + box.size.z * 0.6)
	var yaw := _rng.randf_range(-18.0, 18.0)
	_box(color, book + Vector3(0, 0.004, 0), Vector3(0.125, 0.006, 0.18), yaw)
	_box(PAPER, book + Vector3(0, 0.019, 0), Vector3(0.115, 0.024, 0.172), yaw)
	_box(color, book + Vector3(0, 0.034, 0), Vector3(0.125, 0.006, 0.18), yaw)
	_box(GOLD, book + Vector3(0, 0.038, 0), Vector3(0.06, 0.002, 0.02), yaw)
	if box.size.x > 0.25:
		var cloth := Vector3(box.position.x + 0.09, y, box.position.z + box.size.z * 0.35)
		_box(WHITE, cloth + Vector3(0, 0.006, 0), Vector3(0.12, 0.012, 0.12), 12.0)
		_box(LINEN[1], cloth + Vector3(0, 0.014, 0), Vector3(0.1, 0.005, 0.1), 57.0)
	_cylinder(Color(0.45, 0.25, 0.1), Vector3(box.end.x - 0.045, y + 0.03, box.position.z + 0.045), 0.016, 0.016, 0.06)
	_cylinder(WHITE, Vector3(box.end.x - 0.045, y + 0.066, box.position.z + 0.045), 0.017, 0.017, 0.014)


## Des papiers en piles, une enveloppe, un crayon.
func _papers(box: AABB) -> void:
	var columns := maxi(1, floori(box.size.x / 0.26))
	for column: int in columns:
		var center := Vector3(box.position.x + box.size.x * (column + 0.5) / columns, box.position.y, box.position.z + minf(box.size.z * 0.5, 0.16) + _rng.randf_range(-0.01, 0.01))
		var width := minf(0.21, box.size.x / columns * 0.86)
		var depth := minf(0.28, box.size.z * 0.86)
		var height := 0.0
		for i: int in _rng.randi_range(2, 4):
			var thick := _rng.randf_range(0.003, 0.012)
			_box(PAPER.darkened(_rng.randf_range(0.0, 0.12)), center + Vector3(0, height + thick * 0.5, 0), Vector3(width, thick, depth), _rng.randf_range(-7.0, 7.0))
			height += thick
		# Quelques lignes d'écriture.
		for i: int in 5:
			_box(Color(0.3, 0.3, 0.42), center + Vector3(width * _rng.randf_range(-0.04, 0.04), height + 0.0008, depth * (-0.3 + 0.14 * i)), Vector3(width * _rng.randf_range(0.5, 0.75), 0.0012, 0.004))
		if column % 2 == 1:
			_cylinder(GOLD, center + Vector3(0, height + 0.005, -depth * 0.15), 0.004, 0.004, 0.17, Vector3(90, 35, 0))


func _stationery(box: AABB) -> void:
	var y := box.position.y
	for i: int in 3:
		var width := minf(0.115, box.size.x * 0.75)
		_box(PAPER.darkened(0.05 * i), Vector3(box.end.x - width * 0.6, y + 0.004 + 0.006 * i, box.position.z + box.size.z * 0.5), Vector3(width, 0.005, 0.078), _rng.randf_range(-8.0, 8.0))
	if box.size.x > 0.18:
		_box(Color(0.42, 0.14, 0.19), Vector3(box.position.x + 0.05, y + 0.012, box.position.z + 0.05), Vector3(0.05, 0.024, 0.035), 8.0)
		_cylinder(DARK, Vector3(box.position.x + 0.1, y + 0.006, box.position.z + 0.075), 0.005, 0.005, 0.13, Vector3(90, 70, 0))


## Des chemises de carton, debout l'une derrière l'autre.
func _files(box: AABB) -> void:
	var z := box.position.z + 0.02
	var index := 0
	while z < box.end.z:
		var color := FOLDERS[_rng.randi_range(0, FOLDERS.size() - 1)]
		var height := box.size.y * _rng.randf_range(0.8, 0.9)
		_box(color, Vector3(box.get_center().x, box.position.y + height * 0.5, z), Vector3(box.size.x * 0.94, height, 0.005))
		_box(PAPER, Vector3(box.position.x + box.size.x * (0.18 + 0.22 * (index % 4)), box.position.y + height + 0.008, z), Vector3(0.06, 0.018, 0.003))
		z += _rng.randf_range(0.011, 0.024)
		index += 1


## Une grande carte à plat, avec ses côtes et ses routes.
func _maps(box: AABB) -> void:
	var center := box.get_center()
	center.y = box.position.y
	var size := Vector3(minf(box.size.x * 0.94, 0.9), 0.003, box.size.z * 0.92)
	for i: int in 3:
		_box(PAPER.darkened(0.06 * i), center + Vector3(0.012 * i, 0.002 + 0.003 * (2 - i), 0.004 * i), size, 0.6 * i)
	var ink: Array[Color] = [Color(0.3, 0.42, 0.5), Color(0.62, 0.3, 0.2), Color(0.42, 0.5, 0.32)]
	for i: int in 14:
		var at := center + Vector3(_rng.randf_range(-0.38, 0.38) * size.x, 0.0095, _rng.randf_range(-0.34, 0.34) * size.z)
		_box(ink[i % 3], at, Vector3(_rng.randf_range(0.04, 0.13) * size.x, 0.0012, 0.004), _rng.randf_range(0.0, 180.0))


func _cutlery(box: AABB) -> void:
	var lanes := maxi(2, floori(box.size.x / 0.07))
	for lane: int in lanes:
		var x := box.position.x + box.size.x * (lane + 0.5) / lanes
		if lane > 0:
			_box(WOOD, Vector3(box.position.x + box.size.x * lane / lanes, box.position.y + 0.02, box.get_center().z), Vector3(0.006, 0.04, box.size.z * 0.98))
		for i: int in 4:
			var at := Vector3(x + _rng.randf_range(-0.012, 0.012), box.position.y + 0.004 + 0.005 * i, box.position.z + 0.11 + _rng.randf_range(-0.01, 0.01))
			var yaw := _rng.randf_range(-6.0, 6.0)
			_box(SILVER, at, Vector3(0.008, 0.003, 0.17), yaw)
			_box(SILVER, at + Vector3(0, 0, 0.065), Vector3(0.022 if lane % 3 != 2 else 0.013, 0.004, 0.05), yaw)


func _dishes(box: AABB) -> void:
	var radius := minf(0.115, box.size.x * 0.4)
	var count := maxi(1, floori(box.size.x / (radius * 2.15)))
	for i: int in count:
		var at := Vector3(box.position.x + box.size.x * (i + 0.5) / count, box.position.y, box.position.z + radius + 0.03)
		if _rng.randf() < 0.7:
			for plate: int in _rng.randi_range(4, 9):
				_cylinder(WHITE, at + Vector3(0, 0.006 + 0.011 * plate, 0), radius, radius * 0.62, 0.008)
		else:
			_cylinder(WHITE, at + Vector3(0, 0.05, 0), radius * 0.95, radius * 0.5, 0.1)
			_cylinder(GOLD, at + Vector3(0, 0.097, 0), radius * 0.965, radius * 0.95, 0.006)


func _jars(box: AABB) -> void:
	var count := maxi(1, floori(box.size.x / 0.1))
	for row: int in 2:
		for i: int in count:
			var at := Vector3(box.position.x + box.size.x * (i + 0.5) / count, box.position.y, box.position.z + 0.06 + 0.11 * row)
			var height := minf(_rng.randf_range(0.1, 0.15), box.size.y * 0.75)
			_cylinder(JAMS[_rng.randi_range(0, JAMS.size() - 1)], at + Vector3(0, height * 0.5, 0), 0.04, 0.04, height)
			_cylinder(CREAM, at + Vector3(0, height * 0.5, 0), 0.0408, 0.0408, height * 0.3)
			_cylinder(WHITE, at + Vector3(0, height + 0.008, 0), 0.043, 0.043, 0.016)


func _bottles(box: AABB) -> void:
	var count := maxi(1, floori(box.size.x / 0.095))
	var height := minf(0.2, box.size.y * 0.6)
	for row: int in 2:
		for i: int in count:
			if _rng.randf() < 0.15:
				continue
			var at := Vector3(box.position.x + box.size.x * (i + 0.5) / count, box.position.y, box.position.z + 0.06 + 0.1 * row)
			var color := GLASS[_rng.randi_range(0, GLASS.size() - 1)]
			_cylinder(color, at + Vector3(0, height * 0.5, 0), 0.036, 0.036, height)
			_cylinder(color, at + Vector3(0, height * 1.08, 0), 0.013, 0.034, height * 0.16)
			_cylinder(color, at + Vector3(0, height * 1.27, 0), 0.012, 0.013, height * 0.26)
			_cylinder(PAPER, at + Vector3(0, height * 0.45, 0), 0.0368, 0.0368, height * 0.4)


## Le pain de glace qui refroidit la glacière.
func _ice(box: AABB) -> void:
	var center := box.get_center()
	_box(Color(0.8, 0.91, 0.96), Vector3(center.x, box.position.y + 0.12, box.position.z + 0.17), Vector3(minf(0.27, box.size.x * 0.82), 0.24, 0.24), 3.0)
	_box(Color(0.88, 0.95, 0.98), Vector3(center.x + box.size.x * 0.05, box.position.y + 0.27, box.position.z + 0.16), Vector3(minf(0.14, box.size.x * 0.5), 0.07, 0.13), 24.0)
	for i: int in 4:
		_box(Color(0.86, 0.94, 0.98), Vector3(center.x + _rng.randf_range(-0.35, 0.35) * box.size.x, box.position.y + 0.013, box.position.z + 0.025), Vector3(0.03, 0.026, 0.03), _rng.randf_range(0.0, 90.0))


func _food(box: AABB, shelf: int) -> void:
	var y := box.position.y
	var z := box.position.z + 0.11
	var left := box.end.x - box.size.x * 0.28
	var right := box.position.x + box.size.x * 0.28
	match shelf % 3:
		0:
			for x: float in [left, right]:
				_cylinder(WHITE, Vector3(x, y + 0.09, z), 0.042, 0.045, 0.18)
				_cylinder(WHITE, Vector3(x, y + 0.2, z), 0.02, 0.04, 0.04)
				_cylinder(Color(0.7, 0.2, 0.18), Vector3(x, y + 0.227, z), 0.024, 0.024, 0.014)
		1:
			_cylinder(WHITE, Vector3(left, y + 0.006, z), 0.08, 0.06, 0.012)
			_box(Color(0.95, 0.85, 0.5), Vector3(left, y + 0.035, z), Vector3(0.1, 0.045, 0.06), 10.0)
			_cylinder(WHITE, Vector3(right, y + 0.03, z), 0.08, 0.045, 0.06)
			for i: int in 5:
				_ball(CREAM, Vector3(right + cos(i * 1.26) * 0.036, y + 0.068, z + sin(i * 1.26) * 0.036), 0.022)
		2:
			_cylinder(Color(0.9, 0.78, 0.45), Vector3(left, y + 0.035, z), 0.075, 0.075, 0.07)
			_box(Color(0.72, 0.36, 0.33), Vector3(right, y + 0.04, z), Vector3(0.13, 0.07, 0.09), -14.0)
			_box(WHITE, Vector3(right, y + 0.003, z), Vector3(0.17, 0.006, 0.13), -14.0)


func _tools_mess(box: AABB) -> void:
	var y := box.position.y
	for i: int in maxi(2, floori(box.size.x / 0.06)):
		var at := Vector3(box.position.x + 0.04 + _rng.randf() * (box.size.x - 0.08), y + 0.006 + 0.004 * (i % 3), box.position.z + 0.04 + _rng.randf() * (box.size.z - 0.1))
		var yaw := _rng.randf_range(20.0, 160.0)
		_box(IRON if i % 2 == 0 else SILVER, at, Vector3(0.012, 0.008, _rng.randf_range(0.1, 0.17)), yaw)
	for i: int in 2:
		_cylinder(Color(0.6, 0.22, 0.16) if i == 0 else Color(0.25, 0.36, 0.42), Vector3(box.end.x - 0.05 - 0.09 * i, y + 0.025, box.position.z + box.size.z * 0.7), 0.035, 0.035, 0.05)


func _cosmetics(box: AABB) -> void:
	var y := box.position.y
	var pots: Array[Color] = [Color(0.86, 0.56, 0.6), GOLD, WHITE, Color(0.55, 0.2, 0.3)]
	for i: int in maxi(2, floori(box.size.x / 0.075)):
		var at := Vector3(box.position.x + 0.03 + (box.size.x - 0.06) * _rng.randf(), y, box.position.z + 0.04 + 0.07 * (i % 3))
		var radius := _rng.randf_range(0.015, 0.027)
		var height := _rng.randf_range(0.02, 0.055)
		_cylinder(pots[_rng.randi_range(0, 3)], at + Vector3(0, height * 0.5, 0), radius, radius, height)
		_cylinder(GOLD, at + Vector3(0, height + 0.004, 0), radius * 1.05, radius * 1.05, 0.008)
	_box(LINEN[2], Vector3(box.end.x - box.size.x * 0.3, y + 0.005, box.end.z - 0.06), Vector3(minf(0.13, box.size.x * 0.5), 0.01, 0.08), 14.0)


# --- Les formes -----------------------------------------------------------------------------

func _box(color: Color, center: Vector3, size: Vector3, yaw: float = 0.0) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_append(color, mesh, Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), center))


func _cylinder(color: Color, center: Vector3, top: float, bottom: float, height: float, degrees: Vector3 = Vector3.ZERO) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 14
	mesh.rings = 0
	_append(color, mesh, Transform3D(Basis.from_euler(Vector3(deg_to_rad(degrees.x), deg_to_rad(degrees.y), deg_to_rad(degrees.z))), center))


func _ball(color: Color, center: Vector3, radius: float) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.3
	mesh.radial_segments = 10
	mesh.rings = 5
	_append(color, mesh, Transform3D(Basis.IDENTITY, center))


func _append(color: Color, mesh: PrimitiveMesh, at: Transform3D) -> void:
	_tool(color).append_from(mesh, 0, at)


func _tool(color: Color) -> SurfaceTool:
	if not _tools.has(color):
		_tools[color] = SurfaceTool.new()
		_tools[color].begin(Mesh.PRIMITIVE_TRIANGLES)
	return _tools[color]


## Une silhouette (z, y) à laquelle on donne une épaisseur selon X.
func _extrude_side(color: Color, outline: PackedVector2Array, x: float, thickness: float, middle_z: float) -> void:
	var faces := SurfaceTool.new()
	faces.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(point: Vector2, side: float) -> Vector3: return Vector3(x + thickness * 0.5 * side, point.y, middle_z + point.x)
	var triangles := Geometry2D.triangulate_polygon(outline)
	for side: float in [-1.0, 1.0]:
		for i: int in range(0, triangles.size(), 3):
			var corners: Array[Vector3] = [at.call(outline[triangles[i]], side), at.call(outline[triangles[i + 1]], side), at.call(outline[triangles[i + 2]], side)]
			_triangle(faces, corners, Vector3(side, 0, 0))
	for i: int in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var normal := Vector3(0, (b.x - a.x), -(b.y - a.y)).normalized()
		if normal.dot(Vector3(0, (a.y + b.y) * 0.5, (a.x + b.x) * 0.5) - Vector3(0, outline[4].y * 0.5 + outline[0].y * 0.5, 0)) < 0.0:
			normal = -normal
		_triangle(faces, [at.call(a, -1.0), at.call(b, -1.0), at.call(b, 1.0)], normal)
		_triangle(faces, [at.call(a, -1.0), at.call(b, 1.0), at.call(a, 1.0)], normal)
	_tool(color).append_from(faces.commit(), 0, Transform3D.IDENTITY)


## Un triangle tourné vers sa normale (Godot : l'avant tourne dans le sens des aiguilles d'une montre).
func _triangle(tool: SurfaceTool, corners: Array[Vector3], normal: Vector3) -> void:
	if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(normal) > 0.0:
		corners = [corners[0], corners[2], corners[1]]
	for corner: Vector3 in corners:
		tool.set_normal(normal)
		tool.add_vertex(corner)


func _commit() -> Node3D:
	var root := Node3D.new()
	root.name = "Filler"
	if _tools.is_empty():
		return root
	var mesh := ArrayMesh.new()
	for color: Color in _tools:
		_tools[color].commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, ToonMaterial.make(color))
	var instance := MeshInstance3D.new()
	instance.name = "Things"
	instance.mesh = mesh
	# Au fond d'un tiroir, une ombre de plus ne se verrait pas.
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(instance)
	return root
