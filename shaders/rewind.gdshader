// L'effet de la montre qui ramène le temps en arrière : l'image tourne à l'envers autour du
// centre, ondule, perd ses couleurs (sépia) et s'assombrit sur les bords.
shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
/** Force de l'effet, de 0 (rien) à 1 (plein effet). */
uniform float strength : hint_range(0.0, 1.0) = 0.0;
/** Rapport largeur / hauteur de l'écran. */
uniform float aspect = 1.7778;

void fragment() {
	vec2 center = vec2(0.5);
	vec2 d = SCREEN_UV - center;
	float r = length(d * vec2(aspect, 1.0));
	// Tourbillon dans le sens inverse des aiguilles d'une montre, plus fort au centre.
	float angle = -strength * 3.2 * (1.0 - smoothstep(0.0, 1.0, r));
	float s = sin(angle);
	float c = cos(angle);
	vec2 rd = vec2(c * d.x - s * d.y * (1.0 / aspect), s * d.x * aspect + c * d.y);
	rd *= 1.0 + 0.02 * strength * sin(r * 36.0 + TIME * 14.0);
	vec2 uv = center + rd;
	float split = 0.008 * strength;
	vec3 color;
	color.r = texture(screen_texture, uv + vec2(split, 0.0)).r;
	color.g = texture(screen_texture, uv).g;
	color.b = texture(screen_texture, uv - vec2(split, 0.0)).b;
	float grey = dot(color, vec3(0.299, 0.587, 0.114));
	vec3 sepia = vec3(grey) * vec3(1.08, 0.96, 0.78);
	color = mix(color, sepia, clamp(strength * 1.3, 0.0, 1.0));
	float vignette = smoothstep(1.05, 0.25, r);
	color *= mix(1.0, vignette, strength);
	COLOR = vec4(color, 1.0);
}
