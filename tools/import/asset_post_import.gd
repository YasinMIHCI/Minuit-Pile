@tool
extends EditorScenePostImport
## Appliqué automatiquement à chaque modèle 3D importé : c'est le script par défaut de
## l'importeur « scene » (section [importer_defaults] de project.godot).
## Pour les modèles rangés dans res://assets/models/ :
## - chaque matériau devient le cel-shading du jeu (ToonMaterial), même couleur et texture ;
## - les objets projettent des ombres, sauf les luminaires (fichiers « light_… ») : leur lampe est
##   dedans, leurs ombres éteindraient la pièce ; et sauf NO_SHADOW : collés au mur ou tout petits,
##   leur ombre ne se verrait pas mais ferait dessiner leurs triangles plusieurs fois ;
## - les objets qui ont une texture (leurs détails y sont peints) ont des traits d'encre discrets ;
## - les meubles qui s'ouvrent reçoivent leur double aux tiroirs et aux portes séparés (FurnitureParts).
## On n'a donc rien à régler à la main : on dépose le .glb, Godot l'importe avec le style.

const MODELS_DIR: String = "res://assets/models/"
const PROPS_DIR: String = "res://assets/models/props/"
const LIGHT_PREFIX: String = "light_"
const NO_SHADOW: Array[String] = ["radiator_cast_iron", "mirror_deco", "book_stack", "vase_flowers_small",
	"pilaster_deco", "mirror_tall", "bandstand_sunburst", "table_setting", "candelabra"]


func _post_import(scene: Node) -> Object:
	if get_source_file().begins_with(MODELS_DIR):
		var model := get_source_file().get_file().get_basename()
		_apply_style(scene, not (model.begins_with(LIGHT_PREFIX) or model in NO_SHADOW))
		if get_source_file().begins_with(PROPS_DIR):
			FurnitureParts.add_split(scene, model)
	return scene


func _apply_style(node: Node, shadows: bool = true) -> void:
	var mesh_instance := node as MeshInstance3D
	if mesh_instance != null and mesh_instance.mesh != null:
		for surface: int in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.mesh.surface_get_material(surface)
			if material is BaseMaterial3D:
				var toon := ToonMaterial.from_standard(material as BaseMaterial3D)
				if (material as BaseMaterial3D).albedo_texture != null and get_source_file().begins_with(PROPS_DIR):
					toon.set_shader_parameter(&"soft_lines", true)
				mesh_instance.mesh.surface_set_material(surface, toon)
			elif material == null:
				mesh_instance.mesh.surface_set_material(surface, ToonMaterial.make(Color(0.8, 0.8, 0.8)))
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child: Node in node.get_children():
		_apply_style(child, shadows)
