extends GutHookScript
## Avant tous les tests : la sauvegarde part dans un fichier de test, jamais dans la vraie
## partie (un test qui apprend un souvenir déclenche une sauvegarde automatique).

const TEST_SAVE_PATH: String = "user://test_save_run.json"


func run() -> void:
	Save.save_path = TEST_SAVE_PATH
