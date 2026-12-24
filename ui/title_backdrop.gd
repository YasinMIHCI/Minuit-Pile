class_name TitleBackdrop
extends Control
## Le fond vivant de l'écran-titre (étape 8.7 bis) : les rayons d'un soleil Art déco et, derrière le
## menu, la grande montre arrêtée sur minuit moins une. Sa trotteuse tourne ; à chaque tour,
## l'aiguille des minutes frémit vers minuit... et retombe. Tout le jeu est là.

const WATCH_ALPHA: float = 0.62
const DIAL: Color = Color(0.022, 0.024, 0.045, 0.9)
## La montre dépasse un peu de l'écran (part de la hauteur).
const WATCH_RADIUS: float = 0.44
## L'horloge avance d'une seconde à la fois, comme une vraie montre.
const TURN_SECONDS: float = 60.0
## Au début, la trotteuse est à dix secondes de minuit : on voit vite l'aiguille retomber.
const START_SECOND: float = 50.0

var _time: float = START_SECOND
var _watch: Control
var _material: ShaderMaterial


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var sky := ColorRect.new()
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	_material = ShaderMaterial.new()
	_material.shader = load("res://shaders/title_backdrop.gdshader") as Shader
	sky.material = _material
	add_child(sky)
	_watch = Control.new()
	_watch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_watch.set_anchors_preset(Control.PRESET_FULL_RECT)
	_watch.modulate.a = WATCH_ALPHA
	_watch.draw.connect(_draw_watch)
	add_child(_watch)
	resized.connect(_on_resized)
	_on_resized()


func _process(delta: float) -> void:
	_time += delta
	_watch.queue_redraw()


## L'angle de l'aiguille des minutes : 23h59, puis un sursaut vers minuit quand la trotteuse passe
## à la verticale, et elle retombe.
static func minute_angle(time: float) -> float:
	var second := fposmod(time, TURN_SECONDS)
	var rest := TAU * 59.0 / 60.0
	var leap := 0.0
	if second < 1.1:
		leap = sin(clampf(second / 1.1, 0.0, 1.0) * PI) * 0.82
	elif second < 2.6:
		leap = -sin((second - 1.1) * 9.0) * 0.12 * (1.0 - (second - 1.1) / 1.5)
	return rest + leap * TAU / 60.0


func _draw_watch() -> void:
	var radius := size.y * WATCH_RADIUS
	var center := size * 0.5
	# Un cadran de nuit : seuls les filets, les chiffres et les aiguilles brillent, le menu se lit dessus.
	_watch.draw_circle(center, radius * 1.06, DIAL, true, -1.0, true)
	for ring: Vector2 in [Vector2(1.06, 5.0), Vector2(1.03, 1.5), Vector2(0.9, 1.5)]:
		_watch.draw_arc(center, radius * ring.x, 0.0, TAU, 160, DecoStyle.GOLD, ring.y, true)
	for i: int in 60:
		var direction := Vector2.from_angle(TAU * i / 60.0 - PI * 0.5)
		var hour := i % 5 == 0
		_watch.draw_line(center + direction * radius * (0.915 if hour else 0.95), center + direction * radius * 1.01, DecoStyle.GOLD, 5.0 if hour else 1.5, true)
	var font := DecoStyle.display_font()
	var font_size := roundi(radius * 0.13)
	for hour: int in [12, 3, 9]:
		var text := str(hour)
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
		var spot := center + Vector2.from_angle(TAU * hour / 12.0 - PI * 0.5) * radius * 0.79
		var baseline := spot + Vector2(-text_size.x * 0.5, (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5)
		_watch.draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, DecoStyle.GOLD)
	# Les aiguilles restent sur le bord du cadran : elles ne traversent jamais le menu.
	var second := floorf(fposmod(_time, TURN_SECONDS)) + minf(fposmod(_time, 1.0) * 6.0, 1.0) - 1.0
	_draw_hand(center, radius, TAU * 11.983 / 12.0, 0.6, 0.72, 15.0, DecoStyle.GOLD_DARK)
	_draw_hand(center, radius, minute_angle(_time), 0.6, 0.98, 11.0, DecoStyle.GOLD)
	_draw_hand(center, radius, TAU * second / 60.0, 0.84, 1.02, 5.0, DecoStyle.CREAM)


## Le bout d'une aiguille, en losange, entre deux rayons.
func _draw_hand(center: Vector2, radius: float, angle: float, from: float, to: float, width: float, color: Color) -> void:
	var direction := Vector2.from_angle(angle - PI * 0.5)
	var side := direction.orthogonal() * width * 0.5
	var widest := center + direction * radius * lerpf(from, to, 0.55)
	_watch.draw_colored_polygon(PackedVector2Array([center + direction * radius * from, widest + side, center + direction * radius * to, widest - side]), color)


func _on_resized() -> void:
	if size.y > 0.0:
		_material.set_shader_parameter(&"aspect", size.x / size.y)
