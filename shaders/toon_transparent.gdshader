// Matériau transparent du jeu (verre, liquides) : même cel-shading, avec l'alpha de la couleur.
shader_type spatial;
render_mode cull_back, blend_mix, depth_draw_opaque;

#include "res://shaders/toon_common.gdshaderinc"


void fragment() {
	vec4 color = toon_albedo(UV);
	ALBEDO = color.rgb;
	ALPHA = color.a;
	EMISSION = emission * emission_energy;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
}
