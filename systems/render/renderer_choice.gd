class_name RendererChoice
extends RefCounted
## Le moteur de rendu : Vulkan (Forward+, le rendu normal) ou le mode compatibilité (OpenGL),
## plus léger, pour les vieux PC. Godot le choisit au démarrage, avant tout script : le choix du
## joueur est rangé dans un petit fichier du dossier de sauvegarde (user://renderer.cfg), que Godot
## lit en démarrant (réglage application/config/project_settings_override de project.godot).
## Un changement prend donc effet au lancement suivant. L'éditeur Godot, lui, ignore ce fichier.
## Sans Vulkan, Godot passe tout seul en OpenGL, sans ce fichier.
##
## Filet de sécurité (jeu exporté seulement) : un fichier « démarrage en cours » est posé au
## lancement et retiré quand le manoir s'est affiché quelques secondes, ou quand on quitte
## proprement. S'il est encore là au lancement suivant, le jeu a planté en démarrant (souvent un
## pilote de carte graphique fâché avec Vulkan) : on passe en mode compatibilité et on relance.

const OVERRIDE_PATH: String = "user://renderer.cfg"
const BOOT_MARKER_PATH: String = "user://starting.lock"
const SECTION: String = "rendering"
const KEY: String = "renderer/rendering_method"
const COMPATIBILITY: String = "gl_compatibility"
## Noté dans le fichier quand le jeu a basculé tout seul (pour le dire au joueur au lancement suivant).
const NOTICE_SECTION: String = "minuit"
const NOTICE_KEY: String = "switched_after_crash"
## Secondes de jeu dans le manoir après lesquelles le démarrage est réussi.
const BOOT_OK_SECONDS: float = 5.0

## Vrai si ce lancement vient de basculer en mode compatibilité après un plantage (message à montrer).
static var switched_after_crash: bool = false


## Vrai si le joueur (ou le filet de sécurité) a choisi le mode compatibilité.
static func is_compatibility_chosen(path: String = OVERRIDE_PATH) -> bool:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return false
	return String(config.get_value(SECTION, KEY, "")) == COMPATIBILITY


## Choisit le mode compatibilité (ou revient à Vulkan) pour les prochains lancements.
static func choose_compatibility(enabled: bool, path: String = OVERRIDE_PATH, after_crash: bool = false) -> void:
	if not enabled:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		return
	var config := ConfigFile.new()
	config.set_value(SECTION, KEY, COMPATIBILITY)
	if after_crash:
		config.set_value(NOTICE_SECTION, NOTICE_KEY, true)
	config.save(path)


## Vrai si le jeu tourne en ce moment avec le mode compatibilité.
static func is_running_compatibility() -> bool:
	return RenderingServer.get_current_rendering_method() == COMPATIBILITY


## Le filet de sécurité ne sert que dans le jeu exporté, avec une fenêtre (pas dans l'éditeur, où
## l'on arrête souvent le jeu d'un coup, ni pendant les tests).
static func guard_enabled() -> bool:
	return OS.has_feature("template") and DisplayServer.get_name() != "headless"


## Au démarrage. Renvoie vrai si le jeu doit se relancer en mode compatibilité (le lancement
## précédent a planté pendant son démarrage, en Vulkan).
static func check_boot(running_compatibility: bool, marker: String = BOOT_MARKER_PATH, path: String = OVERRIDE_PATH) -> bool:
	if FileAccess.file_exists(marker) and not running_compatibility and not is_compatibility_chosen(path):
		choose_compatibility(true, path, true)
		return true
	_take_notice(path)
	var file := FileAccess.open(marker, FileAccess.WRITE)
	if file != null:
		file.store_string(Time.get_datetime_string_from_system())
	return false


## Le démarrage s'est bien passé (ou on quitte proprement) : on retire le fichier témoin.
static func boot_succeeded(marker: String = BOOT_MARKER_PATH) -> void:
	if FileAccess.file_exists(marker):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(marker))


## Relance le jeu (mêmes arguments) : il démarrera avec le moteur rangé dans le fichier.
static func relaunch(tree: SceneTree) -> void:
	OS.create_process(OS.get_executable_path(), OS.get_cmdline_args())
	tree.quit()


## Si le lancement précédent a basculé tout seul, on le note pour le dire au joueur (une fois).
static func _take_notice(path: String) -> void:
	var config := ConfigFile.new()
	if config.load(path) != OK or not config.has_section_key(NOTICE_SECTION, NOTICE_KEY):
		return
	switched_after_crash = true
	config.erase_section(NOTICE_SECTION)
	config.save(path)
