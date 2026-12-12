class_name GameClock
extends Node
## L'horloge unique du jeu (singleton « Clock »).
## Le temps de jeu se compte en minutes entières depuis 9h00 : 0 = 9h00, 900 = minuit.
## La journée finit à 0h15 (915) : c'est là qu'elle devient définitive (docs/mystere.md §4.1).
## Elle est remise à l'heure de début de la journée au début de chaque boucle : 9h00 pour le jeu
## complet, 18h00 pour la tranche verticale (réglé par le nœud DaySettings du manoir).

## Émis à chaque nouvelle minute de jeu.
signal minute_passed(minute: int)
## Émis à chaque heure pile. hour est l'heure affichée : 10, 11... 24 (minuit).
signal hour_passed(hour: int)
## Émis quand la journée atteint sa fin (0h15).
signal day_ended
## Émis quand on saute directement à une heure (outil de debug).
signal time_jumped(minute: int)
## Émis quand une attente commence.
signal wait_started(target_minute: int)
## Émis quand une attente se termine. reached vaut false si elle a été interrompue.
signal wait_ended(reached: bool)

const START_HOUR: int = 9
const MINUTES_PER_HOUR: int = 60
## Minuit : le meurtre, le discours.
const MIDNIGHT: int = 900
## La fin de la journée : 0h15. Si le porteur de la chevalière est vivant, la journée devient définitive.
const END_MINUTE: int = 915

## Secondes réelles pour une heure de jeu (copiées depuis Settings).
var seconds_per_game_hour: float = 120.0
## Accélération pendant l'attente (copiée depuis Settings).
var wait_time_scale: float = 30.0
## Multiplicateur de vitesse pour le debug (commande « speed »). 1 = normal.
var speed_multiplier: float = 1.0
## Ralenti dramatique (la scène de minuit) : 1 = normal, 0,1 = dix fois plus lent.
## Remis à 1 à chaque nouvelle boucle.
var drama_scale: float = 1.0
## Le temps n'avance que si l'horloge tourne. La boucle l'arrête pendant ses transitions.
var running: bool = false
## Minute de jeu actuelle.
var minute: int = 0
## Minute où commence chaque boucle (0 = 9h00). Réglée par le nœud DaySettings du manoir.
var day_start_minute: int = 0

## Fraction de la minute en cours déjà écoulée (entre 0 et 1).
var _sub_minute: float = 0.0
## Minute visée par l'attente en cours, ou -1 si on n'attend pas.
var _wait_target: int = -1


func _ready() -> void:
	_apply_settings()
	Settings.changed.connect(_apply_settings)
	Loop.loop_started.connect(_on_loop_started)


func _process(delta: float) -> void:
	if running:
		advance(delta)


## Fait avancer le temps de jeu de real_seconds secondes réelles.
func advance(real_seconds: float) -> void:
	if minute >= END_MINUTE or real_seconds <= 0.0:
		return
	_sub_minute += real_seconds * get_effective_scale() * MINUTES_PER_HOUR / seconds_per_game_hour
	while _sub_minute >= 1.0 and minute < END_MINUTE:
		_sub_minute -= 1.0
		minute += 1
		minute_passed.emit(minute)
		if minute % MINUTES_PER_HOUR == 0:
			hour_passed.emit(get_hour(minute))
		if minute >= END_MINUTE:
			_sub_minute = 0.0
			if is_waiting():
				_end_wait(true)
			day_ended.emit()
			return
		if is_waiting() and minute >= _wait_target:
			# On jette le temps accéléré restant : on repart à vitesse normale.
			_sub_minute = 0.0
			_end_wait(true)
			return


## Vitesse actuelle du temps par rapport à la normale.
func get_effective_scale() -> float:
	var scale: float = wait_time_scale if is_waiting() else 1.0
	return scale * speed_multiplier * drama_scale


## Minute actuelle avec sa fraction (pour des aiguilles qui bougent en douceur).
func get_precise_minute() -> float:
	return float(minute) + _sub_minute


## Attend jusqu'à target_minute en accélérant le temps. Renvoie false si l'heure est déjà passée.
func wait_until(target_minute: int) -> bool:
	target_minute = mini(target_minute, END_MINUTE)
	if target_minute <= minute:
		return false
	_wait_target = target_minute
	wait_started.emit(_wait_target)
	return true


## Interrompt l'attente en cours.
func cancel_wait() -> void:
	if is_waiting():
		_end_wait(false)


func is_waiting() -> bool:
	return _wait_target >= 0


func get_wait_target() -> int:
	return _wait_target


## Saute directement à une minute (outil de debug). Ne déclenche pas les minutes intermédiaires.
func set_minute(new_minute: int) -> void:
	cancel_wait()
	minute = clampi(new_minute, 0, END_MINUTE)
	_sub_minute = 0.0
	time_jumped.emit(minute)
	if minute >= END_MINUTE:
		day_ended.emit()


## Change l'heure de début de la journée (appelé par DaySettings quand le manoir se charge).
## Si l'horloge est avant ce début (lancement du jeu), elle y est placée directement.
func configure_day(start_minute: int) -> void:
	day_start_minute = clampi(start_minute, 0, MIDNIGHT - 1)
	if minute < day_start_minute:
		minute = day_start_minute
		_sub_minute = 0.0


## Remet l'horloge au début de la journée (9h00, ou l'heure réglée par DaySettings).
func reset() -> void:
	minute = day_start_minute
	_sub_minute = 0.0
	_wait_target = -1
	drama_scale = 1.0


## Heure affichée pour une minute de jeu : 9 à 24 (24 = minuit et le quart d'heure qui suit).
static func get_hour(game_minute: int) -> int:
	return START_HOUR + floori(float(game_minute) / MINUTES_PER_HOUR)


## Le texte d'une heure, dans la langue du jeu : « 14h30 », « minuit », ou « 0h05 » après minuit.
static func format_time(game_minute: int) -> String:
	if game_minute == MIDNIGHT:
		return String(TranslationServer.translate(&"TIME_MIDNIGHT"))
	return String(TranslationServer.translate(&"FMT_TIME")) % [get_hour(game_minute) % 24, game_minute % MINUTES_PER_HOUR]


## Lit une heure tapée (« 14:30 », « 14h30 », « 14 », « 0:00 » pour minuit, « 0:15 »)
## et renvoie la minute de jeu, ou -1 si le texte est invalide ou hors de la journée (9h00 à 0h15).
static func parse_time(text: String) -> int:
	var cleaned := text.strip_edges().to_lower().replace("h", ":")
	var parts := cleaned.split(":", true)
	if parts.size() > 2 or parts.is_empty():
		return -1
	if not parts[0].is_valid_int():
		return -1
	var hours := parts[0].to_int()
	var minutes := 0
	if parts.size() == 2 and not parts[1].is_empty():
		if not parts[1].is_valid_int():
			return -1
		minutes = parts[1].to_int()
	if minutes < 0 or minutes >= MINUTES_PER_HOUR:
		return -1
	if hours == 0:
		hours = 24
	var game_minute := (hours - START_HOUR) * MINUTES_PER_HOUR + minutes
	if game_minute < 0 or game_minute > END_MINUTE:
		return -1
	return game_minute


func _end_wait(reached: bool) -> void:
	_wait_target = -1
	wait_ended.emit(reached)


func _apply_settings() -> void:
	seconds_per_game_hour = Settings.real_seconds_per_game_hour
	wait_time_scale = Settings.wait_time_scale


func _on_loop_started(_loop_number: int) -> void:
	reset()
