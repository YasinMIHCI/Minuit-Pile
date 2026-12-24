class_name TensionOverlay
extends ColorRect
## Le dernier quart d'heure avant minuit se sent (étape 8.7 bis) : les bords de l'image s'assombrissent,
## la montre fait tic-tac, puis le cœur bat de plus en plus vite. Après le coup de feu, tout retombe.
## Tout se calcule à partir de l'heure (rien à remettre à zéro). Accessibilité : les battements de
## l'image suivent l'option « Flashs lumineux » ; le son suit le volume des bruitages.

## 23h45 : on commence à le sentir. 23h55 : le cœur. Minuit : au plus fort.
const START_MINUTE: float = 885.0
const HEART_MINUTE: float = 895.0
const PEAK_MINUTE: float = 900.0
## Secondes entre deux battements, au début et à la fin.
const SLOW_BEAT: float = 1.25
const FAST_BEAT: float = 0.62

var _amount: float = 0.0
var _beat: float = 0.0
var _heart_wait: float = 0.0
var _tick_wait: float = 0.0
var _material: ShaderMaterial


func _init() -> void:
	name = &"Tension"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_material = ShaderMaterial.new()
	_material.shader = load("res://shaders/tension.gdshader") as Shader
	material = _material
	visible = false


## La tension à cette minute, de 0 à 1.
static func tension_at(minute: float) -> float:
	if minute < START_MINUTE or minute > PEAK_MINUTE + 1.0:
		return 0.0
	return smoothstep(START_MINUTE, PEAK_MINUTE, minute)


func get_amount() -> float:
	return _amount


func _process(delta: float) -> void:
	var minute := Clock.get_precise_minute()
	var calm := Loop.is_ending or not Clock.running or Clock.is_waiting() or WorldState.is_flag_set(&"master_shot")
	var wanted := 0.0 if calm else tension_at(minute)
	_amount = move_toward(_amount, wanted, delta * 0.35)
	_beat = maxf(0.0, _beat - delta * 3.2)
	if visible != (_amount > 0.002):
		visible = _amount > 0.002
	if not visible:
		return
	_material.set_shader_parameter(&"amount", _amount)
	_material.set_shader_parameter(&"beat", _beat * _beat if Settings.flashes else 0.0)
	if wanted <= 0.0:
		return
	_tick_wait -= delta
	if _tick_wait <= 0.0:
		_tick_wait += 1.0
		_tick_wait = maxf(_tick_wait, 0.0)
		UiFeel.play(&"tick", -10.0 + 8.0 * _amount, 0.8)
	if minute < HEART_MINUTE:
		return
	_heart_wait -= delta
	if _heart_wait <= 0.0:
		var rush := smoothstep(HEART_MINUTE, PEAK_MINUTE, minute)
		_heart_wait = lerpf(SLOW_BEAT, FAST_BEAT, rush)
		_beat = 1.0
		UiFeel.play(&"heart", -8.0 + 8.0 * rush)
		Gamepad.rumble(0.12 + 0.18 * rush, 0.0, 0.1)
