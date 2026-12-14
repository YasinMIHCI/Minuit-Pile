@tool
extends EditorScenePostImport
## Appliqué automatiquement à chaque modèle 3D importé : c'est le script par défaut de
## l'importeur « scene » (section [importer_defaults] de project.godot).
## Pour les modèles rangés dans res://assets/models/ :
## - chaque matériau devient le cel-shading du jeu (ToonMaterial), même couleur et texture ;
## - les objets projettent des ombres, sauf les luminaires (fichiers « light_… ») : leur lampe est
##   dedans, leurs ombres éteindraient la pièce.
## On n'a donc rien à régler à la main : on dépose le .glb, Godot l'importe avec le style.

const MODELS_DIR: String = "res://assets/models/"
const LIGHT_PREFIX: String = "light_"


func _post_import(scene: Node) -> Object:
	if get_source_file().begins_with(MODELS_DIR):
		_apply_style(scene, not get_source_file().get_file().begins_with(LIGHT_PREFIX))
	return scene


func _apply_style(node: Node, shadows: bool = true) -> void:
	var mesh_instance := node as MeshInstance3D
	if mesh_instance != null and mesh_instance.mesh != null:
		for surface: int in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.mesh.surface_get_material(surface)
			if material is BaseMaterial3D:
				mesh_instance.mesh.surface_set_material(surface, ToonMaterial.from_standard(material as BaseMaterial3D))
			elif material == null:
				mesh_instance.mesh.surface_set_material(surface, ToonMaterial.make(Color(0.8, 0.8, 0.8)))
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child: Node in node.get_children():
		_apply_style(child, shadows)
