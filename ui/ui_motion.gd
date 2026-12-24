class_name UiMotion
## Les petits mouvements de l'interface (étape 8.7 bis) : une page arrive avec un élan, une liste se
## déplie, un compteur tressaute. Tout finit à sa place : aucun effet sur la mise en page.
## Les animations tournent aussi quand le jeu est en pause (carnet, menus).

const APPEAR_TIME: float = 0.22


## Fait apparaître item : fondu, et un léger agrandissement qui dépasse à peine avant de se poser.
static func appear(item: Control, from_scale: float = 0.94, time: float = APPEAR_TIME, delay: float = 0.0) -> Tween:
	item.pivot_offset_ratio = Vector2(0.5, 0.5)
	item.modulate.a = 0.0
	item.scale = Vector2.ONE * from_scale
	var tween := _tween(item).set_parallel(true)
	tween.tween_property(item, ^"modulate:a", 1.0, time * 0.8).set_delay(delay)
	tween.tween_property(item, ^"scale", Vector2.ONE, time * 1.3).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tween


## Une feuille qu'on sort : elle arrive de travers et se remet presque droite.
static func deal(item: Control, from_degrees: float, to_degrees: float, time: float = 0.32) -> Tween:
	var tween := appear(item, 0.86, time)
	item.rotation_degrees = from_degrees
	tween.tween_property(item, ^"rotation_degrees", to_degrees, time * 1.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return tween


## Les éléments d'une liste arrivent l'un après l'autre.
static func cascade(items: Array[Node], step: float = 0.045, time: float = 0.16) -> void:
	for i: int in items.size():
		var item := items[i] as Control
		if item == null:
			continue
		item.modulate.a = 0.0
		var tween := _tween(item)
		tween.tween_property(item, ^"modulate:a", 1.0, time).set_delay(step * i)


## Un tressaut (la poche quand un objet y tombe).
static func pulse(item: Control, strength: float = 1.14, time: float = 0.34) -> Tween:
	item.pivot_offset_ratio = Vector2(0.5, 0.5)
	item.scale = Vector2.ONE * strength
	var tween := _tween(item)
	tween.tween_property(item, ^"scale", Vector2.ONE, time).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	return tween


static func _tween(item: CanvasItem) -> Tween:
	var key := &"ui_motion"
	if item.has_meta(key):
		var old := item.get_meta(key) as Tween
		if old != null and old.is_valid():
			old.kill()
	var tween := item.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	item.set_meta(key, tween)
	return tween
