extends GutTest
## L'intro en taxi (étape 6.3) : la montre n'est pas armée tant que le détective n'est pas
## descendu ; descendre lui rend la main ; refuser de descendre mène à la fin « Le Taxi ».

const MANOR_SCENE: String = "res://world/test_manor/test_manor.tscn"
const TAXI_DIALOGUE: String = "res://data/dialogues/taxi.dialogue"

var _guard := GlobalStateGuard.new()
var _manor: Node3D
var _intro: TaxiIntro
var _player: Player
var _balloon: DialogueBalloon


func before_each() -> void:
	_guard.capture()
	WorldState.reset()
	TranslationServer.set_locale("fr")
	_manor = (load(MANOR_SCENE) as PackedScene).instantiate() as Node3D
	_intro = TaxiIntro.new()
	_intro.autostart = false
	_intro.dialogue = load(TAXI_DIALOGUE) as DialogueResource
	_intro.drive_seconds = 0.5
	_intro.title_seconds = 0.2
	_manor.add_child(_intro)
	add_child(_manor)
	_player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	_balloon = _player.get_dialogue_balloon()
	Clock.running = true


func after_each() -> void:
	_intro.active = false
	_balloon.close()
	remove_child(_manor)
	_manor.free()
	_guard.restore()


func test_the_watch_is_not_armed_in_the_taxi() -> void:
	_intro.start()
	assert_true(_intro.active)
	assert_false(Clock.running, "l'heure ne tourne pas dans le taxi")
	assert_true(_player.frozen, "le détective est assis dans le taxi")
	await _wait_open()
	assert_true(_balloon.is_open(), "Gégène parle")
	assert_eq(_balloon.get_current_line().character, "taxi_driver")
	await wait_seconds(0.3)
	assert_false(Clock.running, "toujours pas armée pendant la conversation")


func test_getting_out_arms_the_watch() -> void:
	_intro.start()
	await _wait_open()
	await _say()  # « Vous êtes de la famille ? »
	await _say(0)  # « Je suis invité »
	await _say()  # le beau monde
	await _say()  # la grille
	await _say()  # « Vous descendez ? »
	assert_eq(_balloon.get_choice_texts().size(), 2)
	await _say(0)  # « Descendre du taxi »
	await _say()  # fin du dialogue
	# Le taxi finit sa course (au moins 1,2 seconde) avant que le détective descende.
	for i: int in 40:
		if not _intro.active:
			break
		await wait_seconds(0.1)
	assert_false(_intro.active, "l'intro est finie")
	assert_true(WorldState.is_flag_set(TaxiIntro.GOT_OUT_FLAG))
	assert_true(Clock.running, "la montre est armée")
	assert_false(_player.frozen, "le joueur a la main")
	assert_eq(_player.state, Player.State.FREE)


func test_staying_in_the_taxi_leads_to_the_taxi_ending() -> void:
	_intro.start()
	await _wait_open()
	await _say()
	await _say(1)  # « Je travaille »
	await _say()
	await _say()
	await _say()
	await _say(1)  # « Rester assis »
	await _say()  # fin : Gégène reprend
	for i: int in 30:
		if _balloon.is_open() and _balloon.get_choice_texts().size() == 3:
			break
		await wait_process_frames(1)
	assert_eq(_balloon.get_choice_texts().size(), 3, "Gégène insiste, avec une troisième réponse")
	assert_true(_intro.active, "toujours dans le taxi")
	await _say(2)  # « Ramenez-moi à Senlis. »
	await _say()
	assert_has(Loop.dry_run_endings, &"taxi", "la fin secrète « Le Taxi »")
	assert_false(WorldState.is_flag_set(TaxiIntro.GOT_OUT_FLAG), "jamais descendu")


func _wait_open() -> void:
	for i: int in 120:
		if _balloon.is_open() and _balloon.get_current_line() != null:
			return
		await wait_process_frames(1)


## Passe à la suite (ou choisit une réponse, comptée à partir de 0) et attend la ligne suivante.
func _say(choice: int = -1) -> void:
	var before := _balloon.get_current_line()
	if _balloon.is_typing():
		_balloon.advance()
	_balloon.advance(choice)
	for i: int in 30:
		if not _balloon.is_open() or _balloon.get_current_line() != before:
			return
		await wait_process_frames(1)
