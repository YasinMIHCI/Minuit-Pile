class_name GardenPlan
## Le tracé du parc des Aubiers, un 13 novembre (étape 8.7 quater) : les allées de gravier, les massifs, les
## arbres, le croquet. GardenBuilder (tools/manor/) en fait le sol, les bordures de buis et les plantes.
## Mêmes coordonnées que ManorPlan : x vers l'est, z vers la cour (positif) ou le jardin (négatif).
##
## Une forme : {"rect": [x1, z1, x2, z2]}, {"disc": [x, z, rayon]}, {"line": [[x, z], ...], "width": m}
## (une allée courbe) ou {"arc": [x, z, rayon intérieur, rayon extérieur, angle 1, angle 2]} (degrés :
## 0 = est, 90 = vers la cour).

## Les teintes d'automne des feuillages.
const RUST: Color = Color("b8501f")
const AMBER: Color = Color("d08a2a")
const GOLD: Color = Color("e2b445")
const WINE: Color = Color("8a2f2a")
const OLIVE: Color = Color("8f9445")
## Les fleurs de novembre : chrysanthèmes, asters, dernières roses.
const FLOWER_WARM: Array[Color] = [Color("e3a62f"), Color("c4552a"), Color("f0e2c4"), Color("8e2a35")]
const FLOWER_COOL: Array[Color] = [Color("9a6bab"), Color("f0e8ee"), Color("6f74b8"), Color("c98bb0")]
const ROSES: Array[Color] = [Color("b3202f"), Color("ecc3ba"), Color("f3e7cf"), Color("d9803f")]

const FOUNTAIN: Vector2 = Vector2(0.0, -46.0)
const ROSE_GARDEN: Vector2 = Vector2(-20.0, -47.0)
const KIOSK: Vector2 = Vector2(22.0, -50.0)


## Les sols qui ne sont pas de l'herbe (aussi lus par ManorPlan.floor_at pour le bruit des pas).
static func surfaces() -> Array[Dictionary]:
	return [
		# La cour : l'esplanade, l'allée d'honneur, les voitures, le passage vers le garage.
		{"rect": [-18, 5.6, 18, 17], "mat": "gravel"},
		{"rect": [-3, 16, 3, 44.5], "mat": "gravel"},
		{"rect": [-18, 16, -10.6, 28.4], "mat": "gravel"},
		{"rect": [16, 5.9, 38.5, 10], "mat": "gravel"},
		{"disc": [0, 17, 6.5], "mat": "gravel"},
		# La cour de service, à l'est.
		{"rect": [28, -8.6, 30, 6.5], "mat": "gravel"},
		{"rect": [29, -20, 35.5, -4], "mat": "gravel"},
		# L'avenue.
		{"rect": [-3.5, 44, 3.5, 132], "mat": "road"},
		# Le jardin : l'axe, le rond de la fontaine, le kiosque, la roseraie, la statue du fond.
		{"rect": [-2, -60, 2, -26.5], "mat": "gravel"},
		{"disc": [FOUNTAIN.x, FOUNTAIN.y, 6.8], "mat": "gravel"},
		{"line": [[5.0, -48.0], [9.0, -50.0], [13.5, -50.6], [17.0, -50.2]], "width": 2.6, "mat": "gravel"},
		{"line": [[-6.4, -46.5], [-10.5, -47.2], [-16.0, -47.0]], "width": 2.4, "mat": "gravel"},
		{"disc": [ROSE_GARDEN.x, ROSE_GARDEN.y, 4.6], "mat": "gravel"},
		{"disc": [0, -62, 3.6], "mat": "gravel"},
		# La promenade autour de la maison.
		{"line": [[-1.0, -29.4], [-8.0, -29.7], [-18.0, -30.0], [-27.0, -28.8], [-33.0, -23.0], [-34.5, -12.0], [-33.0, 0.0], [-27.0, 9.0], [-17.0, 12.0]], "width": 1.9, "mat": "gravel"},
		{"line": [[1.0, -29.4], [8.0, -29.7], [17.0, -30.0], [26.0, -28.0], [31.0, -23.5], [32.0, -18.0]], "width": 1.9, "mat": "gravel"},
		# Le sentier du bois, au fond.
		{"line": [[-1.0, -64.6], [-9.0, -66.8], [-22.0, -66.0], [-34.0, -60.0], [-38.0, -48.0], [-37.0, -36.0], [-31.0, -27.0]], "width": 1.5, "mat": "gravel"},
		{"line": [[1.0, -64.6], [10.0, -67.0], [24.0, -65.5], [35.0, -58.5], [38.5, -46.0], [35.0, -34.0], [28.0, -26.5]], "width": 1.5, "mat": "gravel"},
	]


## Les massifs : une forme, un style de plantation (GardenBuilder._plant_bed), des couleurs ; "edge" :
## une bordure de buis taillé, qu'on contourne.
static func beds() -> Array[Dictionary]:
	var beds: Array[Dictionary] = [
		# Le pied de la façade et du pignon.
		{"rect": [-12.9, 4.35, -6.5, 5.6], "style": "border", "colors": FLOWER_WARM},
		{"rect": [6.5, 4.35, 12.9, 5.6], "style": "border", "colors": FLOWER_WARM},
		{"rect": [14.7, 4.35, 27.4, 5.6], "style": "border", "colors": FLOWER_WARM},
		{"rect": [-17.7, -7.4, -16.35, 3.6], "style": "border", "colors": FLOWER_COOL},
		# Les ronds des deux pelouses.
		{"disc": [14.5, 29.0, 2.5], "style": "round", "colors": FLOWER_WARM, "edge": true},
		{"disc": [-26.0, 22.0, 2.3], "style": "round", "colors": FLOWER_COOL, "edge": true},
		# Le pied du mur de la cour.
		{"rect": [-46.4, 42.0, -6.0, 43.7], "style": "wild", "colors": FLOWER_COOL},
		{"rect": [6.0, 42.0, 22.2, 43.7], "style": "wild", "colors": FLOWER_COOL},
		{"rect": [26.0, 42.0, 46.4, 43.7], "style": "wild", "colors": FLOWER_COOL},
		# Sous la balustrade de la terrasse.
		{"rect": [-25.6, -27.7, -5.2, -26.4], "style": "border", "colors": FLOWER_COOL},
		{"rect": [5.2, -27.7, 13.6, -26.4], "style": "border", "colors": FLOWER_COOL},
		# Autour du kiosque.
		{"arc": [KIOSK.x, KIOSK.y, 4.5, 5.9, 35.0, 140.0], "style": "border", "colors": FLOWER_COOL},
		{"arc": [KIOSK.x, KIOSK.y, 4.5, 5.9, 220.0, 325.0], "style": "border", "colors": FLOWER_COOL},
	]
	# Le long de l'allée d'honneur.
	for side: float in [-1.0, 1.0]:
		for span: Array in [[24.4, 30.4], [32.8, 38.4]]:
			beds.append({"rect": [minf(side * 3.5, side * 4.9), span[0], maxf(side * 3.5, side * 4.9), span[1]], "style": "parterre", "colors": FLOWER_WARM, "edge": true})
		# Les parterres devant les nymphes.
		for start: float in [5.6, 14.6]:
			beds.append({"rect": [minf(side * start, side * (start + 5.8)), -34.9, maxf(side * start, side * (start + 5.8)), -32.3], "style": "parterre", "colors": FLOWER_WARM, "edge": true})
	# Quatre quartiers autour de la fontaine ; les allées passent entre eux.
	for span: Array in [[24.0, 66.0], [114.0, 164.0], [198.0, 248.0], [292.0, 322.0]]:
		beds.append({"arc": [FOUNTAIN.x, FOUNTAIN.y, 7.5, 9.5, span[0], span[1]], "style": "parterre", "colors": FLOWER_WARM, "edge": true})
	# La roseraie : une couleur par quartier.
	var spans: Array = [[22.0, 72.0], [108.0, 160.0], [200.0, 252.0], [288.0, 338.0]]
	for i: int in spans.size():
		beds.append({"arc": [ROSE_GARDEN.x, ROSE_GARDEN.y, 5.1, 7.8, spans[i][0], spans[i][1]], "style": "roses", "colors": [ROSES[i]], "edge": true})
	return beds


## Les arbres : [espèce, x, z, taille, teinte]. Les lisières sont complétées par GardenBuilder.
static func trees() -> Array[Array]:
	var trees: Array[Array] = [
		# La cour.
		["tree_oak", -28.0, 32.0, 1.3, RUST], ["tree_oak", 29.0, 24.0, 1.25, AMBER],
		["tree_birch", 9.5, 35.0, 1.0, GOLD], ["tree_birch", 34.0, 15.5, 1.05, GOLD], ["tree_birch", -23.5, 16.0, 0.95, GOLD],
		["tree_linden", -38.0, 20.0, 1.1, OLIVE], ["tree_linden", 38.0, 33.0, 1.05, AMBER],
		["tree_pine", -43.0, 38.0, 1.15, Color.WHITE], ["tree_pine", 43.5, 40.0, 1.05, Color.WHITE], ["tree_pine", 43.5, 6.0, 1.2, Color.WHITE],
		# Le jardin.
		["tree_oak", 30.0, -37.0, 1.15, RUST], ["tree_oak", -30.5, -60.5, 1.3, AMBER], ["tree_birch", 14.0, -40.0, 0.95, GOLD],
		["tree_birch", 28.0, -57.5, 1.0, GOLD], ["tree_oak", -10.0, -71.0, 1.2, WINE], ["tree_linden", 8.0, -72.0, 1.15, GOLD],
		["tree_birch", -29.0, -19.0, 1.0, GOLD],
	]
	# Les tilleuls de l'avenue.
	for i: int in 10:
		trees.append(["tree_linden", -5.3, 52.0 + i * 8.0, 1.05 + 0.08 * (i % 3), GOLD if i % 2 == 0 else AMBER])
		trees.append(["tree_linden", 5.3, 56.0 + i * 8.0, 1.05 + 0.08 * ((i + 1) % 3), AMBER if i % 3 == 0 else GOLD])
	return trees


## Les lisières, où GardenBuilder sème des arbres et des arbustes : [x1, z1, x2, z2, nombre d'arbres].
static func groves() -> Array[Array]:
	return [
		[-46.0, -76.0, 46.0, -69.0, 13],
		[-46.0, -69.0, -40.0, 40.0, 13],
		[40.5, -69.0, 46.0, 40.0, 13],
	]


## Les tas de feuilles ratissées : [x, z, taille].
static func leaf_piles() -> Array[Array]:
	return [[6.4, -38.4, 1.0], [-25.6, 29.8, 1.15], [26.4, 21.4, 1.0], [-27.6, -58.6, 1.1], [8.2, 37.2, 0.85], [32.4, -34.6, 1.0]]


## La vigne vierge : [x, z, angle (le mur est derrière), largeur, hauteur du sommet].
static func creepers() -> Array[Array]:
	return [
		# Le mur de la cour.
		[-40.0, 43.72, 0.0, 6.0, 1.6], [-29.0, 43.72, 0.0, 4.5, 1.5], [-15.0, 43.72, 0.0, 7.0, 1.7], [11.0, 43.72, 0.0, 6.0, 1.6], [33.0, 43.72, 0.0, 8.0, 1.6],
		# L'angle ouest de la maison, et le garage.
		[-16.22, 2.6, 90.0, 2.2, 6.4], [27.2, 4.22, 180.0, 1.4, 5.0], [29.93, 3.0, 90.0, 4.0, 2.6],
	]


## Les objets du parc, posés comme les meubles (ManorPlan.block).
static func props() -> Array[Dictionary]:
	var props: Array[Dictionary] = [
		ManorPlan.block("jardin", "sundial", ROSE_GARDEN.x, ROSE_GARDEN.y),
		ManorPlan.block("jardin", "rose_arch", -12.6, -47.15, "E"),
		ManorPlan.block("jardin", "bench", -26.9, -47.0, "E"),
		ManorPlan.block("jardin", "bench", -3.1, -62.0, "E"),
		ManorPlan.block("jardin", "bench", 3.1, -62.0, "W"),
		ManorPlan.block("jardin", "rake", 7.3, -38.7, 30.0),
		ManorPlan.block("jardin", "croquet_stand", 17.8, -55.6, 150.0),
	]
	for hoop: Array in [[8.0, -56.0, 0.0], [12.5, -56.6, 20.0], [15.8, -59.4, 80.0], [12.2, -60.0, 0.0], [8.2, -61.4, -30.0], [11.6, -63.2, 0.0]]:
		props.append(ManorPlan.block("jardin", "croquet_hoop", hoop[0], hoop[1], hoop[2]))
	return props


# --- Géométrie -------------------------------------------------------------------------------

## À quelle distance du bord est ce point : positive dedans, négative dehors (m).
static func inside(shape: Dictionary, p: Vector2) -> float:
	if shape.has("rect"):
		var r: Array = shape["rect"]
		var from_center := (p - Vector2(float(r[0]) + float(r[2]), float(r[1]) + float(r[3])) * 0.5).abs() - Vector2(float(r[2]) - float(r[0]), float(r[3]) - float(r[1])) * 0.5
		return -(from_center.max(Vector2.ZERO).length() + minf(maxf(from_center.x, from_center.y), 0.0))
	if shape.has("disc"):
		var d: Array = shape["disc"]
		return float(d[2]) - p.distance_to(Vector2(float(d[0]), float(d[1])))
	if shape.has("arc"):
		var a: Array = shape["arc"]
		var from := p - Vector2(float(a[0]), float(a[1]))
		var radius := from.length()
		var middle := deg_to_rad((float(a[4]) + float(a[5])) * 0.5)
		var half := deg_to_rad((float(a[5]) - float(a[4])) * 0.5)
		var turn := absf(angle_difference(middle, from.angle()))
		return minf(minf(radius - float(a[2]), float(a[3]) - radius), (half - turn) * radius)
	var best := INF
	var points := curve(shape)
	for i: int in points.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, points[i], points[i + 1])))
	return float(shape["width"]) * 0.5 - best


## Le rectangle qui contient une forme.
static func bounds(shape: Dictionary) -> Rect2:
	if shape.has("rect"):
		var r: Array = shape["rect"]
		return Rect2(float(r[0]), float(r[1]), float(r[2]) - float(r[0]), float(r[3]) - float(r[1]))
	if shape.has("disc") or shape.has("arc"):
		var d: Array = shape.get("disc", shape.get("arc"))
		var radius := float(d[2]) if shape.has("disc") else float(d[3])
		return Rect2(float(d[0]) - radius, float(d[1]) - radius, radius * 2.0, radius * 2.0)
	var box := Rect2(curve(shape)[0], Vector2.ZERO)
	for point: Vector2 in curve(shape):
		box = box.expand(point)
	return box.grow(float(shape["width"]) * 0.5)


static var _curves: Dictionary[Array, PackedVector2Array] = {}


## Les points d'une allée, arrondie entre ceux du plan.
static func curve(shape: Dictionary) -> PackedVector2Array:
	var key: Array = shape["line"]
	if not _curves.has(key):
		var points: Array[Vector2] = []
		for point: Array in key:
			points.append(Vector2(float(point[0]), float(point[1])))
		var result := PackedVector2Array([points[0]])
		for i: int in points.size() - 1:
			var before := points[maxi(i - 1, 0)]
			var after := points[mini(i + 2, points.size() - 1)]
			for step: int in range(1, 7):
				result.append(points[i].cubic_interpolate(points[i + 1], before, after, step / 6.0))
		_curves[key] = result
	return _curves[key]
