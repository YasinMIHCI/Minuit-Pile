extends GutTest
## Étape 8.7 quater : les tiroirs et les placards s'ouvrent, et on y trouve des choses utiles.

const BUILDING: String = "res://world/manor/building.tscn"
## Le joueur : hauteur des yeux debout et accroupi, portée de la main (player.tscn).
const EYES: Array[float] = [1.63, 0.93]
const REACH: float = 2.2
## Ce que touche son regard : monde, interactions, portes.
const SIGHT_MASK: int = 37

var _guard := GlobalStateGuard.new()
var _building: Node3D
var _blockers: Dictionary[String, int] = {}


func before_each() -> void:
	_guard.capture()


func after_each() -> void:
	_guard.restore()


func _load_building() -> void:
	_building = (load(BUILDING) as PackedScene).instantiate() as Node3D
	add_child_autofree(_building)
	await wait_physics_frames(3)


func _furniture() -> Array[OpenableFurniture]:
	var result: Array[OpenableFurniture] = []
	for node: Node in _building.find_children("Openings", "", true, false):
		if node is OpenableFurniture:
			result.append(node as OpenableFurniture)
	return result


## Les modèles : chaque partie décrite existe, et séparer un meuble ne perd aucun triangle du dessin.
func test_every_model_is_split_as_described() -> void:
	for model_id: String in FurnitureParts.model_ids():
		var model := (load(BlockProps.MODEL_PATH % [model_id, model_id]) as PackedScene).instantiate() as Node3D
		var split := model.get_node_or_null(NodePath(FurnitureParts.SPLIT_NODE)) as Node3D
		assert_not_null(split, model_id + " a son double séparé")
		if split != null:
			assert_false(split.visible, model_id + " : le double est caché tant que rien n'est ouvert")
			var whole := AABB()
			for node: Node in model.find_children("*", "MeshInstance3D", true, false):
				if node.get_parent() != split:
					whole = (node as MeshInstance3D).get_aabb()
			var closed := AABB()
			for part: Dictionary in FurnitureParts.parts_of(model_id):
				var piece := split.get_node_or_null(NodePath(String(part["name"]))) as MeshInstance3D
				assert_not_null(piece, "%s : %s" % [model_id, part["name"]])
				if piece == null:
					continue
				var panel := FurnitureParts.panel_box(part)
				var box := Transform3D(Basis.IDENTITY, piece.position) * piece.get_aabb()
				assert_almost_eq(box.size.x, panel.size.x, 0.035, "%s : %s a sa largeur" % [model_id, part["name"]])
				assert_almost_eq(box.size.y, panel.size.y, 0.035, "%s : %s a sa hauteur" % [model_id, part["name"]])
				assert_gt(piece.mesh.get_surface_count(), 1, "%s : %s a une façade et un intérieur" % [model_id, part["name"]])
			for node: Node in split.get_children():
				var piece := node as MeshInstance3D
				closed = closed.merge(Transform3D(Basis.IDENTITY, piece.position) * piece.get_aabb()) if closed.has_volume() else Transform3D(Basis.IDENTITY, piece.position) * piece.get_aabb()
			assert_true(closed.position.is_equal_approx(whole.position) and closed.end.is_equal_approx(whole.end), model_id + " : même silhouette, fermé")
		model.free()


## Debout ou accroupi devant le meuble, on peut viser chaque tiroir et chaque porte, puis, une fois
## ouverts, ce qu'il y a dedans.
func test_everything_can_be_reached_by_the_player() -> void:
	await _load_building()
	var furniture := _furniture()
	assert_gt(furniture.size(), 50, "tout le manoir a des meubles qui s'ouvrent")
	var missed: Array[String] = []
	var finds := 0
	for openings: OpenableFurniture in furniture:
		for index: int in openings.openables.size():
			var openable := openings.openables[index]
			var label := String(openings.get_flag(index))
			# On vise la façade, là où le joueur la voit.
			var face := FurnitureParts.panel_box(openable.part)
			var panel := openings.to_global(Vector3(face.get_center().x, face.get_center().y, face.position.z))
			if not _can_aim(openings, panel, openable):
				missed.append("%s %s" % [label, _blockers])
			var inside := openings.inside_of(index)
			if inside == null:
				continue
			for node: Node in inside.find_children("*", "Interactable", true, false):
				var zone := node as Interactable
				finds += 1
				assert_false(zone.is_visible_in_tree(), label + " : on ne voit rien tant que c'est fermé")
				assert_false(_can_aim(openings, zone.global_position, zone), label + " : on ne vise rien tant que c'est fermé")
				openings._place(1.0, index)
				await wait_physics_frames(2)
				if zone.required_flag != &"":
					WorldState.set_flag(zone.required_flag)
				assert_true(zone.is_visible_in_tree(), label + " : ouvert, on voit ce qu'il y a dedans")
				if not _can_aim(openings, zone.global_position, zone):
					missed.append("%s → %s %s" % [label, zone.name, _blockers])
				openings._place(0.0, index)
				await wait_physics_frames(2)
	assert_gte(finds, 20, "des trouvailles dans les meubles")
	assert_true(missed.is_empty(), "hors de portée : " + "\n".join(missed))


## Le regard du joueur touche-t-il wanted en premier, depuis un endroit où il peut se tenir ?
func _can_aim(openings: OpenableFurniture, at: Vector3, wanted: Interactable) -> bool:
	var space := _building.get_world_3d().direct_space_state
	var forward := -openings.global_basis.z
	var side := openings.global_basis.x
	var floor_y := (openings.get_parent() as Node3D).global_position.y
	_blockers.clear()
	for distance: float in [0.45, 0.6, 0.75, 0.95, 1.2]:
		for shift: float in [0.0, 0.35, -0.35, 0.6, -0.6]:
			var feet := at + forward * distance + side * shift
			feet.y = floor_y
			var body := PhysicsShapeQueryParameters3D.new()
			var capsule := CapsuleShape3D.new()
			capsule.radius = 0.28
			capsule.height = 1.0
			body.shape = capsule
			body.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * 0.62)
			body.collision_mask = 33
			var bodies := space.intersect_shape(body, 1)
			if not bodies.is_empty():
				_note(bodies[0], "place")
				continue
			for eye: float in EYES:
				var from := feet + Vector3.UP * eye
				var ray := PhysicsRayQueryParameters3D.create(from, from + (at - from).normalized() * REACH, SIGHT_MASK)
				ray.collide_with_areas = true
				var hit := space.intersect_ray(ray)
				if hit.is_empty():
					continue
				if hit["collider"] == wanted:
					return true
				_note(hit, "vue")
	return false


## Ce qui gêne (la forme touchée), pour comprendre un échec.
func _note(hit: Dictionary, kind: String) -> void:
	var collider := hit["collider"] as CollisionObject3D
	var shape := collider.shape_owner_get_owner(collider.shape_find_owner(int(hit["shape"]))) as Node
	var label := "%s:%s/%s" % [kind, collider.get_parent().name, shape.name if shape != null else collider.name]
	_blockers[label] = int(_blockers.get(label, 0)) + 1


func test_a_drawer_opens_closes_and_resets_with_the_loop() -> void:
	await _load_building()
	var openings := _building.find_child("ChambreMadame", true, false).find_child("ChestDrawers", true, false).get_node(^"Openings") as OpenableFurniture
	var drawer := openings.find_openable("Drawer2")
	var split := openings.split
	var piece := split.get_node(^"Drawer2") as Node3D
	var closed := piece.position
	assert_false(split.visible, "fermé : le modèle entier")
	assert_eq(drawer.action_key, "ACTION_OPEN")
	drawer.interact(null)
	await wait_seconds(OpenableFurniture.DRAWER_TIME + 0.1)
	assert_true(drawer.is_open())
	assert_true(split.visible, "ouvert : le modèle séparé")
	assert_almost_eq(closed.z - piece.position.z, float(drawer.part["travel"]), 0.001, "le tiroir est sorti")
	assert_eq(drawer.action_key, "ACTION_CLOSE")
	drawer.interact(null)
	await wait_seconds(OpenableFurniture.DRAWER_TIME + 0.1)
	assert_false(drawer.is_open())
	assert_false(split.visible, "tout est refermé : le modèle entier revient")
	assert_true(piece.position.is_equal_approx(closed))
	drawer.interact(null)
	await wait_seconds(OpenableFurniture.DRAWER_TIME + 0.1)
	WorldState.reset()
	assert_false(drawer.is_open(), "une nouvelle boucle : tout se referme")
	assert_eq(drawer.amount, 0.0)


func test_doors_open_outwards_and_show_their_shelves() -> void:
	await _load_building()
	for openings: OpenableFurniture in _furniture():
		for index: int in openings.parts.size():
			var part := openings.parts[index]
			if part["kind"] != "door":
				continue
			var panel := FurnitureParts.panel_box(part)
			var edge := Vector3(-int(part["hinge"]) * panel.size.x, 0, 0)
			var moved := FurnitureParts.place_of(part, 1.0) * edge
			assert_lt(moved.z, FurnitureParts.origin_of(part).z - panel.size.x * 0.8, "%s s'ouvre vers celui qui la tire" % openings.get_flag(index))


## Lire les papiers de quelqu'un sous ses yeux grille la couverture ; ouvrir un tiroir, non.
func test_finds_teach_memories_that_exist() -> void:
	await _load_building()
	var taught := {}
	for openings: OpenableFurniture in _furniture():
		for node: Node in openings.find_children("*", "Readable", true, false):
			var paper := node as Readable
			assert_ne(tr(paper.title_key), paper.title_key, "titre traduit : " + paper.title_key)
			assert_ne(tr(paper.text_key), paper.text_key, "texte traduit : " + paper.text_key)
			for memory_id: StringName in paper.memories:
				assert_not_null(MemoryLibrary.get_def(memory_id), "souvenir " + memory_id)
				taught[memory_id] = true
		for node: Node in openings.find_children("*", "Pickup", true, false):
			assert_not_null(ItemLibrary.get_def((node as Pickup).item_id), "objet " + (node as Pickup).item_id)
	for wanted: StringName in [&"wife_affair", &"married_june_12", &"doctor_digitalis", &"digitalis_danger", &"heir_reads_signal", &"clock_talk",
			&"diplomat_arms", &"banker_delays_audit", &"journalist_true_identity", &"keys_board", &"phone_cut", &"master_will_talk", &"photographer_list"]:
		assert_true(taught.has(wanted), "un meuble apprend " + wanted)


## La liste de Victor n'existe que s'il se souvient, et après son passage à la chambre noire.
func test_victor_list_appears_only_when_he_remembers() -> void:
	await _load_building()
	var zone := _building.find_child("VictorList", true, false) as Interactable
	assert_not_null(zone)
	assert_eq(zone.required_flag, &"event.photographer_writes_list.done")
	var event := load("res://data/events/manor/photographer_writes_list.tres") as WorldEvent
	assert_true(event.required_flags.has(PhotographerMind.RELIVES_FLAG), "seulement dès la boucle 2")


func test_fillers_stay_inside_their_drawer() -> void:
	for model_id: String in FurnitureParts.model_ids():
		for part: Dictionary in FurnitureParts.parts_of(model_id):
			for find_shelf: int in [-1, 0]:
				var kind := FurnitureFiller.default_kind(model_id, String(part["name"]))
				assert_ne(kind, "", "%s : %s contient quelque chose" % [model_id, part["name"]])
				var filler := FurnitureFiller.make(kind, part, find_shelf, 7)
				var limits := FurnitureParts.inside_box(part).grow(0.012)
				for node: Node in filler.get_children():
					var box := (node as MeshInstance3D).get_aabb()
					assert_true(limits.encloses(box), "%s %s (%s) : %s dans %s" % [model_id, part["name"], kind, box, limits])
				filler.free()
