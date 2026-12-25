// Le sol du domaine : une seule surface, où une petite image (ground_mask, faite par GardenBuilder)
// dit où sont le gravier (rouge), la terre des massifs (vert), les feuilles mortes (bleu) et les
// taches de la pelouse (transparence).
// Rouge et vert sont des distances au bord : les allées restent nettes de près, et courbes.
shader_type spatial;
render_mode cull_back;

#include "res://shaders/toon_common.gdshaderinc"

uniform sampler2D ground_mask : filter_linear, repeat_disable;
// x, z du coin de l'image, puis sa taille en mètres.
uniform vec4 mask_rect = vec4(0.0, 0.0, 1.0, 1.0);
/** Distance au bord (m) codée par les valeurs extrêmes de l'image. */
uniform float mask_reach = 1.0;
uniform vec4 grass_light : source_color = vec4(0.42, 0.55, 0.25, 1.0);
uniform vec4 grass_dark : source_color = vec4(0.23, 0.36, 0.17, 1.0);
uniform vec4 gravel_color : source_color = vec4(0.72, 0.66, 0.55, 1.0);
uniform vec4 soil_color : source_color = vec4(0.27, 0.19, 0.13, 1.0);
uniform vec4 leaf_a : source_color = vec4(0.72, 0.33, 0.12, 1.0);
uniform vec4 leaf_b : source_color = vec4(0.83, 0.6, 0.2, 1.0);


float smooth_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(pattern_hash(cell), pattern_hash(cell + vec2(1.0, 0.0)), f.x),
		mix(pattern_hash(cell + vec2(0.0, 1.0)), pattern_hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}


// Un palier net (lissé sur un pixel).
float band(float value, float limit) {
	float aa = max(fwidth(value), 0.001);
	return smoothstep(limit - aa, limit + aa, value);
}


// Des cailloux : un rond par case, de taille et de ton différents.
vec3 pebbles(vec3 base, vec2 p, float size, float strength) {
	// En biais et par rangées décalées : on ne doit pas voir les cases.
	vec2 q = vec2(p.x * 0.819 - p.y * 0.574, p.x * 0.574 + p.y * 0.819) / size;
	q.x += pattern_hash(vec2(floor(q.y), 3.0)) * 7.0;
	vec2 cell = floor(q);
	float a = pattern_hash(cell);
	float b = pattern_hash(cell + 17.3);
	vec2 center = vec2(0.24 + 0.52 * a, 0.24 + 0.52 * b);
	float radius = mix(0.07, 0.24, pow(pattern_hash(cell + 5.1), 1.6));
	float d = length((fract(q) - center) * vec2(1.0, 0.75 + 0.5 * b));
	float shape = 1.0 - smoothstep(radius - 0.05, radius + 0.05, d);
	float under = 1.0 - smoothstep(radius, radius + 0.12, length((fract(q) - center - vec2(0.05, 0.09)) * vec2(1.0, 0.75 + 0.5 * b)));
	vec3 stone = base * (0.8 + 0.42 * pattern_hash(cell + 9.7));
	return mix(mix(base, base * 0.8, under * strength), stone, shape * strength);
}


// Des feuilles tombées : une feuille au plus par case. (couleur, présence)
vec4 fallen_leaf(vec2 p, float size, float density, float seed) {
	vec2 q = p / size;
	vec2 cell = floor(q);
	float pick = pattern_hash(cell + seed);
	float angle = pattern_hash(cell + seed + 3.7) * 6.2831;
	vec2 f = fract(q) - 0.5 - 0.2 * (vec2(pattern_hash(cell + seed + 1.3), pattern_hash(cell + seed + 2.9)) - 0.5);
	f = vec2(f.x * cos(angle) - f.y * sin(angle), f.x * sin(angle) + f.y * cos(angle));
	// Une amande : large au milieu, pointue aux deux bouts.
	float shape = abs(f.y) - 0.15 * (1.0 - pow(abs(f.x) / 0.3, 1.6));
	float aa = max(fwidth(q.x) + fwidth(q.y), 0.02);
	float here = (1.0 - smoothstep(-aa, aa, shape)) * step(abs(f.x), 0.3) * step(pick, density);
	vec3 tone = mix(leaf_a.rgb, leaf_b.rgb, pattern_hash(cell + seed + 7.1)) * (0.75 + 0.4 * pattern_hash(cell + seed + 8.3));
	// La nervure.
	tone *= 1.0 - 0.25 * (1.0 - smoothstep(0.012, 0.03, abs(f.y)));
	return vec4(tone, here);
}


void fragment() {
	vec2 p = world_position.xz;
	float away = length(VERTEX);
	// Les petits dessins s'effacent au loin : ils scintilleraient.
	float near = 1.0 - smoothstep(9.0, 24.0, away);
	vec4 mask = texture(ground_mask, (p - mask_rect.xy) / mask_rect.zw);
	float wobble = (smooth_noise(p * 2.1) - 0.5) * 0.14 + (smooth_noise(p * 7.3) - 0.5) * 0.07;
	float gravel = (mask.r * 2.0 - 1.0) * mask_reach + wobble;
	float soil = (mask.g * 2.0 - 1.0) * mask_reach + wobble * 0.6;

	// L'herbe : de grandes taches de trois verts, et de petits coups de pinceau de près.
	vec3 color = mix(grass_dark.rgb, grass_light.rgb, 0.45 + 0.3 * band(mask.a, 0.43) + 0.25 * band(mask.a, 0.6));
	if (near > 0.0) {
		vec2 q = p / 0.17;
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 cell = floor(q);
		vec2 f = fract(q) - 0.5;
		float lean = (pattern_hash(cell) - 0.5) * 0.9;
		float stroke = abs(f.x - lean * f.y) - 0.1 * (0.5 - f.y);
		float mark = (1.0 - smoothstep(0.0, 0.05, stroke)) * step(abs(f.y), 0.4) * step(0.45, pattern_hash(cell + 4.0));
		color = mix(color, pattern_hash(cell + 8.0) > 0.5 ? color * 1.22 : color * 0.78, mark * near * 0.7);
	}

	// Le gravier : bordé d'un liseré de terre, avec des traces plus sombres.
	float path = band(gravel, 0.0);
	if (path > 0.0) {
		float worn = texture(ground_mask, fract((p.yx * 1.7 - mask_rect.xy) / mask_rect.zw)).a;
		vec3 stones = gravel_color.rgb * (0.91 + 0.09 * band(worn, 0.5) - 0.06 * band(0.38, worn));
		if (near > 0.0) {
			stones = pebbles(stones, p, 0.115, near);
			stones = pebbles(stones, p.yx + 3.1, 0.07, near * 0.8);
		}
		stones = mix(mix(soil_color.rgb, stones, 0.55), stones, band(gravel, 0.09));
		color = mix(color, stones, path);
	}

	// La terre des massifs.
	float bed = band(soil, 0.0);
	if (bed > 0.0) {
		vec3 earth = soil_color.rgb * (0.85 + 0.3 * band(smooth_noise(p * 3.7), 0.52));
		earth = pebbles(earth, p, 0.16, near * 0.7);
		color = mix(color, earth, bed);
	}

	// Les feuilles mortes : dessinées de près, une teinte rousse au loin.
	float litter = mask.b;
	if (litter > 0.01) {
		float thick = litter * (0.6 + 0.8 * smooth_noise(p * 0.9 + 5.0));
		float leaves_near = 1.0 - smoothstep(14.0, 30.0, away);
		vec3 far_tone = mix(color, mix(leaf_a.rgb, leaf_b.rgb, 0.5) * 0.9, clamp(thick * 0.42, 0.0, 0.5));
		vec3 close = color;
		if (leaves_near > 0.0) {
			vec4 leaf = fallen_leaf(p, 0.23, thick, 0.0);
			close = mix(close, leaf.rgb, leaf.a);
			leaf = fallen_leaf(p.yx + 0.37, 0.3, thick * 0.8, 40.0);
			close = mix(close, leaf.rgb, leaf.a);
		}
		color = mix(far_tone, close, leaves_near);
	}

	ALBEDO = color;
	room_inside = 0.0;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
}
