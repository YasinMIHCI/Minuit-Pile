extends GutHookScript
## Après tous les tests : on efface le fichier de sauvegarde de test.


func run() -> void:
	var path := Save.save_path
	if not path.begins_with("user://test_"):
		return
	for file: String in [path, path + SaveManager.BACKUP_SUFFIX, path + SaveManager.TEMP_SUFFIX]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
