class_name LoopManager
extends Node
## La boucle temporelle (singleton « Loop »).
## Toutes les fins de boucle passent par end_loop(raison). Ensuite :
## courte séquence, nouveau numéro de boucle, remise à zéro, rechargement du manoir à 9h00.
##
## Règle d'or : seuls Memory, Settings et le compteur de boucles survivent.
## WorldState et Clock se vident eux-mêmes sur le signal loop_started,
## et le rechargement de la scène remet tout le reste (objets, portes...) à sa place.

## Émis quand une boucle se termine, avant la séquence de fin.
signal loop_ending(reason: EndReason)
## Émis quand la partie arrive à une fin (« À suivre »…), avant l'écran de fin.
signal ending_reached(ending_id: StringName)
## Émis au début de chaque boucle (au lancement du jeu, puis après chaque fin de boucle).
signal loop_started(loop_number: int)

## Les raisons possibles d'une fin de boucle. Pour un nouveau cas d'échec,
## il suffit d'ajouter une raison ici et sa phrase « LOOP_END_... » dans les traductions.
enum EndReason {
	TARGET_DIED,  ## La cible est morte (à minuit si rien ne change).
	PLAYER_DIED,  ## Le détective est mort.
	COVER_BLOWN,  ## Le détective est démasqué.
	MANUAL,  ## Le joueur a pressé le remontoir de sa montre.
	TARGET_COLLAPSED,  ## La cible s'est effondrée (le poison), sans balle.
	BEACON_BROKEN,  ## La chevalière a été arrachée du doigt de la cible sans être déverrouillée.
}

## Attente avant le fondu au noir, en secondes, selon la raison.
const DELAY_BEFORE_FADE: Dictionary[int, float] = {
	EndReason.TARGET_DIED: 3.0,
	EndReason.PLAYER_DIED: 1.0,
	EndReason.COVER_BLOWN: 1.5,
	EndReason.MANUAL: 0.2,
	EndReason.TARGET_COLLAPSED: 2.0,
	EndReason.BEACON_BROKEN: 0.8,
}

## Numéro de la boucle en cours (1 = la toute première). Survit à la boucle et est sauvegardé.
var loop_number: int = 1
## Vrai dans les tests : une fin de boucle est seulement notée dans dry_run_reasons, pas jouée.
var dry_run: bool = false
var dry_run_reasons: Array[int] = []
## Les fins demandées pendant un test (dry_run).
var dry_run_endings: Array[StringName] = []
## Les fins après lesquelles on rejoue la même boucle (rien n'a vraiment commencé).
const ENDINGS_KEEPING_LOOP: Array[StringName] = [&"taxi"]

## L'écran-titre, où mène « Menu principal ».
const TITLE_SCENE: String = "res://ui/title_screen.tscn"

## Vrai pendant la séquence de fin de boucle.
var is_ending: bool = false

var _transition: LoopTransition
## Les souvenirs appris depuis le début de la boucle (pour le bilan entre deux boucles).
var learned_this_loop: Array[StringName] = []


## Les scènes déjà chargées par l'écran de chargement (chemin → scène), gardées pour toute la
## partie : un retour à 9h00 recharge le manoir depuis la mémoire, presque instantanément.
var kept_scenes: Dictionary[String, PackedScene] = {}

func _ready() -> void:
	_transition = LoopTransition.new()
	add_child(_transition)
	Memory.memory_learned.connect(func(memory_id: StringName) -> void:
		if not learned_this_loop.has(memory_id):
			learned_this_loop.append(memory_id))
	loop_started.connect(func(_number: int) -> void: learned_this_loop.clear())
	Clock.day_ended.connect(_on_day_ended)
	# Première boucle de la session : Save a déjà relu le numéro de boucle.
	loop_started.emit(loop_number)
	Clock.running = true


## Termine la boucle en cours. Sans effet si une fin de boucle est déjà en cours.
func end_loop(reason: EndReason) -> void:
	if dry_run:
		dry_run_reasons.append(reason)
		return
	if is_ending:
		return
	is_ending = true
	Clock.running = false
	Clock.cancel_wait()
	loop_ending.emit(reason)
	await _transition.play_out(tr(get_reason_text_key(reason)), DELAY_BEFORE_FADE.get(reason, 1.0))
	await _transition.show_recap(LoopRecap.build(loop_number, learned_this_loop, Memory.get_known_ids()))
	advance_to_next_loop()
	get_tree().reload_current_scene()
	# On laisse la nouvelle scène se construire avant de rallumer l'image.
	await get_tree().process_frame
	await get_tree().process_frame
	await _transition.play_in(GameClock.format_time(Clock.day_start_minute))
	Clock.running = true
	is_ending = false


## La partie arrive à une fin : écran de fin, puis on peut revenir à la dernière boucle
## (en gardant ses souvenirs) ou quitter. Une fin n'efface rien.
func show_ending(ending_id: StringName) -> void:
	if dry_run:
		dry_run_endings.append(ending_id)
		return
	if is_ending:
		return
	is_ending = true
	Clock.running = false
	Clock.cancel_wait()
	ending_reached.emit(ending_id)
	Save.record_ending(ending_id)
	var screen := EndingScreen.new()
	add_child(screen)
	var back_to_loop: bool = await screen.play(ending_id)
	if not back_to_loop:
		# Retour à l'écran-titre (les souvenirs et les fins vues restent dans la sauvegarde).
		get_tree().paused = false
		screen.queue_free()
		is_ending = false
		get_tree().change_scene_to_file(TITLE_SCENE)
		return
	if ENDINGS_KEEPING_LOOP.has(ending_id):
		restart_current_loop()
	else:
		advance_to_next_loop()
	get_tree().paused = false
	get_tree().reload_current_scene()
	await get_tree().process_frame
	await get_tree().process_frame
	screen.queue_free()
	await _transition.play_in(GameClock.format_time(Clock.day_start_minute))
	Clock.running = true
	is_ending = false


## Nouvelle partie : la sauvegarde est effacée (plus aucun souvenir, boucle n°1) et la soirée
## recommence depuis le début (menu principal, ou commande « save wipe » de la console).
func start_new_game() -> void:
	Save.delete_save()
	restart_current_loop()
	get_tree().paused = false
	get_tree().reload_current_scene()


## Passe à la boucle suivante : nouveau numéro, puis signal loop_started
## (qui vide WorldState et remet Clock à 9h00).
func advance_to_next_loop() -> void:
	loop_number += 1
	loop_started.emit(loop_number)


## Recommence la boucle en cours sans changer son numéro (vide WorldState, remet l'horloge).
func restart_current_loop() -> void:
	loop_started.emit(loop_number)


## La clé de traduction de la phrase affichée pour une raison : « LOOP_END_MANUAL »...
static func get_reason_text_key(reason: EndReason) -> String:
	return "LOOP_END_" + String(EndReason.find_key(reason))


func _on_day_ended() -> void:
	# Le meurtre de minuit est un événement du monde, joué par le chef d'orchestre (EventDirector).
	# Ceci n'est qu'un filet de sécurité pour une scène sans chef d'orchestre.
	if is_ending or get_tree().get_first_node_in_group(EventDirector.GROUP) != null:
		return
	end_loop(EndReason.TARGET_DIED)
