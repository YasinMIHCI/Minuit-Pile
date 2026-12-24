// Matériau opaque du jeu : cel-shading à paliers (voir toon_common.gdshaderinc).
shader_type spatial;
render_mode cull_back;

#include "res://shaders/toon_common.gdshaderinc"


void fragment() {
	vec4 color = toon_albedo(UV);
	ALBEDO = color.rgb;
	// L'ambiance de la pièce remplace celle du ciel : AO éteint celle du moteur, l'émission
	// ajoute celle de la pièce (voir toon_room_ambient).
	vec4 room = toon_room_ambient();
	EMISSION = emission * emission_energy + color.rgb * room.rgb;
	AO = 1.0 - room.a;
	room_inside = room.a;
	// Pas de reflets du ciel : l'éclairage reste en aplats.
	// L'éclairage n'utilise pas la rugosité : elle sert de message aux contours encrés.
	ROUGHNESS = soft_lines ? 0.5 : 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
}
