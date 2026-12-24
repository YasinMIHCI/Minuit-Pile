class_name UiFeedback
extends Node
## Le retour de l'interface (singleton « UiFeel », étape 8.7 bis) : tous les boutons du jeu répondent au
## survol (un souffle, un léger agrandissement) et à l'appui (un déclic), sans rien écrire dans chaque
## menu. Il joue aussi les sons de l'interface : la plume, le souvenir, le mystère éclairci.

const HOVER_SCALE: float = 1.035
const HOVER_TIME: float = 0.1
## Deux survols plus rapprochés que ça ne font qu'un son (souris et focus arrivent ensemble).
const HOVER_GAP_MS: int = 45

const VOLUMES: Dictionary[StringName, float] = {
	&"hover": -25.0, &"click": -15.0, &"pen": -17.0, &"memory": -15.0, &"solve": -11.0, &"heart": -9.0, &"tick": -12.0,
}

var _players: Dictionary[StringName, AudioStreamPlayer] = {}
var _last_hover: int = -1000
## Le dernier son joué (pour les tests).
var last_sound: StringName = &""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)
	AudioBuses.ensure()
	# Calculés maintenant, au lancement : jamais d'arrêt de l'image en pleine partie.
	SfxSynth.warm_up()


## Joue un son de l'interface : hover, click, pen, memory, solve, heart, tick.
func play(sound: StringName, volume_offset: float = 0.0, pitch: float = 1.0) -> void:
	last_sound = sound
	var player: AudioStreamPlayer = _players.get(sound)
	if player == null:
		player = AudioStreamPlayer.new()
		player.stream = _stream_of(sound)
		player.bus = AudioBuses.EFFECTS
		add_child(player)
		_players[sound] = player
	player.volume_db = VOLUMES.get(sound, -15.0) + volume_offset
	player.pitch_scale = pitch
	player.play()


## Un bruit de papier (page tournée, document déplié), un peu différent à chaque fois.
func play_paper(volume_db: float = -12.0) -> void:
	last_sound = &"paper"
	var player: AudioStreamPlayer = _players.get(&"paper")
	if player == null:
		player = AudioStreamPlayer.new()
		player.bus = AudioBuses.EFFECTS
		add_child(player)
		_players[&"paper"] = player
	player.stream = Sfx.pick(&"paper")
	player.volume_db = volume_db
	player.pitch_scale = randf_range(0.93, 1.07)
	player.play()


func _stream_of(sound: StringName) -> AudioStream:
	match sound:
		&"click":
			return SfxSynth.ui_click()
		&"pen":
			return SfxSynth.pen_scratch()
		&"memory":
			return SfxSynth.memory_chime()
		&"solve":
			return SfxSynth.solve_chime()
		&"heart":
			return SfxSynth.heartbeat()
		&"tick":
			return SfxSynth.tick()
	return SfxSynth.ui_hover()


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		var button := node as BaseButton
		if button.has_meta(&"ui_feel"):
			return
		button.set_meta(&"ui_feel", true)
		button.mouse_entered.connect(_on_hover.bind(button, true))
		button.focus_entered.connect(_on_hover.bind(button, true))
		button.mouse_exited.connect(_on_hover.bind(button, false))
		button.focus_exited.connect(_on_hover.bind(button, false))
		button.pressed.connect(play.bind(&"click"))
	elif node is Slider:
		var slider := node as Slider
		if not slider.has_meta(&"ui_feel"):
			slider.set_meta(&"ui_feel", true)
			slider.value_changed.connect(func(_value: float) -> void: _hover_sound())


func _on_hover(button: BaseButton, entered: bool) -> void:
	if not button.is_inside_tree() or button.disabled:
		return
	var active := entered or button.has_focus() or button.is_hovered()
	if entered:
		_hover_sound()
	# Un texte aligné à gauche grandit vers la droite, les autres depuis leur milieu.
	var left := button is Button and (button as Button).alignment == HORIZONTAL_ALIGNMENT_LEFT
	button.pivot_offset_ratio = Vector2(0.0 if left else 0.5, 0.5)
	var wanted := Vector2.ONE * (lerpf(1.0, HOVER_SCALE, 0.4) if left else HOVER_SCALE) if active else Vector2.ONE
	if button.scale.is_equal_approx(wanted):
		return
	var tween := button.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(button, ^"scale", wanted, HOVER_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _hover_sound() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_hover < HOVER_GAP_MS:
		return
	_last_hover = now
	play(&"hover", 0.0, randf_range(0.97, 1.04))
