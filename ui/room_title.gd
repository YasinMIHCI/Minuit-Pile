class_name RoomTitle
extends VBoxContainer
## Le nom d'une pièce, la première fois qu'on y entre (étape 8.7 bis) : deux filets d'or et le nom en
## capitales, en haut de l'écran, puis plus rien. Une seule fois par pièce et par séance de jeu :
## à la dixième boucle, le détective connaît la maison.

const CHECK_INTERVAL: float = 0.3
## Il faut y rester un instant : on ne nomme pas une pièce qu'on traverse en courant.
const STAY_TIME: float = 0.6
const FADE_TIME: float = 0.55
const HOLD_TIME: float = 1.9
const LINE_WIDTH: float = 190.0

## Les pièces déjà nommées depuis le lancement du jeu.
static var seen: Dictionary[String, bool] = {}

var _player: Player
var _label: Label
var _lines: Array[ColorRect] = []
var _wait: float = 0.0
var _room: String = ""
var _stayed: float = 0.0
var _tween: Tween
var _leaving: bool = false


func _init() -> void:
	name = &"RoomTitle"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override(&"separation", 10)
	set_anchors_preset(Control.PRESET_TOP_WIDE)
	offset_top = 92.0
	modulate.a = 0.0
	_add_line()
	_label = Label.new()
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_override(&"font", DecoStyle.display_font())
	_label.add_theme_font_size_override(&"font_size", 40)
	_label.add_theme_color_override(&"font_color", DecoStyle.CREAM)
	# Pas de contour : il boucherait les pleins de cette police. Une ombre portée suffit.
	_label.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.75))
	_label.add_theme_constant_override(&"shadow_offset_x", 2)
	_label.add_theme_constant_override(&"shadow_offset_y", 3)
	_label.add_theme_constant_override(&"shadow_outline_size", 8)
	add_child(_label)
	_add_line()


func setup(player: Player) -> void:
	_player = player


## Le texte montré en ce moment (vide s'il n'y en a pas).
func get_shown() -> String:
	return _label.text if modulate.a > 0.01 or (_tween != null and _tween.is_running()) else ""


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or _player == null:
		return
	_wait = CHECK_INTERVAL
	if _player.frozen or _player.state != Player.State.FREE or Loop.is_ending:
		# Une conversation commence : le nom laisse la place.
		if modulate.a > 0.01 and (_tween == null or not _leaving):
			_leave()
		return
	var room := ManorPlan.room_at(_player.global_position)
	if room != _room:
		_room = room
		_stayed = 0.0
		return
	_stayed += CHECK_INTERVAL
	if _stayed >= STAY_TIME and not room.is_empty() and not seen.has(room):
		show_room(room)


## Montre le nom d'une pièce. Sans nom traduit, on ne montre rien.
func show_room(room: String) -> void:
	seen[room] = true
	var key := "ROOM_" + room.to_upper()
	var text := tr(key)
	if text == key:
		return
	_label.text = text.to_upper()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	for line: ColorRect in _lines:
		line.custom_minimum_size.x = 0.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, ^"modulate:a", 1.0, FADE_TIME)
	for line: ColorRect in _lines:
		_tween.tween_property(line, ^"custom_minimum_size:x", LINE_WIDTH, FADE_TIME * 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_leaving = false
	_tween.chain().tween_interval(HOLD_TIME)
	_tween.chain().tween_property(self, ^"modulate:a", 0.0, FADE_TIME * 1.4)


func _leave() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_leaving = true
	_tween = create_tween()
	_tween.tween_property(self, ^"modulate:a", 0.0, FADE_TIME * 0.5)


func _add_line() -> void:
	var line := ColorRect.new()
	line.color = DecoStyle.GOLD
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.custom_minimum_size = Vector2(0.0, 3.0)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(line)
	_lines.append(line)
