class_name ManorPlan
extends RefCounted
## Le plan du manoir des Aubiers : la cave, le rez-de-chaussée (étape 6.1), l'étage (étape 7.2),
## la cour, la terrasse et le jardin. Dessin commenté : docs/plan_complet.md.
##
## L'outil tools/manor/build_manor.gd lit ce plan et fabrique la maquette en blocs dans
## world/manor/building.tscn (à ne pas modifier à la main : on change le plan, puis on relance l'outil).
## Commande (depuis le dossier du projet) :
##   <Godot_console.exe> --headless --path . -s res://tools/manor/build_manor.gd
##
## Unités : mètres. x vers l'est, z vers le sud, y vers le haut. La façade d'entrée regarde le sud
## (la cour, la grille), le jardin est au nord. Le sol des pièces est à 0, le jardin à -0,6.
## L'étage est à 4,5, la cave à -3,2.
## Un rectangle s'écrit [x_min, z_min, x_max, z_max]. Une pièce en L ou en T a des rectangles en
## plus dans « more ».
## « face » : où regarde un spot ou un meuble ("N", "S", "E", "W", ou un point [x, z]).

## Hauteur d'un étage (sol du palier et de la galerie).
const UPPER_FLOOR: float = 4.5
## La hauteur d'un pilastre intérieur, et celle du manteau de la cheminée du salon.
const PILASTER_HEIGHT: float = 4.15
const MANTEL_TOP: float = 1.34
## Niveau du jardin et de la cour.
const GROUND: float = -0.6
## Hauteur sous plafond d'une pièce ordinaire du rez-de-chaussée (le plancher de l'étage fait 20 cm).
const ROOM_HEIGHT: float = 4.3
## Hauteur sous plafond d'une pièce de l'étage (plafond à 8,1).
const UPPER_HEIGHT: float = 3.6
## Sol de la cave, et sa hauteur sous plafond (plafond à -0,8, dalle jusqu'à -0,6).
const CELLAR_FLOOR: float = -3.2
const CELLAR_HEIGHT: float = 2.4


static func get_plan() -> Dictionary:
	return {
		"ground": {"rect": [-48, -78, 48, 134], "top": GROUND, "mat": "ground"},
		"upper_floor": UPPER_FLOOR,
		"levels": _levels(),
		"surfaces": GardenPlan.surfaces(),
		"garden": true,
		"rooms": _rooms(),
		"zones": _zones(),
		"openings": _openings(),
		"platforms": _platforms(),
		"stairs": _stairs(),
		"spots": _spots(),
		"props": _props(),
		"lights": _lights(),
		"private_zones": _private_zones(),
		"sconces": _sconces(),
		"facade": _facade(),
	}


# --- Niveaux --------------------------------------------------------------------------

## Les murs se calculent niveau par niveau. Une pièce compte dans chaque niveau qu'elle occupe
## (le hall et la salle de bal, en double hauteur : rez-de-chaussée et étage).
## « exterior » : un mur extérieur descend jusqu'au bas du niveau (« down », la façade) ou monte
## jusqu'en haut (« up », le mur de la cave contre la terre).
static func _levels() -> Array[Dictionary]:
	return [
		{"id": "cave", "low": -1000.0, "high": GROUND, "exterior": "up"},
		{"id": "rdc", "low": GROUND, "high": ROOM_HEIGHT, "exterior": "down"},
		{"id": "etage", "low": ROOM_HEIGHT, "high": 1000.0, "exterior": "down"},
	]


# --- Pièces ---------------------------------------------------------------------------

static var _room_boxes: Array[Dictionary] = []


## La pièce où se trouve ce point (« salle_de_bal »), ou "" s'il est dehors.
static func room_at(point: Vector3) -> String:
	if _room_boxes.is_empty():
		for data: Dictionary in _rooms():
			var floor_y := float(data.get("floor", 0.0))
			for rect: Rect2 in ManorBuilder.rects_of(data):
				# Du sol (un peu en dessous) au plafond : le salon et la chambre du dessus ne se
				# chevauchent pas.
				_room_boxes.append({
					"id": String(data["id"]),
					"rect": rect,
					"bottom": floor_y - 0.3,
					"top": floor_y + float(data["height"]),
				})
	for box: Dictionary in _room_boxes:
		var inside := (box["rect"] as Rect2).has_point(Vector2(point.x, point.z))
		if inside and point.y >= float(box["bottom"]) and point.y <= float(box["top"]):
			return String(box["id"])
	return ""


static var _room_floors: Dictionary[String, String] = {}


## La matière du sol sous ce point (« parquet », « tile », « gravel », « grass »…) : elle choisit
## le bruit des pas. Dans une pièce, son sol ; dehors, les allées, la terrasse ou la pelouse.
static func floor_at(point: Vector3) -> String:
	var room_id := room_at(point)
	if room_id != "":
		if _room_floors.is_empty():
			for data: Dictionary in _rooms():
				_room_floors[String(data["id"])] = String(data.get("floor_mat", "parquet"))
		return _room_floors.get(room_id, "parquet")
	var flat := Vector2(point.x, point.z)
	for zone: Dictionary in _zones():
		if zone.has("floor_mat") and _rect2(zone["rect"] as Array).has_point(flat) and point.y > float(zone["floor"]) - 0.3:
			return String(zone["floor_mat"])
	for surface: Dictionary in GardenPlan.surfaces():
		if GardenPlan.inside(surface, flat) > 0.0:
			return String(surface["mat"])
	return "grass"


## Un rectangle [x1, z1, x2, z2] du plan.
static func _rect2(values: Array) -> Rect2:
	var start := Vector2(float(values[0]), float(values[1]))
	return Rect2(start, Vector2(float(values[2]), float(values[3])) - start)


static func room(id: String, rect: Array, options: Dictionary = {}) -> Dictionary:
	var data := {"id": id, "rect": rect, "height": ROOM_HEIGHT}
	data.merge(options, true)
	return data


static func _rooms() -> Array[Dictionary]:
	var rooms: Array[Dictionary] = [
		# Le hall : double hauteur, grand escalier, palier qui mène à la galerie de la salle de bal.
		room("hall", [-6, -8, 6, 4], {"height": 9.0, "floor_mat": "floor_marble", "wall_mat": "wall_cream"}),
		room("salon", [6, -8, 18, 4], {"floor_mat": "parquet", "wall_mat": "wall_salon"}),
		room("salle_a_manger", [18, -8, 28, 4], {"floor_mat": "parquet", "wall_mat": "wall_dining"}),
		room("fumoir", [-16, -8, -6, 4], {"floor_mat": "parquet", "wall_mat": "wall_smoke"}),
		# La bibliothèque, en L : le passage secret vers le bureau longe son mur est.
		room("bibliotheque", [-16, -20, -7.5, -8], {"more": [[-7.5, -11, -6, -8]], "floor_mat": "parquet", "wall_mat": "wall_library"}),
		# La salle de bal : double hauteur, estrade à l'est, galerie au-dessus de l'entrée.
		room("salle_de_bal", [-6, -20, 14, -8], {"height": 9.0, "floor_mat": "parquet_light", "wall_mat": "wall_ball"}),
		room("loge", [14, -20, 18, -8], {"floor_mat": "parquet", "wall_mat": "wall_loge"}),
		room("serre", [-26, -20, -16, -8], {"height": ROOM_HEIGHT, "floor_mat": "tile", "glass_walls": true, "ceiling_mat": "glass", "ambient": Color(0.35, 0.45, 0.55), "ambient_energy": 0.35}),
		# L'aile de service.
		room("couloir_service", [18, -24, 20, -8], {"height": 3.5, "floor_mat": "tile", "wall_mat": "plaster"}),
		room("office", [20, -14, 28, -9.5], {"height": 3.5, "floor_mat": "tile", "wall_mat": "plaster"}),
		room("cuisine", [20, -20, 28, -14], {"height": 3.5, "floor_mat": "tile", "wall_mat": "plaster"}),
		room("chambre_noire", [20, -24, 26, -20], {"height": 3.5, "floor_mat": "tile", "wall_mat": "darkroom", "ambient": Color(0.6, 0.15, 0.1), "ambient_energy": 0.3}),
		# Le garage, à l'est de la cour, au niveau du sol.
		room("garage", [30, -4, 38, 6], {"floor": GROUND + 0.05, "height": 3.5, "floor_mat": "stone", "wall_mat": "plaster", "roof_mat": "slate"}),
		# Les cages d'escalier, sur deux niveaux.
		room("escalier_service", [14, -26, 18, -20], {"height": UPPER_FLOOR + UPPER_HEIGHT, "floor_mat": "tile", "wall_mat": "plaster"}),
		# Les deux passages secrets (« secret » : hors de la zone de marche des personnages).
		room("passage_bibliotheque", [-7.5, -20, -6, -11], {"secret": true, "height": UPPER_FLOOR + UPPER_HEIGHT, "floor_mat": "wood_dark", "wall_mat": "plaster", "ambient_energy": 0.25}),
		room("passage_office", [20, -9.5, 28, -8], {"secret": true, "floor": CELLAR_FLOOR, "height": 3.5 - CELLAR_FLOOR, "floor_mat": "stone", "wall_mat": "cellar", "facade_mat": "cellar", "ambient_energy": 0.25}),
		room("descente_cave", [28, -14.5, 30, -8.5], {"floor": CELLAR_FLOOR, "height": 2.0 - CELLAR_FLOOR, "floor_mat": "stone", "wall_mat": "cellar", "roof_mat": "slate", "overhang": 0.12}),
	]
	rooms.append_array(_upper_rooms())
	rooms.append(room("cave", [6, -20, 28, -9.5], {"floor": CELLAR_FLOOR, "height": CELLAR_HEIGHT, "floor_mat": "stone", "wall_mat": "cellar", "facade_mat": "cellar", "ceiling_mat": "cellar", "ambient": Color(0.45, 0.42, 0.38), "ambient_energy": 0.3}))
	return rooms


## Les pièces de l'étage (sol à 4,5).
static func _upper_rooms() -> Array[Dictionary]:
	var upper := {"floor": UPPER_FLOOR, "height": UPPER_HEIGHT}
	var rooms: Array[Dictionary] = []
	var list: Array = [
		# L'aile ouest : la famille, et le bureau du maître (au-dessus de la bibliothèque).
		["couloir_famille", [-9, -11, -6, 4], {"more": [[-9, -13, -7.5, -11]], "floor_mat": "parquet", "wall_mat": "wall_cream"}],
		["bureau", [-16, -20, -7.5, -13], {"floor_mat": "parquet", "wall_mat": "wall_library"}],
		["chambre_maitre", [-16, -13, -9, -7.5], {"floor_mat": "parquet", "wall_mat": "wall_smoke"}],
		["salle_de_bains", [-16, -7.5, -9, -4.5], {"floor_mat": "tile", "wall_mat": "plaster"}],
		["chambre_madame", [-16, -4.5, -9, 0], {"floor_mat": "parquet", "wall_mat": "wall_ball"}],
		["chambre_julien", [-16, 0, -9, 4], {"floor_mat": "parquet", "wall_mat": "wall_salon"}],
		# L'aile est : les invités. Le couloir en T mène aussi à l'escalier de service.
		["couloir_etage", [6, -8, 8.5, -3.5], {"more": [[6, -3.5, 28, -1], [14, -20, 16, -3.5]], "floor_mat": "parquet", "wall_mat": "wall_cream"}],
		["chambre_depute", [6, -1, 11.5, 4], {"floor_mat": "parquet", "wall_mat": "wall_salon"}],
		["chambre_diplomate", [11.5, -1, 17, 4], {"floor_mat": "parquet", "wall_mat": "wall_dining"}],
		["chambre_banquier", [17, -1, 22.5, 4], {"floor_mat": "parquet", "wall_mat": "wall_smoke"}],
		["chambre_docteur", [22.5, -1, 28, 4], {"floor_mat": "parquet", "wall_mat": "wall_loge"}],
		["salle_de_bains_invites", [8.5, -8, 14, -3.5], {"floor_mat": "tile", "wall_mat": "plaster"}],
		["chambre_journaliste", [16, -8, 22, -3.5], {"floor_mat": "parquet", "wall_mat": "wall_salon"}],
		["chambre_photographe", [22, -8, 28, -3.5], {"floor_mat": "parquet", "wall_mat": "wall_dining"}],
		["debarras", [16, -20, 18, -8], {"floor_mat": "wood_dark", "wall_mat": "plaster"}],
	]
	for item: Array in list:
		var options := upper.duplicate()
		options.merge(item[2] as Dictionary, true)
		rooms.append(room(String(item[0]), item[1] as Array, options))
	return rooms


## Les zones extérieures (pas de murs) : elles servent aux spots et aux sols surélevés.
static func _zones() -> Array[Dictionary]:
	return [
		{"id": "cour", "rect": [-34, 4, 40, 44], "floor": GROUND},
		{"id": "jardin", "rect": [-46, -76, 46, -27.2], "floor": GROUND},
		{"id": "terrasse", "rect": [-26, -26, 14, -20], "floor": 0.0, "slab_bottom": GROUND, "floor_mat": "stone"},
		{"id": "avenue", "rect": [-6, 44, 6, 132], "floor": GROUND},
	]


# --- Ouvertures ----------------------------------------------------------------------

static func door(rooms: Array, at: Array, door_data: Dictionary, options: Dictionary = {}) -> Dictionary:
	var data := {"kind": "door", "rooms": rooms, "at": at, "width": 1.5, "height": 2.65, "door": door_data}
	data.merge(options, true)
	return data


static func arch(rooms: Array, at: Array, width: float, height: float, options: Dictionary = {}) -> Dictionary:
	var data := {"kind": "arch", "rooms": rooms, "at": at, "width": width, "height": height, "frame": true}
	data.merge(options, true)
	return data


## Une porte secrète : un rayonnage qui pivote, ou un panneau du mur. On ne peut la viser
## qu'une fois son souvenir connu (memory), et les personnages ne l'ouvrent pas en passant.
## « flip » (par défaut) : sa face visible regarde la première pièce de rooms, et la charnière
## passe de l'autre côté. « swing » : 1 ou -1, le côté où elle s'ouvre (toujours le donner :
## Godot n'enregistre pas une valeur égale à celle du script, 1, même si la scène en a une autre).
## Le panneau secret (SECRET_PANEL) remplit exactement le trou d'un mur intérieur (1 x 2,2 x 0,3).
static func secret_door(rooms: Array, at: Array, door_id: String, memory: String, scene_path: String, options: Dictionary = {}) -> Dictionary:
	var door_data := {"id": door_id, "memory": memory, "scene": scene_path, "flip": true}
	door_data.merge(options, true)
	return door(rooms, at, door_data, {"width": 1.0, "height": 2.2, "frame": false})


static func window(room_id: String, at: Array, options: Dictionary = {}) -> Dictionary:
	var data := {"kind": "window", "rooms": [room_id, ""], "at": at, "width": 1.4, "height": 2.4, "sill": 0.9}
	data.merge(options, true)
	return data


static func _openings() -> Array[Dictionary]:
	var openings: Array[Dictionary] = [
		# Hall
		door(["hall", ""], [0, 4], {"id": "entree", "open": true}, {"width": 1.6, "height": 2.8}),
		window("hall", [-3.5, 4]),
		window("hall", [3.5, 4]),
		window("hall", [-3.5, 4], {"sill": 5.4, "height": 2.4}),
		window("hall", [3.5, 4], {"sill": 5.4, "height": 2.4}),
		door(["hall", "fumoir"], [-6, 2.6], {"id": "fumoir"}),
		arch(["hall", "salon"], [6, -1], 3.0, 3.2),
		arch(["hall", "salle_de_bal"], [0, -8], 3.0, 3.2),
		# Du palier à la galerie, et les portes (fermées) de l'étage.
		arch(["hall", "salle_de_bal"], [0, -8], 2.4, 2.6, {"sill": UPPER_FLOOR}),
		door(["hall", "couloir_etage"], [6, -6.5], {"id": "etage_est"}, {"sill": UPPER_FLOOR}),
		door(["hall", "couloir_famille"], [-6, -6.5], {"id": "etage_ouest"}, {"sill": UPPER_FLOOR}),
		# Salon
		door(["salon", "salle_a_manger"], [18, -2], {"id": "salle_a_manger", "open": true}),
		door(["salon", "salle_de_bal"], [11, -8], {"id": "salon_bal", "open": true}),
		window("salon", [9, 4]),
		window("salon", [15, 4]),
		# Salle à manger
		window("salle_a_manger", [21, 4]),
		window("salle_a_manger", [25, 4]),
		window("salle_a_manger", [28, -4]),
		window("salle_a_manger", [28, 0]),
		door(["salle_a_manger", "couloir_service"], [19, -8], {"id": "service_salle_a_manger"}),
		# Fumoir
		window("fumoir", [-16, -3.5]),
		window("fumoir", [-16, 1.5]),
		window("fumoir", [-11, 4]),
		door(["fumoir", "bibliotheque"], [-11, -8], {"id": "fumoir_bibliotheque"}),
		# Bibliothèque
		door(["bibliotheque", "serre"], [-16, -14], {"id": "serre"}),
		door(["bibliotheque", "salle_de_bal"], [-6, -9.5], {"id": "bibliotheque_bal"}),
		# Le passage secret vers le bureau : un rayonnage qui pivote vers la bibliothèque. À 20 cm
		# de l'angle de l'alcôve : le mur de l'alcôve (15 cm de demi-épaisseur) ne mord pas sur le trou.
		secret_door(["bibliotheque", "passage_bibliotheque"], [-7.5, -11.7], "passage_bibliotheque", "passage_library_study", BOOKCASE_DOOR, {"swing": -1.0}),
		window("bibliotheque", [-13, -20]),
		window("bibliotheque", [-9, -20]),
		# Serre (murs de verre)
		door(["serre", ""], [-21, -20], {"id": "serre_terrasse", "open": true}),
		# Salle de bal : portes-fenêtres sur la terrasse, hautes fenêtres.
		{"kind": "french", "rooms": ["salle_de_bal", ""], "at": [-1, -20], "width": 2.0, "height": 3.2},
		{"kind": "french", "rooms": ["salle_de_bal", ""], "at": [7, -20], "width": 2.0, "height": 3.2},
		window("salle_de_bal", [3, -20], {"height": 3.0}),
		window("salle_de_bal", [11, -20], {"height": 3.0}),
		window("salle_de_bal", [-1, -20], {"sill": 5.6, "height": 2.4}),
		window("salle_de_bal", [3, -20], {"sill": 5.6, "height": 2.4}),
		window("salle_de_bal", [7, -20], {"sill": 5.6, "height": 2.4}),
		window("salle_de_bal", [11, -20], {"sill": 5.6, "height": 2.4}),
		door(["salle_de_bal", "loge"], [14, -19], {"id": "loge", "key": "loge_key", "inside_room": "loge", "inside_spot": "loge.porte"}),
		# Loge et aile de service
		door(["loge", "couloir_service"], [18, -11], {"id": "loge_service"}),
		arch(["couloir_service", "office"], [20, -11.6], 1.4, 2.6),
		door(["couloir_service", "cuisine"], [20, -17], {"id": "cuisine", "open": true}),
		door(["couloir_service", "chambre_noire"], [20, -22], {"id": "chambre_noire", "locked": true, "key": "darkroom_key", "inside_room": "chambre_noire", "inside_spot": "chambre_noire.porte"}),
		door(["couloir_service", ""], [19, -24], {"id": "sortie_service"}),
		door(["cuisine", ""], [28, -17], {"id": "cuisine_cour"}),
		window("cuisine", [27, -20], {"width": 1.2}),
		# Le passage secret de l'office vers la cave : un panneau du mur, qu'on pousse vers le passage.
		secret_door(["office", "passage_office"], [20.7, -9.5], "passage_office", "passage_cellar_office", SECRET_PANEL, {"panel_mat": "plaster", "flip": false, "swing": -1.0}),
		# L'escalier de service.
		door(["couloir_service", "escalier_service"], [18, -21], {"id": "escalier_service"}),
		arch(["escalier_service", "couloir_etage"], [15, -20], 1.4, 2.4, {"sill": UPPER_FLOOR}),
		# Garage
		arch(["garage", ""], [34, 6], 4.0, 3.0, {"frame": false}),
	]
	openings.append_array(_upper_openings())
	openings.append_array(_cellar_openings())
	return openings


## Les portes et fenêtres de l'étage. Les chambres des invités sont fermées à clé (leur occupant
## et la femme de chambre ont la clé), le bureau aussi (le maître et le majordome).
static func _upper_openings() -> Array[Dictionary]:
	var openings: Array[Dictionary] = [
		# Aile ouest
		door(["couloir_famille", "bureau"], [-8.2, -13], {"id": "bureau", "locked": true, "key": "study_key", "inside_room": "bureau", "inside_spot": "bureau.porte"}),
		door(["couloir_famille", "chambre_maitre"], [-9, -9.2], {"id": "chambre_maitre"}),
		door(["couloir_famille", "salle_de_bains"], [-9, -6], {"id": "salle_de_bains"}),
		door(["couloir_famille", "chambre_madame"], [-9, -2.3], {"id": "chambre_madame"}),
		door(["couloir_famille", "chambre_julien"], [-9, 1.5], {"id": "chambre_julien"}),
		# En haut du passage, un autre rayonnage, qui pivote vers le bureau.
		secret_door(["bureau", "passage_bibliotheque"], [-7.5, -19.3], "passage_bureau", "passage_library_study", BOOKCASE_DOOR, {"swing": -1.0}),
		window("bureau", [-14.0, -20]),
		window("bureau", [-16, -16.5]),
		window("chambre_maitre", [-16, -10.2]),
		window("salle_de_bains", [-16, -6], {"width": 1.0, "sill": 1.3, "height": 1.4}),
		window("chambre_madame", [-16, -2.3]),
		window("chambre_julien", [-16, 2]),
		window("chambre_julien", [-12.5, 4]),
		window("couloir_famille", [-7.5, 4], {"width": 1.2}),
		# Aile est
		door(["couloir_etage", "salle_de_bains_invites"], [11.2, -3.5], {"id": "salle_de_bains_invites"}),
		door(["couloir_etage", "debarras"], [16, -14], {"id": "debarras"}),
		window("couloir_etage", [28, -2.25], {"width": 1.2}),
	]
	# Les chambres des invités : [pièce, porte sur le couloir, fenêtre].
	var guest_rooms: Array = [
		["chambre_depute", [8.75, -1], [8.75, 4]],
		["chambre_diplomate", [14.25, -1], [14.25, 4]],
		["chambre_banquier", [19.75, -1], [19.75, 4]],
		["chambre_docteur", [25.25, -1], [25.25, 4]],
		["chambre_journaliste", [19.0, -3.5], [19.0, -8]],
		["chambre_photographe", [25.0, -3.5], [25.0, -8]],
	]
	for item: Array in guest_rooms:
		var room_id := String(item[0])
		openings.append(door(["couloir_etage", room_id], item[1] as Array, {"id": room_id, "locked": true, "key": "key_" + room_id, "inside_room": room_id}))
		openings.append(window(room_id, item[2] as Array))
	return openings


## La cave : la descente depuis la cour (fermée à clé, la clé est au tableau de l'office), la sortie
## du passage secret de l'office.
static func _cellar_openings() -> Array[Dictionary]:
	return [
		door(["descente_cave", ""], [29, -8.5], {"id": "cave", "locked": true, "key": "cellar_key", "inside_room": "cave"}, {"sill": GROUND - CELLAR_FLOOR}),
		arch(["cave", "descente_cave"], [28, -13.6], 1.2, 2.1, {"frame": false}),
		# En bas, un panneau du mur de la cave, qu'on pousse vers le passage.
		secret_door(["cave", "passage_office"], [26.2, -9.5], "passage_cave", "passage_cellar_office", SECRET_PANEL, {"panel_mat": "cellar", "swing": 1.0}),
	]


# --- Plateaux et escaliers -----------------------------------------------------------

static func _platforms() -> Array[Dictionary]:
	return [
		# Le palier, en haut du grand escalier.
		{"room": "hall", "name": "Palier", "rect": [-6, -8, 6, -5], "top": UPPER_FLOOR, "rails": [[-4, -5, 6, -5]], "mat": "wood_mid"},
		# La galerie, au-dessus de l'entrée de la salle de bal : c'est d'ici que part le tir.
		{"room": "salle_de_bal", "name": "Galerie", "rect": [-6, -11, 9, -8], "top": UPPER_FLOOR, "rails": [[-6, -11, 9, -11], [9, -11, 9, -8]], "mat": "wood_mid"},
		# Les paliers des escaliers cachés et de service (pleins jusqu'en bas).
		{"room": "passage_bibliotheque", "name": "PassageLanding", "rect": [-7.5, -20, -6, -18.8], "top": UPPER_FLOOR, "bottom": 0.0, "mat": "wood_dark"},
		{"room": "escalier_service", "name": "ServiceLanding", "rect": [14, -26, 18, -24.8], "top": 1.8, "bottom": 0.0, "mat": "wood_mid"},
		{"room": "escalier_service", "name": "ServiceTop", "rect": [14, -21, 16, -20], "top": UPPER_FLOOR, "rails": [[16, -21, 16, -20]], "mat": "wood_mid"},
		{"room": "passage_office", "name": "OfficeLanding", "rect": [20, -9.5, 21.4, -8], "top": 0.0, "bottom": CELLAR_FLOOR, "mat": "stone"},
		{"room": "descente_cave", "name": "CellarLanding", "rect": [28, -9.3, 30, -8.5], "top": GROUND, "bottom": CELLAR_FLOOR, "mat": "stone"},
		# L'estrade de l'orchestre et du discours.
		{"room": "salle_de_bal", "name": "Estrade", "rect": [10, -18, 14, -10], "top": 0.6, "bottom": 0.0, "mat": "wood_mid"},
		# Le perron.
		{"room": "cour", "name": "Perron", "rect": [-3, 4, 3, 5.2], "top": 0.0, "bottom": GROUND, "mat": "stone"},
		# La balustrade de la terrasse (le sol de la terrasse est une zone surélevée).
		{"room": "terrasse", "name": "TerrasseBord", "rect": [-26, -20.2, 14, -20], "top": -0.02, "bottom": GROUND, "mat": "stone",
			"rails": [[-25.8, -25.8, -3.2, -25.8], [3.2, -25.8, 13.8, -25.8], [-25.8, -25.8, -25.8, -20.5], [13.8, -25.8, 13.8, -20.5]], "rail_model": "balustrade"},
	]


static func _stairs() -> Array[Dictionary]:
	return [
		# Le grand escalier : 20 marches le long du mur ouest du hall, du sud vers le nord.
		{"room": "hall", "rect": [-6, -5, -4, 1], "from": "S", "bottom": 0.0, "top": UPPER_FLOOR, "steps": 20, "rails": ["E"], "mat": "wood_mid"},
		# L'escalier de service : deux volées, un palier à 1,8 m au nord.
		{"room": "escalier_service", "rect": [16, -24.8, 18, -22], "from": "S", "bottom": 0.0, "top": 1.8, "steps": 8, "mat": "wood_mid"},
		{"room": "escalier_service", "rect": [14, -24.8, 16, -21], "from": "N", "bottom": 1.8, "top": UPPER_FLOOR, "floor": 0.0, "steps": 12, "rails": ["E"], "mat": "wood_mid"},
		# Le passage secret de la bibliothèque au bureau : une volée droite vers le nord.
		{"room": "passage_bibliotheque", "rect": [-7.5, -18.8, -6, -12.3], "from": "S", "bottom": 0.0, "top": UPPER_FLOOR, "steps": 20, "mat": "wood_dark"},
		# Le passage secret de l'office à la cave : on descend vers l'est.
		{"room": "passage_office", "rect": [21.4, -9.5, 25.6, -8], "from": "E", "bottom": CELLAR_FLOOR, "top": 0.0, "floor": CELLAR_FLOOR, "steps": 14, "mat": "stone"},
		# La descente de cave, depuis la cour : on descend vers le nord.
		{"room": "descente_cave", "rect": [28, -12.8, 30, -9.3], "from": "N", "bottom": CELLAR_FLOOR, "top": GROUND, "floor": CELLAR_FLOOR, "steps": 12, "mat": "stone"},
		# Les marches de l'estrade (côté salle).
		{"room": "salle_de_bal", "rect": [9.1, -15.2, 10, -12.8], "from": "W", "bottom": 0.0, "top": 0.6, "steps": 3, "mat": "wood_mid"},
		# Le perron, vers la cour.
		{"room": "cour", "rect": [-3, 5.2, 3, 6.4], "from": "S", "bottom": GROUND, "top": 0.0, "floor": GROUND, "steps": 3, "mat": "stone"},
		# De la terrasse au jardin.
		{"room": "terrasse", "rect": [-3, -27.2, 3, -26], "from": "N", "bottom": GROUND, "top": 0.0, "floor": GROUND, "steps": 3, "mat": "stone"},
		# Sorties de service.
		{"room": "jardin", "rect": [18, -25.2, 20, -24], "from": "N", "bottom": GROUND, "top": 0.0, "floor": GROUND, "steps": 3, "mat": "stone"},
		{"room": "cour", "rect": [28, -17.8, 29.2, -16.2], "from": "E", "bottom": GROUND, "top": 0.0, "floor": GROUND, "steps": 3, "mat": "stone"},
	]


# --- Spots (où vont les personnages) ---------------------------------------------------

static func spot(id: String, x: float, z: float, face: Variant = "N", y: Variant = null) -> Dictionary:
	var data := {"id": id, "at": [x, z], "face": face}
	if y != null:
		data["y"] = float(y)
	return data


static func _spots() -> Array[Dictionary]:
	var spots: Array[Dictionary] = [
		# Avenue (l'arrivée en taxi)
		spot("avenue.arret", 1.6, 48.0, "N"),
		spot("avenue.lointain", 1.6, 126.0, "N"),
		# Cour
		spot("cour.grille", 0.0, 41.5, "N"),
		spot("cour.grille_2", 2.2, 38.6, "S"),
		spot("cour.perron", 0.4, 4.7, "S", 0.0),
		spot("cour.perron_gauche", -1.6, 4.7, "S", 0.0),
		spot("cour.perron_bas", 2.8, 7.4, "W"),
		spot("cour.allee", 0.0, 24.0, "S"),
		spot("cour.voitures", -11.6, 19.0, "W"),
		spot("cour.camionnette", 12.2, 9.6, "E"),
		spot("cour.poteau", 22.6, 39.0, "E"),
		spot("cour.service", 30.0, -15.0, "W"),
		spot("cour.perron_droite", 2.4, 4.7, "S", 0.0),
		spot("cour.voitures_2", -11.6, 15.4, "W"),
		spot("cour.camionnette_2", 12.2, 13.6, "E"),
		spot("cour.massif", -8.0, 10.0, "S"),
		# Terrasse
		spot("terrasse.balustrade", -1.4, -25.2, "N"),
		spot("terrasse.balustrade_2", 0.2, -25.2, "N"),
		spot("terrasse.fumeurs", 9.0, -24.4, "N"),
		spot("terrasse.fumeurs_2", 10.4, -24.4, "N"),
		spot("terrasse.balustrade_3", -4.0, -25.2, "N"),
		# Jardin
		spot("jardin.allee", 0.0, -34.0, "N"),
		spot("jardin.fontaine", -1.6, -42.3, "E"),
		spot("jardin.fontaine_2", -0.2, -42.3, "W"),
		spot("jardin.kiosque", 21.4, -50.0, "E", -0.2),
		spot("jardin.kiosque_2", 22.8, -50.0, "W", -0.2),
		spot("jardin.allee_2", 2.0, -30.0, "N"),
		spot("jardin.massif", -8.0, -36.0, "W"),
		spot("jardin.banc", -4.35, -46.0, "E"),
		spot("jardin.banc_2", 4.35, -46.0, "W"),
		spot("jardin.fontaine_3", -1.0, -40.6, "N"),
		# Garage
		spot("garage.etabli", 36.4, -2.4, "N"),
		spot("garage.voiture", 30.9, 1.0, "E"),
		# Hall
		spot("hall.entree", 0.0, 2.8, "S"),
		spot("hall.accueil", 1.6, 1.4, "S"),
		spot("hall.centre", 0.0, -1.5, "N"),
		spot("hall.horloge", 4.6, -4.2, "E"),
		spot("hall.horloge_2", 4.0, -2.9, [5.0, -4.2]),
		spot("hall.escalier", -3.3, 2.0, "N"),
		spot("hall.telephone", 4.5, 2.6, "E"),
		spot("hall.vestiaire", -4.4, 3.0, "W"),
		spot("hall.accueil_2", 2.8, 0.6, "S"),
		spot("hall.accueil_3", -1.4, 1.4, "S"),
		# Où attendent ceux qui arrivent (l'orchestre, les invités de midi).
		spot("hall.attente", 1.2, 2.4, "N"),
		spot("hall.attente_2", -0.4, 2.4, "N"),
		spot("hall.attente_3", -1.0, 0.8, "N"),
		spot("hall.attente_4", 0.4, 0.0, "N"),
		spot("hall.attente_5", 1.8, -0.4, "N"),
		spot("hall.attente_6", -1.8, -0.4, "N"),
		spot("hall.palier", -1.5, -6.4, "S", UPPER_FLOOR),
		spot("hall.palier_galerie", 0.0, -7.0, "N", UPPER_FLOOR),
		# Salon
		spot("salon.centre", 12.0, -2.5, "S"),
		spot("salon.cheminee", 12.0, 2.6, "S"),
		spot("salon.canape", 9.4, -1.45, "E"),
		spot("salon.fauteuil_1", 14.2, -2.8, "W"),
		spot("salon.fauteuil_2", 14.2, 0.8, "W"),
		spot("salon.fenetre", 15.0, 3.2, "S"),
		spot("salon.piano", 8.6, -4.1, "N"),
		spot("salon.chant", 10.6, -5.2, "S"),
		spot("salon.gramophone", 16.6, -6.4, "N"),
		spot("salon.invites", 12.6, -4.6, "S"),
		spot("salon.invites_2", 13.8, -4.4, "S"),
		spot("salon.invites_3", 11.0, -4.2, "S"),
		spot("salon.invites_4", 14.6, -5.4, "W"),
		spot("salon.invites_5", 11.8, -6.4, "S"),
		spot("salon.invites_6", 13.2, -6.6, "S"),
		spot("salon.canape_2", 9.4, -0.55, "E"),
		spot("salon.fenetre_2", 13.4, 3.0, "S"),
		spot("salon.gueridon", 7.6, 2.2, "E"),
		spot("salon.foyer", 10.6, 2.2, "N"),
		spot("salon.medecin", 13.4, 0.0, "W"),
		spot("salon.trio_sax", 9.8, -6.2, "S"),
		spot("salon.trio_trompette", 7.2, -6.2, "S"),
		spot("salon.service", 16.6, -1.0, "W"),
		spot("salon.service_2", 16.6, 1.6, "W"),
		spot("salon.service_3", 16.6, -3.6, "W"),
		# Salle à manger
		# La table de douze couverts : un bout de chaque côté, cinq places de chaque côté.
		spot("salle_a_manger.table_bout", 19.45, -2.0, "E"),
		spot("salle_a_manger.table_bout_2", 26.55, -2.0, "W"),
		spot("salle_a_manger.table_1", 20.6, -3.3, "S"),
		spot("salle_a_manger.table_2", 21.8, -3.3, "S"),
		spot("salle_a_manger.table_3", 23.0, -3.3, "S"),
		spot("salle_a_manger.table_4", 24.2, -3.3, "S"),
		spot("salle_a_manger.table_9", 25.4, -3.3, "S"),
		spot("salle_a_manger.table_5", 20.6, -0.7, "N"),
		spot("salle_a_manger.table_6", 21.8, -0.7, "N"),
		spot("salle_a_manger.table_7", 23.0, -0.7, "N"),
		spot("salle_a_manger.table_8", 24.2, -0.7, "N"),
		spot("salle_a_manger.table_10", 25.4, -0.7, "N"),
		spot("salle_a_manger.service_2", 19.4, 2.8, "S"),
		spot("salle_a_manger.service_3", 26.6, 2.6, "W"),
		spot("salle_a_manger.desserte_2", 25.2, -6.6, "N"),
		spot("salle_a_manger.desserte", 26.6, -6.0, "E"),
		spot("salle_a_manger.service", 19.4, -6.6, "S"),
		# Fumoir
		spot("fumoir.billard", -11.0, -1.8, "N"),
		spot("fumoir.bar", -13.6, -6.3, "N"),
		spot("fumoir.bar_service", -12.0, -6.3, "N"),
		spot("fumoir.fauteuils", -8.6, 0.2, "W"),
		spot("fumoir.fauteuils_2", -8.6, 2.2, "W"),
		spot("fumoir.fauteuils_3", -12.2, 1.2, "E"),
		spot("fumoir.billard_2", -11.0, -5.4, "S"),
		spot("fumoir.bar_2", -15.0, -6.3, "N"),
		spot("fumoir.fenetre", -15.2, 0.0, "W"),
		# Bibliothèque
		spot("bibliotheque.table", -11.0, -12.8, "N"),
		spot("bibliotheque.table_2", -11.0, -15.2, "S"),
		spot("bibliotheque.fauteuil", -13.6, -9.6, "E"),
		spot("bibliotheque.fenetre", -11.0, -19.0, "N"),
		spot("bibliotheque.rayonnage", -9.0, -12.9, "E"),
		spot("bibliotheque.secretaire", -14.6, -11.0, "W"),
		spot("bibliotheque.livres", -11.0, -18.6, "N"),
		spot("bibliotheque.fauteuil_2", -13.6, -16.6, "E"),
		# Salle de bal
		spot("salle_de_bal.porte", 1.6, -9.0, "N"),
		spot("salle_de_bal.pupitre", 11.15, -14.0, "W", 0.6),
		spot("salle_de_bal.pupitre_2", 10.3, -13.1, [11.15, -14.0], 0.6),
		spot("salle_de_bal.estrade", 12.0, -12.4, "W", 0.6),
		spot("salle_de_bal.estrade_sax", 12.8, -11.0, "W", 0.6),
		spot("salle_de_bal.estrade_piano", 12.8, -15.2, "W", 0.6),
		spot("salle_de_bal.pied_estrade", 8.2, -14.0, "E"),
		spot("salle_de_bal.pied_estrade_2", 8.4, -12.9, "E"),
		spot("salle_de_bal.piste", 2.6, -14.0, "E"),
		spot("salle_de_bal.piste_2", 3.4, -14.0, "W"),
		spot("salle_de_bal.piste_3", 1.0, -12.4, "S"),
		spot("salle_de_bal.piste_4", 1.0, -11.6, "N"),
		spot("salle_de_bal.buffet", 3.0, -18.2, "N"),
		spot("salle_de_bal.buffet_2", 4.6, -18.2, "N"),
		spot("salle_de_bal.regie", -4.2, -18.0, "W"),
		spot("salle_de_bal.regie_2", -4.2, -16.8, "W"),
		spot("salle_de_bal.assistance_1", 6.4, -15.6, "E"),
		spot("salle_de_bal.assistance_2", 6.4, -12.4, "E"),
		spot("salle_de_bal.assistance_3", 5.0, -16.6, "E"),
		spot("salle_de_bal.assistance_4", 5.0, -11.6, "E"),
		spot("salle_de_bal.assistance_5", 4.6, -14.0, "E"),
		spot("salle_de_bal.assistance_6", 7.2, -17.0, "E"),
		spot("salle_de_bal.photo", 7.6, -12.2, [11.15, -14.0]),
		# L'orchestre sur l'estrade.
		spot("salle_de_bal.estrade_pianiste", 11.86, -16.6, "E", 0.6),
		spot("salle_de_bal.estrade_contrebasse", 13.4, -13.8, "W", 0.6),
		spot("salle_de_bal.estrade_batterie", 13.6, -12.4, "W", 0.6),
		spot("salle_de_bal.estrade_trompette", 12.2, -10.4, "W", 0.6),
		spot("salle_de_bal.regie_3", -3.2, -15.8, "W"),
		spot("salle_de_bal.regie_4", -3.2, -19.0, "W"),
		spot("salle_de_bal.buffet_3", 1.4, -18.2, "N"),
		spot("salle_de_bal.buffet_4", 5.8, -17.8, "W"),
		spot("salle_de_bal.buffet_5", -0.4, -17.8, "E"),
		spot("salle_de_bal.buffet_6", 2.2, -17.4, "N"),
		spot("salle_de_bal.buffet_7", 3.8, -17.4, "N"),
		spot("salle_de_bal.assistance_7", 3.4, -12.2, "E"),
		spot("salle_de_bal.assistance_8", 3.4, -15.8, "E"),
		spot("salle_de_bal.assistance_9", 1.8, -16.6, "E"),
		spot("salle_de_bal.assistance_10", 1.8, -11.6, "E"),
		spot("salle_de_bal.assistance_11", 7.6, -10.8, "E"),
		spot("salle_de_bal.assistance_12", 6.8, -18.6, "E"),
		spot("salle_de_bal.piste_5", 2.6, -13.0, "E"),
		spot("salle_de_bal.piste_6", 0.0, -14.6, "E"),
		spot("salle_de_bal.piste_7", 0.8, -14.6, "W"),
		spot("salle_de_bal.piste_8", -0.6, -12.8, "E"),
		spot("salle_de_bal.piste_9", 0.2, -12.8, "W"),
		spot("salle_de_bal.piste_10", -1.0, -16.0, "E"),
		spot("salle_de_bal.piste_11", -0.2, -16.0, "W"),
		spot("salle_de_bal.chaise", 3.0, -9.2, "N"),
		spot("salle_de_bal.sous_galerie", 1.0, -10.0, "N"),
		spot("salle_de_bal.galerie_milieu", 1.0, -10.0, "N", UPPER_FLOOR),
		spot("salle_de_bal.galerie_milieu_2", 2.2, -10.0, "W", UPPER_FLOOR),
		spot("salle_de_bal.galerie_coin", -5.0, -9.6, "E", UPPER_FLOOR),
		spot("salle_de_bal.galerie_balustrade", 6.2, -10.4, [11.15, -14.0], UPPER_FLOOR),
		# Loge
		spot("loge.miroir", 16.8, -12.5, "E"),
		spot("loge.porte", 14.9, -18.6, "W"),
		spot("loge.repos", 15.2, -9.6, "S"),
		spot("loge.repos_2", 16.4, -9.6, "S"),
		spot("loge.repos_3", 15.6, -13.6, "E"),
		spot("loge.repos_4", 16.6, -15.0, "W"),
		spot("loge.repos_5", 16.0, -11.0, "E"),
		# Serre
		spot("serre.banc", -21.4, -11.2, "N"),
		spot("serre.orchidees", -24.0, -15.0, "W"),
		spot("serre.banc_2", -20.6, -11.2, "N"),
		spot("serre.orchidees_2", -23.8, -17.0, "W"),
		spot("serre.allee", -20.0, -15.0, "W"),
		# Aile de service
		spot("couloir_service.milieu", 19.0, -16.0, "N"),
		spot("couloir_service.milieu_2", 19.0, -12.0, "N"),
		spot("office.table_2", 22.5, -11.75, "E"),
		spot("office.table_3", 25.5, -11.75, "W"),
		spot("office.table_4", 24.0, -10.8, "N"),
		spot("office.argenterie", 21.0, -12.8, "N"),
		spot("cuisine.fourneau_2", 26.6, -17.4, "E"),
		spot("cuisine.evier", 23.0, -15.3, "N"),
		spot("cuisine.table_5", 22.2, -17.1, "E"),
		spot("cuisine.table_6", 25.8, -17.1, "W"),
		spot("cuisine.banc_1", 21.0, -19.2, "E"),
		spot("cuisine.banc_2", 21.0, -15.4, "E"),
		spot("office.table", 24.0, -12.7, "S"),
		spot("office.tableau_cles", 27.2, -11.0, "E"),
		spot("cuisine.table", 23.2, -16.0, "N"),
		spot("cuisine.table_2", 24.8, -16.0, "N"),
		spot("cuisine.table_3", 23.2, -18.2, "S"),
		spot("cuisine.table_4", 24.8, -18.2, "S"),
		spot("cuisine.fourneau", 26.6, -18.9, "E"),
		spot("chambre_noire.etabli", 24.6, -22.0, "E"),
		spot("chambre_noire.cuves", 22.0, -22.6, "N"),
		spot("chambre_noire.porte", 20.8, -21.6, "W"),
		spot("escalier_service.bas", 17.0, -21.0, "N"),
	]
	spots.append_array(_upper_spots())
	spots.append_array(_cellar_spots())
	return spots


## Les spots de l'étage (docs/chronologie.md §1).
static func _upper_spots() -> Array[Dictionary]:
	return [
		spot("couloir_famille.milieu", -7.5, -3.0, "N"),
		spot("bureau.bureau", -11.7, -18.6, "S"),
		spot("bureau.coffre", -14.7, -14.4, "W"),
		spot("bureau.bibliotheque", -9.0, -18.3, "E"),
		spot("bureau.fenetre", -14.0, -19.3, "N"),
		spot("bureau.porte", -8.2, -13.8, "S"),
		spot("bureau.visiteur", -11.7, -16.2, "N"),
		spot("chambre_maitre.armoire", -10.2, -11.6, "N"),
		spot("chambre_madame.lit", -11.0, -1.6, "N"),
		spot("chambre_julien.table", -12.0, 2.2, "S"),
		spot("couloir_famille.palier", -7.5, 2.0, "N"),
		spot("couloir_etage.milieu_2", 20.0, -2.25, "E"),
		spot("couloir_etage.fond", 26.0, -2.25, "W"),
		spot("chambre_banquier.porte", 19.6, -0.4, "S"),
		spot("chambre_maitre.coiffeuse", -14.9, -8.6, "W"),
		spot("chambre_madame.coiffeuse", -14.9, -0.9, "W"),
		spot("chambre_julien.lit", -12.9, 1.2, "W"),
		spot("couloir_etage.milieu", 12.0, -2.25, "E"),
		spot("couloir_etage.escalier", 15.0, -18.6, "N"),
		spot("chambre_depute.cheminee", 7.6, 1.5, "W"),
		spot("chambre_diplomate.fenetre", 14.25, 3.3, "S"),
		spot("chambre_banquier.table", 18.4, 1.8, "S"),
		spot("chambre_docteur.fauteuil", 23.6, 2.6, "E"),
		spot("chambre_journaliste.armoire", 17.2, -6.6, "N"),
		spot("chambre_photographe.valise", 23.0, -6.6, "N"),
		spot("debarras.fond", 16.6, -17.0, "N"),
	]


## Les spots de la cave.
static func _cellar_spots() -> Array[Dictionary]:
	return [
		spot("cave.vins", 9.0, -18.4, "N"),
		spot("cave.caisses", 10.6, -14.0, "E"),
		spot("cave.chaufferie", 25.0, -16.6, "N"),
		spot("cave.escalier_office", 26.2, -10.5, "S"),
		spot("cave.descente", 26.8, -13.6, "E"),
		spot("cave.etabli", 17.0, -18.6, "N"),
	]


# --- Meubles -------------------------------------------------------------------------------

static func block(room_id: String, type: String, x: float, z: float, face: Variant = "N", params: Dictionary = {}, y: Variant = null) -> Dictionary:
	var data := {"room": room_id, "block": type, "at": [x, z], "face": face, "params": params}
	if y != null:
		data["y"] = float(y)
	return data


## Un objet de l'histoire (indice, document, cachette), construit par StoryProps.
static func story(room_id: String, type: String, x: float, z: float, face: Variant = "N", params: Dictionary = {}, y: Variant = null) -> Dictionary:
	var data := {"room": room_id, "story": type, "at": [x, z], "face": face, "params": params, "name": String(params.get("name", type.to_pascal_case()))}
	if y != null:
		data["y"] = float(y)
	return data


## Une trouvaille dans un tiroir ou un placard : l'objet name, d'allure kind (OpeningProps._look), dans
## la partie part du meuble. text : le début des clés STORY_<text>_TITLE et STORY_<text>_TEXT.
## Lire les papiers de quelqu'un sous ses yeux est suspect (options "public" : true si ça ne l'est pas).
static func find(part: String, name: String, kind: String, text: String, memories: Array = [], options: Dictionary = {}) -> Dictionary:
	var data := {"part": part, "name": name, "kind": kind}
	if not text.is_empty():
		data["read"] = {"title": "STORY_%s_TITLE" % text, "text": "STORY_%s_TEXT" % text, "memories": memories,
			"hand": bool(options.get("hand", true)), "suspicious": not bool(options.get("public", false))}
	data.merge(options, true)
	return data


static func scene(room_id: String, path: String, x: float, z: float, face: Variant = 0.0, settings: Dictionary = {}, y: Variant = null) -> Dictionary:
	var data := {"room": room_id, "scene": path, "at": [x, z], "face": face, "set": settings}
	if y != null:
		data["y"] = float(y)
	return data


const ARMCHAIR: String = "res://world/props/armchair.tscn"
const SOFA: String = "res://world/props/sofa.tscn"
const SIDE_TABLE: String = "res://world/props/side_table.tscn"
const COFFEE_TABLE: String = "res://world/props/coffee_table.tscn"
const PEDESTAL_TABLE: String = "res://world/props/pedestal_table.tscn"
const VASE: String = "res://world/props/vase.tscn"
const CLOCK: String = "res://world/props/story/hall_clock.tscn"
const BOOKCASE_DOOR: String = "res://world/props/bookcase_door.tscn"
const SECRET_PANEL: String = "res://world/props/secret_panel.tscn"


static func _props() -> Array[Dictionary]:
	var props: Array[Dictionary] = [
		# Hall
		scene("hall", CLOCK, 5.5, -4.2, "E"),
		block("hall", "coat_rack", -5.3, 3.3),
		block("hall", "phone_table", 5.45, 2.6, "W", {"finds": [find("Drawer", "PhoneLog", "notebook", "PHONE_LOG", [], {"public": true})]}),
		block("hall", "rug", 0.0, -0.6, "N", {"size": [3.6, 0.01, 6.0]}),
		block("hall", "plant", -2.6, 3.4, "N", {"scale": 1.2}),
		block("hall", "plant", 2.6, 3.4, "N", {"scale": 1.2}),
		scene("hall", SIDE_TABLE, -5.6, -6.6, "E"),
		# Salon
		block("salon", "fireplace", 12.0, 3.7, "N"),
		scene("salon", SOFA, 9.2, -1.0, "E"),
		scene("salon", ARMCHAIR, 14.4, -2.8, "W"),
		scene("salon", ARMCHAIR, 14.4, 0.8, "W"),
		scene("salon", COFFEE_TABLE, 11.8, -1.0),
		block("salon", "rug", 11.8, -1.0, "N", {"size": [5.0, 0.01, 4.4], "mat": "rug_green"}),
		block("salon", "piano", 8.6, -5.5, "S"),
		block("salon", "gramophone", 16.6, -7.3, "S"),
		block("salon", "plant", 17.3, 3.3),
		scene("salon", PEDESTAL_TABLE, 6.9, 3.2),
		# Salle à manger
		# La table est assez courte pour qu'on passe derrière les fauteuils des bouts (60 cm) :
		# sinon le côté des fenêtres devient une île pour les personnages.
		block("salle_a_manger", "table", 23.0, -2.0, "N", {"size": [6.0, 0.76, 1.6], "cloth": true}),
		# Les chaises de la grande table, une par place (étape 7.12).
		block("salle_a_manger", "chair", 20.6, -3.15, "S"),
		block("salle_a_manger", "chair", 20.6, -0.85, "N"),
		block("salle_a_manger", "chair", 21.8, -3.15, "S"),
		block("salle_a_manger", "chair", 21.8, -0.85, "N"),
		block("salle_a_manger", "chair", 23.0, -3.15, "S"),
		block("salle_a_manger", "chair", 23.0, -0.85, "N"),
		block("salle_a_manger", "chair", 24.2, -3.15, "S"),
		block("salle_a_manger", "chair", 24.2, -0.85, "N"),
		block("salle_a_manger", "chair", 25.4, -3.15, "S"),
		block("salle_a_manger", "chair", 25.4, -0.85, "N"),
		block("salle_a_manger", "chair", 19.6, -2.0, "E", {"model": "armchair"}),
		block("salle_a_manger", "chair", 26.4, -2.0, "W", {"model": "armchair"}),
		block("salle_a_manger", "sideboard", 27.58, -6.0, "W", {"size": [1.84, 0.95, 0.44], "model": "deco",
			"finds": [find("Door2", "SeatingPlan", "form", "SEATING_PLAN", [], {"public": true, "shelf": 1})]}),
		block("salle_a_manger", "plant", 27.3, 3.3),
		block("salle_a_manger", "plant", 18.8, 3.3),
		# Fumoir
		block("fumoir", "billiard", -11.0, -3.6, "N"),
		block("fumoir", "bar", -13.6, -7.4, "S", {"size": [3.2, 1.1, 0.6]}),
		scene("fumoir", ARMCHAIR, -8.2, 0.2, "W"),
		scene("fumoir", ARMCHAIR, -8.2, 2.2, "W"),
		scene("fumoir", ARMCHAIR, -12.6, 1.2, "E"),
		scene("fumoir", SIDE_TABLE, -10.4, 1.2, "N"),
		block("fumoir", "plant", -15.3, 3.3),
		# Bibliothèque
		block("bibliotheque", "bookcase", -14.8, -19.6, "S", {"size": [2.0, 2.6, 0.42]}),
		block("bibliotheque", "bookcase", -11.0, -19.6, "S", {"size": [2.4, 2.6, 0.42], "rail": 2.5}),
		block("bibliotheque", "bookcase", -8.6, -19.6, "S", {"size": [1.8, 2.6, 0.42]}),
		block("bibliotheque", "bookcase", -15.6, -17.4, "E", {"size": [2.6, 2.6, 0.42]}),
		block("bibliotheque", "bookcase", -7.86, -15.6, "W", {"size": [2.4, 2.6, 0.42]}),
		block("bibliotheque", "table", -11.0, -14.0, "N", {"size": [2.4, 0.76, 1.2]}),
		block("bibliotheque", "chair", -11.0, -12.6, "N", {"model": "armchair"}),
		block("bibliotheque", "chair", -11.0, -15.4, "S", {"model": "armchair"}),
		scene("bibliotheque", ARMCHAIR, -13.8, -9.6, "E"),
		block("bibliotheque", "rug", -11.0, -14.0, "N", {"size": [4.0, 0.01, 3.0]}),
		# Salle de bal
		block("salle_de_bal", "lectern", 10.6, -14.0, "W", {}, 0.6),
		block("salle_de_bal", "piano", 12.66, -16.6, "W", {}, 0.6),
		block("salle_de_bal", "drum", 13.2, -11.2, "W", {}, 0.6),
		block("salle_de_bal", "music_stand", 12.2, -11.2, "W", {}, 0.6),
		block("salle_de_bal", "radio_desk", -5.3, -18.0, "E"),
		block("salle_de_bal", "champagne_buffet", 3.0, -19.2, "S"),
		block("salle_de_bal", "chair", -4.0, -8.6, "N", {"model": "ballroom"}),
		block("salle_de_bal", "chair", -2.8, -8.6, "N", {"model": "ballroom"}),
		block("salle_de_bal", "chair", 3.0, -8.6, "N", {"model": "ballroom"}),
		block("salle_de_bal", "chair", 4.2, -8.6, "N", {"model": "ballroom"}),
		block("salle_de_bal", "plant", -5.4, -11.4, "N", {"scale": 1.3}),
		block("salle_de_bal", "plant", 13.4, -8.6, "N", {"scale": 1.3}),
		block("salle_de_bal", "plant", 13.4, -19.4, "N", {"scale": 1.3}),
		# Loge
		block("loge", "dressing_table", 17.6, -12.5, "W", {"finds": [find("DrawerRight1", "TrainTicket", "letter", "TRAIN_TICKET")]}),
		block("loge", "screen", 15.4, -16.0, "E"),
		block("loge", "bench", 15.4, -9.0, "S"),
		block("loge", "coat_rack", 17.4, -19.4),
		block("loge", "crate", 17.3, -17.6, "N", {"size": [0.6, 0.5, 1.2]}),
		# Serre
		block("serre", "greenhouse_frame", -21.0, -14.0, "N"),
		block("serre", "bench", -21.0, -10.6, "N"),
		block("serre", "plant", -21.0, -15.6, "N", {"scale": 2.0}),
		# Office et cuisine
		# La table au milieu de l'office, avec la place de passer autour des quatre chaises.
		block("office", "table", 24.0, -11.75, "N", {"size": [2.2, 0.8, 0.9]}),
		block("office", "chair", 24.0, -12.55, "S", {"model": "simple"}),
		block("office", "chair", 22.65, -11.75, "E", {"model": "simple"}),
		block("office", "chair", 25.35, -11.75, "W", {"model": "simple"}),
		block("office", "chair", 24.0, -10.95, "N", {"model": "simple"}),
		block("office", "sideboard", 21.0, -13.5, "S", {"finds": [find("Door2", "DeliverySlip", "form", "DELIVERY_SLIP", [], {"public": true, "shelf": 1})]}),
		block("office", "radio_set", 27.6, -12.6, "W"),
		block("cuisine", "table", 24.0, -17.1, "N", {"size": [2.6, 0.8, 1.2]}),
		block("cuisine", "chair", 23.2, -16.15, "N", {"model": "simple"}),
		block("cuisine", "chair", 24.8, -16.15, "N", {"model": "simple"}),
		block("cuisine", "chair", 23.2, -18.05, "S", {"model": "simple"}),
		block("cuisine", "chair", 24.8, -18.05, "S", {"model": "simple"}),
		block("cuisine", "chair", 22.35, -17.1, "E", {"model": "simple"}),
		block("cuisine", "chair", 25.65, -17.1, "W", {"model": "simple"}),
		block("cuisine", "bench", 20.6, -19.2, "E", {"model": "wood"}),
		block("cuisine", "bench", 20.6, -15.4, "E", {"model": "wood"}),
		block("cuisine", "stove", 27.4, -18.9, "W"),
		# L'évier de pierre est entre deux plans de travail (_service_decor).
		block("cuisine", "counter", 21.9, -14.5, "N", {"size": [0.9, 0.86, 0.6]}),
		block("cuisine", "counter", 24.1, -14.5, "N", {"size": [0.9, 0.86, 0.6], "content": "jars"}),
		# Chambre noire
		block("chambre_noire", "workbench", 25.5, -22.0, "W", {"size": [2.0, 0.9, 0.7]}),
		block("chambre_noire", "tanks", 22.0, -23.6, "S"),
		block("chambre_noire", "cabinet", 24.0, -23.7, "S", {"size": [0.9, 1.8, 0.4], "content": "bottles",
			# Dès la boucle 2 : Victor écrit sa liste au passé (docs/mystere.md §5.4).
			"finds": [find("Door1", "VictorList", "sheet", "VICTOR_LIST", ["photographer_list"], {"shelf": 2,
				"show": "event.photographer_writes_list.done", "req": "event.photographer_writes_list.done"})]}),
		# Garage
		block("garage", "car", 33.0, 1.0, "S", {"mat": "ceramic_blue", "two_tone": false}),
		# Cour : la grille, les voitures, la camionnette de la radio, le poteau du téléphone.
		block("cour", "pillar", -2.6, 44.0),
		block("cour", "pillar", 2.6, 44.0),
		block("cour", "gate", 0.0, 44.0),
		block("cour", "wall_block", -25.3, 44.0, "N", {"size": [45.4, 2.4, 0.5], "mat": "stone"}),
		block("cour", "wall_block", 25.3, 44.0, "N", {"size": [45.4, 2.4, 0.5], "mat": "stone"}),
		block("cour", "car", -14.0, 13.0, "N", {"mat": "car_black"}),
		block("cour", "car", -14.0, 19.0, "N", {"mat": "wall_dining"}),
		block("cour", "car", -14.0, 25.0, "N", {"mat": "car_black", "two_tone": false}),
		block("cour", "van", 14.0, 12.0, "N"),
		block("cour", "pole", 24.0, 40.0),
		block("cour", "lamp_post", -4.0, 6.8),
		block("cour", "lamp_post", 4.0, 6.8),
		block("cour", "lamp_post", -4.0, 41.0),
		block("cour", "lamp_post", 4.0, 41.0),
		# Jardin : la fontaine, le kiosque, les haies.
		block("jardin", "fountain", 0.0, -46.0),
		block("jardin", "gazebo", 22.0, -50.0, "W"),
		block("jardin", "bench", -4.8, -46.0, "E"),
		block("jardin", "bench", 4.8, -46.0, "W"),
		block("jardin", "hedge", -15.0, -36.0, "N", {"size": [18.0, 1.2, 1.0]}),
		block("jardin", "hedge", 15.0, -36.0, "N", {"size": [18.0, 1.2, 1.0]}),
		block("jardin", "hedge", -15.0, -58.0, "N", {"size": [18.0, 1.2, 1.0]}),
		block("jardin", "hedge", -30.0, -47.0, "N", {"size": [1.0, 1.2, 22.0]}),
		block("jardin", "lamp_post", -2.8, -31.0),
		block("jardin", "lamp_post", 2.8, -31.0),
		block("jardin", "lamp_post", 2.8, -44.0),
		block("jardin", "lamp_post", 18.0, -47.0),
		# Terrasse
		block("terrasse", "lamp_post", -20.0, -25.4),
		block("terrasse", "lamp_post", 10.0, -25.4),
	]
	# Le mur du domaine, et l'avenue derrière la grille (ses tilleuls sont dans GardenPlan).
	props.append_array([
		block("", "hedge", -47.5, -16.0, "N", {"size": [1.0, 2.6, 120.0]}),
		block("", "hedge", 47.5, -16.0, "N", {"size": [1.0, 2.6, 120.0]}),
		block("", "hedge", 0.0, -77.5, "N", {"size": [96.0, 2.6, 1.0]}),
		block("avenue", "hedge", -7.0, 88.0, "N", {"size": [1.0, 2.0, 88.0]}),
		block("avenue", "hedge", 7.0, 88.0, "N", {"size": [1.0, 2.0, 88.0]}),
		block("avenue", "hedge", 0.0, 131.0, "N", {"size": [15.0, 2.0, 1.0]}),
	])
	props.append_array(GardenPlan.props())
	props.append_array(_upper_props())
	props.append_array(_cellar_props())
	props.append_array(_story_props())
	props.append_array(_decor_props())
	return props


## Un petit objet posé (sur un meuble, à la hauteur y au-dessus du sol de la pièce) ou accroché.
static func decor(room_id: String, model_id: String, x: float, z: float, face: Variant, y: float) -> Dictionary:
	return block(room_id, "decor", x, z, face, {"model": model_id, "size": [0.4, 0.4, 0.3]}, y)


## Le décor (étape 8.7, docs/decor_ia.md) : consoles et miroirs, chaises d'appoint, bouquets,
## fougères, lampes de table, piles de livres. Les radiateurs et les appliques se placent tout seuls
## (ManorBuilder._build_wall_decor). Contre un mur intérieur, le centre d'une console est à 37 cm de
## la ligne du mur, celui d'un miroir à 20 cm, celui d'une chaise à 42 cm.
static func _decor_props() -> Array[Dictionary]:
	return _small_decor() + _sculptures() + _pilasters() + _dining_decor() + _ballroom_decor() + _study_decor() + _bedroom_decor() + _service_decor() + _garden_decor()


## Les sculptures sur leur gaine de marbre, et les meubles du hall, du salon et du fumoir (lot 2).
static func _sculptures() -> Array[Dictionary]:
	var up := UPPER_FLOOR
	return [
		# Hall : deux ancêtres gardent l'arcade de la salle de bal, le bronze fait face à l'escalier.
		block("hall", "pedestal", 2.62, -7.55, "S", {"top": "bust_ancestor"}),
		block("hall", "pedestal", -2.48, -7.55, "S", {"top": "bust_ancestor"}),
		block("hall", "pedestal", 5.5, 1.62, "W", {"top": "statue_deco_bronze"}),
		block("hall", "hall_bench", 5.52, -6.3, "W"),
		block("hall", "umbrella_stand", 1.95, 3.5, "N"),
		# Le palier de l'étage.
		block("hall", "pedestal", -3.6, -7.55, "S", {"top": "bust_lady"}, up),
		block("hall", "hall_bench", 3.6, -7.55, "S", {}, up),
		block("hall", "tall_vase", 1.75, -7.6, "S", {}, up),
		block("hall", "tall_vase", -1.75, -7.6, "S", {}, up),
		# Salon
		block("salon", "pedestal", 17.5, -4.05, "W", {"top": "bust_lady"}),
		block("salon", "pedestal", 6.45, 1.55, "E", {"top": "statue_deco_bronze"}),
		block("salon", "display_cabinet", 17.58, 0.75, "W"),
		block("salon", "serving_trolley", 7.2, -7.45, "S"),
		# Fumoir : la partie de cartes.
		block("fumoir", "card_table", -8.3, -5.6),
		block("fumoir", "chair", -8.3, -6.45, "S", {"model": "simple"}),
		block("fumoir", "chair", -8.3, -4.75, "N", {"model": "simple"}),
		# Bibliothèque et bureau
		block("bibliotheque", "pedestal", -12.35, -8.45, "N", {"top": "bust_ancestor"}),
		block("bibliotheque", "pedestal", -9.65, -8.45, "N", {"top": "bust_ancestor"}),
		block("bureau", "pedestal", -13.3, -13.45, "N", {"top": "statue_deco_bronze"}),
	]


## Les pilastres (lot 2) : ils encadrent les arcades, les portes et la cheminée. Dans les pièces
## hautes de 9 m, un second pilastre continue le premier.
static func _pilasters() -> Array[Dictionary]:
	const INSIDE: float = 0.235    # du milieu d'un mur intérieur à celui du pilastre
	const OUTSIDE: float = 0.285   # même chose pour un mur extérieur
	var result: Array[Dictionary] = []
	var add := func(room_id: String, x: float, z: float, face: String, tall: bool = false) -> void:
		result.append(block(room_id, "pilaster", x, z, face, {}, 0.0))
		if tall:
			result.append(block(room_id, "pilaster", x, z, face, {}, PILASTER_HEIGHT))
	for side: float in [-1.0, 1.0]:
		add.call("hall", 1.45 * side, 4.0 - OUTSIDE, "N", true)
		add.call("hall", 1.95 * side, -8.0 + INSIDE, "S")
		add.call("hall", 6.0 - INSIDE, -1.0 + 1.95 * side, "W", true)
		add.call("salon", 6.0 + INSIDE, -1.0 + 1.95 * side, "E")
		add.call("salon", 12.0 + 1.4 * side, 4.0 - OUTSIDE, "N")
		add.call("salon", 11.0 + 1.05 * side, -8.0 + INSIDE, "S")
		add.call("salle_de_bal", 1.95 * side, -8.0 - INSIDE, "N")
		add.call("salle_de_bal", 11.0 + 1.05 * side, -8.0 - INSIDE, "N")
	for x: float in [-3.4, 1.0, 5.0, 9.4]:
		add.call("salle_de_bal", x, -20.0 + OUTSIDE, "S", true)
	for z: float in [-12.2, -15.0]:
		add.call("salle_de_bal", -6.0 + INSIDE, z, "E", true)
	return result


## La salle à manger dressée pour douze, et les candélabres (lot 2).
static func _dining_decor() -> Array[Dictionary]:
	const TABLE_TOP: float = 0.76
	var result: Array[Dictionary] = [
		decor("salle_a_manger", "table_setting", 20.32, -2.0, "W", TABLE_TOP),
		decor("salle_a_manger", "table_setting", 25.68, -2.0, "E", TABLE_TOP),
		decor("salle_a_manger", "candelabra", 21.8, -2.0, "N", TABLE_TOP),
		decor("salle_a_manger", "candelabra", 24.2, -2.0, "N", TABLE_TOP),
		decor("salon", "candelabra", 11.64, 3.66, "N", MANTEL_TOP),
		decor("salon", "candelabra", 12.36, 3.66, "N", MANTEL_TOP),
		block("salle_a_manger", "sideboard", 25.4, -7.62, "S", {"size": [1.84, 0.95, 0.44], "model": "deco"}),
		block("salle_a_manger", "display_cabinet", 18.4, 0.9, "E"),
		block("salle_a_manger", "serving_trolley", 23.0, 3.1, "N"),
	]
	for x: float in [20.6, 21.8, 23.0, 24.2, 25.4]:
		result.append(decor("salle_a_manger", "table_setting", x, -2.57, "N", TABLE_TOP))
		result.append(decor("salle_a_manger", "table_setting", x, -1.43, "S", TABLE_TOP))
	return result


## La salle de bal (lot 2) : le soleil doré derrière l'orchestre, les grands miroirs, et les
## guéridons avec leurs chaises, sous la galerie, le long du mur et sur la galerie.
static func _ballroom_decor() -> Array[Dictionary]:
	const MIRROR_OFFSET: float = 0.2
	var up := UPPER_FLOOR
	var result: Array[Dictionary] = [
		decor("salle_de_bal", "bandstand_sunburst", 13.66, -14.0, "W", 0.6),
		block("salle_de_bal", "tall_mirror", 3.6, -8.0 - MIRROR_OFFSET, "N", {}, 0.0),
		block("salle_de_bal", "tall_mirror", -3.4, -8.0 - MIRROR_OFFSET, "N", {}, 0.0),
		block("salle_de_bal", "tall_mirror", 7.6, -8.0 - MIRROR_OFFSET, "N", {}, 0.0),
		block("salle_de_bal", "tall_mirror", -6.0 + MIRROR_OFFSET, -13.6, "E", {}, 0.0),
	]
	# [x, z, hauteur du sol, angle de la première chaise]
	for table: Array in [[-4.5, -12.9, 0.0, 0.0], [-4.5, -14.7, 0.0, 0.0], [5.9, -9.2, 0.0, 90.0], [8.6, -9.2, 0.0, 90.0],
			[-2.6, -8.95, up, 90.0], [4.6, -8.95, up, 90.0], [7.4, -8.95, up, 90.0]]:
		var at := Vector2(float(table[0]), float(table[1]))
		result.append(block("salle_de_bal", "cocktail_table", at.x, at.y, "N", {}, float(table[2])))
		for turn: float in [0.0, 180.0]:
			# Une chaise à l'angle a est tournée vers la table (0 : elle est au sud et regarde le nord).
			var angle := float(table[3]) + turn
			var place := at + Vector2(sin(deg_to_rad(angle)), cos(deg_to_rad(angle))) * 0.68
			result.append(block("salle_de_bal", "chair", place.x, place.y, angle, {"model": "ballroom"}, float(table[2])))
	return result


## Le fumoir, la bibliothèque et le bureau du maître (lot 3), et leurs cousins des pièces voisines.
static func _study_decor() -> Array[Dictionary]:
	const LADDER_RAIL_Z: float = -19.07    # les crochets de l'échelle tombent sur la tringle du rayonnage
	var up := UPPER_FLOOR
	return [
		# Fumoir
		block("fumoir", "bar_cart", -6.4, 0.95, "W"),
		block("fumoir", "humidor_cabinet", -9.6, -7.63, "S"),
		decor("fumoir", "cue_rack", -15.69, -1.0, "E", 0.4),
		decor("fumoir", "antlers_trophy", -13.6, -7.74, "S", 2.2),
		decor("fumoir", "antlers_trophy", -6.26, -1.3, "W", 1.95),
		block("fumoir", "ashtray_stand", -7.95, 1.2),
		block("fumoir", "ashtray_stand", -12.55, 2.0),
		block("salon", "ashtray_stand", 14.6, -1.0),
		block("salle_de_bal", "ashtray_stand", 7.25, -8.75, "N", {}, 0.0),
		# Bibliothèque
		block("bibliotheque", "library_ladder", -10.3, LADDER_RAIL_Z, "S"),
		block("bibliotheque", "globe_stand", -13.5, -12.4, 30.0),
		block("bibliotheque", "map_cabinet", -8.1, -17.75, "W", {"finds": [find("Drawer2", "HarbourMap", "sheet", "HARBOUR_MAP", [], {"public": true})]}),
		# Bureau du maître : les tiroirs du grand bureau sont du côté de son fauteuil.
		block("bureau", "desk_minister", -11.7, -17.4, "N", {"finds": [find("DrawerRight1", "UnsentLetter", "letter", "UNSENT_LETTER", ["master_will_talk"])]}),
		block("bureau", "globe_stand", -10.3, -19.35, 200.0),
		block("bureau", "filing_cabinet", -12.3, -13.45, "N", {"fill": {"Drawer1": "papers", "Drawer2": "papers"}, "finds": [
			find("Drawer1", "PressClipping", "form", "PRESS_CLIPPING", [], {"hand": false}),
			find("Drawer2", "GalaInvoices", "form", "GALA_INVOICES", [], {"hand": false})]}),
		block("loge", "filing_cabinet", 17.54, -14.0, "W"),
		# Couloir de la famille
		decor("couloir_famille", "antlers_trophy", -6.26, -0.6, "W", up + 1.75),
	]


## Les pièces de service (lot 5) : office, cuisine, chambre noire, loge, cave.
static func _service_decor() -> Array[Dictionary]:
	const BENCH_TOP: float = 0.9
	const STAGE: float = 0.6
	return [
		# Office
		decor("office", "bell_board", 21.0, -13.78, "S", 1.7),
		block("office", "icebox", 22.7, -13.56, "S"),
		block("office", "pantry_shelves", 26.2, -13.62, "S"),
		block("office", "dresser", 26.2, -9.93, "N", {"finds": [find("Drawer3", "CookNotebook", "notebook", "COOK_NOTEBOOK", ["keys_board"], {"public": true})]}),
		# Cuisine
		block("cuisine", "kitchen_sink", 23.0, -14.45, "N"),
		decor("cuisine", "copper_pans", 24.1, -14.26, "N", 1.5),
		block("cuisine", "kitchen_table", 23.7, -19.49, "S"),
		decor("cuisine", "copper_pans", 23.7, -19.74, "S", 1.45),
		block("cuisine", "pantry_shelves", 22.0, -19.62, "S"),
		block("cuisine", "vegetable_crate", 25.2, -19.6, "S"),
		block("cuisine", "vegetable_crate", 25.2, -14.45, "N"),
		# Chambre noire
		decor("chambre_noire", "photo_enlarger", 25.52, -22.06, "W", BENCH_TOP),
		decor("chambre_noire", "light_safelight", 25.6, -22.82, "W", BENCH_TOP),
		# Loge : les baies de la radio et le micro de secours.
		block("loge", "equipment_rack", 14.43, -12.0, "E"),
		block("loge", "equipment_rack", 14.43, -12.7, "E"),
		block("loge", "microphone", 14.5, -13.5, "E"),
		block("salle_de_bal", "microphone", 10.8, -12.6, "W", {}, STAGE),
		# Cave : les tonneaux contre le mur du fond, les provisions.
		block("cave", "wine_barrel", 7.2, -10.27, "N"),
		block("cave", "wine_barrel", 8.25, -10.27, "N"),
		block("cave", "wine_barrel", 9.3, -10.27, "N"),
		block("cave", "wine_barrel", 10.35, -10.27, "N"),
		block("cave", "wine_barrel", 11.4, -10.27, "N"),
		block("cave", "wine_barrel", 12.45, -10.27, "N"),
		block("cave", "pantry_shelves", 14.2, -19.57, "S"),
		block("cave", "vegetable_crate", 15.3, -19.56, "S"),
		block("cave", "vegetable_crate", 13.7, -9.95, "N"),
	]


## La serre, la terrasse, le jardin, la cour et le garage (lot 6). La balustrade de la terrasse est dans
## _platforms (« rail_model »).
static func _garden_decor() -> Array[Dictionary]:
	const TABLE_TOP: float = 0.75
	const WICKER_TOP: float = 0.69
	var props: Array[Dictionary] = [
		# Serre : le rempotage contre la verrière ouest, les orchidées sur leur tablette, un coin pour s'asseoir.
		block("serre", "plant_table", -25.52, -14.3, "E"),
		block("serre", "plant_table", -25.52, -15.7, "E"),
		block("serre", "table", -25.5, -17.95, "N", {"size": [0.5, TABLE_TOP, 2.5], "mat": "iron"}),
		block("serre", "citrus_planter", -25.0, -9.0),
		block("serre", "citrus_planter", -17.0, -9.0),
		block("serre", "wicker_table", -17.8, -17.4),
		block("serre", "wicker_armchair", -17.7, -18.6, "S"),
		block("serre", "wicker_armchair", -17.7, -16.2, "N"),
		block("serre", "wicker_armchair", -19.1, -17.5, "E"),
		decor("serre", "orchid_pot", -17.85, -17.35, "N", WICKER_TOP),
		# Terrasse : les orangers entre les fenêtres, deux tables de fer.
		block("terrasse", "citrus_planter", -4.4, -20.95),
		block("terrasse", "citrus_planter", 1.0, -20.95),
		block("terrasse", "citrus_planter", 5.0, -20.95),
		block("terrasse", "citrus_planter", 9.0, -20.95),
		block("terrasse", "bistro_set", 6.6, -23.3, "S"),
		block("terrasse", "bistro_set", -9.6, -23.0, "S"),
		block("terrasse", "garden_urn", -13.6, -24.9),
		block("terrasse", "garden_urn", 12.7, -24.7),
		# Jardin : des vases au pied des marches et devant la fontaine, les nymphes, la brouette.
		block("jardin", "garden_urn", -3.9, -28.0),
		block("jardin", "garden_urn", 3.9, -28.0),
		block("jardin", "garden_urn", -3.0, -39.6),
		block("jardin", "garden_urn", 3.0, -39.6),
		block("jardin", "garden_statue", -13.0, -34.2, "S"),
		block("jardin", "garden_statue", 13.0, -34.2, "S"),
		block("jardin", "garden_statue", 0.0, -61.4, "S"),
		block("jardin", "topiary", -3.4, -33.6),
		block("jardin", "topiary", 3.4, -33.6),
		block("jardin", "topiary", -3.4, -55.5),
		block("jardin", "topiary", 3.4, -55.5),
		block("jardin", "wheelbarrow", 5.0, -39.0, 215.0),
		# Cour : quatre ifs contre la façade.
		block("cour", "topiary", -5.6, 5.5),
		block("cour", "topiary", 5.6, 5.5),
		block("cour", "topiary", -13.8, 5.5),
		block("cour", "topiary", 13.8, 5.5),
		# Garage : l'établi, les bidons, les pneus.
		block("garage", "garage_workbench", 36.4, -3.42, "S", {"finds": [find("Drawer", "MorelOrders", "sheet", "MOREL_ORDERS", ["phone_cut"])]}),
		decor("garage", "jerrycan", 34.95, -3.7, "S", 0.0),
		decor("garage", "jerrycan", 34.55, -3.68, 170.0, 0.0),
		decor("garage", "jerrycan", 34.15, -3.7, 186.0, 0.0),
		decor("garage", "jerrycan", 37.6, 5.3, "W", 0.0),
		block("garage", "tire_stack", 30.7, -3.3),
		block("garage", "tire_stack", 37.35, 1.7),
	]
	for i: int in 5:
		props.append(decor("serre", "orchid_pot", -25.5, -18.95 + i * 0.49, 90.0 + 23.0 * i, TABLE_TOP))
	return props


## Les chambres et les salles de bains (lot 4). Les lits et les armoires sont dans _upper_props.
## Contre un mur intérieur, le dos d'un meuble est à 15 cm de la ligne du mur ; 20 cm contre un mur
## extérieur.
static func _bedroom_decor() -> Array[Dictionary]:
	const NIGHTSTAND_TOP: float = 0.6
	const CHEST_TOP: float = 0.85
	var up := UPPER_FLOOR
	return [
		# Chambre du maître
		block("chambre_maitre", "nightstand", -13.7, -12.63, "S", {"finds": [find("Drawer", "WeddingPhoto", "photo", "WEDDING_PHOTO", ["married_june_12"])]}),
		block("chambre_maitre", "nightstand", -11.3, -12.63, "S"),
		decor("chambre_maitre", "light_table_lamp", -13.7, -12.66, "S", up + NIGHTSTAND_TOP),
		decor("chambre_maitre", "book_stack", -11.3, -12.63, "S", up + NIGHTSTAND_TOP),
		block("chambre_maitre", "chest_drawers", -13.4, -7.94, "N"),
		decor("chambre_maitre", "vase_flowers_small", -13.1, -7.9, "N", up + CHEST_TOP),
		block("chambre_maitre", "bergere", -15.2, -11.9, 300.0),
		# Salle de bains de la famille
		block("salle_de_bains", "washbasin", -12.2, -7.12, "S"),
		decor("salle_de_bains", "mirror_deco", -12.2, -7.3, "S", up + 1.25),
		block("salle_de_bains", "toilet", -13.6, -4.98, "N"),
		block("salle_de_bains", "towel_rail", -13.8, -7.17, "S"),
		# Chambre de Madame
		block("chambre_madame", "nightstand", -13.4, -4.13, "S"),
		block("chambre_madame", "nightstand", -11.0, -4.13, "S"),
		decor("chambre_madame", "light_table_lamp", -11.0, -4.16, "S", up + NIGHTSTAND_TOP),
		decor("chambre_madame", "vase_flowers_small", -13.4, -4.13, "S", up + NIGHTSTAND_TOP),
		block("chambre_madame", "chest_drawers", -12.3, -0.44, "N", {"finds": [find("Drawer2", "LoveLetters", "letters", "LOVE_LETTERS", ["wife_affair"])]}),
		block("chambre_madame", "bergere", -15.2, -3.75, 250.0),
		# Chambre de Julien
		block("chambre_julien", "nightstand", -13.72, 0.37, "S", {"finds": [find("Drawer", "JulienNote", "letter", "JULIEN_NOTE", ["heir_reads_signal"])]}),
		decor("chambre_julien", "light_table_lamp", -13.72, 0.34, "S", up + NIGHTSTAND_TOP),
		block("chambre_julien", "wardrobe", -11.2, 0.46, "S"),
		block("chambre_julien", "chest_drawers", -10.1, 3.51, "N"),
		block("chambre_julien", "bergere", -15.2, 3.3, 300.0),
		# Chambre du député
		block("chambre_depute", "nightstand", 11.13, 0.35, "W"),
		block("chambre_depute", "nightstand", 11.13, 2.65, "W"),
		decor("chambre_depute", "light_table_lamp", 11.16, 0.35, "W", up + NIGHTSTAND_TOP),
		block("chambre_depute", "chest_drawers", 6.9, -0.56, "S"),
		block("chambre_depute", "writing_desk", 6.9, 3.49, "N", {"finds": [find("Drawer", "TomorrowSpeech", "sheet", "TOMORROW_SPEECH", ["clock_talk"])]}),
		block("chambre_depute", "side_chair", 7.75, 3.5, "N"),
		block("chambre_depute", "bergere", 10.6, 3.35, 30.0),
		# Chambre du diplomate
		block("chambre_diplomate", "nightstand", 16.63, 0.35, "W"),
		block("chambre_diplomate", "nightstand", 16.63, 2.65, "W"),
		decor("chambre_diplomate", "light_table_lamp", 16.66, 0.35, "W", up + NIGHTSTAND_TOP),
		block("chambre_diplomate", "chest_drawers", 12.7, -0.56, "S"),
		block("chambre_diplomate", "writing_desk", 12.6, 3.49, "N", {"finds": [find("Drawer", "ItalianLetter", "letter", "ITALIAN_LETTER", ["diplomat_arms"])]}),
		block("chambre_diplomate", "side_chair", 13.43, 3.5, "N"),
		block("chambre_diplomate", "trunk", 11.97, 1.85, "E"),
		block("chambre_diplomate", "bergere", 16.1, 3.35, 30.0),
		# Chambre du banquier
		block("chambre_banquier", "nightstand", 22.13, 0.35, "W", {"finds": [find("Drawer", "Prescription", "form", "PRESCRIPTION", ["doctor_digitalis"])]}),
		block("chambre_banquier", "nightstand", 22.13, 2.65, "W"),
		decor("chambre_banquier", "light_table_lamp", 22.16, 0.35, "W", up + NIGHTSTAND_TOP),
		block("chambre_banquier", "wardrobe", 21.7, -0.55, "S"),
		block("chambre_banquier", "chest_drawers", 17.9, -0.56, "S", {"finds": [find("Drawer1", "BankLetter", "letter", "BANK_LETTER", ["banker_delays_audit"], {"hand": false})]}),
		block("chambre_banquier", "trunk", 17.47, 0.95, "E"),
		block("chambre_banquier", "bergere", 21.6, 3.35, 30.0),
		# Chambre du docteur
		block("chambre_docteur", "nightstand", 27.58, 0.2, "W"),
		block("chambre_docteur", "nightstand", 27.58, 2.5, "W"),
		decor("chambre_docteur", "light_table_lamp", 27.61, 0.2, "W", up + NIGHTSTAND_TOP),
		decor("chambre_docteur", "book_stack", 27.58, 2.5, "W", up + NIGHTSTAND_TOP),
		block("chambre_docteur", "wardrobe", 26.9, -0.55, "S"),
		block("chambre_docteur", "chest_drawers", 23.6, -0.56, "S"),
		block("chambre_docteur", "trunk", 22.97, 1.0, "E"),
		block("chambre_docteur", "writing_desk", 26.8, 3.49, "N", {"finds": [find("Drawer", "DoctorNotebook", "notebook", "DOCTOR_NOTEBOOK", ["digitalis_danger"])]}),
		block("chambre_docteur", "side_chair", 27.63, 3.5, "N"),
		# Chambre de la journaliste
		block("chambre_journaliste", "nightstand", 21.63, -5.05, "W"),
		decor("chambre_journaliste", "light_table_lamp", 21.66, -5.05, "W", up + NIGHTSTAND_TOP),
		block("chambre_journaliste", "writing_desk", 20.75, -3.96, "N"),
		block("chambre_journaliste", "side_chair", 21.6, -3.95, "N"),
		block("chambre_journaliste", "chest_drawers", 16.45, -5.4, "E"),
		block("chambre_journaliste", "trunk", 17.1, -3.97, "N"),
		decor("chambre_journaliste", "book_stack", 17.3, -3.97, "N", up + 0.59),
		block("chambre_journaliste", "bergere", 21.2, -7.3, 200.0),
		# Chambre du photographe
		block("chambre_photographe", "nightstand", 27.58, -5.05, "W"),
		decor("chambre_photographe", "light_table_lamp", 27.61, -5.05, "W", up + NIGHTSTAND_TOP),
		block("chambre_photographe", "wardrobe", 22.46, -5.6, "E"),
		block("chambre_photographe", "chest_drawers", 23.2, -3.94, "N"),
		block("chambre_photographe", "writing_desk", 26.75, -3.96, "N"),
		block("chambre_photographe", "side_chair", 27.6, -3.95, "N"),
		block("chambre_photographe", "bergere", 27.1, -7.3, 160.0),
		# Salle de bains des invités
		block("salle_de_bains_invites", "washbasin", 10.8, -7.57, "S"),
		decor("salle_de_bains_invites", "mirror_deco", 10.8, -7.75, "S", up + 1.25),
		block("salle_de_bains_invites", "toilet", 8.98, -5.2, "E"),
		block("salle_de_bains_invites", "towel_rail", 12.2, -7.6, "S"),
		# Débarras
		block("debarras", "trunk", 16.85, -8.48, "N"),
		decor("debarras", "trunk_travel", 17.3, -19.4, "S", up + 0.8),
	]


## Les consoles et ce qu'on pose dessus, les chaises d'appoint, les fougères, les livres (lot 1).
static func _small_decor() -> Array[Dictionary]:
	const CONSOLE_TOP: float = 0.85
	const MIRROR: float = 1.3
	var up := UPPER_FLOOR
	return [
		# Hall : deux consoles sous le palier, de part et d'autre de l'arcade de la salle de bal.
		block("hall", "console", 3.6, -7.63, "S"),
		decor("hall", "mirror_deco", 3.6, -7.8, "S", MIRROR),
		decor("hall", "light_table_lamp", 3.3, -7.66, "S", CONSOLE_TOP),
		decor("hall", "vase_flowers_small", 3.95, -7.66, "S", CONSOLE_TOP),
		block("hall", "console", -3.4, -7.63, "S"),
		decor("hall", "mirror_deco", -3.4, -7.8, "S", MIRROR),
		decor("hall", "light_table_lamp", -3.1, -7.66, "S", CONSOLE_TOP),
		decor("hall", "vase_flowers_small", -3.75, -7.66, "S", CONSOLE_TOP),
		block("hall", "side_chair", 4.9, -7.57, "S"),
		decor("hall", "book_stack", -5.6, -6.9, "E", 0.85),
		# Salon
		block("salon", "console", 14.3, -7.63, "S"),
		decor("salon", "mirror_deco", 14.3, -7.8, "S", MIRROR),
		decor("salon", "light_table_lamp", 13.95, -7.66, "S", CONSOLE_TOP),
		decor("salon", "book_stack", 14.65, -7.66, "S", CONSOLE_TOP),
		block("salon", "fern", 17.45, -5.2),
		decor("salon", "vase_flowers_small", 6.9, 3.2, "N", 0.76),
		# Salle à manger
		block("salle_a_manger", "console", 22.4, -7.63, "S"),
		decor("salle_a_manger", "mirror_deco", 22.4, -7.8, "S", MIRROR),
		decor("salle_a_manger", "vase_flowers_tall", 22.4, -7.66, "S", CONSOLE_TOP),
		decor("salle_a_manger", "light_table_lamp", 27.58, -6.7, "W", 0.95),
		decor("salle_a_manger", "light_table_lamp", 27.58, -5.3, "W", 0.95),
		decor("salle_a_manger", "vase_flowers_small", 23.0, -2.0, "S", 0.76),
		# Fumoir
		block("fumoir", "fern", -6.6, -7.4),
		block("fumoir", "side_chair", -6.43, -3.4, "W"),
		decor("fumoir", "light_table_lamp", -14.9, -7.45, "S", 1.1),
		decor("fumoir", "book_stack", -10.8, 1.2, "N", 0.85),
		# Bibliothèque
		decor("bibliotheque", "light_table_lamp", -10.15, -14.35, "N", 0.76),
		decor("bibliotheque", "book_stack", -10.2, -13.75, "N", 0.76),
		decor("bibliotheque", "book_stack", -12.0, -13.6, 200.0, 0.76),
		decor("bibliotheque", "book_stack", -15.4, -15.7, "E", 0.0),
		block("bibliotheque", "fern", -15.4, -8.6),
		# Salle de bal
		block("salle_de_bal", "tall_vase", 4.5, -19.5, "S"),
		block("salle_de_bal", "tall_vase", 1.5, -19.5, "S"),
		# Loge : les fleurs d'un admirateur.
		block("loge", "tall_vase", 17.5, -8.6, "W"),
		# Serre
		block("serre", "fern", -23.0, -8.8),
		block("serre", "fern", -18.9, -8.8),
		# Couloir de la famille
		block("couloir_famille", "console", -6.37, -2.6, "W"),
		decor("couloir_famille", "mirror_deco", -6.2, -2.6, "W", up + MIRROR),
		decor("couloir_famille", "light_table_lamp", -6.34, -2.25, "W", up + CONSOLE_TOP),
		decor("couloir_famille", "vase_flowers_small", -6.34, -2.95, "W", up + CONSOLE_TOP),
		block("couloir_famille", "side_chair", -6.43, -0.6, "W"),
		block("couloir_famille", "fern", -6.6, 3.3),
		# Couloir des invités
		block("couloir_etage", "console", 9.5, -3.13, "S"),
		decor("couloir_etage", "mirror_deco", 9.5, -3.3, "S", up + MIRROR),
		decor("couloir_etage", "light_table_lamp", 9.2, -3.16, "S", up + CONSOLE_TOP),
		decor("couloir_etage", "vase_flowers_small", 9.85, -3.16, "S", up + CONSOLE_TOP),
		block("couloir_etage", "side_chair", 12.8, -3.07, "S"),
		block("couloir_etage", "console", 22.0, -3.13, "S"),
		decor("couloir_etage", "mirror_deco", 22.0, -3.3, "S", up + MIRROR),
		decor("couloir_etage", "light_table_lamp", 22.3, -3.16, "S", up + CONSOLE_TOP),
		decor("couloir_etage", "book_stack", 21.7, -3.16, "S", up + CONSOLE_TOP),
		block("couloir_etage", "side_chair", 23.3, -3.07, "S"),
		# Bureau et chambres de la famille
		decor("bureau", "book_stack", -11.05, -17.6, "S", up + 0.78),
		block("chambre_maitre", "side_chair", -12.0, -7.93, "N"),
		decor("chambre_maitre", "mirror_deco", -13.4, -7.7, "N", up + MIRROR),
		block("chambre_madame", "side_chair", -11.0, -0.43, "N"),
		block("chambre_madame", "tall_vase", -13.5, -0.4, "N"),
		decor("chambre_julien", "light_table_lamp", -11.6, 3.5, "N", up + 0.76),
		decor("chambre_julien", "book_stack", -12.35, 3.5, "N", up + 0.76),
		# Chambres des invités
		decor("chambre_diplomate", "mirror_deco", 12.7, -0.8, "S", up + MIRROR),
		decor("chambre_banquier", "light_table_lamp", 18.8, 3.0, "N", up + 0.76),
		decor("chambre_docteur", "mirror_deco", 23.6, -0.8, "S", up + MIRROR),
	]


## L'extérieur (étape 8.7, tools/manor/facade_builder.gd) : le corps principal sous son grand toit et
## la tour de l'escalier de service. Au-dessus de la cuisine il n'y a pas de pièce : des murs avec de
## fausses fenêtres ferment le volume sous le toit.
static func _facade() -> Dictionary:
	return {
		"blocks": [
			{"rect": [-16, -20, 28, 4], "roof": "roof"},
			{"rect": [14, -26, 18, -20], "roof": "tower_roof", "roof_size": [5.34, 7.33]},
		],
		"blind_walls": [
			{"from": [18.2, -20], "to": [28.2, -20], "face": "N", "bottom": 3.5, "windows": [20.6, 23.2, 25.8]},
			{"from": [28, -19.8], "to": [28, -8.2], "face": "E", "bottom": 3.5, "windows": [-17.0, -13.5, -10.0]},
		],
		# Les murs vus au-dessus du toit de la descente de cave et de celui de l'aile de service.
		"covers": [
			{"from": [28, -14.7], "to": [28, -8.0], "face": "E", "bottom": 2.0, "top": 4.45},
			{"from": [18.2, -20], "to": [28.2, -20], "face": "N", "bottom": 3.5, "top": 4.45},
			{"from": [18, -24.2], "to": [18, -20.2], "face": "E", "bottom": 3.5, "top": 4.45},
		],
		"pilasters": [[-5.75, 4.2, "S"], [5.75, 4.2, "S"], [-3.6, -20.2, "N"], [9.6, -20.2, "N"]],
		"pediments": [[0.0, 4.2, "S"], [3.0, -20.2, "N"]],
	}


## Les appliques : {pièce: [écart entre deux (m), nombre maximum]}.
static func _sconces() -> Dictionary:
	var result := {
		"hall": [3.0, 8], "salon": [3.4, 7], "salle_a_manger": [3.4, 7], "fumoir": [3.4, 6],
		"bibliotheque": [3.4, 6], "salle_de_bal": [4.0, 10], "loge": [4.0, 3],
		"couloir_famille": [4.0, 5], "couloir_etage": [4.0, 9],
	}
	for room_id: String in ["bureau", "chambre_maitre", "chambre_madame", "chambre_julien", "chambre_depute",
			"chambre_diplomate", "chambre_banquier", "chambre_docteur", "chambre_journaliste", "chambre_photographe"]:
		result[room_id] = [5.0, 2]
	return result


## Les meubles de l'étage.
static func _upper_props() -> Array[Dictionary]:
	return [
		# Couloirs
		block("couloir_famille", "rug", -7.5, -4.0, "N", {"size": [1.4, 0.01, 12.0]}),
		block("couloir_etage", "rug", 17.0, -2.25, "N", {"size": [18.0, 0.01, 1.2]}),
		scene("couloir_etage", SIDE_TABLE, 7.6, -7.4, "S"),
		block("couloir_etage", "plant", 27.3, -1.6),
		# Bureau du maître
		block("bureau", "chair", -11.7, -18.4, "S", {"model": "armchair"}),
		block("bureau", "chair", -11.7, -16.35, "N"),
		block("bureau", "safe", -15.35, -14.4, "E"),
		block("bureau", "bookcase", -7.86, -16.4, "W", {"size": [2.6, 2.6, 0.42]}),
		block("bureau", "bookcase", -15.6, -18.0, "E", {"size": [2.0, 2.6, 0.42]}),
		scene("bureau", ARMCHAIR, -10.6, -14.2, "S"),
		block("bureau", "rug", -11.7, -16.4, "N", {"size": [3.6, 0.01, 3.0]}),
		# Chambres de la famille
		block("chambre_maitre", "bed", -12.5, -11.8, "S"),
		block("chambre_maitre", "dressing_table", -15.5, -8.6, "E"),
		block("chambre_maitre", "wardrobe", -10.2, -12.5, "S"),
		block("salle_de_bains", "bathtub", -15.35, -6.0, "N"),
		block("salle_de_bains", "cabinet", -10.0, -7.1, "S", {"size": [0.9, 0.9, 0.45], "mat": "cloth_white", "front": "cloth_white", "content": "towels"}),
		block("chambre_madame", "bed", -12.2, -3.3, "S"),
		block("chambre_madame", "dressing_table", -15.5, -0.9, "E", {"finds": [find("DrawerRight1", "StudyKey", "key", "", [], {"pick": "study_key"})]}),
		block("chambre_madame", "wardrobe", -9.9, -4.0, "S"),
		block("chambre_julien", "bed", -14.6, 1.2, "S", {"single": true}),
		block("chambre_julien", "table", -12.0, 3.4, "N", {"size": [1.2, 0.76, 0.7]}),
		block("chambre_julien", "chair", -12.0, 2.7, "S"),
		# Chambres des invités
		block("chambre_depute", "bed", 10.25, 1.5, "W"),
		block("chambre_depute", "fireplace", 6.45, 1.5, "E"),
		block("chambre_depute", "wardrobe", 10.7, -0.55, "S"),
		block("chambre_diplomate", "bed", 15.75, 1.5, "W"),
		block("chambre_diplomate", "wardrobe", 11.96, 0.6, "E"),
		block("chambre_banquier", "bed", 21.25, 1.5, "W"),
		block("chambre_banquier", "table", 18.4, 2.8, "N", {"size": [1.2, 0.76, 0.8]}),
		block("chambre_banquier", "chair", 18.4, 2.1, "S"),
		block("chambre_docteur", "bed", 26.7, 1.35, "W"),
		scene("chambre_docteur", ARMCHAIR, 23.3, 2.6, "E"),
		block("chambre_journaliste", "bed", 20.75, -5.9, "W", {"single": true}),
		block("chambre_journaliste", "wardrobe", 17.2, -7.5, "S", {"finds": [find("DoorRight", "PressCard", "card", "PRESS_CARD", ["journalist_true_identity"], {"shelf": 2, "hand": false})]}),
		block("chambre_photographe", "bed", 26.7, -5.9, "W", {"single": true}),
		block("chambre_photographe", "trunk", 23.0, -7.49, "S"),
		block("salle_de_bains_invites", "bathtub", 13.4, -6.0, "N"),
		block("salle_de_bains_invites", "cabinet", 9.2, -7.6, "S", {"size": [0.9, 0.9, 0.45], "mat": "cloth_white", "front": "cloth_white", "content": "towels"}),
		# Débarras
		block("debarras", "crate", 17.3, -19.4, "N", {"size": [1.0, 0.8, 0.8]}),
		block("debarras", "crate", 17.4, -18.2, "N", {"size": [0.8, 0.6, 0.7]}),
		block("debarras", "cabinet", 17.5, -10.0, "W", {"size": [1.6, 2.0, 0.5], "finds": [find("Door1", "SpareDarkroomKey", "key", "", [], {"pick": "darkroom_key", "shelf": 2})]}),
	]


## La cave : le vin au nord, les caisses sous l'estrade, la chaufferie sous la cuisine.
static func _cellar_props() -> Array[Dictionary]:
	return [
		block("cave", "wine_rack", 7.4, -19.6, "S"),
		block("cave", "wine_rack", 9.4, -19.6, "S"),
		block("cave", "wine_rack", 11.4, -19.6, "S"),
		block("cave", "wine_rack", 6.4, -16.6, "E"),
		block("cave", "crate", 12.4, -14.6, "W", {"size": [1.0, 0.7, 1.4]}),
		block("cave", "crate", 12.4, -13.0, "W", {"size": [1.0, 0.7, 1.2]}),
		block("cave", "crate", 12.4, -14.6, "W", {"size": [0.8, 0.5, 1.0]}, CELLAR_FLOOR + 0.7),
		block("cave", "boiler", 25.0, -18.6, "S"),
		block("cave", "crate", 22.0, -19.4, "N", {"size": [1.4, 0.9, 0.8], "mat": "soot"}),
		block("cave", "workbench", 17.0, -19.4, "S", {"size": [2.0, 0.9, 0.7]}),
	]


## Les objets de l'histoire de la tranche verticale (docs/tranche_verticale.md).
static func _story_props() -> Array[Dictionary]:
	return [
		story("hall", "clock_cache", 5.5, -4.2, "W", {"name": "ClockCache"}),
		story("hall", "hatbox", -4.1, 3.58, "N", {"name": "HatboxShelf"}),
		story("bibliotheque", "secretaire", -15.45, -11.0, "E", {"name": "Secretaire", "code": "1206"}),
		story("bibliotheque", "book", -8.1, -15.9, "W", {"name": "LesMiserables"}, 1.12),
		story("salon", "record_sleeve", 16.75, -7.35, "S", {"name": "RecordSleeve"}, 0.95),
		story("loge", "photo_card", 17.78, -12.12, "W", {"name": "PaoloPhoto"}, 1.78),
		story("office", "key_board", 27.76, -11.0, "W", {"name": "KeyBoard"}, 1.2),
		story("chambre_noire", "sketch", 25.35, -21.6, "W", {"name": "NeedleSketch"}, 0.9),
		story("chambre_noire", "vial", 25.55, -22.5, "W", {"name": "DigitalisVial"}, 0.9),
		story("chambre_noire", "suitcase", 23.6, -20.42, "N", {"name": "Suitcase"}),
		story("salle_de_bal", "disc_case", -5.6, -16.6, "E", {"name": "DiscCase"}),
		story("cuisine", "ashes", 27.3, -19.3, "W", {"name": "StoveAshes"}, 0.94),
		# Le vieux plan des Aubiers (1858), ouvert sur la table de la bibliothèque : il montre les
		# deux passages secrets (docs/indices.md).
		story("bibliotheque", "old_plan", -11.7, -14.15, "N", {"name": "OldPlan"}, 0.76),
		# Phase 7, la couche 3 (docs/indices.md) : des indices génériques (StoryProps._clue).
		# Le registre du banquier, dans sa serviette sur la table, après 14h45.
		story("chambre_banquier", "clue", 18.4, 2.85, "N", {"name": "Ledger", "show": "event.ledger_stored.done", "req": "event.ledger_stored.done",
			"model": "satchel_ledger", "look": [["Satchel", [0, 0.09, 0], [0.42, 0.18, 0.12], "wood_dark"], ["Book", [0.0, 0.2, 0], [0.26, 0.05, 0.34], "velvet_red"]],
			"zone": [[0, 0.15, 0], [0.5, 0.35, 0.4]],
			"read": {"title": "STORY_LEDGER_TITLE", "text": "STORY_LEDGER_TEXT", "memories": ["banker_ledger", "horlogers_exist"], "hand": true, "suspicious": true},
			"pick": "ledger"}, UPPER_FLOOR + 0.76),
		# La veste du député, laissée sur un fauteuil du fumoir pendant son coup de téléphone :
		# le télégramme dans la poche.
		story("fumoir", "clue", -8.2, 2.2, "W", {"name": "DeputyJacket", "show": "deputy_jacket_on_chair", "req": "deputy_jacket_on_chair",
			"model": "deputy_jacket", "look": [["Jacket", [0, 0.62, 0.15], [0.62, 0.5, 0.08], "slate"], ["Telegram", [0.1, 0.62, 0.11], [0.1, 0.06, 0.01], "paper"]],
			"zone": [[0, 0.6, 0.1], [0.7, 0.6, 0.3]],
			"read": {"title": "STORY_TELEGRAM_TITLE", "text": "STORY_TELEGRAM_TEXT", "memories": ["telegram_dawn", "deputy_is_chief"], "suspicious": true}}),
		# Le morceau du télégramme qui a échappé aux flammes (chambre du député, après 18h15).
		story("chambre_depute", "clue", 6.75, 1.5, "E", {"name": "TelegramScrap", "show": "event.telegram_burnt.done", "req": "event.telegram_burnt.done",
			"look": [["Scrap", [0, 0.01, 0], [0.12, 0.004, 0.08], "paper"], ["Ash", [0.05, 0.005, 0.06], [0.2, 0.01, 0.14], "soot"]],
			"zone": [[0, 0.08, 0], [0.4, 0.2, 0.4]],
			"read": {"title": "STORY_SCRAP_TITLE", "text": "STORY_SCRAP_TEXT", "memories": ["telegram_dawn"]}}, UPPER_FLOOR),
		# Les caisses de la cave : des fusils sous la paille, et la place des détonateurs.
		story("cave", "clue", 11.85, -13.8, "E", {"name": "ArmsCrates",
			"zone": [[0, 0.5, 0], [0.4, 0.9, 2.6]],
			"read": {"title": "STORY_CRATES_TITLE", "text": "STORY_CRATES_TEXT", "memories": ["arms_in_cellar", "horlogers_exist"], "suspicious": true}}),
		story("cave", "clue", 11.85, -15.4, "E", {"name": "CratesCharge", "action": "ACTION_RIG", "forbid": ["cellar_rigged"],
			"model": "dynamite_charge", "look": [["Charge", [0, 0.75, 0], [0.18, 0.12, 0.3], "fabric_red"]], "show": "cellar_rigged",
			"zone": [[0, 0.7, 0], [0.4, 0.4, 0.5]],
			"switch": {"flags": ["cellar_rigged"], "item": "detonator", "consume": true, "message": "MSG_CELLAR_RIGGED", "missing": "MSG_NEED_DETONATOR"}}, CELLAR_FLOOR),
		# Les détonateurs de Morel, dans une boîte à outils sur l'établi du garage (là où le plateau est libre).
		story("garage", "clue", 36.5, -3.28, "S", {"name": "Detonators",
			"model": "detonator_box", "look": [["Box", [0, 0.06, 0], [0.4, 0.12, 0.22], "iron"], ["Wires", [0.05, 0.13, 0], [0.2, 0.02, 0.1], "fabric_red"]],
			"zone": [[0, 0.1, 0], [0.5, 0.3, 0.35]],
			"read": {"title": "STORY_DETONATORS_TITLE", "text": "STORY_DETONATORS_TEXT", "memories": ["detonators"], "suspicious": true},
			"pick": "detonator"}, GROUND + 0.05 + 0.9),
		# La lettre du chef de l'Agence, rangée dans le sous-main du bureau (l'Agence savait).
		story("bureau", "clue", -11.62, -17.5, "S", {"name": "AgencyLetter",
			"look": [["Letter", [0, 0.004, 0], [0.21, 0.006, 0.29], "paper"]],
			"zone": [[0, 0.05, 0], [0.35, 0.14, 0.4]],
			"read": {"title": "STORY_AGENCY_LETTER_TITLE", "text": "STORY_AGENCY_LETTER_TEXT", "memories": ["agency_knew"], "suspicious": true}}, UPPER_FLOOR + 0.79),
		# Le disque de secours lui-même : on peut le prendre une fois qu'on sait qu'il existe.
		story("salle_de_bal", "clue", -5.6, -16.1, "E", {"name": "BackupDiscTake", "need_memory": "backup_disc_case", "action": "ACTION_TAKE",
			"zone": [[0, 0.22, 0], [0.4, 0.3, 0.2]], "pick": "backup_disc"}),
	]


# --- Lumières du soir -------------------------------------------------------------------

static func lamp(room_id: String, x: float, z: float, y: float, energy: float, light_range: float, options: Dictionary = {}) -> Dictionary:
	var data := {"room": room_id, "at": [x, z], "y": y, "energy": energy, "range": light_range}
	data.merge(options, true)
	return data


static func _lights() -> Array[Dictionary]:
	return [
		lamp("hall", 0.0, -1.0, 6.8, 1.6, 17.0, {"shadow": true, "globe": 0.4}),
		lamp("hall", -1.5, -6.6, 7.6, 1.0, 9.0),
		lamp("salon", 12.0, -2.0, 3.9, 1.6, 13.0, {"globe": 0.3}),
		lamp("salon", 16.8, 2.8, 1.6, 0.6, 5.0, {"globe": 0.12, "decay": 0.8, "fixture": "floor_lamp"}),
		lamp("salle_a_manger", 23.0, -2.0, 3.7, 1.7, 12.0, {"globe": 0.3}),
		lamp("fumoir", -11.0, -2.0, 3.7, 1.3, 12.0, {"globe": 0.28}),
		lamp("bibliotheque", -11.0, -14.0, 3.7, 1.2, 12.0, {"globe": 0.28}),
		lamp("bibliotheque", -15.2, -10.4, 1.3, 0.5, 3.5, {"globe": 0.1, "decay": 0.8, "fixture": "floor_lamp"}),
		lamp("salle_de_bal", 0.0, -14.0, 7.4, 1.5, 18.0, {"shadow": true, "globe": 0.5}),
		lamp("salle_de_bal", 8.0, -14.0, 7.4, 1.2, 16.0, {"globe": 0.5}),
		# La lumière du pupitre, sur l'estrade : sans luminaire (un projecteur qu'on ne voit pas).
		lamp("salle_de_bal", 11.6, -14.0, 3.6, 1.4, 6.0, {"globe": 0.15, "decay": 0.6, "fixture": false}),
		lamp("salle_de_bal", 1.0, -9.6, 7.0, 0.7, 7.0, {"globe": 0.15}),
		lamp("loge", 16.0, -14.0, 3.6, 1.1, 9.0),
		lamp("serre", -21.0, -14.0, 4.2, 0.6, 10.0, {"color": Color(0.7, 0.8, 1.0)}),
		lamp("couloir_service", 19.0, -12.0, 3.1, 0.7, 8.0, {"globe": 0.12}),
		lamp("couloir_service", 19.0, -20.0, 3.1, 0.7, 8.0, {"globe": 0.12}),
		lamp("office", 24.0, -11.0, 3.1, 1.0, 8.0, {"globe": 0.15}),
		lamp("cuisine", 24.0, -17.0, 3.1, 1.1, 8.0, {"globe": 0.15}),
		lamp("chambre_noire", 23.0, -22.0, 2.8, 0.9, 6.0, {"color": Color(0.9, 0.18, 0.1), "globe": 0.12}),
		lamp("garage", 34.0, 1.0, 3.0, 0.7, 9.0),
		# Cages d'escalier et passages
		lamp("escalier_service", 16.0, -23.0, 7.4, 0.8, 9.0, {"globe": 0.12}),
		lamp("escalier_service", 17.0, -21.0, 3.0, 0.6, 5.0, {"globe": 0.1}),
		lamp("passage_bibliotheque", -6.7, -15.6, 5.6, 0.4, 6.0, {"globe": 0.08}),
		lamp("passage_office", 23.5, -8.6, 1.4, 0.4, 5.0, {"globe": 0.08}),
		lamp("descente_cave", 29.0, -11.0, 0.8, 0.5, 6.0, {"globe": 0.08}),
		# Étage
		lamp("couloir_famille", -7.5, -4.0, 7.6, 0.9, 9.0, {"globe": 0.15}),
		lamp("couloir_etage", 12.0, -2.25, 7.6, 0.9, 9.0, {"globe": 0.15}),
		lamp("couloir_etage", 22.0, -2.25, 7.6, 0.8, 8.0, {"globe": 0.15}),
		lamp("couloir_etage", 15.0, -12.0, 7.6, 0.7, 8.0, {"globe": 0.12}),
		lamp("bureau", -11.7, -16.4, 7.6, 1.1, 9.0, {"globe": 0.25}),
		# La lampe de banquier, posée sur le bureau (plateau à 78 cm).
		lamp("bureau", -12.4, -17.3, UPPER_FLOOR + 1.08, 0.5, 3.5, {"globe": 0.08, "decay": 0.8, "fixture": "desk_lamp"}),
		lamp("chambre_maitre", -12.5, -10.2, 7.6, 0.9, 8.0, {"globe": 0.2}),
		lamp("salle_de_bains", -12.5, -6.0, 7.6, 0.8, 6.0, {"globe": 0.15}),
		lamp("chambre_madame", -12.5, -2.2, 7.6, 0.9, 8.0, {"globe": 0.2}),
		lamp("chambre_julien", -12.5, 2.0, 7.6, 0.9, 8.0, {"globe": 0.2}),
		lamp("chambre_depute", 8.75, 1.5, 7.6, 0.9, 7.0, {"globe": 0.18}),
		lamp("chambre_diplomate", 14.25, 1.5, 7.6, 0.9, 7.0, {"globe": 0.18}),
		lamp("chambre_banquier", 19.75, 1.5, 7.6, 0.9, 7.0, {"globe": 0.18}),
		lamp("chambre_docteur", 25.25, 1.5, 7.6, 0.9, 7.0, {"globe": 0.18}),
		lamp("salle_de_bains_invites", 11.2, -5.75, 7.6, 0.8, 6.0, {"globe": 0.15}),
		lamp("chambre_journaliste", 19.0, -5.75, 7.6, 0.9, 7.0, {"globe": 0.18}),
		lamp("chambre_photographe", 25.0, -5.75, 7.6, 0.9, 7.0, {"globe": 0.18}),
		lamp("debarras", 17.0, -14.0, 7.4, 0.5, 7.0, {"globe": 0.1}),
		# Cave : des ampoules nues.
		lamp("cave", 9.5, -16.0, -1.1, 0.8, 8.0, {"globe": 0.08}),
		lamp("cave", 16.0, -14.5, -1.1, 0.7, 8.0, {"globe": 0.08}),
		lamp("cave", 24.0, -15.0, -1.1, 0.8, 8.0, {"globe": 0.08}),
	]


static func _private_zones() -> Array[Dictionary]:
	return [
		{"room": "chambre_noire", "owners": ["photographer"], "escort": "couloir_service.milieu", "message": "ESCORTED_TO_CORRIDOR"},
		{"room": "office", "owners": [], "escort": "hall.centre", "message": "ESCORTED_TO_HALL"},
		{"room": "cuisine", "owners": [], "escort": "hall.centre", "message": "ESCORTED_TO_HALL"},
		{"room": "cave", "owners": [], "escort": "hall.centre", "message": "ESCORTED_TO_HALL"},
		# L'étage : le bureau du maître, les appartements de la famille et les chambres des
		# invités. On est reconduit dans le couloir, sauf du bureau (redescendu au hall).
		# Identifiants des personnages qui arrivent à l'étape 7.4 : wife (Hélène), heir (Julien),
		# deputy, banker, diplomat ; doctor (le docteur Aubert) à l'étape 7.6.
		{"room": "bureau", "owners": ["master"], "escort": "hall.centre", "message": "ESCORTED_TO_HALL"},
		{"room": "chambre_maitre", "owners": ["master"], "escort": "couloir_famille.milieu", "message": "ESCORTED_TO_CORRIDOR"},
		{"room": "chambre_madame", "owners": ["wife"], "escort": "couloir_famille.milieu", "message": "ESCORTED_TO_CORRIDOR"},
		{"room": "chambre_julien", "owners": ["heir"], "escort": "couloir_famille.milieu", "message": "ESCORTED_TO_CORRIDOR"},
		{"room": "salle_de_bains", "owners": ["master", "wife", "heir"], "escort": "couloir_famille.milieu", "message": "ESCORTED_TO_CORRIDOR"},
		{"room": "chambre_depute", "owners": ["deputy"], "escort": "couloir_etage.milieu", "message": "ESCORTED_TO_CORRIDOR"},
		{"room": "chambre_diplomate", "owners": ["diplomat"], "escort": "couloir_etage.milieu", "message": "ESCORTED_TO_CORRIDOR"},
		{"room": "chambre_banquier", "owners": ["banker"], "escort": "couloir_etage.milieu", "message": "ESCORTED_TO_CORRIDOR"},
		{"room": "chambre_docteur", "owners": ["doctor"], "escort": "couloir_etage.milieu", "message": "ESCORTED_TO_CORRIDOR"},
		{"room": "chambre_journaliste", "owners": ["journalist"], "escort": "couloir_etage.milieu", "message": "ESCORTED_TO_CORRIDOR"},
		{"room": "chambre_photographe", "owners": ["photographer"], "escort": "couloir_etage.milieu", "message": "ESCORTED_TO_CORRIDOR"},
	]
