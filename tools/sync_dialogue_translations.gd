extends SceneTree
## Remet à jour data/translations/dialogue.csv à partir des fichiers .dialogue.
## À lancer en ligne de commande :
##   Godot_console.exe --headless --path <projet> -s res://tools/sync_dialogue_translations.gd
## Ensuite, il reste à écrire l'anglais des lignes signalées « sans anglais ».


func _initialize() -> void:
	var report := DialogueCsv.sync()
	for key: String in ["added", "changed", "removed", "missing_english", "missing_id"]:
		var ids: Array = report[StringName(key)]
		print("%s (%d) : %s" % [key, ids.size(), ", ".join(PackedStringArray(ids))])
	quit()
