@tool
extends EditorPlugin
## Les outils de Minuit Pile dans l'éditeur. Pour l'instant : le panneau « Chronologie ».

var _panel: TimelinePanel


func _enter_tree() -> void:
	_panel = TimelinePanel.new()
	_panel.name = "MinuitTimeline"
	add_control_to_bottom_panel(_panel, ToolText.text("TIMELINE_TITLE"))


func _exit_tree() -> void:
	if _panel != null:
		remove_control_from_bottom_panel(_panel)
		_panel.queue_free()
		_panel = null
