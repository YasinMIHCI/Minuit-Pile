extends GutHookScript
## Après tous les tests : on efface le fichier de sauvegarde de test.


func run() -> void:
	var path := Save.save_path
	if path.begins_with("user://test_") and FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
