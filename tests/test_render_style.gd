extends GutTest
## Style visuel (étape 4.1) : tout le manoir utilise le cel-shading du jeu, et les caméras
## (joueur, vue d'examen) dessinent les contours encrés.

const MANOR_SCENE: String = "res://world/test_manor/test_manor.tscn"
const MATERIALS_DIR: String = "res://world/materials"

var _guard := GlobalStateGuard.new()
var _checked: int = 0


func before_each() -> void:
	_guard.capture()


func after_each() -> void:
	_guard.restore()


func test_every_blockout_material_is_toon() -> void:
	var count := 0
	for file_name: String in DirAccess.get_files_at(MATERIALS_DIR):
		if file_name.get_extension() != "tres":
			continue
		var material := load(MATERIALS_DIR.path_join(file_name)) as Material
		assert_true(ToonMaterial.is_toon(material), "%s utilise le cel-shading" % file_name)
		count += 1
	assert_gt(count, 10)


func test_toon_material_keeps_color_texture_and_transparency() -> void:
	var standard := StandardMaterial3D.new()
	standard.albedo_color = Color(0.2, 0.4, 0.6)
	standard.roughness = 0.2
	standard.metallic = 0.5
	standard.albedo_texture = PlaceholderTexture2D.new()
	var toon := ToonMaterial.from_standard(standard)
	assert_true(ToonMaterial.is_toon(toon))
	assert_eq(toon.shader, ToonMaterial.SHADER)
	assert_eq(toon.get_shader_parameter(&"albedo"), Color(0.2, 0.4, 0.6))
	assert_true(toon.get_shader_parameter(&"use_albedo_texture"))
	assert_gt(float(toon.get_shader_parameter(&"gloss")), 0.0, "peu rugueux et métallique : un reflet")
	standard.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	assert_eq(ToonMaterial.from_standard(standard).shader, ToonMaterial.TRANSPARENT_SHADER)
	assert_eq(ToonMaterial.make(Color(1, 1, 1, 0.5)).shader, ToonMaterial.TRANSPARENT_SHADER)


func test_everything_in_the_manor_is_toon_and_outlined() -> void:
	Clock.running = false
	var manor := (load(MANOR_SCENE) as PackedScene).instantiate() as Node3D
	(manor.get_node(^"EventDirector") as EventDirector).allow_loop_end = false
	add_child_autofree(manor)
	await wait_process_frames(2)
	var not_toon: PackedStringArray = []
	_checked = 0
	_collect_non_toon(manor, manor, not_toon)
	assert_gt(_checked, 50, "le test a bien parcouru le manoir")
	assert_eq(not_toon, PackedStringArray(), "objets sans cel-shading")
	var camera := manor.get_node(^"Player/Head/Camera3D") as Camera3D
	assert_eq(_count_outlines(camera), 1, "la caméra du joueur dessine les contours")
	var examine := manor.get_node(^"Player/ExamineView") as Node
	assert_eq(_count_outlines(examine.find_child("ExamineCamera", true, false)), 1, "la vue d'examen aussi")


# --- Outils du test -------------------------------------------------------------

## Liste les objets visibles dont le matériau n'est pas le cel-shading du jeu.
func _collect_non_toon(node: Node, root: Node, result: PackedStringArray) -> void:
	if node is InkOutline:
		return
	if node is CSGPrimitive3D:
		var csg := node as CSGPrimitive3D
		_checked += 1
		# Une soustraction ne se voit que par les faces qu'elle découpe (elles prennent son matériau).
		if not ToonMaterial.is_toon(csg.get(&"material") as Material):
			result.append(String(root.get_path_to(node)))
	elif node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh != null:
			for surface: int in mesh_instance.mesh.get_surface_count():
				_checked += 1
				if not ToonMaterial.is_toon(mesh_instance.get_active_material(surface)):
					result.append("%s (surface %d)" % [root.get_path_to(node), surface])
	for child: Node in node.get_children():
		_collect_non_toon(child, root, result)


func _count_outlines(camera: Node) -> int:
	var count := 0
	if camera == null:
		return 0
	for child: Node in camera.get_children():
		if child is InkOutline:
			count += 1
	return count
