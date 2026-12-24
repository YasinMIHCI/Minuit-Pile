shader_type spatial;
// L'objet visé : un liseré doré et un reflet qui passe, posés par-dessus sa matière (material_overlay).
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform vec3 glow_color : source_color = vec3(1.0, 0.78, 0.36);
/** 0 = rien, 1 = pleinement visible (animé par TargetHighlight). */
uniform float amount : hint_range(0.0, 1.0) = 0.0;

varying vec3 at;


void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}


void fragment() {
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.5);
	// Une bande de lumière en biais, qui passe toutes les 2,4 secondes.
	float sweep = fract((at.x + at.y * 1.4 + at.z) * 0.35 - TIME * 0.42);
	float band = smoothstep(0.0, 0.05, sweep) * (1.0 - smoothstep(0.05, 0.14, sweep));
	ALBEDO = glow_color;
	ALPHA = amount * clamp(0.05 + edge * 0.42 + band * 0.16, 0.0, 1.0);
}
