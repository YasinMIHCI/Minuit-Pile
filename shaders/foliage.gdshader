// Les arbres, les arbustes et les fleurs du domaine (tools/garden/make_plants.py) : le cel-shading du
// jeu, plus la teinte de chaque exemplaire et le vent. L'encre ne trace que les silhouettes.
shader_type spatial;
render_mode cull_disabled;

#define FOLIAGE
#include "res://shaders/toon_common.gdshaderinc"


void fragment() {
	// Une feuille a deux faces, éclairées pareil (la normale suit la masse de la plante).
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALBEDO = toon_albedo(UV).rgb;
	room_inside = 0.0;
	ROUGHNESS = 0.5;
	METALLIC = 0.0;
	SPECULAR = 0.0;
}
