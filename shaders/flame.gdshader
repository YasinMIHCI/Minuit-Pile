// Une flamme de bande dessinée : trois tons nets (rouge, orange, jaune) qui dansent.
// Sur un rectangle vertical, tourné vers la caméra. Rien à calculer hors de la carte graphique.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

/** Décale la danse d'une flamme à l'autre. */
uniform float seed = 0.0;
/** Vitesse de la danse (une bougie est plus calme qu'une bûche). */
uniform float speed = 1.0;
/** 0 = droite et lisse (bougie), 1 = déchirée (feu de bois). */
uniform float turbulence : hint_range(0.0, 1.0) = 1.0;
uniform vec3 outer_color : source_color = vec3(0.86, 0.24, 0.05);
uniform vec3 middle_color : source_color = vec3(1.0, 0.55, 0.1);
uniform vec3 inner_color : source_color = vec3(1.0, 0.9, 0.5);
/** Lumière propre (au-dessus de 1, le halo l'entoure). */
uniform float energy = 1.6;

varying float phase;


float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}


float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0)), f.x), f.y);
}


void vertex() {
	// Tourné vers la caméra autour de l'axe vertical.
	vec3 center = MODEL_MATRIX[3].xyz;
	vec3 to_camera = INV_VIEW_MATRIX[3].xyz - center;
	to_camera.y = 0.0;
	vec3 front = normalize(to_camera + vec3(0.0001, 0.0, 0.0));
	vec3 side = vec3(front.z, 0.0, -front.x);
	float wide = length(MODEL_MATRIX[0].xyz);
	float tall = length(MODEL_MATRIX[1].xyz);
	vec3 world = center + side * VERTEX.x * wide + vec3(0.0, VERTEX.y * tall, 0.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	phase = seed * 17.3 + hash(center.xz) * 40.0;
}


void fragment() {
	float h = 1.0 - UV.y;
	float x = UV.x * 2.0 - 1.0;
	float t = TIME * speed;
	// La flamme penche et se tord, de plus en plus vers la pointe.
	x += (noise(vec2(phase, t * 1.3)) - 0.5) * 0.9 * h * h;
	x += (noise(vec2(phase + 5.0, h * 2.5 - t * 2.4)) - 0.5) * 0.7 * h * turbulence;
	// Une goutte : large en bas, pointue en haut.
	float width = 0.78 * sqrt(max(h + 0.02, 0.0)) * pow(max(1.0 - h, 0.0), 0.75) * 1.9;
	float body = 1.0 - abs(x) / max(width, 0.001);
	float lick = noise(vec2(x * 2.6 + phase, h * 3.2 - t * 3.0)) * 0.65 + noise(vec2(x * 5.5 - phase, h * 6.0 - t * 4.6)) * 0.35;
	body += (lick - 0.5) * 1.3 * turbulence * (0.35 + h);
	body -= smoothstep(0.75, 1.0, h) * 0.5;
	float edge = max(fwidth(body), 0.01);
	float outside = smoothstep(0.08 - edge, 0.08 + edge, body);
	float middle = smoothstep(0.36 - edge, 0.36 + edge, body - h * 0.16);
	float inside = smoothstep(0.66 - edge, 0.66 + edge, body - h * 0.42);
	vec3 color = mix(outer_color, middle_color, middle);
	color = mix(color, inner_color, inside);
	ALBEDO = color * energy;
	ALPHA = outside * smoothstep(0.0, 0.06, h) * (1.0 - smoothstep(0.9, 0.96, h));
}
