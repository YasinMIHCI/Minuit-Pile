// Un champ sans fin de petites choses qui flottent autour de la caméra : poussière dans les pièces,
// feuilles mortes dehors (WorldLife). Chaque exemplaire du MultiMesh suit sa propre dérive ; quand il
// sort de la boîte d'un côté, il revient de l'autre. Tout se calcule dans la carte graphique.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

/** Vrai : des feuilles qui tournoient. Faux : des grains de poussière ronds. */
uniform bool leaves = false;
/** La boîte autour de la caméra (m). */
uniform vec3 box = vec3(6.0, 3.0, 6.0);
/** Dérive moyenne (m/s). */
uniform vec3 drift = vec3(0.03, -0.02, 0.02);
/** Taille d'un exemplaire (m). */
uniform float item_size = 0.006;
/** Présence générale (0 = rien), animée par WorldLife. */
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform vec3 color_a : source_color = vec3(1.0, 0.93, 0.78);
uniform vec3 color_b : source_color = vec3(1.0, 0.93, 0.78);
/** Lumière reçue (les feuilles s'assombrissent la nuit). */
uniform float brightness = 1.0;

varying float fade;
varying vec3 tint;


void vertex() {
	vec4 me = INSTANCE_CUSTOM;
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	float t = TIME;
	vec3 wander = vec3(sin(t * (0.5 + me.x) + me.y * 40.0), sin(t * (0.35 + me.z * 0.4) + me.x * 40.0) * 0.5, cos(t * (0.45 + me.y * 0.8) + me.z * 40.0));
	vec3 at = me.xyz * box + drift * t * (0.6 + me.w * 0.8) + wander * (leaves ? 0.45 : 0.08);
	at = mod(at - eye + box * 0.5, box) - box * 0.5;
	// Ni collé à l'œil, ni qui apparaît d'un coup au bord de la boîte.
	float distance_ratio = length(at / (box * 0.5));
	fade = (1.0 - smoothstep(0.7, 1.0, distance_ratio)) * smoothstep(0.35, 0.9, length(at));
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec3 local = VERTEX * item_size * (0.6 + 0.8 * me.w);
	if (leaves) {
		// La feuille tourne sur elle-même en tombant.
		float a = t * (1.4 + me.x * 2.0) + me.y * 30.0;
		float b = t * (0.9 + me.z * 1.6) + me.w * 30.0;
		vec3 spin_right = normalize(right * cos(a) + cross(up, right) * sin(a));
		vec3 spin_up = normalize(up * cos(b) + spin_right * sin(b) * 0.6);
		right = spin_right;
		up = spin_up;
	} else {
		// Un grain brille quand il passe dans la lumière.
		fade *= 0.35 + 0.65 * pow(0.5 + 0.5 * sin(t * (0.6 + me.x) + me.z * 50.0), 3.0);
	}
	vec3 world = eye + at + right * local.x + up * local.y;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	tint = mix(color_a, color_b, me.w) * brightness;
}


void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float shape;
	vec3 color = tint;
	if (leaves) {
		// Une feuille en amande, avec sa nervure.
		shape = 1.0 - smoothstep(0.85, 1.0, abs(p.x) / max(0.62 * (1.0 - p.y * p.y), 0.001));
		color *= abs(p.x) < 0.07 ? 0.65 : 1.0;
	} else {
		shape = 1.0 - smoothstep(0.2, 1.0, length(p));
	}
	ALBEDO = color;
	ALPHA = shape * fade * strength;
}
