// La tension des dernières minutes : les bords de l'image s'assombrissent et battent comme un cœur.
shader_type canvas_item;

uniform float amount : hint_range(0.0, 1.0) = 0.0;
/** Le battement en cours (1 puis 0). */
uniform float beat : hint_range(0.0, 1.0) = 0.0;
uniform vec3 edge_color : source_color = vec3(0.12, 0.01, 0.015);


void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = length(p * vec2(0.82, 0.92));
	float start = mix(1.1, 0.62, amount) - beat * 0.07 * amount;
	COLOR = vec4(edge_color, smoothstep(start, start + 0.62, edge) * amount * 0.85);
}
