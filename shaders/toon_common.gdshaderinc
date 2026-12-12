// Cel-shading commun à tous les matériaux du jeu (inclus par toon.gdshader et toon_transparent.gdshader).
// La lumière tombe en 3 paliers nets : ombre (seulement la lumière ambiante), demi-teinte, plein jour.
// La lune fait des ombres à bords nets, comme dans une BD ; les lampes font des flaques de lumière
// aux bords adoucis (lamp_softness), pour qu'elles ressemblent à un halo et pas à un disque découpé.

/** Couleur de base (multipliée par la texture si elle est utilisée). */
uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool use_albedo_texture = false;
/** Répétition de la texture. */
uniform vec2 uv_scale = vec2(1.0);
// Lumière propre (lampes, fenêtres éclairées) : ajoutée telle quelle, sans ombre.
uniform vec3 emission : source_color = vec3(0.0);
uniform float emission_energy : hint_range(0.0, 8.0) = 1.0;

group_uniforms toon;
/** Seuil entre l'ombre et la demi-teinte (lumière reçue, de 0 à 1). */
uniform float shade_threshold : hint_range(0.0, 1.0) = 0.1;
/** Seuil entre la demi-teinte et la pleine lumière. */
uniform float light_threshold : hint_range(0.0, 1.0) = 0.45;
/** Force de la demi-teinte : 0 = seulement 2 tons. */
uniform float mid_tone : hint_range(0.0, 1.0) = 0.55;
/** Douceur des bords entre deux paliers (0 = bord net, crénelé). */
uniform float band_softness : hint_range(0.0, 0.2) = 0.006;
/** Douceur des bords pour les lampes (lumières qui ne sont pas la lune ni le soleil). */
uniform float lamp_softness : hint_range(0.0, 0.3) = 0.09;
/** Reflet net (laiton, verre, vernis). 0 = aucun reflet. */
uniform float gloss : hint_range(0.0, 1.0) = 0.0;
/** Taille du reflet. */
uniform float gloss_size : hint_range(0.0, 1.0) = 0.25;
group_uniforms;


void vertex() {
	UV = UV * uv_scale;
}


vec4 toon_albedo(vec2 uv) {
	vec4 color = albedo;
	if (use_albedo_texture) {
		color *= texture(albedo_texture, uv);
	}
	return color;
}


void light() {
	// Lumière reçue : orientation de la face × atténuation (distance et ombres portées).
	float received = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	float soft = LIGHT_IS_DIRECTIONAL ? band_softness : max(band_softness, lamp_softness);
	float level = smoothstep(shade_threshold - soft, shade_threshold + soft, received) * mid_tone
		+ smoothstep(light_threshold - soft, light_threshold + soft, received) * (1.0 - mid_tone);
	// LIGHT_COLOR contient déjà l'énergie × PI : on divise par PI comme le ferait Lambert.
	DIFFUSE_LIGHT += LIGHT_COLOR * level / PI;
	if (gloss > 0.0) {
		vec3 halfway = normalize(LIGHT + VIEW);
		float power = mix(256.0, 12.0, gloss_size);
		float highlight = pow(clamp(dot(NORMAL, halfway), 0.0, 1.0), power) * step(shade_threshold, received);
		highlight = smoothstep(0.5 - soft, 0.5 + soft, highlight);
		SPECULAR_LIGHT += LIGHT_COLOR * highlight * gloss / PI;
	}
}
