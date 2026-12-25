@tool
class_name ToonMaterial
## Fabrique les matériaux « cel-shading » du jeu (shaders/toon.gdshader).
## Sert au code (couleur d'un personnage) et à la chaîne d'import des modèles :
## un matériau standard importé (glTF) devient un matériau toon de même couleur et texture.

const SHADER: Shader = preload("res://shaders/toon.gdshader")
const TRANSPARENT_SHADER: Shader = preload("res://shaders/toon_transparent.gdshader")
## Les variantes du parc : elles partagent toon_common.gdshaderinc.
const GARDEN_SHADERS: PackedStringArray = ["res://shaders/foliage.gdshader", "res://shaders/foliage_low.gdshader", "res://shaders/ground.gdshader"]


## Un matériau toon d'une seule couleur.
static func make(color: Color, gloss: float = 0.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = TRANSPARENT_SHADER if color.a < 0.999 else SHADER
	material.set_shader_parameter(&"albedo", color)
	if gloss > 0.0:
		material.set_shader_parameter(&"gloss", gloss)
	return material


## Le matériau toon qui correspond à un matériau standard (couleur, texture, transparence).
## Les matériaux brillants (peu rugueux ou métalliques) gardent un petit reflet net.
static func from_standard(standard: BaseMaterial3D) -> ShaderMaterial:
	var transparent := standard.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
	var material := ShaderMaterial.new()
	material.resource_name = standard.resource_name
	material.shader = TRANSPARENT_SHADER if transparent else SHADER
	material.set_shader_parameter(&"albedo", standard.albedo_color)
	if standard.albedo_texture != null:
		material.set_shader_parameter(&"albedo_texture", standard.albedo_texture)
		material.set_shader_parameter(&"use_albedo_texture", true)
	var uv_scale := Vector2(standard.uv1_scale.x, standard.uv1_scale.y)
	if uv_scale != Vector2.ONE:
		material.set_shader_parameter(&"uv_scale", uv_scale)
	var gloss := gloss_for(standard.roughness, standard.metallic)
	if gloss > 0.0:
		material.set_shader_parameter(&"gloss", snappedf(gloss, 0.01))
	# Ce qui brille tout seul (ampoules, verre des lustres, cadrans éclairés) garde sa lumière.
	if standard.emission_enabled:
		material.set_shader_parameter(&"emission", standard.emission)
		material.set_shader_parameter(&"emission_energy", standard.emission_energy_multiplier)
	return material


## Force du reflet pour une rugosité et un aspect métallique donnés.
static func gloss_for(roughness: float, metallic: float) -> float:
	return clampf(maxf(0.6 - roughness, 0.0) * 1.2 + metallic * 0.4, 0.0, 0.8)


## Vrai si ce matériau utilise déjà le cel-shading du jeu.
static func is_toon(material: Material) -> bool:
	var shader_material := material as ShaderMaterial
	return shader_material != null and (shader_material.shader in [SHADER, TRANSPARENT_SHADER] or shader_material.shader.resource_path in GARDEN_SHADERS)
