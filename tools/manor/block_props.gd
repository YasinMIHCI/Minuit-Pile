class_name BlockProps
extends RefCounted
## Les meubles et objets du manoir, avec une collision simple. Depuis l'étape 7.12, la plupart
## ont un vrai modèle Art déco (tools/blender/make_props.py, assets/models/props/) ; les blocs
## de la maquette (étape 6.1) restent la version de secours si le modèle manque, et les meubles
## dont la taille change d'une pièce à l'autre (tables, bibliothèques…) restent construits ici.
## Chaque meuble regarde vers -Z (son devant) ; l'origine est au sol, au centre.

## Les vrais modèles des meubles et des objets de l'histoire.
const MODEL_PATH: String = "res://assets/models/props/%s/%s.glb"
## Le dessus de la gaine de marbre (pedestal_marble).
const PEDESTAL_TOP: float = 1.1


## Fabrique un meuble. Renvoie null si le type est inconnu.
static func make(builder: ManorBuilder, type: String, params: Dictionary) -> Node3D:
	match type:
		"table":
			return _table(builder, params)
		"chair":
			return _chair(builder, params)
		"bookcase":
			return _bookcase(builder, params)
		"bar":
			return _bar(builder, params)
		"piano":
			return _piano(builder)
		"billiard":
			return _billiard(builder)
		"lectern":
			return _lectern(builder)
		"radio_desk":
			return _radio_desk(builder)
		"fireplace":
			return _fireplace(builder, params)
		"plant":
			return _plant(builder, params)
		"bench":
			return _bench(builder, params)
		"fountain":
			return _fountain(builder)
		"gazebo":
			return _gazebo(builder)
		"car":
			return _car(builder, params)
		"van":
			return _van(builder)
		"pole":
			return _pole(builder)
		"coat_rack":
			return _coat_rack(builder)
		"phone_table":
			return _phone_table(builder, params)
		"workbench":
			return _workbench(builder, params)
		"stove":
			return _stove(builder)
		"counter":
			return _counter(builder, params)
		"hedge":
			return _hedge(builder, params)
		"sundial":
			return _decor(builder, "sundial", Vector3(0.7, 1.1, 0.7))
		"croquet_stand":
			return _decor(builder, "croquet_stand", Vector3(0.95, 0.9, 0.45))
		"croquet_hoop":
			return _decor(builder, "croquet_hoop", Vector3.ZERO)
		"rake":
			return _decor(builder, "rake", Vector3.ZERO)
		"rose_arch":
			return _rose_arch(builder)
		"pillar":
			return _pillar(builder, params)
		"gate":
			return _gate(builder)
		"lamp_post":
			return _lamp_post(builder)
		"rug":
			return _rug(builder, params)
		"sideboard":
			return _sideboard(builder, params)
		"cabinet":
			return _cabinet(builder, params)
		"dressing_table":
			return _dressing_table(builder, params)
		"tanks":
			return _tanks(builder)
		"crate":
			return _crate(builder, params)
		"screen":
			return _screen(builder)
		"music_stand":
			return _music_stand(builder)
		"drum":
			return _drum(builder)
		"wall_block":
			return _wall_block(builder, params)
		"bed":
			return _bed(builder, params)
		"wardrobe":
			return _wardrobe(builder, params)
		"safe":
			return _safe(builder)
		"bathtub":
			return _bathtub(builder)
		"boiler":
			return _boiler(builder)
		"wine_rack":
			return _wine_rack(builder, params)
		"gramophone":
			return _gramophone(builder)
		"radio_set":
			return _radio_set(builder)
		"console":
			return _decor(builder, "console_deco", Vector3(1.2, 0.85, 0.42))
		"side_chair":
			return _decor(builder, "chair_side", Vector3(0.46, 0.95, 0.5))
		"fern":
			return _decor(builder, "plant_fern_stand", Vector3(0.36, 1.0, 0.36))
		"tall_vase":
			return _decor(builder, "vase_flowers_tall", Vector3(0.34, 1.0, 0.34))
		"pedestal":
			return _pedestal(builder, params)
		"hall_bench":
			return _decor(builder, "hall_bench", Vector3(1.47, 0.55, 0.47))
		"umbrella_stand":
			return _decor(builder, "umbrella_stand", Vector3(0.32, 0.65, 0.25))
		"display_cabinet":
			return _decor(builder, "display_cabinet", Vector3(1.09, 1.8, 0.44))
		"card_table":
			return _decor(builder, "card_table", Vector3(0.87, 0.75, 0.87))
		"cocktail_table":
			return _decor(builder, "cocktail_table", Vector3(0.7, 0.75, 0.7))
		"champagne_buffet":
			return _decor(builder, "champagne_buffet", Vector3(2.17, 0.95, 0.9))
		"serving_trolley":
			return _decor(builder, "serving_trolley", Vector3(0.85, 0.9, 0.5))
		"pilaster":
			return _decor(builder, "pilaster_deco", Vector3.ZERO)
		"desk_minister":
			return _decor(builder, "desk_minister", Vector3(1.8, 0.78, 0.9), params)
		"filing_cabinet":
			return _decor(builder, "filing_cabinet", Vector3(0.62, 1.3, 0.6), params)
		"map_cabinet":
			return _decor(builder, "map_cabinet", Vector3(1.55, 0.9, 0.86), params)
		"globe_stand":
			return _decor(builder, "globe_stand", Vector3(0.7, 1.0, 0.7))
		"library_ladder":
			return _decor(builder, "library_ladder", Vector3(0.6, 2.4, 0.5))
		"ashtray_stand":
			return _decor(builder, "ashtray_stand", Vector3(0.28, 0.7, 0.28))
		"humidor_cabinet":
			return _decor(builder, "humidor_cabinet", Vector3(0.54, 1.3, 0.42))
		"bar_cart":
			return _decor(builder, "bar_cart", Vector3(0.82, 0.9, 0.47))
		"nightstand":
			return _decor(builder, "nightstand", Vector3(0.52, 0.6, 0.42), params)
		"chest_drawers":
			return _decor(builder, "chest_drawers", Vector3(0.97, 0.85, 0.56), params)
		"writing_desk":
			return _decor(builder, "writing_desk", Vector3(1.1, 0.95, 0.6), params)
		"bergere":
			return _bergere(builder)
		"trunk":
			return _decor(builder, "trunk_travel", Vector3(1.1, 0.58, 0.62))
		"washbasin":
			return _decor(builder, "washbasin", Vector3(0.62, 0.9, 0.46))
		"toilet":
			return _decor(builder, "toilet_1930", Vector3(0.45, 0.45, 0.65))
		"towel_rail":
			return _decor(builder, "towel_rail", Vector3(0.6, 0.9, 0.34))
		"dresser":
			return _decor(builder, "dresser_kitchen", Vector3(1.44, 2.1, 0.56), params)
		"icebox":
			return _decor(builder, "icebox", Vector3(0.89, 1.29, 0.58), params)
		"pantry_shelves":
			return _decor(builder, "shelves_pantry", Vector3(1.18, 1.88, 0.46))
		"kitchen_sink":
			return _decor(builder, "sink_stone", Vector3(1.24, 0.86, 0.6))
		"kitchen_table":
			return _decor(builder, "kitchen_table", Vector3(1.44, 0.86, 0.72))
		"vegetable_crate":
			return _decor(builder, "crate_vegetables", Vector3(0.78, 0.4, 0.42))
		"wine_barrel":
			return _decor(builder, "wine_barrel", Vector3(0.82, 0.92, 1.05))
		"equipment_rack":
			return _decor(builder, "equipment_rack", Vector3(0.63, 1.78, 0.54))
		"microphone":
			return _decor(builder, "microphone_1930", Vector3(0.3, 1.55, 0.3))
		# La serre, le jardin et le garage (lot 6).
		"plant_table":
			return _decor(builder, "plant_table", Vector3(1.3, 0.9, 0.6))
		"wicker_table":
			return _decor(builder, "wicker_table", Vector3(0.6, 0.7, 0.6))
		"wicker_armchair":
			return _wicker_armchair(builder)
		"citrus_planter":
			return _decor(builder, "citrus_planter", Vector3(0.62, 1.2, 0.62))
		"garden_urn":
			return _decor(builder, "garden_urn", Vector3(0.44, 1.4, 0.44))
		"garden_statue":
			return _decor(builder, "garden_statue", Vector3(0.86, 2.1, 0.86))
		"topiary":
			return _topiary(builder)
		"bistro_set":
			return _bistro_set(builder)
		"wheelbarrow":
			return _decor(builder, "wheelbarrow", Vector3(0.62, 0.75, 1.5))
		"garage_workbench":
			return _decor(builder, "workbench_garage", Vector3(1.6, 0.9, 0.7), params)
		"tire_stack":
			return _decor(builder, "tire_stack", Vector3(0.68, 0.6, 0.68))
		"greenhouse_frame":
			return _greenhouse_frame(builder, params.get("size", Vector3(10.0, 4.3, 12.0)) as Vector3)
		"tall_mirror":
			return _decor(builder, "mirror_tall", Vector3.ZERO)
		"decor":
			var plain := _decor(builder, String(params.get("model", "")), Vector3.ZERO)
			if String(params.get("model", "")) == "candelabra":
				_add_life(plain, LivingEffect.Kind.CANDLES, Vector3.ZERO, _candle_tips())
			return plain
	return null


# --- Outils --------------------------------------------------------------------------

## Pose le vrai modèle model_id dans parent (à la position at). Renvoie null s'il n'existe pas :
## le meuble garde alors ses blocs.
static func model(parent: Node3D, model_id: String, at: Vector3 = Vector3.ZERO, scale: float = 1.0) -> Node3D:
	var path := MODEL_PATH % [model_id, model_id]
	if not ResourceLoader.exists(path):
		return null
	var scene := load(path) as PackedScene
	if scene == null:
		return null
	var instance := scene.instantiate() as Node3D
	instance.name = StringName(model_id.to_pascal_case())
	instance.position = at
	instance.scale = Vector3.ONE * scale
	parent.add_child(instance, true)
	return instance


## Les mèches du candélabre (tools/blender/make_decor_lot2.py) : une au centre, quatre autour.
static func _candle_tips() -> PackedVector3Array:
	return PackedVector3Array([Vector3(0.0, 0.588, 0.0), Vector3(-0.114, 0.524, -0.072), Vector3(0.114, 0.524, -0.072),
		Vector3(-0.114, 0.524, 0.072), Vector3(0.114, 0.524, 0.072)])


## Une chose vivante (feu, bougies, vapeur, papillons, eau) : voir LivingEffect.
static func _add_life(body: Node3D, kind: LivingEffect.Kind, at: Vector3, points: PackedVector3Array = []) -> void:
	var life := LivingEffect.new()
	life.name = &"Life"
	life.kind = kind
	life.points = points
	life.position = at
	body.add_child(life)


## Une place assise pour les personnages (NpcSeat), au milieu de l'assise.
static func _add_seat(body: Node3D, at: Vector3, seat_name: String = "Seat") -> void:
	var seat := NpcSeat.new()
	seat.name = StringName(seat_name)
	seat.position = at
	body.add_child(seat)


static func _body() -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	return body


static func _visual(body: Node3D) -> Node3D:
	var visual := Node3D.new()
	visual.name = &"Visual"
	body.add_child(visual)
	return visual


static func _size(params: Dictionary, default: Vector3) -> Vector3:
	var value: Variant = params.get("size", null)
	if value is Array and (value as Array).size() == 3:
		var a: Array = value
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return default


static func _mat(params: Dictionary, default: String) -> String:
	return String(params.get("mat", default))


# --- Décor (étape 8.7) -------------------------------------------------------------

## Un objet de décor fait d'un seul modèle (sources/models/, docs/decor_ia.md). size : sa
## collision ; Vector3.ZERO pour ce qui est posé sur un meuble ou accroché au mur (aucune).
static func _decor(b: ManorBuilder, model_id: String, size: Vector3, params: Dictionary = {}) -> Node3D:
	if size == Vector3.ZERO:
		var plain := Node3D.new()
		if model(plain, model_id) == null:
			b.warnings.append("Modèle de décor introuvable : %s" % model_id)
		return plain
	var body := _body()
	var instance := model(_visual(body), model_id)
	if instance == null:
		b.warnings.append("Modèle de décor introuvable : %s" % model_id)
	var front := -size.z * 0.5
	if model_id == "writing_desk":
		# Le gradin est en retrait du plateau : on doit pouvoir atteindre ses petits tiroirs.
		b.add_collision(body, "Body", Vector3(0, 0.38, 0), Vector3(size.x, 0.76, size.z))
		b.add_collision(body, "Top", Vector3(0, 0.86, 0.205), Vector3(size.x, 0.21, 0.18))
	elif model_id == "map_cabinet":
		# Douze tiroirs étroits en retrait du plateau : la collision s'arrête à leur façade, sinon on
		# vise le tiroir du dessus.
		front = -0.4
		b.add_collision(body, "Body", Vector3(0, size.y * 0.5, (size.z * 0.5 + front) * 0.5), Vector3(size.x, size.y, size.z * 0.5 - front))
	else:
		b.add_collision(body, "Body", Vector3(0, size.y * 0.5, 0), size)
	OpeningProps.add_model(b, body, instance, model_id, front, params)
	return body


## L'armature de fer d'une serre posée contre la maison (côté +X) : montants, traverses et chevrons.
## Au milieu de la pièce ; pas de collision, elle est collée aux murs de verre.
static func _greenhouse_frame(b: ManorBuilder, size: Vector3) -> Node3D:
	var root := Node3D.new()
	var half := Vector2(size.x * 0.5 - 0.06, size.z * 0.5 - 0.06)
	var top := size.y - 0.05
	var bays_x := roundi(size.x / 2.0)
	var bays_z := roundi(size.z / 2.0)
	for i: int in bays_x + 1:
		var x := lerpf(-half.x, half.x, float(i) / bays_x)
		for side: float in [-1.0, 1.0]:
			b.add_box(root, "Post", Vector3(x, top * 0.5, half.y * side), Vector3(0.06, top, 0.06), "iron")
	for i: int in bays_z + 1:
		var z := lerpf(-half.y, half.y, float(i) / bays_z)
		if i > 0 and i < bays_z:
			b.add_box(root, "Post", Vector3(-half.x, top * 0.5, z), Vector3(0.06, top, 0.06), "iron")
		b.add_box(root, "Rafter", Vector3(0.0, top, z), Vector3(half.x * 2.0, 0.08, 0.06), "iron")
	b.add_box(root, "Purlin", Vector3(0.0, top, 0.0), Vector3(0.08, 0.1, half.y * 2.0), "iron")
	for y: float in [0.06, 0.95, 2.85, top]:
		b.add_box(root, "Rail", Vector3(-half.x, y, 0.0), Vector3(0.05, 0.07, half.y * 2.0), "iron")
		b.add_box(root, "Rail", Vector3(0.0, y, half.y), Vector3(half.x * 2.0, 0.07, 0.05), "iron")
		if y > 2.7:
			b.add_box(root, "Rail", Vector3(0.0, y, -half.y), Vector3(half.x * 2.0, 0.07, 0.05), "iron")
			continue
		# La porte de la terrasse, au milieu du mur nord : la traverse s'arrête de chaque côté.
		for side: float in [-1.0, 1.0]:
			b.add_box(root, "Rail", Vector3((half.x + 1.0) * 0.5 * side, y, -half.y), Vector3(half.x - 1.0, 0.07, 0.05), "iron")
	return root


## Un fauteuil de rotin : on peut s'y asseoir.
static func _wicker_armchair(b: ManorBuilder) -> Node3D:
	var body := _decor(b, "wicker_armchair", Vector3(0.74, 0.5, 0.74))
	_add_seat(body, Vector3(0, 0.45, -0.02))
	return body


## Un if taillé : on bute sur le bas du cône, pas sur sa pointe.
static func _topiary(b: ManorBuilder) -> Node3D:
	var body := _body()
	if model(_visual(body), "topiary_cone") == null:
		b.warnings.append("Modèle de décor introuvable : topiary_cone")
	b.add_collision(body, "Body", Vector3(0, 0.6, 0), Vector3(0.62, 1.2, 0.62))
	return body


## La table de jardin en fer forgé et ses deux chaises (à 60 cm du milieu, un peu en arrière).
static func _bistro_set(b: ManorBuilder) -> Node3D:
	var body := _decor(b, "bistro_set", Vector3(0.7, 0.74, 0.7))
	for side: int in [-1, 1]:
		var at := Vector3(0.62 * side, 0.0, 0.24)
		b.add_collision(body, "Chair", at + Vector3(0, 0.45, 0), Vector3(0.42, 0.9, 0.42))
	return body


## Une bergère : on peut s'y asseoir.
static func _bergere(b: ManorBuilder) -> Node3D:
	var body := _decor(b, "armchair_bergere", Vector3(0.74, 0.55, 0.8))
	_add_seat(body, Vector3(0, 0.5, -0.05))
	return body


## Une gaine de marbre. « top » : la sculpture posée dessus (un buste, un bronze).
static func _pedestal(b: ManorBuilder, params: Dictionary) -> Node3D:
	var body := _decor(b, "pedestal_marble", Vector3(0.4, 1.7, 0.4))
	var top := String(params.get("top", ""))
	if not top.is_empty() and model(body.get_node(^"Visual"), top, Vector3(0, PEDESTAL_TOP, 0)) == null:
		b.warnings.append("Modèle de décor introuvable : %s" % top)
	return body


# --- Meubles d'intérieur ----------------------------------------------------------

static func _table(b: ManorBuilder, params: Dictionary) -> Node3D:
	var size := _size(params, Vector3(1.6, 0.76, 0.9))
	var body := _body()
	var v := _visual(body)
	var top_material := "cloth_white" if bool(params.get("cloth", false)) else _mat(params, "wood_dark")
	b.add_box(v, "Top", Vector3(0, size.y - 0.03, 0), Vector3(size.x, 0.06, size.z), top_material)
	if bool(params.get("cloth", false)):
		b.add_box(v, "ClothDrop", Vector3(0, size.y - 0.2, 0), Vector3(size.x + 0.04, 0.3, size.z + 0.04), "cloth_white")
	else:
		b.add_box(v, "Apron", Vector3(0, size.y - 0.11, 0), Vector3(size.x - 0.16, 0.1, size.z - 0.16), "wood_dark")
	# Des pieds carrés fuselés (Art déco), sur des sabots de laiton.
	var inset := Vector2(size.x * 0.5 - 0.1, size.z * 0.5 - 0.1)
	var leg_height := size.y - 0.06
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var at := Vector3(inset.x * corner.x, 0, inset.y * corner.y)
		b.add_cylinder(v, "Leg", at + Vector3(0, leg_height * 0.5, 0), 0.05, 0.032, leg_height, _mat(params, "wood_dark"), 4).rotation_degrees.y = 45.0
		b.add_cylinder(v, "Foot", at + Vector3(0, 0.025, 0), 0.034, 0.036, 0.05, "brass", 4).rotation_degrees.y = 45.0
	b.add_collision(body, "Body", Vector3(0, size.y * 0.5, 0), size)
	return body


## Une chaise. « model » : "armchair" (fauteuil de table), "simple" (chaise de bistrot),
## "ballroom" (chaise de bal dorée), sinon
## la chaise de salle à manger.
static func _chair(b: ManorBuilder, params: Dictionary) -> Node3D:
	var body := _body()
	var v := _visual(body)
	var kinds := {"armchair": "chair_armchair", "simple": "chair_simple", "ballroom": "chair_ballroom"}
	if model(v, String(kinds.get(String(params.get("model", "")), "chair_dining"))) == null:
		var fabric := _mat(params, "velvet_red")
		b.add_box(v, "Seat", Vector3(0, 0.45, 0), Vector3(0.46, 0.08, 0.46), fabric)
		b.add_box(v, "Back", Vector3(0, 0.78, 0.21), Vector3(0.46, 0.6, 0.06), "wood_dark")
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			b.add_box(v, "Leg", Vector3(0.19 * corner.x, 0.21, 0.19 * corner.y), Vector3(0.05, 0.42, 0.05), "wood_dark")
	b.add_collision(body, "Body", Vector3(0, 0.5, 0), Vector3(0.48, 1.0, 0.48))
	_add_seat(body, Vector3(0, 0.48, -0.01))
	return body


static func _bookcase(b: ManorBuilder, params: Dictionary) -> Node3D:
	var size := _size(params, Vector3(2.0, 2.4, 0.42))
	var body := _body()
	var v := _visual(body)
	b.add_box(v, "Back", Vector3(0, size.y * 0.5, size.z * 0.5 - 0.03), Vector3(size.x, size.y, 0.06), "wood_dark")
	for side: float in [-1.0, 1.0]:
		b.add_box(v, "Side", Vector3(side * (size.x * 0.5 - 0.03), size.y * 0.5, 0), Vector3(0.06, size.y, size.z), "wood_dark")
	var shelves := maxi(3, int(size.y / 0.45))
	var book_colors: Array[String] = ["velvet_red", "wall_smoke", "wall_library", "car_cream", "slate"]
	for i: int in shelves + 1:
		var y := 0.05 + (size.y - 0.1) * float(i) / float(shelves)
		b.add_box(v, "Shelf", Vector3(0, y, 0), Vector3(size.x - 0.06, 0.04, size.z), "wood_dark")
		if i < shelves:
			# Une rangée de livres (une boîte par couleur, pour faire varier).
			var count := maxi(2, int((size.x - 0.2) / 0.45))
			for k: int in count:
				var width := (size.x - 0.2) / float(count)
				var x := -size.x * 0.5 + 0.1 + width * (k + 0.5)
				var height := 0.26 + 0.06 * float((i + k) % 3)
				b.add_box(v, "Books", Vector3(x, y + 0.02 + height * 0.5, 0.02), Vector3(width - 0.02, height, size.z - 0.12), book_colors[(i * 3 + k) % book_colors.size()])
	b.add_box(v, "Plinth", Vector3(0, 0.05, -0.01), Vector3(size.x + 0.04, 0.1, size.z + 0.02), "wood_dark")
	b.add_box(v, "Cornice", Vector3(0, size.y + 0.03, -0.01), Vector3(size.x + 0.08, 0.06, size.z + 0.04), "wood_mid")
	b.add_box(v, "CorniceStep", Vector3(0, size.y + 0.09, 0.0), Vector3(size.x * 0.5, 0.06, size.z), "wood_mid")
	# La tringle de laiton où s'accroche l'échelle de la bibliothèque (« rail » : sa hauteur).
	if params.has("rail"):
		var rail_y := float(params["rail"])
		b.add_box(v, "Rail", Vector3(0, rail_y, -size.z * 0.5 - 0.05), Vector3(size.x - 0.1, 0.035, 0.03), "brass")
		for side: float in [-1.0, 0.0, 1.0]:
			b.add_box(v, "RailHolder", Vector3(side * (size.x * 0.5 - 0.1), rail_y, -size.z * 0.5 - 0.02), Vector3(0.03, 0.05, 0.05), "brass")
	b.add_collision(body, "Body", Vector3(0, size.y * 0.5, 0), size)
	return body


static func _bar(b: ManorBuilder, params: Dictionary) -> Node3D:
	var size := _size(params, Vector3(2.4, 1.1, 0.6))
	var body := _body()
	var v := _visual(body)
	b.add_box(v, "Counter", Vector3(0, size.y * 0.5, 0), Vector3(size.x, size.y, size.z), "wood_dark")
	b.add_box(v, "Top", Vector3(0, size.y + 0.02, 0), Vector3(size.x + 0.1, 0.04, size.z + 0.1), "marble")
	b.add_box(v, "Rail", Vector3(0, 0.25, -size.z * 0.5 - 0.08), Vector3(size.x, 0.04, 0.04), "brass")
	var flutes := maxi(4, int(size.x / 0.3))
	for i: int in flutes:
		var x := -size.x * 0.5 + size.x * (i + 0.5) / flutes
		b.add_box(v, "Flute", Vector3(x, size.y * 0.5, -size.z * 0.5 - 0.01), Vector3(0.06, size.y - 0.2, 0.02), "wood_mid")
	b.add_box(v, "Band", Vector3(0, size.y - 0.06, -size.z * 0.5 - 0.012), Vector3(size.x, 0.03, 0.02), "brass")
	for i: int in 5:
		var x := -size.x * 0.4 + size.x * 0.2 * i
		b.add_cylinder(v, "Bottle", Vector3(x, size.y + 0.17, 0.1), 0.035, 0.04, 0.26, "wine" if i % 2 == 0 else "glass", 8)
	b.add_collision(body, "Body", Vector3(0, size.y * 0.5, 0), size)
	return body


static func _piano(b: ManorBuilder) -> Node3D:
	var body := _body()
	var v := _visual(body)
	_add_seat(body, Vector3(0, 0.5, -1.35))
	if model(v, "piano_grand") != null:
		b.add_collision(body, "Body", Vector3(0, 0.55, 0.05), Vector3(1.5, 1.1, 2.1))
		return body
	b.add_box(v, "Case", Vector3(0, 0.85, 0.15), Vector3(1.5, 0.35, 1.9), "car_black")
	b.add_box(v, "Lid", Vector3(0.35, 1.4, 0.25), Vector3(0.05, 0.9, 1.6), "car_black", null, Basis(Vector3.FORWARD, deg_to_rad(-25)))
	b.add_box(v, "Keys", Vector3(0, 0.86, -0.85), Vector3(1.3, 0.05, 0.2), "cloth_white")
	for corner: Vector2 in [Vector2(-0.6, -0.7), Vector2(0.6, -0.7), Vector2(0, 0.9)]:
		b.add_box(v, "Leg", Vector3(corner.x, 0.34, corner.y), Vector3(0.09, 0.68, 0.09), "car_black")
	b.add_box(v, "Bench", Vector3(0, 0.25, -1.35), Vector3(0.9, 0.5, 0.38), "car_black")
	b.add_collision(body, "Body", Vector3(0, 0.55, 0.05), Vector3(1.5, 1.1, 2.1))
	return body


static func _billiard(b: ManorBuilder) -> Node3D:
	var body := _body()
	var v := _visual(body)
	if model(v, "billiard") == null:
		b.add_box(v, "Frame", Vector3(0, 0.7, 0), Vector3(2.7, 0.16, 1.55), "wood_dark")
		b.add_box(v, "Felt", Vector3(0, 0.785, 0), Vector3(2.45, 0.02, 1.3), "felt")
		b.add_box(v, "Base", Vector3(0, 0.32, 0), Vector3(2.2, 0.62, 1.05), "wood_dark")
		for i: int in 4:
			b.add_sphere(v, "Ball", Vector3(-0.5 + 0.18 * i, 0.83, 0.1 * (i % 2)), 0.03, "cloth_white" if i == 0 else "velvet_red")
	b.add_collision(body, "Body", Vector3(0, 0.4, 0), Vector3(2.7, 0.8, 1.55))
	return body


static func _lectern(b: ManorBuilder) -> Node3D:
	var body := _body()
	var v := _visual(body)
	if model(v, "lectern") == null:
		b.add_box(v, "Stand", Vector3(0, 0.55, 0), Vector3(0.55, 1.1, 0.4), "wood_dark")
		b.add_box(v, "Desk", Vector3(0, 1.15, -0.05), Vector3(0.65, 0.05, 0.5), "wood_dark", null, Basis(Vector3.RIGHT, deg_to_rad(-15)))
		b.add_cylinder(v, "MicStand", Vector3(0, 1.35, -0.35), 0.012, 0.012, 0.5, "iron", 6)
		b.add_cylinder(v, "Microphone", Vector3(0, 1.62, -0.35), 0.05, 0.05, 0.12, "brass", 10)
	b.add_collision(body, "Body", Vector3(0, 0.6, 0), Vector3(0.6, 1.2, 0.45))
	return body


static func _radio_desk(b: ManorBuilder) -> Node3D:
	var body := _body()
	var v := _visual(body)
	if model(v, "radio_desk") == null:
		b.add_box(v, "Top", Vector3(0, 0.78, 0), Vector3(1.8, 0.05, 0.75), "wood_dark")
		b.add_box(v, "Base", Vector3(0, 0.38, 0), Vector3(1.7, 0.76, 0.6), "wood_dark")
		b.add_box(v, "Amplifier", Vector3(-0.45, 1.0, 0.1), Vector3(0.6, 0.4, 0.4), "slate")
		for i: int in 4:
			b.add_cylinder(v, "Dial", Vector3(-0.62 + i * 0.12, 1.05, -0.11), 0.03, 0.03, 0.02, "brass", 8).rotation_degrees = Vector3(90, 0, 0)
		b.add_box(v, "Turntable", Vector3(0.4, 0.86, 0), Vector3(0.5, 0.12, 0.45), "wood_dark")
		b.add_cylinder(v, "Record", Vector3(0.4, 0.93, 0), 0.17, 0.17, 0.01, "car_black", 16)
		b.add_cylinder(v, "Cable", Vector3(0.85, 0.4, 0.3), 0.02, 0.02, 0.8, "iron", 6)
	b.add_collision(body, "Body", Vector3(0, 0.6, 0), Vector3(1.8, 1.2, 0.75))
	# Les haut-parleurs de la régie : le jazz qui part sur les ondes si le disque du signal a disparu.
	_add_music(body, &"broadcast_jazz", Vector3(0, 1.1, 0))
	return body


## La musique jouée par un meuble (WorldMusic), à sa place dans le meuble.
static func _add_music(body: Node3D, preset: StringName, at: Vector3) -> void:
	var music := WorldMusic.new()
	music.name = &"Music"
	music.preset = preset
	music.position = at
	body.add_child(music)


## Le gramophone du salon : un meuble-console avec son pavillon (étape 7.15).
static func _gramophone(b: ManorBuilder) -> Node3D:
	var body := _body()
	var v := _visual(body)
	if model(v, "gramophone") == null:
		b.add_box(v, "Cabinet", Vector3(0, 0.42, 0), Vector3(0.7, 0.84, 0.5), "wood_dark")
		b.add_box(v, "Lid", Vector3(0, 0.86, 0), Vector3(0.72, 0.04, 0.52), "wood_mid")
		b.add_cylinder(v, "Platter", Vector3(0, 0.9, 0.02), 0.16, 0.16, 0.02, "car_black", 16)
		var horn := b.add_cylinder(v, "Horn", Vector3(0.1, 1.15, 0.12), 0.24, 0.03, 0.4, "brass", 14)
		horn.rotation_degrees = Vector3(-35, 0, 0)
	b.add_collision(body, "Body", Vector3(0, 0.5, 0), Vector3(0.75, 1.0, 0.55))
	_add_music(body, &"gramophone", Vector3(0, 1.1, 0))
	return body


## La TSF de l'office, sur sa petite console (étape 7.15).
static func _radio_set(b: ManorBuilder) -> Node3D:
	var body := _body()
	var v := _visual(body)
	if model(v, "radio_set") == null:
		b.add_box(v, "Console", Vector3(0, 0.4, 0), Vector3(0.6, 0.8, 0.4), "wood_dark")
		b.add_box(v, "Radio", Vector3(0, 1.0, 0), Vector3(0.46, 0.4, 0.26), "wood_mid")
		b.add_box(v, "Speaker", Vector3(0, 1.04, -0.131), Vector3(0.3, 0.24, 0.01), "fabric_green")
		for i: int in 2:
			b.add_cylinder(v, "Knob", Vector3(-0.1 + i * 0.2, 0.86, -0.14), 0.025, 0.025, 0.02, "brass", 8).rotation_degrees = Vector3(90, 0, 0)
	b.add_collision(body, "Body", Vector3(0, 0.6, 0), Vector3(0.6, 1.2, 0.4))
	_add_music(body, &"radio_set", Vector3(0, 1.0, 0))
	return body


static func _fireplace(b: ManorBuilder, params: Dictionary) -> Node3D:
	var width := float(params.get("width", 1.9))
	var body := _body()
	var v := _visual(body)
	# Le modèle Art déco est fait pour la largeur habituelle (1,9 m) ; les autres restent en blocs.
	_add_life(body, LivingEffect.Kind.FIRE, Vector3(0.0, 0.2, 0.0))
	if is_equal_approx(width, 1.9) and model(v, "fireplace") != null:
		b.add_collision(body, "Body", Vector3(0, 0.7, 0), Vector3(width, 1.4, 0.55))
		return body
	var stone := _mat(params, "marble")
	for side: float in [-1.0, 1.0]:
		b.add_box(v, "Jamb", Vector3(side * (width * 0.5 - 0.15), 0.6, 0), Vector3(0.3, 1.2, 0.5), stone)
	b.add_box(v, "Mantel", Vector3(0, 1.3, -0.04), Vector3(width + 0.2, 0.12, 0.6), stone)
	b.add_box(v, "Lintel", Vector3(0, 1.1, 0), Vector3(width, 0.2, 0.5), stone)
	b.add_box(v, "Hearth", Vector3(0, 0.5, 0.1), Vector3(width - 0.6, 1.0, 0.3), "soot")
	b.add_box(v, "Embers", Vector3(0, 0.12, -0.02), Vector3(width - 0.8, 0.12, 0.25), "lamp_glow")
	b.add_box(v, "Mirror", Vector3(0, 2.2, 0.2), Vector3(width * 0.7, 1.2, 0.05), "window_night")
	b.add_box(v, "MirrorFrame", Vector3(0, 2.2, 0.23), Vector3(width * 0.7 + 0.12, 1.32, 0.03), "gold")
	b.add_collision(body, "Body", Vector3(0, 0.7, 0), Vector3(width, 1.4, 0.55))
	return body


static func _plant(b: ManorBuilder, params: Dictionary) -> Node3D:
	var scale := float(params.get("scale", 1.0))
	var body := _body()
	var v := _visual(body)
	if model(v, "palm", Vector3.ZERO, scale) != null:
		b.add_collision(body, "Body", Vector3(0, 0.5 * scale, 0), Vector3(0.5, 1.0, 0.5) * scale)
		return body
	b.add_cylinder(v, "Pot", Vector3(0, 0.25 * scale, 0), 0.22 * scale, 0.16 * scale, 0.5 * scale, _mat(params, "ceramic_blue"), 10)
	b.add_sphere(v, "Leaves", Vector3(0, 0.85 * scale, 0), 0.42 * scale, "leaf")
	b.add_sphere(v, "Leaves", Vector3(0.15 * scale, 1.15 * scale, 0.05 * scale), 0.28 * scale, "leaf")
	b.add_collision(body, "Body", Vector3(0, 0.5 * scale, 0), Vector3(0.5, 1.0, 0.5) * scale)
	return body


static func _bench(b: ManorBuilder, params: Dictionary) -> Node3D:
	var length := float(params.get("length", 1.6))
	var body := _body()
	var v := _visual(body)
	# Le banc de jardin (fonte et lattes), ou le banc de bois de la cuisine (« model »: "wood").
	var model_id := "bench_wood" if String(params.get("model", "")) == "wood" else "bench_park"
	if not is_equal_approx(length, 1.6) or model(v, model_id) == null:
		var material_name := _mat(params, "wood_dark")
		b.add_box(v, "Seat", Vector3(0, 0.45, 0), Vector3(length, 0.06, 0.45), material_name)
		b.add_box(v, "Back", Vector3(0, 0.75, 0.2), Vector3(length, 0.45, 0.05), material_name)
		for side: float in [-1.0, 1.0]:
			b.add_box(v, "Foot", Vector3(side * (length * 0.5 - 0.1), 0.22, 0), Vector3(0.06, 0.44, 0.42), "iron")
	b.add_collision(body, "Body", Vector3(0, 0.5, 0), Vector3(length, 1.0, 0.5))
	# Deux places assises.
	_add_seat(body, Vector3(-length * 0.25, 0.47, -0.03), "Seat")
	_add_seat(body, Vector3(length * 0.25, 0.47, -0.03), "Seat2")
	return body


static func _sideboard(b: ManorBuilder, params: Dictionary) -> Node3D:
	var size := _size(params, Vector3(1.9, 0.92, 0.5))
	var body := _body()
	var v := _visual(body)
	# Le vrai buffet Art déco pour la salle à manger ; l'office garde le sien, en blocs.
	var instance := model(v, "sideboard_deco") if String(params.get("model", "")) == "deco" else null
	if instance != null:
		b.add_collision(body, "Body", Vector3(0, size.y * 0.5, 0), size)
		OpeningProps.add_model(b, body, instance, "sideboard_deco", -size.z * 0.5, params)
		return body
	b.add_box(v, "Top", Vector3(0, size.y, 0), Vector3(size.x + 0.04, 0.04, size.z + 0.04), "marble")
	# Trois portes cerclées d'un filet doré (Art déco).
	OpeningProps.add_cupboard(b, body, v, size, {"mat": _mat(params, "wood_dark"), "front": "wood_mid", "fillet": true, "doors": 3,
		"low": 0.1, "high": size.y - 0.05, "shelves": [size.y * 0.52], "fill": "dishes"}, params)
	b.add_collision(body, "Body", Vector3(0, size.y * 0.5, 0), size)
	return body


static func _cabinet(b: ManorBuilder, params: Dictionary) -> Node3D:
	var size := _size(params, Vector3(1.0, 1.0, 0.45))
	var body := _body()
	var v := _visual(body)
	var shelves: Array = []
	for i: int in floori(size.y / 0.42) - 1:
		shelves.append(0.08 + (size.y - 0.12) * (i + 1) / floorf(size.y / 0.42))
	OpeningProps.add_cupboard(b, body, v, size, {"mat": _mat(params, "wood_dark"), "front": String(params.get("front", "wall_library")), "shelves": shelves,
		"fill": String(params.get("content", "linen"))}, params)
	b.add_collision(body, "Body", Vector3(0, size.y * 0.5, 0), size)
	return body


static func _dressing_table(b: ManorBuilder, params: Dictionary) -> Node3D:
	var body := _body()
	var v := _visual(body)
	var instance := model(v, "dressing_table")
	if instance == null:
		b.add_box(v, "Table", Vector3(0, 0.38, 0), Vector3(1.4, 0.76, 0.5), "wood_dark")
		b.add_box(v, "Mirror", Vector3(0, 1.45, 0.22), Vector3(1.0, 1.2, 0.04), "window_night")
		b.add_box(v, "Frame", Vector3(0, 1.45, 0.24), Vector3(1.12, 1.32, 0.02), "gold")
		for i: int in 6:
			var x := -0.5 + 0.2 * i
			b.add_sphere(v, "Bulb", Vector3(x, 2.15, 0.2), 0.045, "lamp_glow")
	b.add_collision(body, "Body", Vector3(0, 0.5, 0), Vector3(1.4, 1.0, 0.5))
	OpeningProps.add_model(b, body, instance, "dressing_table", -0.25, params)
	_add_seat(body, Vector3(0, 0.46, -0.55))
	return body


static func _workbench(b: ManorBuilder, params: Dictionary) -> Node3D:
	var size := _size(params, Vector3(2.0, 0.9, 0.7))
	var body := _body()
	var v := _visual(body)
	b.add_box(v, "Top", Vector3(0, size.y - 0.03, 0), Vector3(size.x, 0.06, size.z), "wood_dark")
	b.add_box(v, "Shelf", Vector3(0, 0.25, 0), Vector3(size.x - 0.1, 0.04, size.z - 0.1), "wood_dark")
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		b.add_box(v, "Leg", Vector3((size.x * 0.5 - 0.06) * corner.x, size.y * 0.5, (size.z * 0.5 - 0.06) * corner.y), Vector3(0.07, size.y, 0.07), "wood_dark")
	b.add_collision(body, "Body", Vector3(0, size.y * 0.5, 0), size)
	return body


static func _tanks(b: ManorBuilder) -> Node3D:
	var body := _body()
	var v := _visual(body)
	if model(v, "darkroom_tanks") == null:
		b.add_box(v, "Counter", Vector3(0, 0.45, 0), Vector3(2.0, 0.9, 0.6), "tile")
		for i: int in 3:
			b.add_box(v, "Tank", Vector3(-0.6 + 0.6 * i, 0.98, 0), Vector3(0.45, 0.14, 0.4), "slate")
			b.add_box(v, "Liquid", Vector3(-0.6 + 0.6 * i, 1.04, 0), Vector3(0.4, 0.02, 0.35), "water")
		b.add_box(v, "Line", Vector3(0, 1.9, 0.1), Vector3(2.0, 0.01, 0.01), "iron")
		for i: int in 4:
			b.add_box(v, "Print", Vector3(-0.7 + 0.45 * i, 1.75, 0.1), Vector3(0.24, 0.3, 0.005), "paper")
	b.add_collision(body, "Body", Vector3(0, 0.5, 0), Vector3(2.0, 1.0, 0.6))
	return body


static func _stove(b: ManorBuilder) -> Node3D:
	var body := _body()
	var v := _visual(body)
	if model(v, "stove") == null:
		b.add_box(v, "Range", Vector3(0, 0.45, 0), Vector3(1.8, 0.9, 0.8), "iron")
		b.add_box(v, "Top", Vector3(0, 0.92, 0), Vector3(1.85, 0.04, 0.85), "brass")
		b.add_box(v, "Hood", Vector3(0, 2.2, 0.1), Vector3(1.9, 0.6, 0.9), "plaster")
		b.add_cylinder(v, "Pot", Vector3(-0.4, 1.05, 0), 0.18, 0.16, 0.22, "brass", 10)
	_add_life(body, LivingEffect.Kind.STEAM, Vector3.ZERO, [Vector3(-0.42, 1.2, 0.0), Vector3(0.62, 1.16, -0.02)])
	b.add_collision(body, "Body", Vector3(0, 0.45, 0), Vector3(1.8, 0.9, 0.8))
	return body


static func _counter(b: ManorBuilder, params: Dictionary) -> Node3D:
	var size := _size(params, Vector3(2.4, 0.9, 0.65))
	var body := _body()
	var v := _visual(body)
	OpeningProps.add_cupboard(b, body, v, size, {"mat": _mat(params, "wood_dark"), "doors": maxi(2, roundi(size.x / 0.5)), "shelves": [size.y * 0.5],
		"fill": String(params.get("content", "dishes"))}, params)
	b.add_box(v, "Top", Vector3(0, size.y + 0.02, 0), Vector3(size.x + 0.04, 0.04, size.z + 0.04), "marble")
	b.add_collision(body, "Body", Vector3(0, size.y * 0.5, 0), size)
	return body


static func _crate(b: ManorBuilder, params: Dictionary) -> Node3D:
	var size := _size(params, Vector3(0.8, 0.6, 0.6))
	var body := _body()
	var v := _visual(body)
	b.add_box(v, "Crate", Vector3(0, size.y * 0.5, 0), size, _mat(params, "wood_dark"))
	# Les renforts des arêtes, en bois plus clair.
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		b.add_box(v, "Batten", Vector3(corner.x * (size.x * 0.5 - 0.02), size.y * 0.5, corner.y * (size.z * 0.5 - 0.02)), Vector3(0.06, size.y + 0.004, 0.06), "wood_mid")
	for y: float in [0.06, size.y - 0.06]:
		b.add_box(v, "Band", Vector3(0, y, 0), Vector3(size.x + 0.01, 0.06, size.z + 0.01), "wood_mid")
	b.add_collision(body, "Body", Vector3(0, size.y * 0.5, 0), size)
	return body


static func _screen(b: ManorBuilder) -> Node3D:
	var body := _body()
	var v := _visual(body)
	if model(v, "folding_screen") == null:
		for i: int in 3:
			var angle := deg_to_rad(-25.0 + 25.0 * i)
			b.add_box(v, "Panel", Vector3(-0.55 + 0.55 * i, 0.9, 0.08 * absf(i - 1)), Vector3(0.55, 1.8, 0.03), "wall_loge", null, Basis(Vector3.UP, angle))
	b.add_collision(body, "Body", Vector3(0, 0.9, 0), Vector3(1.7, 1.8, 0.3))
	return body


static func _music_stand(b: ManorBuilder) -> Node3D:
	var body := _body()
	var v := _visual(body)
	if model(v, "music_stand") == null:
		b.add_cylinder(v, "Rod", Vector3(0, 0.55, 0), 0.012, 0.012, 1.1, "iron", 6)
		b.add_box(v, "Desk", Vector3(0, 1.12, -0.03), Vector3(0.45, 0.32, 0.02), "iron", null, Basis(Vector3.RIGHT, deg_to_rad(-20)))
	b.add_collision(body, "Body", Vector3(0, 0.6, 0), Vector3(0.4, 1.2, 0.4))
	return body


static func _drum(b: ManorBuilder) -> Node3D:
	var body := _body()
	var v := _visual(body)
	if model(v, "drum_kit") == null:
		b.add_cylinder(v, "Bass", Vector3(0, 0.3, 0), 0.3, 0.3, 0.4, "cloth_white", 14).rotation_degrees = Vector3(90, 0, 0)
		b.add_cylinder(v, "Snare", Vector3(0.45, 0.6, -0.2), 0.18, 0.18, 0.14, "brass", 12)
		b.add_cylinder(v, "Cymbal", Vector3(-0.4, 1.0, 0), 0.22, 0.22, 0.01, "brass", 14)
	b.add_collision(body, "Body", Vector3(0, 0.4, 0), Vector3(1.1, 0.8, 0.7))
	return body


static func _rug(b: ManorBuilder, params: Dictionary) -> Node3D:
	var size := _size(params, Vector3(3.0, 0.01, 2.0))
	var node := Node3D.new()
	b.add_box(node, "Rug", Vector3(0, 0.006, 0), Vector3(size.x, 0.012, size.z), _mat(params, "rug"))
	return node


static func _wall_block(b: ManorBuilder, params: Dictionary) -> Node3D:
	var size := _size(params, Vector3(1.0, 1.0, 1.0))
	var body := _body()
	var v := _visual(body)
	b.add_box(v, "Block", Vector3(0, size.y * 0.5, 0), size, _mat(params, "facade"))
	b.add_collision(body, "Body", Vector3(0, size.y * 0.5, 0), size)
	return body


static func _coat_rack(b: ManorBuilder) -> Node3D:
	var body := _body()
	var v := _visual(body)
	if model(v, "coat_rack") == null:
		b.add_cylinder(v, "Pole", Vector3(0, 0.9, 0), 0.025, 0.025, 1.8, "wood_dark", 6)
		b.add_cylinder(v, "Foot", Vector3(0, 0.03, 0), 0.25, 0.25, 0.06, "wood_dark", 8)
		b.add_box(v, "Coat", Vector3(0.12, 1.3, 0), Vector3(0.12, 0.8, 0.45), "slate")
		b.add_box(v, "Coat", Vector3(-0.12, 1.25, 0.05), Vector3(0.12, 0.9, 0.42), "car_cream")
		b.add_cylinder(v, "Hat", Vector3(0, 1.85, 0), 0.16, 0.16, 0.12, "car_black", 10)
	b.add_collision(body, "Body", Vector3(0, 0.9, 0), Vector3(0.5, 1.8, 0.5))
	return body


static func _phone_table(b: ManorBuilder, params: Dictionary) -> Node3D:
	var body := _body()
	var v := _visual(body)
	var instance := model(v, "phone_table")
	if instance == null:
		b.add_box(v, "Top", Vector3(0, 0.8, 0), Vector3(0.6, 0.04, 0.45), "wood_dark")
		b.add_box(v, "Body", Vector3(0, 0.4, 0), Vector3(0.5, 0.78, 0.38), "wood_dark")
		b.add_box(v, "Phone", Vector3(0, 0.88, 0), Vector3(0.18, 0.12, 0.16), "car_black")
		b.add_box(v, "Handset", Vector3(0, 0.98, 0), Vector3(0.24, 0.05, 0.06), "car_black")
	b.add_collision(body, "Body", Vector3(0, 0.45, 0), Vector3(0.6, 0.9, 0.45))
	OpeningProps.add_model(b, body, instance, "phone_table", -0.225, params)
	return body


# --- Extérieur ------------------------------------------------------------------------

static func _fountain(b: ManorBuilder) -> Node3D:
	var body := _body()
	var v := _visual(body)
	if model(v, "fountain") == null:
		b.add_cylinder(v, "Basin", Vector3(0, 0.3, 0), 3.0, 3.1, 0.6, "stone", 24)
		b.add_cylinder(v, "Water", Vector3(0, 0.55, 0), 2.75, 2.75, 0.04, "water", 24)
		b.add_cylinder(v, "Column", Vector3(0, 1.1, 0), 0.25, 0.35, 1.4, "stone", 10)
		b.add_cylinder(v, "Bowl", Vector3(0, 1.85, 0), 0.9, 0.3, 0.3, "stone", 14)
		b.add_sphere(v, "Top", Vector3(0, 2.2, 0), 0.2, "stone")
	var collision := CollisionShape3D.new()
	collision.name = &"BodyCol"
	collision.shape = CylinderShape3D.new()
	(collision.shape as CylinderShape3D).radius = 3.1
	(collision.shape as CylinderShape3D).height = 0.7
	collision.position = Vector3(0, 0.35, 0)
	body.add_child(collision)
	_add_life(body, LivingEffect.Kind.FOUNTAIN, Vector3.ZERO)
	return body


static func _gazebo(b: ManorBuilder) -> Node3D:
	var body := _body()
	var v := _visual(body)
	if model(v, "gazebo") == null:
		b.add_cylinder(v, "Floor", Vector3(0, 0.2, 0), 3.6, 3.7, 0.4, "stone", 8)
		for i: int in 8:
			var angle := TAU * i / 8.0
			var point := Vector3(cos(angle) * 3.3, 1.75, sin(angle) * 3.3)
			b.add_cylinder(v, "Pillar", point, 0.09, 0.11, 2.7, "cloth_white", 8)
		b.add_cylinder(v, "Roof", Vector3(0, 3.6, 0), 0.2, 4.1, 1.2, "slate", 8)
		b.add_sphere(v, "Finial", Vector3(0, 4.3, 0), 0.18, "gold")
	var collision := CollisionShape3D.new()
	collision.name = &"FloorCol"
	collision.shape = CylinderShape3D.new()
	(collision.shape as CylinderShape3D).radius = 3.7
	(collision.shape as CylinderShape3D).height = 0.4
	collision.position = Vector3(0, 0.2, 0)
	body.add_child(collision)
	# Une marche pour monter (la zone de marche passe ainsi d'elle-même).
	b.add_box(v, "Step", Vector3(0, 0.1, -3.9), Vector3(1.6, 0.2, 0.5), "stone", body)
	return body


static func _car(b: ManorBuilder, params: Dictionary) -> Node3D:
	var body := _body()
	var v := _visual(body)
	var paint := _mat(params, "car_black")
	var two_tone := bool(params.get("two_tone", true))
	var variants := {"car_black": "car_black" if two_tone else "car_black_plain", "wall_dining": "car_wine", "ceramic_blue": "car_blue"}
	if variants.has(paint) and model(v, String(variants[paint])) != null:
		b.add_collision(body, "Body", Vector3(0, 0.8, 0), Vector3(1.9, 1.6, 4.6))
		return body
	var trim := String(params.get("trim", "car_cream"))
	b.add_box(v, "Chassis", Vector3(0, 0.62, 0), Vector3(1.75, 0.55, 4.4), paint)
	b.add_box(v, "Cabin", Vector3(0, 1.2, 0.45), Vector3(1.6, 0.65, 2.0), trim if bool(params.get("two_tone", true)) else paint)
	b.add_box(v, "Windscreen", Vector3(0, 1.22, -0.58), Vector3(1.5, 0.5, 0.05), "window_night")
	for side: float in [-1.0, 1.0]:
		b.add_box(v, "SideWindow", Vector3(side * 0.81, 1.25, 0.5), Vector3(0.02, 0.42, 1.6), "window_night")
	b.add_box(v, "Hood", Vector3(0, 0.95, -1.45), Vector3(1.2, 0.2, 1.5), paint)
	b.add_box(v, "Grille", Vector3(0, 0.75, -2.22), Vector3(0.9, 0.5, 0.05), "brass")
	for side: float in [-1.0, 1.0]:
		b.add_sphere(v, "Headlight", Vector3(side * 0.55, 0.95, -2.2), 0.13, "lamp_glow")
		for end: float in [-1.0, 1.0]:
			var wheel := b.add_cylinder(v, "Wheel", Vector3(side * 0.85, 0.38, end * 1.45), 0.38, 0.38, 0.22, "car_black", 14)
			wheel.rotation_degrees = Vector3(0, 0, 90)
		b.add_box(v, "Fender", Vector3(side * 0.82, 0.68, 0), Vector3(0.2, 0.1, 4.0), paint)
	b.add_collision(body, "Body", Vector3(0, 0.8, 0), Vector3(1.9, 1.6, 4.6))
	return body


static func _van(b: ManorBuilder) -> Node3D:
	var body := _body()
	var v := _visual(body)
	if model(v, "van") == null:
		b.add_box(v, "Box", Vector3(0, 1.4, 0.6), Vector3(2.0, 2.0, 3.6), "car_cream")
		b.add_box(v, "Cab", Vector3(0, 1.1, -1.75), Vector3(1.9, 1.4, 1.3), "wall_smoke")
		b.add_box(v, "Windscreen", Vector3(0, 1.45, -2.41), Vector3(1.7, 0.55, 0.04), "window_night")
		b.add_box(v, "Sign", Vector3(1.01, 1.7, 0.6), Vector3(0.02, 0.6, 2.4), "velvet_red")
		b.add_cylinder(v, "Antenna", Vector3(0.6, 3.0, 1.5), 0.02, 0.02, 1.6, "iron", 6)
		for side: float in [-1.0, 1.0]:
			for end: float in [-1.0, 1.0]:
				var wheel := b.add_cylinder(v, "Wheel", Vector3(side * 0.95, 0.4, end * 1.6 + 0.2), 0.4, 0.4, 0.25, "car_black", 14)
				wheel.rotation_degrees = Vector3(0, 0, 90)
	b.add_collision(body, "Body", Vector3(0, 1.2, 0), Vector3(2.1, 2.4, 5.0))
	return body


static func _pole(b: ManorBuilder) -> Node3D:
	var body := _body()
	var v := _visual(body)
	if model(v, "telephone_pole") == null:
		b.add_cylinder(v, "Pole", Vector3(0, 3.5, 0), 0.11, 0.14, 7.0, "trunk", 8)
		b.add_box(v, "Cross", Vector3(0, 6.6, 0), Vector3(1.4, 0.1, 0.1), "trunk")
		for i: int in 3:
			b.add_sphere(v, "Insulator", Vector3(-0.5 + 0.5 * i, 6.72, 0), 0.06, "cloth_white")
		b.add_box(v, "Junction", Vector3(0, 1.3, -0.15), Vector3(0.3, 0.4, 0.15), "slate")
	b.add_collision(body, "Body", Vector3(0, 3.5, 0), Vector3(0.3, 7.0, 0.3))
	return body


static func _hedge(b: ManorBuilder, params: Dictionary) -> Node3D:
	var size := _size(params, Vector3(4.0, 2.4, 1.0))
	var body := _body()
	var v := _visual(body)
	b.add_box(v, "Hedge", Vector3(0, size.y * 0.5, 0), size, "hedge")
	b.add_collision(body, "Body", Vector3(0, size.y * 0.5, 0), size)
	return body


## L'arche de fer de la roseraie : on passe dessous, seuls ses montants arrêtent.
static func _rose_arch(b: ManorBuilder) -> Node3D:
	var body := _body()
	if model(_visual(body), "rose_arch") == null:
		b.warnings.append("Modèle de décor introuvable : rose_arch")
	for side: float in [-1.0, 1.0]:
		b.add_collision(body, "Post", Vector3(side * 1.22, 1.0, 0), Vector3(0.2, 2.0, 0.66))
	return body


static func _pillar(b: ManorBuilder, params: Dictionary) -> Node3D:
	var height := float(params.get("height", 2.8))
	var body := _body()
	var v := _visual(body)
	if is_equal_approx(height, 2.8) and model(v, "gate_pillar") != null:
		b.add_collision(body, "Body", Vector3(0, height * 0.5, 0), Vector3(0.7, height, 0.7))
		return body
	b.add_box(v, "Pillar", Vector3(0, height * 0.5, 0), Vector3(0.7, height, 0.7), "stone")
	b.add_box(v, "Cap", Vector3(0, height + 0.06, 0), Vector3(0.85, 0.12, 0.85), "stone")
	b.add_sphere(v, "Ball", Vector3(0, height + 0.35, 0), 0.25, "stone")
	b.add_collision(body, "Body", Vector3(0, height * 0.5, 0), Vector3(0.7, height, 0.7))
	return body


static func _gate(b: ManorBuilder) -> Node3D:
	# La grille, grande ouverte : deux battants rabattus de chaque côté.
	var node := Node3D.new()
	for side: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.name = &"LeafLeft" if side < 0.0 else &"LeafRight"
		leaf.position = Vector3(side * 2.4, 0, 0)
		leaf.rotation_degrees.y = 80.0 * side
		node.add_child(leaf)
		for i: int in 9:
			b.add_box(leaf, "Bar", Vector3(-side * (0.12 + 0.25 * i), 1.3, 0), Vector3(0.03, 2.6, 0.03), "iron")
		b.add_box(leaf, "Top", Vector3(-side * 1.1, 2.55, 0), Vector3(2.3, 0.05, 0.04), "iron")
		b.add_box(leaf, "Middle", Vector3(-side * 1.1, 1.0, 0), Vector3(2.3, 0.05, 0.04), "iron")
	return node


static func _lamp_post(b: ManorBuilder) -> Node3D:
	var body := _body()
	var v := _visual(body)
	if model(v, "lamp_post") == null:
		b.add_cylinder(v, "Post", Vector3(0, 1.4, 0), 0.05, 0.08, 2.8, "iron", 8)
		b.add_box(v, "Lantern", Vector3(0, 3.0, 0), Vector3(0.3, 0.4, 0.3), "lamp_glow")
		b.add_cylinder(v, "Cap", Vector3(0, 3.27, 0), 0.02, 0.24, 0.16, "iron", 4)
	var light := OmniLight3D.new()
	light.name = &"Light"
	light.position = Vector3(0, 2.9, 0)
	light.light_color = ManorBuilder.LAMP_COLOR
	light.light_energy = 0.7
	light.omni_range = 6.0
	light.omni_attenuation = 1.0
	body.add_child(light)
	_add_life(body, LivingEffect.Kind.MOTHS, Vector3(0, 2.95, 0))
	b.add_collision(body, "Body", Vector3(0, 1.4, 0), Vector3(0.25, 2.8, 0.25))
	return body


# --- Étage et cave (étape 7.2) -----------------------------------------------------

## Un lit : la tête contre le mur (côté +Z), le pied vers l'avant (-Z).
static func _bed(b: ManorBuilder, params: Dictionary) -> Node3D:
	var single := bool(params.get("single", false))
	var size := _size(params, Vector3(1.1 if single else 1.7, 0.55, 2.1))
	var body := _body()
	var v := _visual(body)
	if model(v, "bed_single" if single else "bed_double") == null:
		b.add_box(v, "Frame", Vector3(0, 0.2, 0), Vector3(size.x, 0.3, size.z), "wood_dark")
		b.add_box(v, "Mattress", Vector3(0, 0.45, 0.05), Vector3(size.x - 0.08, 0.2, size.z - 0.1), "cloth_white")
		b.add_box(v, "Cover", Vector3(0, 0.56, -0.25), Vector3(size.x - 0.02, 0.04, size.z * 0.65), _mat(params, "velvet_red"))
		b.add_box(v, "Pillow", Vector3(0, 0.6, size.z * 0.5 - 0.3), Vector3(size.x - 0.3, 0.1, 0.35), "cloth_white")
		b.add_box(v, "Headboard", Vector3(0, 0.6, size.z * 0.5 - 0.03), Vector3(size.x + 0.04, 1.2, 0.06), "wood_dark")
		b.add_box(v, "HeadboardStep", Vector3(0, 1.26, size.z * 0.5 - 0.03), Vector3(size.x * 0.6, 0.12, 0.07), "wood_dark")
		b.add_box(v, "HeadboardTop", Vector3(0, 1.36, size.z * 0.5 - 0.03), Vector3(size.x * 0.25, 0.08, 0.07), "wood_dark")
		b.add_box(v, "HeadboardFillet", Vector3(0, 0.75, size.z * 0.5 - 0.065), Vector3(size.x - 0.2, 0.6, 0.01), "wood_mid")
		for side: float in [-1.0, 1.0]:
			b.add_box(v, "CoverDrop", Vector3(side * (size.x * 0.5 + 0.005), 0.42, -0.25), Vector3(0.02, 0.3, size.z * 0.65), _mat(params, "velvet_red"))
		b.add_box(v, "Footboard", Vector3(0, 0.35, -size.z * 0.5 + 0.03), Vector3(size.x + 0.04, 0.7, 0.06), "wood_dark")
	b.add_collision(body, "Body", Vector3(0, size.y * 0.5, 0), size)
	return body


## Une armoire haute à deux portes.
static func _wardrobe(b: ManorBuilder, params: Dictionary) -> Node3D:
	var size := _size(params, Vector3(1.25, 2.1, 0.58))
	var body := _body()
	var v := _visual(body)
	var instance := model(v, "wardrobe")
	if instance == null:
		b.add_box(v, "Body", Vector3(0, size.y * 0.5, 0), size, _mat(params, "wood_dark"))
		b.add_box(v, "Cornice", Vector3(0, size.y + 0.03, 0), Vector3(size.x + 0.08, 0.06, size.z + 0.06), "wood_mid")
		b.add_box(v, "Crown", Vector3(0, size.y + 0.09, 0.02), Vector3(size.x * 0.6, 0.06, size.z), "wood_mid")
		b.add_box(v, "Plinth", Vector3(0, 0.04, -0.01), Vector3(size.x + 0.04, 0.08, size.z + 0.02), "wood_dark")
		for side: float in [-1.0, 1.0]:
			b.add_box(v, "Door", Vector3(side * size.x * 0.25, size.y * 0.5, -size.z * 0.5 - 0.005), Vector3(size.x * 0.5 - 0.08, size.y - 0.2, 0.01), "wood_mid")
			b.add_sphere(v, "Knob", Vector3(side * 0.06, size.y * 0.5, -size.z * 0.5 - 0.02), 0.025, "brass")
	b.add_collision(body, "Body", Vector3(0, size.y * 0.5, 0), size)
	OpeningProps.add_model(b, body, instance, "wardrobe", -size.z * 0.5, params)
	return body


## Le coffre-fort du bureau (il s'ouvrira avec la combinaison, en phase 7).
static func _safe(b: ManorBuilder) -> Node3D:
	var body := _body()
	var v := _visual(body)
	if model(v, "safe") == null:
		b.add_box(v, "Body", Vector3(0, 0.45, 0), Vector3(0.7, 0.9, 0.6), "iron")
		b.add_box(v, "Door", Vector3(0, 0.45, -0.305), Vector3(0.56, 0.74, 0.02), "slate")
		b.add_cylinder(v, "Dial", Vector3(0.1, 0.55, -0.33), 0.07, 0.07, 0.03, "brass", 16).rotation_degrees = Vector3(90, 0, 0)
		b.add_box(v, "Handle", Vector3(-0.12, 0.45, -0.33), Vector3(0.03, 0.18, 0.03), "brass")
	b.add_collision(body, "Body", Vector3(0, 0.45, 0), Vector3(0.7, 0.9, 0.6))
	return body


## Une baignoire sur pieds, dans sa longueur selon Z.
static func _bathtub(b: ManorBuilder) -> Node3D:
	var body := _body()
	var v := _visual(body)
	if model(v, "bathtub") == null:
		b.add_box(v, "Tub", Vector3(0, 0.38, 0), Vector3(0.8, 0.56, 1.7), "cloth_white")
		b.add_box(v, "Water", Vector3(0, 0.6, 0), Vector3(0.66, 0.02, 1.54), "water")
		b.add_box(v, "Tap", Vector3(0, 0.8, 0.82), Vector3(0.08, 0.2, 0.06), "brass")
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			b.add_box(v, "Foot", Vector3(0.32 * corner.x, 0.05, 0.7 * corner.y), Vector3(0.08, 0.1, 0.08), "brass")
	b.add_collision(body, "Body", Vector3(0, 0.33, 0), Vector3(0.8, 0.66, 1.7))
	return body


## La chaudière de la cave, avec son tuyau qui monte vers la cuisine.
static func _boiler(b: ManorBuilder) -> Node3D:
	var body := _body()
	var v := _visual(body)
	if model(v, "boiler") == null:
		b.add_cylinder(v, "Tank", Vector3(0, 0.8, 0), 0.6, 0.6, 1.6, "iron", 16)
		b.add_box(v, "Firebox", Vector3(0, 0.35, -0.55), Vector3(0.6, 0.5, 0.2), "soot")
		b.add_cylinder(v, "Pipe", Vector3(0, 1.9, 0.2), 0.12, 0.12, 0.6, "iron", 10)
	b.add_collision(body, "Body", Vector3(0, 0.8, 0), Vector3(1.2, 1.6, 1.2))
	return body


## Un casier à bouteilles contre le mur.
static func _wine_rack(b: ManorBuilder, params: Dictionary) -> Node3D:
	var size := _size(params, Vector3(1.8, 1.9, 0.4))
	var body := _body()
	var v := _visual(body)
	b.add_box(v, "Back", Vector3(0, size.y * 0.5, size.z * 0.5 - 0.02), Vector3(size.x, size.y, 0.04), "wood_dark")
	var rows := 5
	for i: int in rows + 1:
		b.add_box(v, "Shelf", Vector3(0, 0.05 + (size.y - 0.1) * i / rows, 0), Vector3(size.x, 0.03, size.z), "wood_dark")
	for i: int in rows:
		var y := 0.05 + (size.y - 0.1) * (i + 0.5) / rows
		b.add_box(v, "Bottles", Vector3(0, y, -0.02), Vector3(size.x - 0.1, 0.16, size.z - 0.08), "wine")
	b.add_collision(body, "Body", Vector3(0, size.y * 0.5, 0), size)
	return body
