class_name OpenableFurniture
extends Node3D
## Un meuble dont les tiroirs et les portes s'ouvrent. Posé par le générateur du manoir
## (tools/manor/opening_props.gd) sous le meuble, au même endroit que lui.
##
## - Fermé, on ne dessine que le modèle entier ; dès qu'une partie bouge, on montre son double séparé
##   (« Split », FurnitureParts). Un meuble en blocs n'a que son double.
## - Les zones « Ouvrir » (Openable) sont créées au chargement, d'après la description du meuble.
## - Ce qu'on trouve dedans est dans les enfants « In<Partie> » : ils suivent leur tiroir, et on ne les
##   voit (et on ne les vise) que s'il est ouvert.
## - Le reste (linge, vaisselle, papiers) est du décor, fabriqué à la première ouverture.

const DRAWER_TIME: float = 0.36
const DOOR_TIME: float = 0.5

## Le modèle, s'il en a un (voir FurnitureParts) ; vide : un meuble en blocs, décrit par parts.
@export var model_id: String = ""
@export var parts: Array[Dictionary] = []
## Le modèle importé, avec son double « Split ».
@export var model: Node3D
## Meuble en blocs : le nœud qui contient les parties mobiles, chacune à son nom.
@export var split: Node3D
## Le devant de la collision du meuble (en Z).
@export var front: float = 0.0
## Le début des drapeaux de ce meuble : « open.chambre_madame.ChestDrawers ».
@export var flag_prefix: String = ""
## Ce qui remplit chaque partie, si ce n'est pas l'habitude du meuble ({"Drawer1": "papers"}).
@export var fill: Dictionary = {}

var openables: Array[Openable] = []

var _whole: Array[MeshInstance3D] = []
var _tweens: Dictionary[int, Tween] = {}
var _filled: Dictionary[int, Node3D] = {}


func _ready() -> void:
	if not model_id.is_empty():
		parts.assign(FurnitureParts.parts_of(model_id))
	if model != null:
		split = model.get_node_or_null(NodePath(FurnitureParts.SPLIT_NODE)) as Node3D
		for node: Node in model.find_children("*", "MeshInstance3D", true, false):
			if split == null or not split.is_ancestor_of(node):
				_whole.append(node as MeshInstance3D)
		if model is MeshInstance3D:
			_whole.append(model as MeshInstance3D)
	if split == null:
		push_error("Meuble à ouvrir sans parties séparées : %s" % get_path())
		return
	for index: int in parts.size():
		var openable := Openable.new()
		openable.name = "%s%s" % [get_parent().name, parts[index]["name"]]
		openable.setup(parts[index], get_flag(index), front, inside_of(index) == null and parts[index]["kind"] == "door")
		openable.interacted.connect(_on_interacted.bind(index))
		add_child(openable)
		openables.append(openable)
	WorldState.flag_changed.connect(_on_flag_changed)
	WorldState.flags_reset.connect(_refresh)
	_refresh()


func get_flag(index: int) -> StringName:
	return StringName("%s.%s" % [flag_prefix, parts[index]["name"]])


## La partie de ce nom, ou null.
func find_openable(part_name: String) -> Openable:
	for openable: Openable in openables:
		if openable.part["name"] == part_name:
			return openable
	return null


## Le nœud des trouvailles d'une partie, ou null s'il n'y en a pas.
func inside_of(index: int) -> Node3D:
	return get_node_or_null(NodePath(FurnitureParts.INSIDE_PREFIX + String(parts[index]["name"]))) as Node3D


func _on_interacted(_interactor_owner: Node, index: int) -> void:
	var opening := not openables[index].is_open()
	var at := to_global(FurnitureParts.panel_box(parts[index]).get_center())
	if parts[index]["kind"] == "door":
		Sfx.play_at(self, &"door_open" if opening else &"door_close", at, -16.0)
	else:
		Sfx.play_stream_at(self, SfxSynth.drawer(opening), "Sfx_drawer", at, -9.0)
	Gamepad.rumble(0.1, 0.0, 0.06)
	WorldState.set_flag(get_flag(index), opening)


func _on_flag_changed(changed: StringName, _value: Variant) -> void:
	if not String(changed).begins_with(flag_prefix):
		return
	for index: int in parts.size():
		if get_flag(index) == changed:
			_animate(index)
			return


func _animate(index: int) -> void:
	var goal := 1.0 if openables[index].is_open() else 0.0
	if _tweens.has(index) and _tweens[index].is_valid():
		_tweens[index].kill()
	var duration := DOOR_TIME if parts[index]["kind"] == "door" else DRAWER_TIME
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_method(_place.bind(index), openables[index].amount, goal, duration)
	_tweens[index] = tween


## Remet tout à sa place d'un coup (chargement, nouvelle boucle).
func _refresh() -> void:
	for index: int in parts.size():
		if _tweens.has(index) and _tweens[index].is_valid():
			_tweens[index].kill()
		_place(1.0 if openables[index].is_open() else 0.0, index)


func _place(amount: float, index: int) -> void:
	var openable := openables[index]
	openable.place(amount)
	openable.action_key = "ACTION_CLOSE" if openable.is_open() else "ACTION_OPEN"
	var at := FurnitureParts.place_of(parts[index], amount)
	var piece := split.get_node_or_null(NodePath(String(parts[index]["name"]))) as Node3D
	if piece != null:
		piece.transform = at
	var opened := amount > 0.02
	if opened and not _filled.has(index):
		_filled[index] = _make_filler(index)
	var slide := at.origin - FurnitureParts.origin_of(parts[index]) if parts[index]["kind"] == "drawer" else Vector3.ZERO
	var inside := inside_of(index)
	if inside != null:
		# Fermé, la trouvaille ne doit ni se viser, ni cacher la porte au regard : on la sort de la physique.
		inside.process_mode = Node.PROCESS_MODE_INHERIT if opened else Node.PROCESS_MODE_DISABLED
	for content: Node3D in [_filled.get(index), inside]:
		if content != null:
			content.visible = opened
			content.position = slide
	_show_split()


## Le modèle entier tant que tout est fermé ; sinon, le modèle séparé.
func _show_split() -> void:
	if _whole.is_empty():
		return
	var opened := openables.any(func(openable: Openable) -> bool: return openable.amount > 0.0)
	if split.visible == opened:
		return
	split.visible = opened
	for mesh: MeshInstance3D in _whole:
		mesh.visible = not opened
	if opened:
		# Les couches d'ombre sont données au chargement (ShadowLayers) : le double prend les mêmes.
		for node: Node in split.get_children():
			(node as MeshInstance3D).layers = _whole[0].layers


func _make_filler(index: int) -> Node3D:
	var part := parts[index]
	var kind := String(fill.get(part["name"], FurnitureFiller.default_kind(model_id, String(part["name"]))))
	var filler := FurnitureFiller.make(kind, part, _find_shelf(index), hash(get_flag(index)))
	add_child(filler)
	if not _whole.is_empty():
		for node: Node in filler.find_children("*", "MeshInstance3D", true, false):
			(node as MeshInstance3D).layers = _whole[0].layers
	return filler


## L'étagère où est la trouvaille (-1 : aucune trouvaille) ; le décor lui laisse de la place.
func _find_shelf(index: int) -> int:
	var inside := inside_of(index)
	return int(inside.get_meta(&"shelf", 0)) if inside != null else -1
