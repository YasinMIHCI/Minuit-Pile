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
## Émis au début de chaque boucle (au lancement du jeu, puis après chaque fin de boucle).
signal loop_started(loop_number: int)

## Les raisons possibles d'une fin de boucle. Pour un nouveau cas d'échec,
## il suffit d'ajouter une raison ici et sa phrase « LOOP_END_... » dans les traductions.
enum EndReason {
	TARGET_DIED,  ## La cible est morte (à minuit si rien ne change).
	PLAYER_DIED,  ## Le détective est mort.
	COVER_BLOWN,  ## Le détective est démasqué.
	MANUAL,  ## Le joueur a pressé le remontoir de sa montre.
}

## Attente avant le fondu au noir, en secondes, selon la raison.
const DELAY_BEFORE_FADE: Dictionary[int, float] = {
	EndReason.TARGET_DIED: 3.0,
	EndReason.PLAYER_DIED: 1.0,
	EndReason.COVER_BLOWN: 1.5,
	EndReason.MANUAL: 0.2,
}

## Numéro de la boucle en cours (1 = la toute première). Survit à la boucle et est sauvegardé.
var loop_number: int = 1
## Vrai pendant la séquence de fin de boucle.
var is_ending: bool = false

var _transition: LoopTransition


func _ready() -> void:
	_transition = LoopTransition.new()
	add_child(_transition)
	Clock.day_ended.connect(_on_day_ended)
	# Première boucle de la session : Save a déjà relu le numéro de boucle.
	loop_started.emit(loop_number)
	Clock.running = true


## Termine la boucle en cours. Sans effet si une fin de boucle est déjà en cours.
func end_loop(reason: EndReason) -> void:
	if is_ending:
		return
	is_ending = true
	Clock.running = false
	Clock.cancel_wait()
	loop_ending.emit(reason)
	await _transition.play_out(tr(get_reason_text_key(reason)), DELAY_BEFORE_FADE.get(reason, 1.0))
	advance_to_next_loop()
	get_tree().reload_current_scene()
	# On laisse la nouvelle scène se construire avant de rallumer l'image.
	await get_tree().process_frame
	await get_tree().process_frame
	await _transition.play_in(GameClock.format_time(0))
	Clock.running = true
	is_ending = false


## Passe à la boucle suivante : nouveau numéro, puis signal loop_started
## (qui vide WorldState et remet Clock à 9h00).
func advance_to_next_loop() -> void:
	loop_number += 1
	loop_started.emit(loop_number)


## La clé de traduction de la phrase affichée pour une raison : « LOOP_END_MANUAL »...
static func get_reason_text_key(reason: EndReason) -> String:
	return "LOOP_END_" + String(EndReason.find_key(reason))


func _on_day_ended() -> void:
	# Provisoire : pour l'instant, minuit tue toujours la cible.
	# En phase 2, le meurtre de minuit deviendra un événement du monde (WorldEvent).
	end_loop(EndReason.TARGET_DIED)
