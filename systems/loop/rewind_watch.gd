class_name RewindWatch
extends Control
## La montre de l'Agence au centre de l'écran pendant le retour en arrière : la même montre
## Art déco que celle du détective (WatchFace), dans un halo doré qui grandit à mesure que
## les aiguilles s'emballent à l'envers.

## Tours par seconde de l'aiguille des minutes (négatif = à l'envers).
var spin_speed: float = 0.0
## Vitesse à laquelle le halo est le plus fort (en tours par seconde).
var full_glow_speed: float = 6.0

var _minute_angle: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_minute_angle += TAU * spin_speed * delta
	queue_redraw()


## Force du halo, de 0 (aiguilles arrêtées) à 1 (pleine vitesse).
func get_glow() -> float:
	return clampf(absf(spin_speed) / full_glow_speed, 0.0, 1.0)


func _draw() -> void:
	var center := size / 2.0
	var radius := minf(size.x, size.y) * 0.17
	var glow := get_glow()
	for i: int in 8:
		var ring := 1.3 + 0.16 * i
		var alpha := 0.07 * glow * float(8 - i) / 8.0
		draw_circle(center, radius * ring, Color(1.0, 0.84, 0.48, alpha), true, -1.0, true)
	WatchFace.draw_crown(self, center, radius)
	WatchFace.draw_case(self, center, radius)
	WatchFace.draw_dial(self, center, radius)
	# La trotteuse tourne huit fois plus vite que les minutes, les heures douze fois moins vite.
	WatchFace.draw_hands(self, center, radius, _minute_angle / 12.0, _minute_angle, _minute_angle * 8.0)
