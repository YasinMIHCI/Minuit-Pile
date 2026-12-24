// Le fond de l'écran-titre : une nuit bleue, un soleil Art déco dont les rayons tournent très
// lentement derrière la grande montre, et quelques grains d'or qui montent.
shader_type canvas_item;

uniform vec3 night : source_color = vec3(0.03, 0.035, 0.06);
uniform vec3 deep : source_color = vec3(0.012, 0.014, 0.03);
uniform vec3 gold : source_color = vec3(0.83, 0.68, 0.36);
/** Le centre du soleil (0 à 1) et les proportions de l'écran. */
uniform vec2 center = vec2(0.5, 0.5);
uniform float aspect = 1.7778;


float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}


void fragment() {
	vec2 p = (UV - center) * vec2(aspect, 1.0);
	float r = length(p);
	float angle = atan(p.y, p.x) + TIME * 0.012;
	// Seize rayons, un sur deux plus long.
	float ray = abs(fract(angle / TAU * 32.0) - 0.5) * 2.0;
	float soft = clamp(fwidth(angle / TAU * 32.0) * 2.0, 0.001, 0.4);
	float rays = smoothstep(0.5 - soft, 0.5 + soft, ray);
	float glow = exp(-r * 2.1);
	vec3 color = mix(deep, night, clamp(1.25 - r, 0.0, 1.0));
	color += gold * rays * 0.075 * smoothstep(1.25, 0.25, r);
	color += gold * glow * (0.1 + 0.012 * sin(TIME * 0.9));
	// Les grains d'or.
	for (int layer = 0; layer < 3; layer++) {
		float scale = 9.0 + float(layer) * 6.0;
		vec2 q = p * scale + vec2(sin(TIME * 0.11 + float(layer)) * 0.6, TIME * (0.16 + 0.07 * float(layer)));
		vec2 cell = floor(q);
		vec2 spot = vec2(hash(cell + 3.0), hash(cell + 11.0)) * 0.7 + 0.15;
		float here = step(0.72, hash(cell + float(layer) * 17.0));
		float twinkle = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(TIME * (0.5 + hash(cell)) + hash(cell + 5.0) * 40.0), 2.0);
		color += gold * here * twinkle * 0.55 * (1.0 - smoothstep(0.0, 0.07, length(fract(q) - spot)));
	}
	color *= 1.0 - 0.45 * smoothstep(0.55, 1.15, r);
	COLOR = vec4(color + (hash(UV * 913.0) - 0.5) / 255.0, 1.0);
}
