// Contours encrés : post-traitement sur un rectangle plein écran placé devant la caméra.
// Il lit la profondeur et les normales de la scène et trace un trait d'encre :
// - sur les silhouettes (le pixel est nettement plus proche que ses voisins) ;
// - sur les arêtes (la normale change brusquement).
// En option, des hachures dans les zones sombres pour un effet « imprimé ».
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never, depth_test_disabled, cull_disabled;

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D normal_texture : hint_normal_roughness_texture, filter_nearest, repeat_disable;
uniform sampler2D screen_texture : hint_screen_texture, filter_nearest, repeat_disable;

/** Couleur de l'encre. */
uniform vec4 ink_color : source_color = vec4(0.07, 0.06, 0.08, 1.0);
/** Épaisseur du trait, en pixels pour une image de 1080 pixels de haut. */
uniform float thickness : hint_range(0.5, 4.0) = 2.0;
/** Sensibilité aux silhouettes : plus petit = plus de traits. */
uniform float depth_threshold : hint_range(0.005, 0.5) = 0.06;
/** Sensibilité aux arêtes : plus petit = plus de traits. */
uniform float normal_threshold : hint_range(0.05, 2.0) = 0.4;
/** Distance (m) où les traits commencent à s'effacer, puis où ils ont disparu. */
uniform float fade_start = 20.0;
uniform float fade_end = 50.0;

group_uniforms hatching;
uniform bool hatching = false;
/** En dessous de cette luminosité, on hachure. */
uniform float hatch_darkness : hint_range(0.0, 1.0) = 0.2;
/** Écart entre deux hachures, en pixels (image de 1080 de haut). */
uniform float hatch_spacing : hint_range(2.0, 20.0) = 6.0;
uniform float hatch_strength : hint_range(0.0, 1.0) = 0.45;
group_uniforms;


void vertex() {
	// Le rectangle (2 × 2) couvre tout l'écran, quelle que soit la caméra.
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}


float view_depth(vec2 uv, mat4 inv_projection) {
	float depth = texture(depth_texture, uv).r;
	vec4 view = inv_projection * vec4(uv * 2.0 - 1.0, depth, 1.0);
	return -view.z / view.w;
}


vec3 view_normal(vec2 uv) {
	return normalize(texture(normal_texture, uv).xyz * 2.0 - 1.0);
}


void fragment() {
	float scale = VIEWPORT_SIZE.y / 1080.0;
	vec2 step_uv = vec2(thickness * scale) / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;

	float center = view_depth(uv, INV_PROJECTION_MATRIX);
	float left = view_depth(uv - vec2(step_uv.x, 0.0), INV_PROJECTION_MATRIX);
	float right = view_depth(uv + vec2(step_uv.x, 0.0), INV_PROJECTION_MATRIX);
	float up = view_depth(uv - vec2(0.0, step_uv.y), INV_PROJECTION_MATRIX);
	float down = view_depth(uv + vec2(0.0, step_uv.y), INV_PROJECTION_MATRIX);

	// Silhouettes : seulement du côté de l'objet le plus proche (un seul trait, net).
	float bulge = max(left + right - 2.0 * center, 0.0) + max(up + down - 2.0 * center, 0.0);
	float limit = depth_threshold * center;
	float silhouette = smoothstep(limit * 0.6, limit, bulge);

	// Arêtes : la normale change d'un pixel à l'autre (vers la droite et vers le bas).
	vec3 normal_center = view_normal(uv);
	float bend = max(1.0 - dot(normal_center, view_normal(uv + vec2(step_uv.x, 0.0))),
		1.0 - dot(normal_center, view_normal(uv + vec2(0.0, step_uv.y))));
	float crease = smoothstep(normal_threshold * 0.7, normal_threshold, bend);

	float fade = 1.0 - smoothstep(fade_start, fade_end, center);
	float ink = max(silhouette, crease) * fade;

	if (hatching) {
		vec3 color = texture(screen_texture, uv).rgb;
		float luminance = dot(color, vec3(0.299, 0.587, 0.114));
		vec2 pixel = FRAGCOORD.xy / scale;
		float line = 1.0 - smoothstep(0.18, 0.3, fract((pixel.x + pixel.y) / hatch_spacing));
		float dark = 1.0 - smoothstep(hatch_darkness * 0.6, hatch_darkness, luminance);
		ink = max(ink, line * dark * hatch_strength * fade);
	}

	ALBEDO = ink_color.rgb;
	ALPHA = ink * ink_color.a;
}
