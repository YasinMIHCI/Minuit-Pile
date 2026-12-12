// Matériau opaque du jeu : cel-shading à paliers (voir toon_common.gdshaderinc).
shader_type spatial;
render_mode cull_back;

#include "res://shaders/toon_common.gdshaderinc"


void fragment() {
	vec4 color = toon_albedo(UV);
	ALBEDO = color.rgb;
	// Pas de reflets du ciel : l'éclairage reste en aplats.
	EMISSION = emission * emission_energy;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
}
