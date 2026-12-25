// L'herbe et les feuilles mortes : comme foliage.gdshader, mais sans aucun trait d'encre (des milliers
// de brins cernés de noir feraient une tache sombre).
shader_type spatial;
render_mode cull_disabled;

#define FOLIAGE
#include "res://shaders/toon_common.gdshaderinc"


void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALBEDO = toon_albedo(UV).rgb;
	room_inside = 0.0;
	// Le message aux contours encrés : pas de trait (voir ink_outline.gdshader).
	ROUGHNESS = 0.2;
	METALLIC = 0.0;
	SPECULAR = 0.0;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// En OpenGL, les contours ne lisent que la profondeur : dessinée avec les objets transparents,
	// l'herbe n'y est pas.
	ALPHA = 1.0;
#endif
}
