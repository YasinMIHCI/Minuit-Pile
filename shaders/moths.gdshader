// Des papillons de nuit qui tournent autour d'un lampadaire (MultiMesh, un petit rectangle chacun).
// Tout le vol se calcule dans la carte graphique : INSTANCE_CUSTOM donne à chacun sa trajectoire.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 wing_color : source_color = vec3(0.95, 0.9, 0.78);
/** Rayon de la ronde (m). */
uniform float radius = 0.55;

varying float flap;


void vertex() {
	vec4 me = INSTANCE_CUSTOM;
	float t = TIME * (0.8 + me.x * 0.9) + me.y * 50.0;
	float r = radius * (0.55 + 0.45 * sin(t * 1.7 + me.z * 20.0));
	vec3 at = vec3(cos(t * 2.1) * r, sin(t * 3.3 + me.w * 9.0) * 0.28, sin(t * 2.1 + sin(t * 0.7)) * r);
	flap = abs(sin(TIME * (22.0 + me.x * 8.0) + me.y * 6.0));
	// Le rectangle regarde toujours la caméra ; il se ferme et s'ouvre comme deux ailes.
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec3 world = MODEL_MATRIX[3].xyz + at + (right * VERTEX.x * (0.35 + 0.65 * flap) + up * VERTEX.y) * 0.055;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}


void fragment() {
	// Deux ailes arrondies.
	vec2 p = UV * 2.0 - 1.0;
	float wing = length(vec2(abs(p.x) - 0.5, p.y * 0.8 + 0.1)) - 0.45;
	ALBEDO = wing_color;
	ALPHA = 1.0 - smoothstep(-0.08, 0.02, wing);
}
