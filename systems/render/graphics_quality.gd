class_name GraphicsQuality
## La qualité de l'image (Options → « Qualité de l'image ») : 0 minimale, 1 basse, 2 moyenne, 3 haute.
## Elle règle la résolution du rendu 3D (agrandie par FSR), l'anticrénelage, l'occlusion ambiante,
## le halo des lumières, la portée et la finesse des ombres, quels objets font une ombre, la distance
## où les petits objets et les lampes lointaines disparaissent, et la finesse des modèles au loin.
##
## Au premier lancement, la qualité est choisie selon la carte graphique : basse sur une puce
## graphique intégrée (la plupart des ordinateurs portables), minimale sans vraie carte graphique,
## haute sinon. Si le jeu rame quand même, QualityWatch la baisse d'un cran (tant que le joueur ne
## l'a pas choisie lui-même).
##
## Les réglages s'appliquent à la scène en cours ; Settings les réapplique quand une nouvelle
## scène arrive (l'écran-titre, puis le manoir).

const MINIMAL: int = 0
const LOW: int = 1
const MEDIUM: int = 2
const HIGH: int = 3

## Les réglages de chaque niveau.
## scale : résolution du rendu 3D ; fsr : agrandissement net (AMD FSR 1) ; msaa : anticrénelage ;
## ssao : occlusion ambiante ; glow : halo des lumières ; shadow_* : ombres de la lune et du soleil
## (shadow_splits 1, 2 ou 4 : nombre de tranches, chacune redessine les objets) ;
## sun_indoors : la lune et le soleil entrent par les fenêtres. Sinon, ils n'éclairent que dehors, et
## leur ombre (qui redessine tout le manoir) n'est pas calculée quand la caméra est à l'intérieur ;
## omni_shadows : ombres des lampes ; small_shadows : les petits objets (chaises, livres, tasses)
## font une ombre ; detail_range : distance (m) où les petits objets disparaissent ;
## light_range : distance où les lampes s'éteignent doucement ; lod : finesse des modèles au loin
## (en pixels d'écart toléré, plus c'est grand plus ils se simplifient tôt) ;
## plants : part de l'herbe et des feuilles mortes dessinée ; plant_range : part de leur portée.
const LEVELS: Array[Dictionary] = [
	{"scale": 0.5, "fsr": true, "msaa": Viewport.MSAA_DISABLED, "ssao": false, "glow": false,
		"shadow_distance": 16.0, "shadow_splits": 1, "shadow_size": 1024, "soft_shadows": false,
		"sun_indoors": false, "omni_shadows": false, "small_shadows": false,
		"plants": 0.3, "plant_range": 0.55, "detail_range": 14.0, "light_range": 16.0, "lod": 6.0},
	{"scale": 0.6, "fsr": true, "msaa": Viewport.MSAA_DISABLED, "ssao": false, "glow": false,
		"shadow_distance": 22.0, "shadow_splits": 2, "shadow_size": 2048, "soft_shadows": false,
		"sun_indoors": false, "omni_shadows": false, "small_shadows": false,
		"plants": 0.5, "plant_range": 0.7, "detail_range": 20.0, "light_range": 20.0, "lod": 4.0},
	{"scale": 0.8, "fsr": true, "msaa": Viewport.MSAA_DISABLED, "ssao": false, "glow": true,
		"shadow_distance": 40.0, "shadow_splits": 2, "shadow_size": 4096, "soft_shadows": true,
		"sun_indoors": true, "omni_shadows": true, "small_shadows": false,
		"plants": 0.8, "plant_range": 0.85, "detail_range": 32.0, "light_range": 30.0, "lod": 2.0},
	{"scale": 1.0, "fsr": false, "msaa": Viewport.MSAA_2X, "ssao": true, "glow": true,
		"shadow_distance": 70.0, "shadow_splits": 4, "shadow_size": 4096, "soft_shadows": true,
		"sun_indoors": true, "omni_shadows": true, "small_shadows": true,
		"plants": 1.0, "plant_range": 1.0, "detail_range": 50.0, "light_range": 45.0, "lod": 1.0},
]

## Un objet est « petit » (il disparaît au loin) si son plus grand côté est sous cette taille (m).
const SMALL_SIZE: float = 1.6
## Les personnages restent visibles plus loin que les petits objets.
const CHARACTER_RANGE_FACTOR: float = 2.0
## Points de l'image qui sert à trouver ce que cachent les murs (l'équivalent d'un processeur à 6 cœurs).
const OCCLUSION_RAYS: int = 3072
## Longueur du fondu d'une lampe qui s'éteint au loin (m).
const LIGHT_FADE_LENGTH: float = 6.0
## Marge pour que les objets ne clignotent pas à la limite (m).
const RANGE_MARGIN: float = 2.0
## Le nom des nœuds qui rangent les meubles et objets du manoir (ManorBuilder).
const PROPS_NODE: StringName = &"Props"
## La mémoire de l'ombre d'origine d'une lampe ou d'un objet (avant qu'une qualité basse ne l'enlève).
const SHADOW_META: StringName = &"quality_had_shadow"
## Paramètre global des shaders : 1 si la lune et le soleil éclairent l'intérieur des pièces.
const SUN_INDOORS_PARAMETER: StringName = &"toon_sun_indoors"

## Les réglages du niveau appliqué en dernier (lus par IndoorSunGate).
static var current: Dictionary = LEVELS[HIGH]


## La qualité conseillée pour cette machine.
static func default_level() -> int:
	if DisplayServer.get_name() == "headless":
		return HIGH
	var adapter := RenderingServer.get_video_adapter_type()
	if adapter == RenderingDevice.DEVICE_TYPE_CPU:
		return MINIMAL
	if adapter == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU or is_compatibility():
		return LOW
	return HIGH


## Vrai si le jeu tourne avec le rendu de compatibilité (OpenGL) : un PC sans Vulkan, ou le
## mode choisi dans les options. FSR et l'occlusion ambiante n'y existent pas.
static func is_compatibility() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


## Les réglages d'un niveau (borné entre minimale et haute).
static func get_level(level: int) -> Dictionary:
	return LEVELS[clampi(level, MINIMAL, HIGH)]


## Applique un niveau à la fenêtre et à la scène en cours.
static func apply(tree: SceneTree, level: int) -> void:
	if tree == null or tree.root == null:
		return
	var settings := get_level(level)
	current = settings
	var root := tree.root
	var scale := float(settings["scale"])
	root.scaling_3d_scale = scale
	var fsr := bool(settings["fsr"]) and scale < 0.99 and not is_compatibility()
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if fsr else Viewport.SCALING_3D_MODE_BILINEAR
	root.msaa_3d = settings["msaa"]
	root.mesh_lod_threshold = float(settings["lod"])
	RenderingServer.directional_shadow_atlas_set_size(int(settings["shadow_size"]), true)
	var filter := RenderingServer.SHADOW_QUALITY_SOFT_LOW if bool(settings["soft_shadows"]) else RenderingServer.SHADOW_QUALITY_HARD
	RenderingServer.directional_soft_shadow_filter_set_quality(filter)
	RenderingServer.positional_soft_shadow_filter_set_quality(filter)
	RenderingServer.global_shader_parameter_set(SUN_INDOORS_PARAMETER, 1.0 if bool(settings["sun_indoors"]) else 0.0)
	RenderingServer.viewport_set_occlusion_rays_per_thread(occlusion_rays_per_thread(OS.get_processor_count()))
	if tree.current_scene != null:
		apply_to_scene(tree.current_scene, settings)


## Ce qui est caché derrière un mur n'est pas dessiné : Godot le cherche dans une petite image en
## noir et blanc, d'autant plus grande que le processeur a de cœurs. Au-delà de OCCLUSION_RAYS points,
## elle coûte plus qu'elle ne rapporte (2,5 ms par image sur un processeur à 20 cœurs) : on la borne.
static func occlusion_rays_per_thread(threads: int) -> int:
	return clampi(OCCLUSION_RAYS / maxi(threads, 1), 64, 512)


## Applique les réglages d'un niveau aux lumières, à l'environnement et aux objets d'une scène.
static func apply_to_scene(scene: Node, settings: Dictionary) -> void:
	for node: Node in scene.find_children("*", "WorldEnvironment", true, false):
		var environment := (node as WorldEnvironment).environment
		if environment != null:
			environment.ssao_enabled = bool(settings["ssao"])
			environment.glow_enabled = bool(settings["glow"])
	for node: Node in scene.find_children("*", "Light3D", true, false):
		_apply_light(node as Light3D, settings)
	var detail_range := float(settings["detail_range"])
	var small_shadows := bool(settings["small_shadows"])
	for props: Node in scene.find_children(String(PROPS_NODE), "Node3D", true, false):
		var layers := int(props.get_meta(ShadowLayers.META, ShadowLayers.EVERYTHING))
		for node: Node in props.find_children("*", "GeometryInstance3D", true, false):
			var geometry := node as GeometryInstance3D
			var small := is_small(geometry)
			geometry.visibility_range_end = detail_range if small else 0.0
			geometry.visibility_range_end_margin = RANGE_MARGIN
			geometry.layers = layers
			_apply_shadow(geometry, small_shadows or not small)
	for plants: Node in scene.get_tree().get_nodes_in_group(GardenPlants.GROUP) if scene.is_inside_tree() else []:
		(plants as GardenPlants).apply_quality(settings)
	for npc: Node in scene.get_tree().get_nodes_in_group(Npc.GROUP) if scene.is_inside_tree() else []:
		for node: Node in npc.find_children("*", "GeometryInstance3D", true, false):
			var geometry := node as GeometryInstance3D
			geometry.visibility_range_end = detail_range * CHARACTER_RANGE_FACTOR
			geometry.visibility_range_end_margin = RANGE_MARGIN


## Vrai pour un petit objet (une chaise, un livre, une lampe), qu'on peut cacher au loin.
static func is_small(geometry: GeometryInstance3D) -> bool:
	var box := geometry.get_aabb()
	var scale := geometry.global_transform.basis.get_scale() if geometry.is_inside_tree() else geometry.transform.basis.get_scale()
	var size := box.size * scale.abs()
	return maxf(size.x, maxf(size.y, size.z)) < SMALL_SIZE


## Donne ou retire son ombre à un objet (en gardant en mémoire s'il en avait une au départ).
static func _apply_shadow(geometry: GeometryInstance3D, allowed: bool) -> void:
	if not geometry.has_meta(SHADOW_META):
		geometry.set_meta(SHADOW_META, geometry.cast_shadow)
	var original := int(geometry.get_meta(SHADOW_META)) as GeometryInstance3D.ShadowCastingSetting
	geometry.cast_shadow = original if allowed else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _apply_light(light: Light3D, settings: Dictionary) -> void:
	if not light.has_meta(SHADOW_META):
		light.set_meta(SHADOW_META, light.shadow_enabled)
	if light is DirectionalLight3D:
		var directional := light as DirectionalLight3D
		directional.directional_shadow_max_distance = float(settings["shadow_distance"])
		match int(settings["shadow_splits"]):
			1:
				directional.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			2:
				directional.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			_:
				directional.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		directional.shadow_caster_mask = ShadowLayers.SUN_MASK
		IndoorSunGate.attach(directional)
		return
	light.shadow_enabled = bool(light.get_meta(SHADOW_META)) and bool(settings["omni_shadows"])
	var fade_begin := float(settings["light_range"])
	light.distance_fade_enabled = true
	light.distance_fade_begin = fade_begin
	light.distance_fade_length = LIGHT_FADE_LENGTH
	light.distance_fade_shadow = fade_begin * 0.6
