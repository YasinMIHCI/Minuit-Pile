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
/** Toujours dehors : ne reçoit jamais l'ambiance d'une pièce (la façade au-dessus d'une annexe). */
uniform bool outdoors = false;
/** Modèle dont les détails sont peints dans la texture : l'encre trace sa silhouette, presque pas ses arêtes. */
uniform bool soft_lines = false;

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

// Motifs Art déco dessinés par le shader, à partir de la position dans le monde (les murs et les sols
// du manoir sont des boîtes sans coordonnées de texture utiles). Le plan du motif suit la face :
// le sol pour une face horizontale, le mur sinon.
group_uniforms pattern;
/** 0 aucun, 1 parquet en point de Hongrie, 2 damier de marbre en losanges, 3 papier peint à éventails,
4 boiseries, 5 carrelage, 6 pierres de taille, 7 rayures, 8 treillis de losanges, 9 tapis à bordure,
10 feuillage taillé (les haies). */
uniform int pattern : hint_range(0, 10) = 0;
/** Couleur des traits du motif (joints, filets, seconde couleur du damier). */
uniform vec4 pattern_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
/** Taille du motif (1 = taille normale). */
uniform float pattern_scale : hint_range(0.1, 8.0) = 1.0;
/** Force du motif (0 = invisible). */
uniform float pattern_strength : hint_range(0.0, 1.0) = 1.0;
group_uniforms;

// Lumière d'ambiance des pièces (systems/render/ambient_zone.gd) : une image vue de dessus, une
// couche par niveau. Dedans, l'ambiance de la pièce remplace celle du ciel ; dehors, rien ne change.
global uniform sampler2DArray ambient_zones;
// x, z du coin de l'image ; taille d'une case (0 = aucune pièce).
global uniform vec4 ambient_zones_grid;
// Haut de la cave, haut du rez-de-chaussée, bas et haut de la zone couverte.
global uniform vec4 ambient_zones_levels;
// 1 : la lune et le soleil entrent par les fenêtres. 0 (qualités basses) : ils n'éclairent que dehors
// (leur ombre n'est alors pas calculée quand on est à l'intérieur, voir IndoorSunGate).
global uniform float toon_sun_indoors;

varying vec3 world_position;
varying vec3 world_normal;
// 1 si le pixel est dans une pièce (écrit par fragment(), lu par light()).
varying float room_inside;

#ifdef FOLIAGE
/** Force du vent (m, au bout d'un brin souple). */
uniform float wind_strength : hint_range(0.0, 0.5) = 0.07;
// La couleur du sommet, avec la teinte de l'exemplaire (voir tools/garden/make_plants.py).
varying vec3 plant_color;
#endif


void vertex() {
#ifdef FOLIAGE
	plant_color = COLOR.rgb * mix(vec3(1.0), INSTANCE_CUSTOM.rgb, UV.x);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// OpenGL calcule avec les couleurs de l'écran, pas avec les couleurs de la lumière.
	plant_color = pow(plant_color, vec3(1.0 / 2.2));
#endif
	// Le vent : une grande vague qui traverse le jardin, et un frisson propre à chaque plante.
	vec3 rooted = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = sin(TIME * 1.3 + rooted.x * 0.32 + rooted.z * 0.21) * 0.65 + sin(TIME * 3.7 + rooted.x * 1.9 - rooted.z * 1.3) * 0.35;
	VERTEX.xz += vec2(gust, gust * 0.6) * wind_strength * COLOR.a;
#endif
	UV = UV * uv_scale;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}


float pattern_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}


// 1 près d'un trait (distance d en mètres, largeur w), lissé selon la taille d'un pixel.
float pattern_line(float d, float w) {
	float aa = max(fwidth(d), 0.0005);
	return 1.0 - smoothstep(w - aa, w + aa, d);
}


// Le motif : (couleur, part du motif de 0 à 1).
vec3 pattern_apply(vec3 base) {
	vec3 n = abs(world_normal);
	vec2 p;
	if (n.y > 0.6) {
		p = world_position.xz;
	} else if (n.x > n.z) {
		p = vec2(world_position.z, world_position.y);
	} else {
		p = vec2(world_position.x, world_position.y);
	}
	vec3 ink = pattern_color.rgb;
	float s = pattern_scale;
	vec3 result = base;
	if (pattern == 1) {
		// Point de Hongrie : des colonnes de lames à 45°, une colonne sur deux dans l'autre sens.
		float column_width = 0.42 * s;
		float plank = 0.1 * s;
		float column = floor(p.x / column_width);
		float x = p.x - column * column_width;
		float slant = mod(column, 2.0) < 1.0 ? 1.0 : -1.0;
		float along = (p.y + slant * x) * 0.70710678;
		float index = floor(along / plank);
		float f = along - index * plank;
		float tone = pattern_hash(vec2(column, index));
		result = base * (0.84 + 0.28 * tone);
		float joint = min(min(f, plank - f), min(x, column_width - x));
		result = mix(result, ink, pattern_line(joint, 0.0035) * 0.8);
	} else if (pattern == 2) {
		// Damier de marbre posé en losanges, avec un joint fin.
		vec2 q = vec2(p.x + p.y, p.y - p.x) * 0.70710678 / (0.55 * s);
		vec2 cell = floor(q);
		float dark = mod(cell.x + cell.y, 2.0);
		result = mix(base, ink, dark);
		vec2 f = (q - cell) * 0.55 * s;
		float joint = min(min(f.x, 0.55 * s - f.x), min(f.y, 0.55 * s - f.y));
		result = mix(result, mix(ink, base, 0.5), pattern_line(joint, 0.003) * 0.6);
	} else if (pattern == 3) {
		// Éventails Art déco : des demi-cercles en écailles, rangées décalées, avec des arcs.
		vec2 q = p / (0.34 * s);
		float row = floor(q.y);
		q.x += mod(row, 2.0) * 0.5;
		vec2 cell = vec2(fract(q.x) - 0.5, fract(q.y));
		float r = length(cell);
		float arcs = min(abs(r - 0.5), abs(r - 0.32));
		float ray = abs(fract(atan(cell.x, cell.y) / 3.14159265 * 4.0 + 0.5) - 0.5) * r;
		float lines = max(pattern_line(arcs * 0.34 * s, 0.004), step(r, 0.32) * pattern_line(ray * 0.34 * s, 0.003));
		result = mix(base, ink, lines * step(r, 0.52));
	} else if (pattern == 4) {
		// Boiseries : des panneaux encadrés d'une moulure (un filet clair et un filet sombre).
		vec2 size = vec2(0.9, 1.1) * s;
		vec2 f = mod(p, size);
		float border = min(min(f.x, size.x - f.x), min(f.y, size.y - f.y));
		result = base * (0.92 + 0.08 * pattern_hash(floor(p / size)));
		result = mix(result, ink, pattern_line(abs(border - 0.08 * s), 0.008));
		result = mix(result, base * 1.18, pattern_line(abs(border - 0.1 * s), 0.006));
		result = mix(result, ink, pattern_line(border, 0.012));
	} else if (pattern == 5) {
		// Carrelage carré.
		float tile = 0.2 * s;
		vec2 f = mod(p, tile);
		float joint = min(min(f.x, tile - f.x), min(f.y, tile - f.y));
		result = base * (0.95 + 0.07 * pattern_hash(floor(p / tile)));
		result = mix(result, ink, pattern_line(joint, 0.004));
	} else if (pattern == 6) {
		// Pierres de taille, rangées décalées.
		vec2 block = vec2(0.8, 0.4) * s;
		float row = floor(p.y / block.y);
		vec2 q = vec2(p.x + mod(row, 2.0) * block.x * 0.5, p.y);
		vec2 f = mod(q, block);
		float joint = min(min(f.x, block.x - f.x), min(f.y, block.y - f.y));
		result = base * (0.9 + 0.16 * pattern_hash(floor(q / block)));
		result = mix(result, ink, pattern_line(joint, 0.007));
	} else if (pattern == 7) {
		// Rayures verticales (deux tons), avec un filet entre les deux.
		float width = 0.14 * s;
		float f = mod(p.x, width * 2.0);
		result = f < width ? base : mix(base, ink, 0.35);
		result = mix(result, ink, pattern_line(min(abs(f - width), min(f, width * 2.0 - f)), 0.004) * 0.7);
	} else if (pattern == 8) {
		// Treillis de losanges, avec un point au croisement.
		vec2 q = vec2(p.x + p.y, p.y - p.x) * 0.70710678 / (0.3 * s);
		vec2 f = fract(q) * 0.3 * s;
		float lines = min(min(f.x, 0.3 * s - f.x), min(f.y, 0.3 * s - f.y));
		result = mix(base, ink, pattern_line(lines, 0.004));
		vec2 dot_q = fract(q + 0.5) - 0.5;
		result = mix(result, ink, pattern_line(length(dot_q) * 0.3 * s, 0.012));
	} else if (pattern == 9) {
		// Tapis : un fond, et des bandes concentriques en marches (motif Art déco) tous les 40 cm.
		vec2 q = p / (0.4 * s);
		vec2 f = abs(fract(q) - 0.5);
		float steps = max(f.x, f.y);
		result = mix(base, ink, step(0.38, steps) * 0.8);
		result = mix(result, ink, pattern_line(abs(steps - 0.2) * 0.4 * s, 0.006) * 0.6);
	} else if (pattern == 10) {
		// Feuillage taillé : des feuilles serrées de trois tons, un creux sombre entre elles.
		vec2 q = p / (0.1 * s);
		vec2 cell = floor(q);
		vec2 f = fract(q);
		float nearest = 8.0;
		float tone = 0.0;
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 offset = vec2(float(x), float(y));
				float h = pattern_hash(cell + offset);
				vec2 away = offset + vec2(0.2 + 0.6 * h, 0.2 + 0.6 * fract(h * 57.3)) - f;
				float d = dot(away, away);
				if (d < nearest) {
					nearest = d;
					tone = fract(h * 91.7);
				}
			}
		}
		vec3 leaves = base * (tone < 0.33 ? 0.78 : (tone < 0.72 ? 1.0 : 1.28));
		leaves = mix(leaves, ink, smoothstep(0.24, 0.42, nearest) * 0.7);
		float clump = pattern_hash(floor(p / (0.9 * s)));
		result = mix(base * (0.94 + 0.12 * clump), leaves, 1.0 - smoothstep(0.35, 1.1, fwidth(q.x) + fwidth(q.y)));
	}
	return mix(base, result, pattern_strength);
}


// L'ambiance de la pièce où donne cette face : (couleur × force, 1 dedans ou 0 dehors).
// On regarde un peu devant la face (le long de sa normale) : le côté intérieur d'un mur de façade
// est dans la pièce, son côté extérieur dehors.
vec4 toon_room_ambient() {
	if (outdoors || ambient_zones_grid.z <= 0.0) {
		return vec4(0.0);
	}
	vec3 p = world_position + normalize(world_normal) * 0.12;
	if (p.y < ambient_zones_levels.z || p.y > ambient_zones_levels.w) {
		return vec4(0.0);
	}
	ivec3 size = textureSize(ambient_zones, 0);
	ivec2 cell = ivec2(floor((p.xz - ambient_zones_grid.xy) / ambient_zones_grid.z));
	if (cell.x < 0 || cell.y < 0 || cell.x >= size.x || cell.y >= size.y) {
		return vec4(0.0);
	}
	int level = p.y < ambient_zones_levels.x ? 0 : (p.y < ambient_zones_levels.y ? 1 : 2);
	return texelFetch(ambient_zones, ivec3(cell, level), 0);
}


vec4 toon_albedo(vec2 uv) {
	vec4 color = albedo;
	if (use_albedo_texture) {
		color *= texture(albedo_texture, uv);
	}
	if (pattern != 0) {
		color.rgb = pattern_apply(color.rgb);
	}
#ifdef FOLIAGE
	color.rgb *= plant_color;
#endif
	return color;
}


void light() {
	// Lumière reçue : orientation de la face × atténuation (distance et ombres portées).
	float received = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		received *= 1.0 - room_inside * (1.0 - toon_sun_indoors);
	}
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
