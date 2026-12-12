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
		"ground": {"rect": [-48, -78, 48, 134], "top": GROUND, "mat": "grass"},
		"upper_floor": UPPER_FLOOR,
		"levels": _levels(),
		"surfaces": _surfaces(),
		"rooms": _rooms(),
		"zones": _zones(),
		"openings": _openings(),
		"platforms": _platforms(),
		"stairs": _stairs(),
		"spots": _spots(),
		"props": _props(),
		"lights": _lights(),
		"private_zones": _private_zones(),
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


static func room(id: String, rect: Array, options: Dictionary = {}) -> Dictionary:
	var data := {"id": id, "rect": rect, "height": ROOM_HEIGHT}
	data.merge(options, true)
	return data


static func _rooms() -> Array[Dictionary]:
	var rooms: Array[Dictionary] = [
		# Le hall : double hauteur, grand escalier, palier qui mène à la galerie de la salle de bal.
		room("hall", [-6, -8, 6, 4], {"height": 9.0, "floor_mat": "marble", "wall_mat": "wall_cream"}),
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
		room("passage_bibliotheque", [-7.5, -20, -6, -11], {"height": UPPER_FLOOR + UPPER_HEIGHT, "floor_mat": "wood_dark", "wall_mat": "plaster", "ambient_energy": 0.25}),
		room("passage_office", [20, -9.5, 28, -8], {"floor": CELLAR_FLOOR, "height": 3.5 - CELLAR_FLOOR, "floor_mat": "stone", "wall_mat": "cellar", "facade_mat": "cellar", "ambient_energy": 0.25}),
		room("descente_cave", [28, -14.5, 30, -8.5], {"floor": CELLAR_FLOOR, "height": 2.0 - CELLAR_FLOOR, "floor_mat": "stone", "wall_mat": "cellar", "roof_mat": "slate"}),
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


static func _surfaces() -> Array[Dictionary]:
	return [
		{"room": "cour", "rect": [-3, 6, 3, 44], "mat": "gravel"},
		{"room": "cour", "rect": [-16, 6.4, 16, 16], "mat": "gravel"},
		{"room": "cour", "rect": [16, 4, 38, 9], "mat": "gravel"},
		{"room": "avenue", "rect": [-3.5, 44, 3.5, 132], "mat": "road"},
		{"room": "jardin", "rect": [-2, -60, 2, -27.2], "mat": "gravel"},
		{"room": "jardin", "rect": [2, -51.5, 19, -48.5], "mat": "gravel"},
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
		# Le passage secret vers le bureau (sa porte cachée viendra à l'étape 7.3).
		arch(["bibliotheque", "passage_bibliotheque"], [-7.5, -11.6], 1.0, 2.2, {"frame": false}),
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
		# Le passage secret de l'office vers la cave (porte cachée à l'étape 7.3).
		arch(["office", "passage_office"], [20.7, -9.5], 1.0, 2.2, {"frame": false}),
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
		arch(["bureau", "passage_bibliotheque"], [-7.5, -19.4], 1.0, 2.2, {"frame": false}),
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
		window("debarras", [18, -14], {"width": 1.0}),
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
		arch(["cave", "passage_office"], [26.2, -9.5], 1.0, 2.1, {"frame": false}),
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
		{"room": "terrasse", "name": "TerrasseBord", "rect": [-26, -20.2, 14, -20], "top": 0.0, "bottom": GROUND, "mat": "stone",
			"rails": [[-26, -26, -3, -26], [3, -26, 14, -26], [-26, -26, -26, -20.2], [14, -26, 14, -20.2]], "rail_mat": "stone"},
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
		# Terrasse
		spot("terrasse.balustrade", -1.4, -25.2, "N"),
		spot("terrasse.balustrade_2", 0.2, -25.2, "N"),
		spot("terrasse.fumeurs", 9.0, -24.4, "N"),
		# Jardin
		spot("jardin.allee", 0.0, -34.0, "N"),
		spot("jardin.fontaine", -1.6, -42.3, "E"),
		spot("jardin.fontaine_2", -0.2, -42.3, "W"),
		spot("jardin.kiosque", 21.4, -50.0, "E", -0.2),
		spot("jardin.kiosque_2", 22.8, -50.0, "W", -0.2),
		# Garage
		spot("garage.etabli", 36.4, -2.4, "N"),
		# Hall
		spot("hall.entree", 0.0, 2.8, "S"),
		spot("hall.accueil", 1.6, 1.4, "S"),
		spot("hall.centre", 0.0, -1.5, "N"),
		spot("hall.horloge", 4.6, -4.2, "E"),
		spot("hall.horloge_2", 4.0, -2.9, [5.0, -4.2]),
		spot("hall.escalier", -3.3, 2.0, "N"),
		spot("hall.telephone", 4.5, 2.6, "E"),
		spot("hall.vestiaire", -4.4, 3.0, "W"),
		spot("hall.palier", -1.5, -6.4, "S", UPPER_FLOOR),
		spot("hall.palier_galerie", 0.0, -7.0, "N", UPPER_FLOOR),
		# Salon
		spot("salon.centre", 12.0, -2.5, "S"),
		spot("salon.cheminee", 12.0, 2.6, "S"),
		spot("salon.canape", 9.4, -1.0, "E"),
		spot("salon.fauteuil_1", 14.2, -2.8, "W"),
		spot("salon.fauteuil_2", 14.2, 0.8, "W"),
		spot("salon.fenetre", 15.0, 3.2, "S"),
		spot("salon.piano", 8.6, -4.1, "N"),
		spot("salon.chant", 10.6, -5.2, "S"),
		spot("salon.gramophone", 16.6, -6.4, "N"),
		spot("salon.invites", 12.6, -4.6, "S"),
		spot("salon.invites_2", 13.8, -4.4, "S"),
		# Salle à manger
		spot("salle_a_manger.table_bout", 19.5, -2.0, "E"),
		spot("salle_a_manger.table_1", 20.9, -3.3, "S"),
		spot("salle_a_manger.table_2", 22.3, -3.3, "S"),
		spot("salle_a_manger.table_3", 23.7, -3.3, "S"),
		spot("salle_a_manger.table_4", 25.1, -3.3, "S"),
		spot("salle_a_manger.table_5", 20.9, -0.7, "N"),
		spot("salle_a_manger.table_6", 22.3, -0.7, "N"),
		spot("salle_a_manger.table_7", 23.7, -0.7, "N"),
		spot("salle_a_manger.table_8", 25.1, -0.7, "N"),
		spot("salle_a_manger.desserte", 26.6, -6.0, "E"),
		spot("salle_a_manger.service", 19.4, -6.6, "S"),
		# Fumoir
		spot("fumoir.billard", -11.0, -1.8, "N"),
		spot("fumoir.bar", -13.6, -6.3, "N"),
		spot("fumoir.bar_service", -12.0, -6.3, "N"),
		spot("fumoir.fauteuils", -8.6, 0.2, "W"),
		spot("fumoir.fauteuils_2", -8.6, 2.2, "W"),
		# Bibliothèque
		spot("bibliotheque.table", -11.0, -12.8, "N"),
		spot("bibliotheque.table_2", -11.0, -15.2, "S"),
		spot("bibliotheque.fauteuil", -13.6, -9.6, "E"),
		spot("bibliotheque.fenetre", -11.0, -19.0, "N"),
		spot("bibliotheque.rayonnage", -8.5, -11.6, "E"),
		spot("bibliotheque.secretaire", -14.6, -11.0, "W"),
		spot("bibliotheque.livres", -11.0, -18.6, "N"),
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
		spot("salle_de_bal.galerie_coin", -5.0, -9.6, "E", UPPER_FLOOR),
		spot("salle_de_bal.galerie_balustrade", 6.2, -10.4, [11.15, -14.0], UPPER_FLOOR),
		# Loge
		spot("loge.miroir", 16.8, -12.5, "E"),
		spot("loge.porte", 14.9, -18.6, "W"),
		spot("loge.repos", 15.2, -9.6, "S"),
		# Serre
		spot("serre.banc", -21.0, -11.4, "N"),
		spot("serre.orchidees", -24.0, -15.0, "W"),
		# Aile de service
		spot("couloir_service.milieu", 19.0, -16.0, "N"),
		spot("office.table", 24.0, -12.2, "N"),
		spot("office.tableau_cles", 27.2, -11.0, "E"),
		spot("cuisine.table", 23.2, -16.0, "S"),
		spot("cuisine.table_2", 24.8, -16.0, "S"),
		spot("cuisine.table_3", 23.2, -18.2, "N"),
		spot("cuisine.table_4", 24.8, -18.2, "N"),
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
		spot("bureau.bibliotheque", -8.3, -19.2, "E"),
		spot("bureau.fenetre", -14.0, -19.3, "N"),
		spot("bureau.porte", -8.2, -13.8, "S"),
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


static func _props() -> Array[Dictionary]:
	var props: Array[Dictionary] = [
		# Hall
		scene("hall", CLOCK, 5.5, -4.2, "E"),
		block("hall", "coat_rack", -5.3, 3.3),
		block("hall", "phone_table", 5.45, 2.6, "W"),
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
		block("salon", "rug", 11.8, -1.0, "N", {"size": [5.0, 0.01, 4.4], "mat": "fabric_green"}),
		block("salon", "piano", 8.6, -5.5, "S"),
		block("salon", "cabinet", 16.9, -7.4, "S", {"size": [1.1, 0.95, 0.5]}),
		block("salon", "plant", 17.3, 3.3),
		scene("salon", PEDESTAL_TABLE, 6.9, 3.2),
		# Salle à manger
		block("salle_a_manger", "table", 23.0, -2.0, "N", {"size": [6.4, 0.76, 1.6], "cloth": true}),
		block("salle_a_manger", "sideboard", 27.5, -6.0, "W", {"size": [2.2, 0.92, 0.5]}),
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
		block("bibliotheque", "bookcase", -11.0, -19.6, "S", {"size": [2.4, 2.6, 0.42]}),
		block("bibliotheque", "bookcase", -8.6, -19.6, "S", {"size": [1.8, 2.6, 0.42]}),
		block("bibliotheque", "bookcase", -15.6, -17.4, "E", {"size": [2.6, 2.6, 0.42]}),
		block("bibliotheque", "bookcase", -7.86, -15.6, "W", {"size": [2.4, 2.6, 0.42]}),
		block("bibliotheque", "table", -11.0, -14.0, "N", {"size": [2.4, 0.76, 1.2]}),
		block("bibliotheque", "chair", -11.0, -12.6, "N"),
		block("bibliotheque", "chair", -11.0, -15.4, "S"),
		scene("bibliotheque", ARMCHAIR, -13.8, -9.6, "E"),
		block("bibliotheque", "rug", -11.0, -14.0, "N", {"size": [4.0, 0.01, 3.0]}),
		# Salle de bal
		block("salle_de_bal", "lectern", 10.6, -14.0, "W", {}, 0.6),
		block("salle_de_bal", "piano", 13.0, -16.6, "W", {}, 0.6),
		block("salle_de_bal", "drum", 13.2, -11.2, "W", {}, 0.6),
		block("salle_de_bal", "music_stand", 12.2, -11.2, "W", {}, 0.6),
		block("salle_de_bal", "radio_desk", -5.3, -18.0, "E"),
		block("salle_de_bal", "table", 3.0, -19.2, "S", {"size": [3.6, 0.9, 0.8], "cloth": true}),
		block("salle_de_bal", "chair", -4.0, -8.6, "S"),
		block("salle_de_bal", "chair", -2.8, -8.6, "S"),
		block("salle_de_bal", "chair", 3.0, -8.6, "S"),
		block("salle_de_bal", "chair", 4.2, -8.6, "S"),
		block("salle_de_bal", "plant", -5.4, -11.4, "N", {"scale": 1.3}),
		block("salle_de_bal", "plant", 13.4, -8.6, "N", {"scale": 1.3}),
		block("salle_de_bal", "plant", 13.4, -19.4, "N", {"scale": 1.3}),
		# Loge
		block("loge", "dressing_table", 17.6, -12.5, "W"),
		block("loge", "screen", 15.4, -16.0, "E"),
		block("loge", "bench", 15.4, -9.0, "S"),
		block("loge", "coat_rack", 17.4, -19.4),
		block("loge", "crate", 17.3, -17.6, "N", {"size": [0.6, 0.5, 1.2]}),
		# Serre
		block("serre", "bench", -21.0, -10.6, "N"),
		block("serre", "workbench", -25.3, -15.0, "E", {"size": [2.6, 0.85, 0.8]}),
		block("serre", "plant", -24.6, -9.2, "N", {"scale": 1.6}),
		block("serre", "plant", -17.2, -9.2, "N", {"scale": 1.4}),
		block("serre", "plant", -24.6, -19.0, "N", {"scale": 1.8}),
		block("serre", "plant", -18.6, -18.8, "N", {"scale": 1.5}),
		block("serre", "plant", -21.0, -15.6, "N", {"scale": 2.0}),
		# Office et cuisine
		block("office", "table", 24.0, -11.0, "N", {"size": [2.2, 0.8, 1.0]}),
		block("office", "chair", 24.0, -12.0, "N"),
		block("office", "cabinet", 26.6, -9.9, "S", {"size": [1.8, 2.0, 0.5]}),
		block("office", "sideboard", 21.0, -13.5, "N"),
		block("cuisine", "table", 24.0, -17.1, "N", {"size": [2.6, 0.8, 1.2]}),
		block("cuisine", "stove", 27.4, -18.9, "W"),
		block("cuisine", "counter", 23.0, -14.5, "N", {"size": [3.0, 0.9, 0.6]}),
		# Chambre noire
		block("chambre_noire", "workbench", 25.5, -22.0, "W", {"size": [2.0, 0.9, 0.7]}),
		block("chambre_noire", "tanks", 22.0, -23.6, "S"),
		block("chambre_noire", "cabinet", 25.4, -23.6, "S", {"size": [0.9, 1.8, 0.4]}),
		# Garage
		block("garage", "workbench", 36.4, -3.4, "S"),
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
		block("cour", "tree", -26.0, 30.0, "N", {"height": 9.0}),
		block("cour", "tree", 26.0, 26.0, "N", {"height": 8.0}),
		block("cour", "tree", -28.0, 12.0, "N", {"height": 8.0}),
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
		block("jardin", "tree", -36.0, -64.0, "N", {"height": 10.0}),
		block("jardin", "tree", 34.0, -66.0, "N", {"height": 9.0}),
		block("jardin", "tree", -38.0, -34.0, "N", {"height": 8.0}),
		block("jardin", "tree", 38.0, -36.0, "N", {"height": 9.0}),
		# Terrasse
		block("terrasse", "lamp_post", -20.0, -25.4),
		block("terrasse", "lamp_post", 10.0, -25.4),
		block("terrasse", "table", 9.0, -22.6, "N", {"size": [0.9, 0.75, 0.9], "mat": "iron"}),
		block("terrasse", "chair", 9.0, -21.6, "N", {"mat": "iron"}),
	]
	# Le mur du domaine, et l'allée de tilleuls derrière la grille.
	props.append_array([
		block("", "hedge", -47.5, -16.0, "N", {"size": [1.0, 2.6, 120.0]}),
		block("", "hedge", 47.5, -16.0, "N", {"size": [1.0, 2.6, 120.0]}),
		block("", "hedge", 0.0, -77.5, "N", {"size": [96.0, 2.6, 1.0]}),
		block("avenue", "hedge", -7.0, 88.0, "N", {"size": [1.0, 2.0, 88.0]}),
		block("avenue", "hedge", 7.0, 88.0, "N", {"size": [1.0, 2.0, 88.0]}),
		block("avenue", "hedge", 0.0, 131.0, "N", {"size": [15.0, 2.0, 1.0]}),
	])
	for i: int in 10:
		var z := 52.0 + i * 8.0
		props.append(block("avenue", "tree", -5.2, z, "N", {"height": 9.0 + (i % 3)}))
		props.append(block("avenue", "tree", 5.2, z + 4.0, "N", {"height": 9.0 + ((i + 1) % 3)}))
	props.append_array(_upper_props())
	props.append_array(_cellar_props())
	props.append_array(_story_props())
	return props


## Les meubles de l'étage.
static func _upper_props() -> Array[Dictionary]:
	return [
		# Couloirs
		block("couloir_famille", "rug", -7.5, -4.0, "N", {"size": [1.4, 0.01, 12.0]}),
		block("couloir_etage", "rug", 17.0, -2.25, "N", {"size": [18.0, 0.01, 1.2]}),
		scene("couloir_etage", SIDE_TABLE, 7.6, -7.4, "S"),
		block("couloir_etage", "plant", 27.3, -1.6),
		# Bureau du maître
		block("bureau", "table", -11.7, -17.4, "S", {"size": [1.8, 0.78, 0.9]}),
		block("bureau", "chair", -11.7, -18.4, "S"),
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
		block("salle_de_bains", "cabinet", -10.0, -7.1, "S", {"size": [0.9, 0.9, 0.45], "mat": "cloth_white"}),
		block("chambre_madame", "bed", -12.2, -3.3, "S", {"mat": "fabric_green"}),
		block("chambre_madame", "dressing_table", -15.5, -0.9, "E"),
		block("chambre_madame", "wardrobe", -9.9, -4.0, "S"),
		block("chambre_julien", "bed", -14.7, 1.6, "E"),
		block("chambre_julien", "table", -12.0, 3.4, "N", {"size": [1.2, 0.76, 0.7]}),
		block("chambre_julien", "chair", -12.0, 2.7, "S"),
		# Chambres des invités
		block("chambre_depute", "bed", 10.25, 1.5, "W"),
		block("chambre_depute", "fireplace", 6.45, 1.5, "E"),
		block("chambre_depute", "wardrobe", 10.7, -0.55, "S", {"size": [1.2, 2.1, 0.55]}),
		block("chambre_diplomate", "bed", 15.75, 1.5, "W"),
		block("chambre_diplomate", "wardrobe", 12.2, 0.2, "E", {"size": [1.2, 2.1, 0.55]}),
		block("chambre_banquier", "bed", 21.25, 1.5, "W"),
		block("chambre_banquier", "table", 18.4, 2.8, "N", {"size": [1.2, 0.76, 0.8]}),
		block("chambre_banquier", "chair", 18.4, 2.1, "S"),
		block("chambre_docteur", "bed", 26.7, 1.2, "W"),
		scene("chambre_docteur", ARMCHAIR, 23.3, 2.6, "E"),
		block("chambre_journaliste", "bed", 20.75, -5.9, "W"),
		block("chambre_journaliste", "wardrobe", 17.2, -7.5, "S"),
		block("chambre_photographe", "bed", 26.7, -5.9, "W"),
		block("chambre_photographe", "crate", 23.0, -7.5, "S", {"size": [0.7, 0.4, 0.45], "mat": "rug"}),
		block("salle_de_bains_invites", "bathtub", 13.4, -6.0, "N"),
		block("salle_de_bains_invites", "cabinet", 9.2, -7.6, "S", {"size": [0.9, 0.9, 0.45], "mat": "cloth_white"}),
		# Débarras
		block("debarras", "crate", 17.3, -19.4, "N", {"size": [1.0, 0.8, 0.8]}),
		block("debarras", "crate", 17.4, -18.2, "N", {"size": [0.8, 0.6, 0.7]}),
		block("debarras", "cabinet", 17.5, -10.0, "W", {"size": [1.6, 2.0, 0.5]}),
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
		story("chambre_noire", "suitcase", 23.6, -20.42, "S", {"name": "Suitcase"}),
		story("salle_de_bal", "disc_case", -5.6, -16.6, "E", {"name": "DiscCase"}),
		story("cuisine", "ashes", 27.3, -19.3, "W", {"name": "StoveAshes"}, 0.94),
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
		lamp("salon", 16.8, 2.8, 1.6, 0.6, 5.0, {"globe": 0.12, "decay": 0.8}),
		lamp("salle_a_manger", 23.0, -2.0, 3.7, 1.7, 12.0, {"globe": 0.3}),
		lamp("fumoir", -11.0, -2.0, 3.7, 1.3, 12.0, {"globe": 0.28}),
		lamp("bibliotheque", -11.0, -14.0, 3.7, 1.2, 12.0, {"globe": 0.28}),
		lamp("bibliotheque", -15.2, -10.4, 1.3, 0.5, 3.5, {"globe": 0.1, "decay": 0.8}),
		lamp("salle_de_bal", 0.0, -14.0, 7.4, 1.5, 18.0, {"shadow": true, "globe": 0.5}),
		lamp("salle_de_bal", 8.0, -14.0, 7.4, 1.2, 16.0, {"globe": 0.5}),
		lamp("salle_de_bal", 11.6, -14.0, 3.6, 1.4, 6.0, {"globe": 0.15, "decay": 0.6}),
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
		lamp("bureau", -12.4, -17.3, 5.7, 0.5, 3.5, {"globe": 0.08, "decay": 0.8}),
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
		{"room": "chambre_noire", "owners": ["photographer"], "escort": "couloir_service.milieu"},
		{"room": "office", "owners": [], "escort": "hall.centre"},
		{"room": "cuisine", "owners": [], "escort": "hall.centre"},
	]
