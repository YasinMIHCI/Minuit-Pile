class_name MidnightSequence
extends Node
## La scène de minuit, vue par le joueur.
## - À 23h58, une attente en cours s'arrête : on ne rate pas minuit en dormant dans un fauteuil.
## - À partir de 23h59, le temps ralentit (drama_scale) : les douze coups, le coup de feu,
##   le discours et l'effondrement se suivent lentement, lisibles.
## - Le coup de feu (drapeau shot_flag) : la détonation depuis la galerie, l'éclair du flash
##   du photographe, les cris. Les invités paniquent (leurs emplois du temps lisent le drapeau).
## - L'effondrement (drapeau collapse_flag) : un bruit sourd, un cri.
## Le joueur apprend ce qu'il a vu s'il est dans la salle de bal (ou sur sa galerie).
## Rien ici ne décide de l'histoire : les événements du monde posent les drapeaux.

@export var shooter_id: StringName = &"singer"
@export var flash_id: StringName = &"photographer"
@export var shot_flag: StringName = &"master_shot"
@export var collapse_flag: StringName = &"master_collapsed"
## La pièce d'où l'on voit la scène.
@export var stage_room: String = "salle_de_bal"
## Souvenirs appris en voyant le coup de feu (le fait, puis la question qu'il pose).
@export var shot_memories: Array[StringName] = []
## Souvenirs appris en voyant le maître s'effondrer sans balle.
@export var collapse_memories: Array[StringName] = []
@export_range(0, 915) var stop_waiting_minute: int = 898
@export_range(0, 915) var slow_from_minute: int = 899
## Distance jusqu'où la détonation secoue l'image du joueur (en mètres).
@export var shake_range: float = 26.0
## Vitesse du temps pendant la scène : 0,15 = une minute de jeu dure environ 13 secondes.
@export_range(0.05, 1.0) var drama_scale: float = 0.15

var _gunshot: AudioStreamPlayer3D
var _crowd: AudioStreamPlayer
var _flash: OmniLight3D


func _ready() -> void:
	_gunshot = AudioStreamPlayer3D.new()
	_gunshot.stream = SfxSynth.gunshot()
	_gunshot.unit_size = 30.0
	_gunshot.max_db = 6.0
	add_child(_gunshot)
	_crowd = AudioStreamPlayer.new()
	_crowd.stream = SfxSynth.crowd_scream()
	_crowd.volume_db = -9.0
	add_child(_crowd)
	_flash = OmniLight3D.new()
	_flash.light_color = Color(1.0, 0.97, 0.9)
	_flash.omni_range = 14.0
	_flash.light_energy = 0.0
	_flash.shadow_enabled = false
	add_child(_flash)
	WorldState.flag_changed.connect(_on_flag_changed)
	Clock.minute_passed.connect(_on_minute)
	Clock.time_jumped.connect(_on_minute)
	_on_minute(Clock.minute)


func _on_minute(minute: int) -> void:
	if minute == stop_waiting_minute and Clock.is_waiting():
		Clock.cancel_wait()
	Clock.drama_scale = drama_scale if minute >= slow_from_minute and minute < GameClock.END_MINUTE else 1.0


func _on_flag_changed(flag: StringName, value: Variant) -> void:
	if value == null or value is bool and not value:
		return
	if flag == shot_flag:
		play_shot()
	elif flag == collapse_flag:
		play_collapse()


## Le coup de feu : détonation, éclair, cris. Apprend shot_memories si le joueur voit la scène.
func play_shot() -> void:
	var npcs := Npc.get_all(get_tree())
	var shooter: Npc = npcs.get(shooter_id)
	_gunshot.global_position = shooter.global_position + Vector3.UP * 1.4 if shooter != null else Vector3.ZERO
	_gunshot.play()
	var photographer: Npc = npcs.get(flash_id)
	_flash.global_position = (photographer.global_position if photographer != null else _gunshot.global_position) + Vector3.UP * 2.0
	var tween := create_tween()
	# Accessibilité : sans flashs, l'éclair est très atténué.
	tween.tween_property(_flash, ^"light_energy", 9.0 if Settings.flashes else 1.2, 0.03)
	tween.tween_property(_flash, ^"light_energy", 0.0, 0.25)
	get_tree().create_timer(0.35).timeout.connect(_crowd.play)
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	if player != null:
		var distance := player.global_position.distance_to(_gunshot.global_position)
		if distance < shake_range:
			player.shake_camera(0.06 * (1.0 - distance / shake_range) + 0.015)
	if player_sees_stage():
		for memory_id: StringName in shot_memories:
			Memory.learn(memory_id)


## L'effondrement : un cri dans la salle. Apprend collapse_memories si le joueur voit la scène.
func play_collapse() -> void:
	_crowd.play()
	if player_sees_stage():
		for memory_id: StringName in collapse_memories:
			Memory.learn(memory_id)


## Vrai si le joueur est dans la pièce de la scène.
func player_sees_stage() -> bool:
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	return player != null and ManorPlan.room_at(player.global_position) == stage_room
