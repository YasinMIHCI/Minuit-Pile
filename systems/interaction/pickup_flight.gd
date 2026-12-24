class_name PickupFlight
## L'objet qu'on prend file vers la poche (en bas à gauche de l'image) au lieu de disparaître d'un coup.
## C'est une copie du dessin, accrochée à la caméra : l'objet, lui, est déjà dans la poche.

const FLIGHT_TIME: float = 0.42
## Où est la poche, dans le repère de la caméra (m).
const POCKET: Vector3 = Vector3(-0.34, -0.27, -0.5)
const END_SCALE: float = 0.12
const MAX_MESHES: int = 24


## Lance la copie de visual. Renvoie null s'il n'y a rien à montrer.
static func play(visual: Node3D, camera: Camera3D) -> Node3D:
	if visual == null or camera == null or not visual.is_inside_tree() or not camera.is_inside_tree():
		return null
	var copy := _copy_of(visual)
	if copy == null:
		return null
	camera.add_child(copy)
	copy.global_transform = Transform3D(Basis.IDENTITY, _center_of(visual))
	for child: Node in copy.get_children():
		var mesh := child as MeshInstance3D
		mesh.global_transform = mesh.get_meta(&"from") as Transform3D
	var tween := copy.create_tween().set_parallel(true)
	tween.tween_property(copy, ^"position", POCKET, FLIGHT_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(copy, ^"scale", Vector3.ONE * END_SCALE, FLIGHT_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(copy, ^"rotation", copy.rotation + Vector3(0.5, 1.6, 0.3), FLIGHT_TIME)
	tween.chain().tween_callback(copy.queue_free)
	return copy


## Seulement les maillages : ni les zones d'action, ni les scripts de l'objet.
static func _copy_of(visual: Node3D) -> Node3D:
	var meshes := visual.find_children("*", "MeshInstance3D", true, false)
	if visual is MeshInstance3D:
		meshes.push_front(visual)
	if meshes.is_empty() or meshes.size() > MAX_MESHES:
		return null
	var copy := Node3D.new()
	copy.name = &"PickupFlight"
	for node: Node in meshes:
		var source := node as MeshInstance3D
		if source.mesh == null or not source.visible:
			continue
		var mesh := MeshInstance3D.new()
		mesh.mesh = source.mesh
		mesh.material_override = source.material_override
		for surface: int in source.get_surface_override_material_count():
			mesh.set_surface_override_material(surface, source.get_surface_override_material(surface))
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.set_meta(&"from", source.global_transform)
		copy.add_child(mesh)
	if copy.get_child_count() == 0:
		copy.free()
		return null
	return copy


static func _center_of(visual: Node3D) -> Vector3:
	return visual.global_transform * ExamineView.compute_local_bounds(visual).get_center()
