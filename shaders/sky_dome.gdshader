// Ce qu'on voit au-dessus et autour du domaine : des nuages dessinés en deux tons, les étoiles, et les
// bois et les collines de l'Orne à l'horizon. Une grande boule autour de la caméra (SkyDome), devant le
// dégradé du ciel : celui-ci n'est ainsi pas recalculé quand les nuages avancent.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 cloud_light : source_color = vec3(1.0);
uniform vec3 cloud_shade : source_color = vec3(0.7, 0.75, 0.85);
uniform vec3 hills_far : source_color = vec3(0.6, 0.68, 0.75);
uniform vec3 hills_near : source_color = vec3(0.35, 0.45, 0.42);
/** Où est le soleil (ou la lune) : les nuages sont clairs de son côté. */
uniform vec3 light_direction = vec3(0.0, 1.0, 0.0);
/** Part du ciel couverte. */
uniform float cover : hint_range(0.0, 1.0) = 0.44;
uniform float stars : hint_range(0.0, 1.0) = 0.0;
uniform float wind = 0.0016;

varying vec3 direction;


void vertex() {
	direction = VERTEX;
}


float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}


float cloud(vec2 p) {
	return texture(noise, p).r * 0.66 + texture(noise, p * 2.9 + 0.31).r * 0.24 + texture(noise, p * 7.3 + 0.77).r * 0.1;
}


// Pose une couleur par-dessus ce qui est déjà dessiné.
vec4 over(vec4 under, vec3 color, float alpha) {
	float total = alpha + under.a * (1.0 - alpha);
	return vec4((color * alpha + under.rgb * under.a * (1.0 - alpha)) / max(total, 0.0001), total);
}


void fragment() {
	vec3 d = normalize(direction);
	vec4 result = vec4(0.0);

	if (stars > 0.0 && d.y > 0.0) {
		vec3 q = d * 95.0;
		vec3 cell = floor(q);
		float pick = hash(cell);
		if (pick > 0.965) {
			float size = 0.12 + 0.16 * hash(cell + 3.0);
			float glow = 1.0 - smoothstep(size * 0.5, size, length(fract(q) - 0.5));
			float twinkle = 0.75 + 0.25 * sin(TIME * (1.0 + 2.0 * hash(cell + 7.0)) + pick * 900.0);
			result = over(result, vec3(0.9, 0.93, 1.0), glow * twinkle * stars * smoothstep(0.03, 0.3, d.y));
		}
	}

	if (d.y > 0.01) {
		// Les nuages sont sur un plafond plat : ils rapetissent vers l'horizon.
		vec2 p = d.xz / (d.y + 0.16) * 0.085 + TIME * wind * vec2(1.0, 0.35);
		float value = cloud(p);
		float limit = 1.0 - cover;
		float aa = max(fwidth(value), 0.002);
		float body = smoothstep(limit - aa, limit + aa, value);
		if (body > 0.0) {
			vec2 toward = light_direction.xz * 0.02 + vec2(0.0, 0.004);
			float lit = value - cloud(p + toward);
			float tone = smoothstep(-0.004, 0.004, lit - 0.004 + 0.03 * (limit + 0.07 - value));
			vec3 color = mix(cloud_shade, cloud_light, tone);
			result = over(result, color, body * smoothstep(0.02, 0.17, d.y) * 0.94);
		}
	}

	// L'horizon : deux lignes de collines boisées.
	vec2 around = normalize(d.xz + vec2(0.0001));
	float far_line = 0.05 + 0.085 * (texture(noise, around * 0.21 + 0.13).r - 0.35);
	float near_line = 0.03 + 0.075 * (texture(noise, around * 0.37 + 0.61).r - 0.35) + 0.014 * texture(noise, around * 4.1).r;
	float edge = max(fwidth(d.y), 0.0006);
	float far_hill = 1.0 - smoothstep(far_line - edge, far_line + edge, d.y);
	float near_hill = 1.0 - smoothstep(near_line - edge, near_line + edge, d.y);
	result = over(result, hills_far, far_hill);
	result = over(result, hills_near, near_hill);

	ALBEDO = result.rgb;
	ALPHA = result.a;
}
