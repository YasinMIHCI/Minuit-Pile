extends GutTest
## Parcours de la tranche verticale joués comme un joueur (étape 6.6), dans le vrai manoir :
## on se place près des objets, on agit dessus (comme la touche E ou F), on parle aux
## personnages en choisissant les réponses, et on attend (sauts dans le temps, comme l'attente
## assise). Chaque test vérifie comment finit la soirée.
## Les fins de boucle sont seulement notées (Loop.dry_run) : rien ne se recharge pendant le test.

const MANOR_SCENE: String = "res://world/manor/manor.tscn"
## Un endroit de la salle de bal d'où l'on voit l'estrade et la galerie.
const BALLROOM_VIEW: Vector3 = Vector3(-2.0, 0.2, -16.0)
## Un coin de la cuisine, entre la table et la porte de la cour : on voit le fourneau.
const KITCHEN_VIEW: Vector3 = Vector3(26.0, 0.2, -15.6)

var _guard := GlobalStateGuard.new()
var _manor: Node3D
var _player: Player
var _director: EventDirector
var _loop_ends: Array[int] = []
var _endings: Array[StringName] = []


func before_each() -> void:
	_guard.capture()
	Memory.forget_all()
	TranslationServer.set_locale("fr")
	_loop_ends.clear()
	_endings.clear()


func after_each() -> void:
	_unload_manor()
	Clock.seconds_per_game_hour = Settings.real_seconds_per_game_hour
	_guard.restore()


# --- Les parcours -------------------------------------------------------------------

func test_first_evening_without_the_detective() -> void:
	# Le joueur ne fait rien : il regarde la scène de minuit depuis la salle de bal.
	await _start_loop(1)
	await _wait_until("23:30")
	await _go_to(BALLROOM_VIEW)
	await _wait_until("0:05")
	assert_has(_loop_ends, LoopManager.EndReason.TARGET_DIED, "la balle de minuit")
	assert_true(Memory.knows(&"shot_from_gallery"), "il a vu le coup partir de la galerie")
	assert_true(Memory.knows(&"mystery_who_shoots"))


func test_meeting_victor_in_the_avenue() -> void:
	# Étape 6.5 : en boucle 1, Victor attend le détective au milieu de l'allée.
	await _start_loop(1)
	var victor := _npc(&"photographer")
	assert_eq(victor.get_spot_id(), &"cour.allee", "il photographie les arrivées dans l'allée")
	Clock.running = true
	await _go_to(victor.global_position + Vector3(0.0, 0.0, 5.0))
	for i: int in 30:
		if _player.state == Player.State.TALKING:
			break
		await wait_physics_frames(1)
	assert_eq(_player.state, Player.State.TALKING, "Victor l'aborde")
	assert_eq(_player.get_talk_npc(), victor)
	await _advance_until_end()
	assert_true(Memory.knows(&"mission_briefing"), "la mission")
	assert_true(Memory.knows(&"midnight_broadcast"), "le discours de minuit à la radio")
	assert_true(Memory.knows(&"person_photographer"), "sa fiche dans le carnet")
	assert_true(WorldState.is_flag_set(&"photographer.greeted"))
	Clock.running = false


func test_overhearing_the_fountain_in_italian() -> void:
	# Autre chemin vers l'horloge et la galerie : Lucia et Toni se parlent italien à la fontaine.
	# Le joueur se tient dans le passage de la haie, à quelques mètres, et laisse le temps couler.
	await _start_loop(1)
	await _wait_until("18:33")
	await _go_to(Vector3(-0.9, 0.2, -36.8))
	Clock.seconds_per_game_hour = 6.0  # Une minute de jeu = 0,1 s : la conversation dure une seconde.
	Clock.running = true
	for i: int in 40:
		if Memory.knows(&"italian_words_fountain"):
			break
		await wait_seconds(0.1)
	Clock.running = false
	assert_true(WorldState.is_flag_set(&"event.fountain_talk.done"), "ils se retrouvent à la fontaine")
	assert_true(Memory.knows(&"italian_words_fountain"), "orologio, galleria, mezzanotte")


func test_taking_the_revolver_leaves_the_poison() -> void:
	# Couche 1 : on fouille la grande horloge et on prend le revolver avant Lucia.
	await _start_loop(1)
	await _wait_until("20:40")
	await _go_near(&"ClockCase")
	await _use(&"ClockCase")
	assert_true(Memory.knows(&"revolver_in_clock"), "la fouille de l'horloge")
	await _use(&"Revolver")
	assert_true(Pocket.has_item(&"revolver"), "le revolver est dans la poche")
	assert_does_not_have(Loop.dry_run_reasons, LoopManager.EndReason.COVER_BLOWN, "personne ne l'a vu")
	await _go_to(BALLROOM_VIEW)
	await _wait_until("0:05")
	assert_does_not_have(_loop_ends, LoopManager.EndReason.TARGET_DIED, "pas de coup de feu")
	assert_has(_loop_ends, LoopManager.EndReason.TARGET_COLLAPSED, "il s'effondre quand même à 0h03")
	assert_true(Memory.knows(&"master_died_without_bullet"), "il a vu le maître tomber sans balle")


func test_the_whole_slice_in_two_loops() -> void:
	# Boucle 1 : on découvre la cachette du revolver dans l'horloge, puis on regarde minuit.
	await _start_loop(1)
	await _wait_until("20:40")
	await _go_near(&"ClockCase")
	await _use(&"ClockCase")
	await _go_to(BALLROOM_VIEW)
	await _wait_until("0:05")
	assert_true(Memory.knows(&"revolver_in_clock"))

	# Boucle 2 : Victor se souvient ; on fouille la chambre noire avant qu'il y aille.
	await _start_loop(2)
	assert_eq(_npc(&"photographer").get_spot_id(), &"cour.grille_2", "Victor attend à la grille")
	await _wait_until("18:10")
	await _go_near(&"DarkroomKey")
	await _alt_or_use(&"DarkroomKey")
	assert_true(Pocket.has_item(&"darkroom_key"), "la clé de la chambre noire")
	var door := _manor.find_child("DoorChambreNoire", true, false) as Door
	await _go_to(door.global_position + Vector3(-1.2, 0.0, 0.0))
	var door_zone := door.find_children("*", "Interactable", true, false)[0] as Interactable
	door_zone.alt_interact(_player)
	assert_false(door.is_locked(), "la clé ouvre la serrure")
	door_zone.interact(_player)
	assert_true(door.is_open(), "la porte s'ouvre")
	await _go_near(&"Sketch")
	# On referme derrière soi : la cuisine voisine est pleine (les musiciens dînent).
	door_zone.interact(_player)
	assert_false(door.is_open(), "la porte est refermée")
	await _use(&"Sketch")
	assert_true(Memory.knows(&"ring_needle"), "le croquis montre l'aiguille")
	await _alt_use(&"Sketch")
	assert_true(Pocket.has_item(&"needle_sketch"))
	await _go_near(&"Suitcase")
	await _use(&"Suitcase")
	assert_true(Memory.knows(&"ring_unlock_method"), "la notice explique comment déverrouiller")
	assert_does_not_have(Loop.dry_run_reasons, LoopManager.EndReason.COVER_BLOWN)

	# Le maître, seul dans la bibliothèque : le croquis le convainc, puis on désarme l'aiguille.
	await _wait_until("19:05")
	var master := _npc(&"master")
	assert_true(Spot.matches(master.get_spot_id(), &"bibliotheque"), "le maître écrit à la bibliothèque")
	await _go_to(master.global_position + master.global_basis.z * 1.4)
	await _talk(master)
	await _choose("croquis")
	await _advance_while_no_choice()
	assert_true(WorldState.is_flag_set(&"master_trusts_detective"), "il fait confiance au détective")
	await _choose("Déverrouiller")
	await _advance_while_no_choice()
	assert_true(WorldState.is_flag_set(&"ring_needle_disarmed"), "l'aiguille est retirée")
	await _choose("Prendre congé")
	await _advance_until_end()

	# Le revolver, avant que Lucia le reprenne ; puis minuit.
	await _wait_until("20:40")
	await _go_near(&"Revolver")
	await _use(&"Revolver")
	assert_true(Pocket.has_item(&"revolver"))
	await _go_to(BALLROOM_VIEW)
	await _wait_until("0:15")
	assert_does_not_have(_loop_ends, LoopManager.EndReason.TARGET_DIED)
	assert_does_not_have(_loop_ends, LoopManager.EndReason.TARGET_COLLAPSED)
	assert_has(_endings, &"coupable", "le maître parle, mais la radio diffuse le signal : « Le Coupable »")


func test_convincing_lucia_with_the_speech_draft() -> void:
	# Couche 1, autre chemin : qui est Lucia (la pochette du disque), le code du secrétaire
	# (le 12 juin entouré dans l'agenda), le brouillon du vrai discours, puis Lucia seule.
	await _start_loop(1)
	await _wait_until("18:05")
	await _go_near(&"RecordSleeve")
	await _use(&"RecordSleeve")
	assert_true(Memory.knows(&"singer_true_identity"), "la chanteuse est Lucia Bellandi")
	await _go_near(&"Secretaire/AgendaBook")
	await _use(&"Secretaire/AgendaBook")
	assert_true(Memory.knows(&"agenda_june_12"), "le 12 juin entouré")
	await _go_near(&"Secretaire/Lock")
	_zone(&"Secretaire/Lock").interact(_player)
	await wait_process_frames(2)
	var code_view := _player.get_code_lock_view()
	assert_true(code_view.is_open, "la serrure à code")
	assert_true(code_view.submit_code("1206"), "1206 ouvre le secrétaire")
	await _close_views()
	await _use(&"Secretaire/SpeechDraft")
	assert_true(Memory.knows(&"master_turned"), "le vrai discours : il va dénoncer les Horlogers")
	await _alt_use(&"Secretaire/SpeechDraft")
	assert_true(Pocket.has_item(&"speech_draft"))
	assert_does_not_have(Loop.dry_run_reasons, LoopManager.EndReason.COVER_BLOWN, "personne ne l'a vu")
	await _wait_until("18:55")
	var lucia := _npc(&"singer")
	assert_true(Spot.matches(lucia.get_spot_id(), &"loge"), "Lucia se prépare dans sa loge")
	await _go_to(lucia.global_position + lucia.global_basis.z * 1.2)
	await _talk(lucia)
	await _choose("brouillon")
	await _advance_while_no_choice()
	assert_true(WorldState.is_flag_set(&"singer_convinced"), "Lucia renonce")
	await _choose("Prendre congé")
	await _advance_until_end()
	await _go_to(BALLROOM_VIEW)
	await _wait_until("0:05")
	assert_does_not_have(_loop_ends, LoopManager.EndReason.TARGET_DIED, "elle ne tire pas")
	assert_has(_loop_ends, LoopManager.EndReason.TARGET_COLLAPSED, "le poison reste")


func test_telling_victor_about_the_file_gets_simone_killed() -> void:
	# Boucle 1 : on trouve le dossier noir de Simone. Boucle 2 : on le raconte à Victor, à la grille.
	await _start_loop(1)
	await _wait_until("21:31")
	await _go_near(&"Hatbox")
	await _use(&"Hatbox")
	assert_true(Memory.knows(&"dossier_handover"), "le dossier noir dans le carton à chapeau")
	await _start_loop(2)
	var victor := _npc(&"photographer")
	await _go_to(victor.global_position + Vector3(0.0, 0.0, 1.5))
	await _talk(victor)
	await _choose("Parler de")
	await _choose(MemoryLibrary.get_title(&"dossier_handover"))
	await _advance_while_no_choice()
	await _choose("Prendre congé")
	await _advance_until_end()
	assert_true(WorldState.is_flag_set(&"photographer.knows_dossier"), "il n'oublie jamais ce qu'on lui dit")
	await _wait_until("22:15")
	assert_true(WorldState.is_flag_set(&"journalist_dead"), "il a attiré Simone à la chambre noire")
	await _go_to(_npc(&"journalist").global_position + Vector3(0.0, 0.0, 1.0))
	await wait_physics_frames(5)
	assert_true(Memory.knows(&"journalist_found_dead"), "on découvre son corps")
	assert_false(Memory.knows(&"photographer_knew_dossier"), "on le lui avait dit ce soir : rien d'étrange")


func test_tearing_the_ring_off_breaks_the_beacon() -> void:
	await _start_loop(1)
	Memory.learn(&"ring_needle")  # Le croquis de la chambre noire (voir le parcours complet).
	await _wait_until("19:05")
	var master := _npc(&"master")
	await _go_to(master.global_position + master.global_basis.z * 1.4)
	await _talk(master)
	await _choose("arracher")
	await _advance_until_end()
	assert_has(Loop.dry_run_reasons, LoopManager.EndReason.BEACON_BROKEN, "la balise cassée arrête la boucle")
	assert_true(Memory.knows(&"ring_lock"), "la chevalière était verrouillée")


func test_lending_the_watch_to_victor_ends_the_game() -> void:
	await _start_loop(2)
	var victor := _npc(&"photographer")
	await _go_to(victor.global_position + Vector3(0.0, 0.0, 1.5))
	await _talk(victor)
	await _choose("prêter ta montre")
	await _choose("Lui donner la montre")
	await _advance_until_end()
	assert_has(Loop.dry_run_endings, &"minuit_pile", "la fin « Minuit pile »")


func test_from_loop_two_victor_wants_the_watch() -> void:
	# Dès la boucle 2, Victor rejoue son accueil à la grille, mot pour mot… puis veut ta montre.
	await _start_loop(2)
	var victor := _npc(&"photographer")
	assert_eq(victor.get_spot_id(), &"cour.grille_2", "il attend à la grille")
	Clock.running = true
	await _go_to(victor.global_position + Vector3(0.0, 0.0, -3.0))
	for i: int in 30:
		if _player.state == Player.State.TALKING:
			break
		await wait_physics_frames(1)
	Clock.running = false
	assert_eq(_player.state, Player.State.TALKING, "Victor l'aborde, comme la première fois")
	await _choose("Garder ta montre")
	await _advance_until_end()
	assert_true(Memory.knows(&"mission_briefing"), "la même mission")
	assert_true(Memory.knows(&"photographer_wants_watch"), "il a voulu régler ta montre")
	assert_false(Memory.knows(&"photographer_remembers"), "il ne s'est pas trahi pour autant")
	assert_does_not_have(Loop.dry_run_endings, &"minuit_pile", "on a gardé la montre")


func test_retelling_victor_makes_him_slip() -> void:
	# On peut lui redire ce qu'il sait déjà : il fait mine de l'apprendre… et finit par se trahir.
	Memory.learn(&"singer_plan")
	await _start_loop(2)
	await _tell_victor(&"singer_plan")
	assert_true(Memory.knows(&"told_photographer_singer"), "il n'oublie jamais ce qu'on lui dit")
	assert_false(Memory.knows(&"photographer_slip"), "la première fois, rien de suspect")
	await _tell_victor(&"singer_plan")
	assert_false(Memory.knows(&"photographer_slip"), "la même soirée : « tu me l'as déjà dit »")
	await _start_loop(3)
	await _tell_victor(&"singer_plan")
	assert_true(Memory.knows(&"photographer_slip"), "une autre soirée : il connaît la suite")
	assert_true(Memory.knows(&"mystery_victor_knows"), "une question dans le carnet")
	assert_false(Memory.knows(&"photographer_remembers"), "une seule erreur ne suffit pas")


func test_simone_dies_though_victor_was_not_told_tonight() -> void:
	# Ce qu'on lui a raconté dans une autre soirée, il s'en sert dans celle-ci.
	Memory.learn(&"dossier_handover")
	Memory.learn(&"told_photographer_dossier")
	await _start_loop(3)
	await _wait_until("22:15")
	assert_true(WorldState.is_flag_set(&"journalist_dead"), "il a attiré Simone à la chambre noire")
	await _go_to(_npc(&"journalist").global_position + Vector3(0.0, 0.0, 1.0))
	await wait_physics_frames(5)
	assert_true(Memory.knows(&"photographer_knew_dossier"), "ce soir, je ne lui avais rien dit")
	assert_true(Memory.knows(&"mystery_victor_knows"))
	Memory.learn(&"photographer_slip")
	assert_true(Memory.knows(&"photographer_remembers"), "deux erreurs : il revit la soirée, lui aussi")


func test_victor_who_saw_the_shot_talks_too_much_on_the_phone() -> void:
	Memory.learn(&"shot_from_gallery")  # Victor était dans la salle de bal à minuit, lui aussi.
	await _start_loop(2)
	WorldState.set_flag(&"photographer.greeted", true, 0)  # On l'a déjà croisé à la grille.
	await _wait_until("18:56")
	var victor := _npc(&"photographer")
	assert_eq(victor.get_spot_id(), &"hall.telephone", "il attend près du téléphone")
	await _go_to(victor.global_position + victor.global_basis.z * 2.0)
	Clock.seconds_per_game_hour = 6.0
	Clock.running = true
	for i: int in 60:
		if Memory.knows(&"photographer_phone_lucia"):
			break
		await wait_seconds(0.1)
	Clock.running = false
	assert_true(WorldState.is_flag_set(&"event.photographer_phone_again.done"), "il téléphone")
	assert_false(WorldState.is_flag_set(&"event.photographer_phone.done"), "une seule fois")
	assert_true(Memory.knows(&"photographer_phone"), "la chevalière, minuit pile")
	assert_true(Memory.knows(&"photographer_phone_lucia"), "« l'Italienne, sur la galerie… je m'en occupe »")


func test_from_loop_two_victor_burns_the_sketch() -> void:
	# Boucle 2 : vers 19h30, il brûle ses papiers au fourneau, dont le croquis de l'aiguille.
	await _start_loop(2)
	await _wait_until("19:25")
	await _go_to(KITCHEN_VIEW)
	await _wait_until("19:37")
	assert_true(WorldState.is_flag_set(&"darkroom_papers_burned"), "il a brûlé ses papiers")
	assert_true(Memory.knows(&"photographer_burning"), "on l'a vu faire, depuis la cuisine")
	assert_false(_zone(&"Sketch").is_available(), "le croquis n'est plus sur l'établi")
	await _wait_until("19:50")  # Il est reparti vers la salle à manger.
	await _go_near(&"Ashes")
	await _use(&"Ashes")
	assert_true(Memory.knows(&"burnt_papers"), "un coin a échappé au feu")


# --- Outils du parcours ------------------------------------------------------------------

## Charge le manoir pour une nouvelle boucle (ce qu'il y a dans la tête du joueur est gardé).
func _start_loop(loop_number: int) -> void:
	_unload_manor()
	_loop_ends.clear()
	_endings.clear()
	Loop.loop_number = loop_number
	Loop.restart_current_loop()
	_manor = (load(MANOR_SCENE) as PackedScene).instantiate() as Node3D
	(_manor.get_node(^"Story/TaxiIntro") as TaxiIntro).autostart = false
	add_child(_manor)
	_player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	_director = _manor.get_node(^"EventDirector") as EventDirector
	_director.loop_end_requested.connect(func(reason: LoopManager.EndReason) -> void: _loop_ends.append(reason))
	_director.ending_requested.connect(func(ending_id: StringName) -> void: _endings.append(ending_id))
	Clock.running = false
	await wait_physics_frames(3)


func _unload_manor() -> void:
	if _manor != null and is_instance_valid(_manor):
		remove_child(_manor)
		_manor.free()
	_manor = null


## Attend jusqu'à l'heure dite (« 0:05 » = minuit cinq), comme assis dans un fauteuil.
func _wait_until(time_text: String) -> void:
	var target := GameClock.parse_time(time_text)
	assert_gt(target, Clock.minute, "on attend jusqu'à " + time_text)
	Clock.set_minute(target)
	await wait_physics_frames(3)


func _npc(character_id: StringName) -> Npc:
	return Npc.get_all(get_tree()).get(character_id)


## Un objet par son nom (« Revolver »), ou par le nom de son meuble (« Secretaire/Lock »).
func _zone(zone_name: StringName) -> Interactable:
	var roots: Array[Node] = [_manor]
	var name_text := String(zone_name)
	if "/" in name_text:
		# Plusieurs nœuds peuvent porter le nom du meuble (un spot, un décor) : on garde celui
		# qui contient l'objet cherché.
		roots.assign(_manor.find_children(name_text.get_slice("/", 0), "", true, false))
		name_text = name_text.get_slice("/", 1)
	var found: Array[Node] = []
	for root: Node in roots:
		found = root.find_children(name_text, "Interactable", true, false)
		if not found.is_empty():
			break
	assert_false(found.is_empty(), "l'objet %s existe" % zone_name)
	return found[0] as Interactable if not found.is_empty() else null


## Se place devant un objet (à un pas, du côté de sa face avant).
func _go_near(zone_name: StringName) -> void:
	var zone := _zone(zone_name)
	await _go_to(zone.global_position - zone.global_basis.z * 0.9)


func _go_to(target: Vector3) -> void:
	_player.teleport_to(Transform3D(Basis.IDENTITY, target))
	await wait_physics_frames(3)


## Agit sur l'objet (touche E), puis referme ce qui s'est ouvert (document, objet en main).
func _use(zone_name: StringName) -> void:
	var zone := _zone(zone_name)
	assert_true(zone.is_available(), "on peut agir sur %s" % zone_name)
	zone.interact(_player)
	await _close_views()


## La deuxième action (touche F) : prendre l'objet qu'on vient de lire.
func _alt_use(zone_name: StringName) -> void:
	var zone := _zone(zone_name)
	assert_true(zone.is_available(), "on peut agir sur %s" % zone_name)
	zone.alt_interact(_player)
	await _close_views()


## Pour un objet qu'on prend directement (une clé) : l'action principale est « prendre ».
func _alt_or_use(zone_name: StringName) -> void:
	var zone := _zone(zone_name)
	if zone.get_alt_prompt_text().is_empty():
		await _use(zone_name)
	else:
		await _alt_use(zone_name)


func _close_views() -> void:
	await wait_process_frames(2)
	if _player.get_document_view().is_open:
		_player.get_document_view().close()
	var examine := _player.get_node(^"ExamineView") as ExamineView
	if examine.is_open:
		examine.close()
	if _player.get_code_lock_view().is_open:
		_player.get_code_lock_view().close()
	await wait_process_frames(2)
	assert_eq(_player.state, Player.State.FREE, "le joueur a de nouveau les mains libres")


## Raconte à Victor ce souvenir (« Parler de… »), puis prend congé.
func _tell_victor(memory_id: StringName) -> void:
	var victor := _npc(&"photographer")
	await _go_to(victor.global_position + Vector3(0.0, 0.0, 1.5))
	await _talk(victor)
	await _choose("Parler de")
	await _choose(MemoryLibrary.get_title(memory_id))
	await _advance_while_no_choice()
	await _choose("Prendre congé")
	await _advance_until_end()


func _talk(npc: Npc) -> void:
	_player.talk(npc)
	var balloon := _player.get_dialogue_balloon()
	for i: int in 60:
		if balloon.is_open() and balloon.get_current_line() != null:
			return
		await wait_process_frames(1)
	fail_test("la conversation ne s'ouvre pas")


## Passe les répliques jusqu'à un choix de réponses (ou la fin).
func _advance_while_no_choice() -> void:
	var balloon := _player.get_dialogue_balloon()
	for i: int in 30:
		if not balloon.is_open() or not balloon.get_choice_texts().is_empty():
			return
		await _advance(-1)


func _advance_until_end() -> void:
	var balloon := _player.get_dialogue_balloon()
	for i: int in 40:
		if not balloon.is_open():
			return
		await _advance(-1)
	fail_test("la conversation ne se termine pas")


## Choisit la réponse qui contient ce texte.
func _choose(fragment: String) -> void:
	await _advance_while_no_choice()
	var choices := _player.get_dialogue_balloon().get_choice_texts()
	for index: int in choices.size():
		if fragment in choices[index]:
			await _advance(index)
			return
	fail_test("pas de réponse « %s » parmi %s" % [fragment, choices])


func _advance(choice: int) -> void:
	var balloon := _player.get_dialogue_balloon()
	var before := balloon.get_current_line()
	if balloon.is_typing():
		balloon.advance()
	balloon.advance(choice)
	for i: int in 30:
		if not balloon.is_open() or balloon.get_current_line() != before:
			return
		await wait_process_frames(1)
