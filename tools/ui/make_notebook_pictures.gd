extends SceneTree
## Fabrique les petites images des fiches du carnet (assets/ui/notebook/<fiche>.png) : des portraits et
## des objets du jeu, photographiés dans un studio sombre, avec les vrais dessins et les vrais traits.
## À relancer après un changement de modèle ou de fiche :
##   <console.exe> --path . -s res://tools/ui/make_notebook_pictures.gd -- --debug-run="sleep 999"
## (le faux scénario empêche seulement de toucher à la vraie sauvegarde), puis relancer l'import.
## La fiche « mission » (la façade, de nuit) est une capture du jeu : tools/ui/mission_picture.sh.
## Une seule image : variable d'environnement ONLY=ring,singer

const OUT_DIR: String = "res://assets/ui/notebook"
const WIDTH: int = 448
const HEIGHT: int = 288
const PROP: String = "res://assets/models/props/%s/%s.glb"
const PERSON: String = "res://assets/models/characters/%s/%s.glb"

## Portraits : fiche → personnages côte à côte (animation après « : »).
const PORTRAITS: Dictionary[String, Array] = {
	"master": ["master"], "wife": ["wife"], "journalist": ["journalist"], "singer": ["singer"],
	"doctor": ["doctor"], "deputy": ["deputy:fold_arms"], "heir": ["heir"], "banker": ["banker"],
	"diplomat": ["diplomat"], "chauffeur": ["chauffeur:fold_arms"], "butler": ["butler"],
	"victor": ["photographer:fold_arms"],
	"confidences": ["photographer:talk"],
	"band": ["pianist", "saxophonist", "drummer"],
	"staff": ["maid_guests", "cook", "valet"],
	"guests": ["guest_general", "guest_marquise", "guest_aviator"],
	"technicians": ["technician_2", "technician"],
}
## Objets : fiche → { model ou scene, yaw (de quel côté on le regarde), pitch, zoom, focus (où viser,
## en part de la taille : 0 au milieu, 0,5 au bord) }.
const OBJECTS: Dictionary[String, Dictionary] = {
	"announcement": {"model": "microphone_1930", "zoom": 3.4, "focus": Vector3(0, 0.4, 0)},
	"desk": {"model": "secretaire", "zoom": 1.35},
	"draft": {"model": "lectern", "zoom": 1.5, "focus": Vector3(0, 0.22, 0), "pitch": 34.0},
	"dossier": {"model": "hatbox_console", "zoom": 1.5, "focus": Vector3(0, 0.15, 0)},
	"shot": {"model": "revolver", "zoom": 1.9, "yaw": 8.0, "pitch": 6.0},
	"clock": {"scene": "res://world/props/grand_clock.tscn", "zoom": 2.4, "focus": Vector3(0, 0.3, 0), "yaw": 194.0},
	"fountain": {"model": "fountain", "zoom": 1.75, "pitch": 14.0},
	"collapse": {"model": "champagne_buffet", "zoom": 1.5, "pitch": 16.0},
	"ring": {"special": "ring", "zoom": 1.25, "pitch": 28.0, "yaw": 30.0},
	"digitalis": {"model": "vial", "zoom": 1.25},
	"horlogers": {"special": "hourglass", "zoom": 1.15, "pitch": 8.0, "yaw": 20.0},
	"signal": {"model": "radio_set", "zoom": 1.35},
	"disc": {"model": "disc_case", "zoom": 1.5, "pitch": 26.0},
	"cellar": {"model": "dynamite_charge", "zoom": 1.3},
	"telephone": {"model": "phone_table", "zoom": 2.3, "focus": Vector3(0, 0.36, 0)},
	"smoking_room": {"model": "humidor_cabinet", "zoom": 1.9, "focus": Vector3(0, 0.12, 0)},
	"darkroom": {"model": "photo_enlarger", "zoom": 1.35},
	"ashes": {"model": "ashes_tray", "zoom": 1.4, "pitch": 34.0},
	"passages": {"model": "old_plan", "zoom": 1.35, "pitch": 58.0},
}

var _studio: Node3D
var _camera: Camera3D
## Chargé après les singletons du jeu, dont il a besoin.
var _animator: GDScript


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	_animator = load("res://npc/character_animator.gd") as GDScript
	_build_studio()
	var only := OS.get_environment("ONLY").split(",", false)
	for id: String in PORTRAITS:
		if only.is_empty() or only.has(id):
			await _portrait(id, PORTRAITS[id])
	for id: String in OBJECTS:
		if only.is_empty() or only.has(id):
			await _object(id, OBJECTS[id])
	quit()


func _build_studio() -> void:
	_studio = Node3D.new()
	root.add_child(_studio)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.2, 0.225, 0.3)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.8, 1.0)
	environment.ambient_light_energy = 0.32
	world.environment = environment
	_studio.add_child(world)
	# Une lampe chaude de trois quarts, comme dans un studio de photographe.
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-34, 142, 0)
	key.light_color = Color(1.0, 0.92, 0.78)
	key.light_energy = 1.15
	_studio.add_child(key)
	_camera = Camera3D.new()
	_camera.fov = 26.0
	_studio.add_child(_camera)
	_camera.make_current()
	var ink := MeshInstance3D.new()
	ink.set_script(load("res://shaders/ink_outline.gd"))
	_camera.add_child(ink)


func _portrait(id: String, people: Array) -> void:
	var models: Array[Node3D] = []
	var heads := Vector3.ZERO
	var count := people.size()
	for i: int in count:
		var parts := String(people[i]).split(":")
		var model := (load(PERSON % [parts[0], parts[0]]) as PackedScene).instantiate() as Node3D
		_studio.add_child(model)
		model.position = Vector3((float(i) - (count - 1) * 0.5) * 0.56, 0.0, -0.22 * (i % 2))
		model.rotation_degrees.y = -14.0 if count == 1 else (float(i) - (count - 1) * 0.5) * -9.0
		var player := AnimationPlayer.new()
		model.add_child(player)
		player.root_node = player.get_path_to(model)
		player.add_animation_library(&"", _animator.call(&"get_shared_library") as AnimationLibrary)
		player.play(parts[1] if parts.size() > 1 else "idle")
		player.seek(1.1, true)
		player.pause()
		models.append(model)
	await process_frame
	for model: Node3D in models:
		var skeleton := model.get_node(^"Armature/Skeleton3D") as Skeleton3D
		heads += skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(&"Head")).origin
	heads /= count
	var target := heads + Vector3(0, -0.02 if count == 1 else -0.08, 0)
	# Les modèles regardent vers -Z.
	_camera.position = target + Vector3(0, 0.05, -1.3 if count == 1 else -2.5)
	_camera.look_at(target)
	await _save(id)
	for model: Node3D in models:
		model.queue_free()


func _object(id: String, setup: Dictionary) -> void:
	var item: Node3D
	if setup.has("special"):
		item = _ring() if setup["special"] == "ring" else _hourglass()
	elif setup.has("scene"):
		item = (load(setup["scene"]) as PackedScene).instantiate() as Node3D
	else:
		item = (load(PROP % [setup["model"], setup["model"]]) as PackedScene).instantiate() as Node3D
	_studio.add_child(item)
	await process_frame
	var box := AABB()
	var first := true
	for node: Node in item.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if not mesh.is_visible_in_tree():
			continue
		var part := mesh.global_transform * mesh.get_aabb()
		box = part if first else box.merge(part)
		first = false
	var yaw := deg_to_rad(float(setup.get("yaw", 28.0)))
	var pitch := deg_to_rad(float(setup.get("pitch", 18.0)))
	# Les meubles regardent vers -Z.
	var way := Vector3(sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
	var target := box.get_center() + (setup.get("focus", Vector3.ZERO) as Vector3) * box.size
	_camera.position = target + way * box.size.length() * 2.45 / float(setup["zoom"])
	_camera.look_at(target)
	_camera.near = 0.01
	await _save(id)
	item.queue_free()


func _save(id: String) -> void:
	for i: int in 5:
		await process_frame
	var picture := root.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	var wide := int(picture.get_height() * float(WIDTH) / HEIGHT)
	picture = picture.get_region(Rect2i((picture.get_width() - wide) / 2, 0, wide, picture.get_height()))
	picture.resize(WIDTH, HEIGHT, Image.INTERPOLATE_LANCZOS)
	# Le bord plus sombre, comme une vieille photo.
	for y: int in HEIGHT:
		for x: int in WIDTH:
			var from_center := Vector2(float(x) / WIDTH - 0.5, float(y) / HEIGHT - 0.5).length()
			var shade := 1.0 - 0.55 * smoothstep(0.35, 0.75, from_center)
			picture.set_pixel(x, y, (picture.get_pixel(x, y) * shade).clamp())
	picture.save_png("%s/%s.png" % [OUT_DIR, id])
	print("image : ", id)


# --- Deux objets trop petits pour avoir un modèle ----------------------------------------

func _part(parent: Node3D, mesh: Mesh, color: Color, at: Vector3 = Vector3.ZERO, turn: Vector3 = Vector3.ZERO) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/toon.gdshader") as Shader
	material.set_shader_parameter(&"albedo", color)
	node.material_override = material
	node.position = at
	node.rotation_degrees = turn
	parent.add_child(node)


## La chevalière : un anneau d'or, un plateau et sa pierre sombre.
func _ring() -> Node3D:
	var ring := Node3D.new()
	var band := TorusMesh.new()
	band.inner_radius = 0.4
	band.outer_radius = 0.54
	band.rings = 48
	_part(ring, band, Color(0.86, 0.66, 0.28), Vector3.ZERO, Vector3(90, 0, 0))
	var plate := BoxMesh.new()
	plate.size = Vector3(0.62, 0.16, 0.5)
	_part(ring, plate, Color(0.86, 0.66, 0.28), Vector3(0, 0.55, 0))
	var stone := BoxMesh.new()
	stone.size = Vector3(0.46, 0.1, 0.36)
	_part(ring, stone, Color(0.12, 0.2, 0.42), Vector3(0, 0.66, 0))
	return ring


## Le sablier des Horlogers.
func _hourglass() -> Node3D:
	var glass := Node3D.new()
	var gold := Color(0.86, 0.66, 0.28)
	for side: float in [-1.0, 1.0]:
		var plate := CylinderMesh.new()
		plate.top_radius = 0.42
		plate.bottom_radius = 0.42
		plate.height = 0.09
		_part(glass, plate, gold, Vector3(0, 0.62 * side, 0))
		var bulb := CylinderMesh.new()
		bulb.top_radius = 0.32 if side > 0.0 else 0.04
		bulb.bottom_radius = 0.04 if side > 0.0 else 0.32
		bulb.height = 0.58
		_part(glass, bulb, Color(0.78, 0.85, 0.88), Vector3(0, 0.29 * side, 0))
	var sand := CylinderMesh.new()
	sand.top_radius = 0.02
	sand.bottom_radius = 0.28
	sand.height = 0.26
	_part(glass, sand, Color(0.9, 0.62, 0.25), Vector3(0, -0.43, 0.06))
	for i: int in 3:
		var post := CylinderMesh.new()
		post.top_radius = 0.03
		post.bottom_radius = 0.03
		post.height = 1.2
		_part(glass, post, gold, Vector3(0, 0, 0) + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 3.0 + 0.5) * 0.37)
	return glass
