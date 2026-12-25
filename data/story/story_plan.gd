class_name StoryPlan
## Le scénario du manoir, en un seul fichier lisible : les personnages et leurs emplois du temps,
## les événements du monde, les conversations écoutables, et les fiches de souvenirs et d'objets
## qui leur servent. C'est la source : l'outil tools/story/build_story.gd en fabrique les
## ressources (characters/<id>/<id>.tres, data/events/manor/, data/conversations/manor/,
## data/memories/, data/items/) et range les personnages, les événements et les nœuds
## d'histoire dans le manoir.
## Ne pas modifier ces ressources à la main : changer ce fichier, puis relancer l'outil.
##
## Les heures s'écrivent t("23:40") (minuit et après : t("00:03")). La journée va de 9h00 à 0h15
## (docs/chronologie.md).
## Une ligne d'emploi du temps : [heure, spot, activité] ou [heure, spot, activité, requis, interdits].
##   Activité « away » : le personnage n'est pas encore arrivé (ou il est reparti), il est caché.
## « deaths » : [heure, spot, drapeau] ; quand le drapeau est levé, le personnage est mort à ce
##   spot, et ses lignes suivantes sont ignorées (le drapeau est ajouté à leurs interdits).
## Un événement : {"id", "at": heure (ou -1), "on": drapeau déclencheur, "req": [...], "forbid": [...],
##   "who": [[personnage, spot ou pièce, "cancel"?]], "delay": minutes, "effects": [...]}.
##   Effets : ["flag", nom] · ["unflag", nom] · ["end", raison, secondes] · ["ending", fin, secondes]
##   · ["day_end", secondes] (la fin se choisit d'après les drapeaux, voir EndingRules).
##   Les raisons de fin s'écrivent en minuscules (« target_died »).

const CONVERSATIONS_DIR: String = "res://data/conversations/manor/"
## Le personnage n'est pas là (pas encore arrivé, ou reparti) : caché au bout de l'avenue.
const AWAY: String = "away"
const AWAY_SPOT: String = "avenue.arret"


## Minute de jeu d'une heure « 23:40 » (9h00 = 0 ; minuit et quart = 915).
static func t(time_text: String) -> int:
	var parts := time_text.split(":")
	var hours := parts[0].to_int()
	var minutes := parts[1].to_int()
	if hours < 9:
		hours += 24
	return (hours - 9) * 60 + minutes


# --- Les personnages ---------------------------------------------------------------------------

static func characters() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	list.append_array(_family())
	list.append_array(_guests())
	list.append_array(_staff())
	list.append_array(_band())
	return list


## Le maître, sa famille et le personnel de la maison qui compte dans l'intrigue.
static func _family() -> Array[Dictionary]:
	return [
		{
			"id": "master", "node": "Master", "name": "NPC_MASTER", "color": Color(0.13, 0.15, 0.27), "pitch": 0.85,
			"intro": "person_master",
			"schedule": [
				[t("09:00"), "cour.perron", "welcome"],
				[t("09:20"), "salle_a_manger.table_bout", "eat"],
				[t("10:00"), "salle_de_bal.regie_2", "talk"],
				[t("10:30"), "bureau.bureau", "write"],
				[t("11:35"), "hall.accueil", "welcome"],
				[t("12:00"), "salon.centre", "drink"],
				[t("12:30"), "salle_a_manger.table_bout", "eat"],
				[t("14:00"), "salon.cheminee", "talk"],
				[t("14:28"), "hall.accueil", "welcome"],
				[t("14:40"), "salon.cheminee", "talk"],
				[t("15:30"), "serre.banc", "talk"],
				[t("16:00"), "bureau.bureau", "write"],
				[t("17:35"), "chambre_maitre.coiffeuse", "dress"],
				[t("18:12"), "salle_de_bal.pupitre", "speech_rehearsal"],
				[t("18:40"), "bibliotheque.secretaire", "write"],
				[t("19:28"), "salon.cheminee", "drink"],
				[t("19:56"), "salle_a_manger.table_bout", "eat"],
				[t("20:44"), "bibliotheque.table", "talk"],
				[t("21:20"), "fumoir.bar", "smoke"],
				[t("21:56"), "salle_de_bal.piste", "dance"],
				[t("22:20"), "salle_de_bal.pied_estrade", "listen"],
				[t("23:02"), "bibliotheque.secretaire", "take_speech"],
				[t("23:22"), "salle_de_bal.estrade_piano", "check_time"],
				[t("23:45"), "salle_de_bal.pupitre", "speech"],
				[t("00:00"), "salle_de_bal.pupitre", "dead", ["master_shot"]],
				[t("00:00"), "salle_de_bal.pupitre", "dead", ["cellar_exploded"]],
				[t("00:03"), "salle_de_bal.pupitre", "collapsed", ["master_collapsed"]],
			],
		},
		{
			"id": "wife", "node": "Wife", "name": "NPC_WIFE", "color": Color(0.55, 0.42, 0.6), "pitch": 1.3,
			"intro": "person_wife",
			"schedule": [
				[t("09:00"), "chambre_madame.coiffeuse", "dress"],
				[t("09:20"), "salle_a_manger.table_1", "eat"],
				[t("10:00"), "serre.orchidees", "walk"],
				[t("10:45"), "salon.canape_2", "write"],
				[t("11:35"), "hall.accueil_2", "welcome"],
				[t("12:00"), "salon.canape_2", "drink"],
				[t("12:30"), "salle_a_manger.table_1", "eat"],
				[t("14:00"), "salon.canape_2", "drink"],
				[t("15:00"), "terrasse.balustrade_2", "smoke"],
				[t("16:15"), "salon.canape_2", "talk"],
				[t("16:55"), "jardin.kiosque_2", "talk"],
				[t("17:30"), "chambre_madame.coiffeuse", "dress"],
				[t("19:22"), "salon.canape_2", "drink"],
				[t("19:52"), "salle_a_manger.table_1", "eat"],
				[t("20:52"), "salon.canape_2", "drink"],
				[t("21:56"), "salle_de_bal.piste_4", "dance"],
				[t("23:00"), "salle_de_bal.buffet_3", "drink"],
				[t("23:26"), "serre.banc", "confront", ["wife_knows_plot"]],
				[t("23:44"), "salle_de_bal.assistance_4", "listen"],
			],
			"deaths": [[t("23:35"), "serre.banc", "wife_dead"]],
		},
		{
			"id": "heir", "node": "Heir", "name": "NPC_HEIR", "color": Color(0.3, 0.45, 0.62), "pitch": 1.1,
			"intro": "person_heir",
			"schedule": [
				[t("09:00"), "chambre_julien.lit", "sleep"],
				[t("10:30"), "fumoir.billard", "play"],
				[t("11:30"), "cour.voitures", "work"],
				[t("12:40"), "salle_a_manger.table_9", "eat"],
				[t("14:00"), "bibliotheque.fenetre", "rehearse"],
				[t("14:20"), "cour.voitures", "work"],
				[t("15:30"), "serre.banc_2", "talk"],
				[t("16:00"), "chambre_julien.lit", "drink"],
				[t("17:25"), "terrasse.balustrade", "talk"],
				[t("18:00"), "chambre_julien.table", "dress"],
				[t("19:22"), "salon.fenetre_2", "drink"],
				[t("19:52"), "salle_a_manger.table_10", "eat"],
				[t("20:52"), "salon.fenetre_2", "drink"],
				[t("21:28"), "fumoir.fauteuils_3", "talk"],
				[t("21:56"), "salle_de_bal.piste_5", "dance"],
				[t("23:00"), "salle_de_bal.buffet_4", "drink"],
				[t("23:36"), "salle_de_bal.galerie_milieu", "talk", ["heir_refuses"], ["heir_protected"]],
				[t("23:44"), "salle_de_bal.assistance_5", "listen"],
			],
			"deaths": [[t("23:42"), "salle_de_bal.sous_galerie", "heir_dead"]],
		},
		{
			"id": "butler", "node": "Butler", "name": "NPC_BUTLER", "color": Color(0.08, 0.08, 0.09), "pitch": 0.8,
			"intro": "person_butler", "staff": true,
			"schedule": [
				[t("09:00"), "cour.perron_gauche", "welcome"],
				[t("09:20"), "salle_a_manger.service", "serve"],
				[t("10:00"), "hall.horloge_2", "wind_clock"],
				[t("10:15"), "office.argenterie", "work"],
				[t("10:45"), "salon.gueridon", "work"],
				[t("11:35"), "hall.accueil_3", "welcome"],
				[t("12:00"), "salon.service", "serve"],
				[t("12:30"), "salle_a_manger.service", "serve"],
				[t("14:00"), "office.table", "work"],
				[t("14:08"), "cour.grille", "wait"],
				[t("14:40"), "hall.accueil_3", "serve"],
				[t("15:10"), "cave.vins", "fetch"],
				[t("15:20"), "office.table", "work"],
				[t("16:55"), "bureau.visiteur", "serve"],
				[t("17:25"), "office.table", "work"],
				[t("18:00"), "couloir_etage.milieu", "check"],
				[t("18:15"), "office.table", "work"],
				[t("19:22"), "salon.centre", "serve"],
				[t("19:52"), "salle_a_manger.service", "serve"],
				[t("20:52"), "office.table", "work"],
				[t("21:20"), "fumoir.bar_service", "serve"],
				[t("21:52"), "salle_de_bal.buffet_2", "serve"],
				[t("23:08"), "hall.horloge_2", "wind_clock", ["event.clock_winding.cancelled"]],
				[t("23:26"), "salle_de_bal.pied_estrade_2", "wait"],
				[t("23:45"), "salle_de_bal.porte", "wait"],
				[t("00:00"), "salle_de_bal.pied_estrade", "panic", ["master_shot"]],
				[t("00:03"), "salle_de_bal.pupitre_2", "help", ["master_collapsed"]],
			],
			"deaths": [[t("23:12"), "hall.escalier", "butler_dead"]],
		},
		{
			"id": "valet", "node": "Valet", "name": "NPC_VALET", "color": Color(0.2, 0.2, 0.22), "pitch": 1.0,
			"intro": "person_valet", "staff": true,
			"schedule": [
				[t("09:00"), "chambre_maitre.armoire", "work"],
				[t("10:00"), "office.table_2", "work"],
				[t("12:00"), "cuisine.banc_2", "eat"],
				[t("12:45"), "chambre_maitre.armoire", "work"],
				[t("14:00"), "office.table_2", "work"],
				[t("17:30"), "chambre_maitre.armoire", "help"],
				[t("18:30"), "office.table_2", "work"],
			],
		},
	]


## Les invités (les quatre conjurés, la journaliste, le docteur et les invités secondaires).
static func _guests() -> Array[Dictionary]:
	return [
		{
			"id": "deputy", "node": "Deputy", "name": "NPC_DEPUTY", "color": Color(0.33, 0.12, 0.12), "pitch": 0.78,
			"intro": "person_deputy",
			"schedule": [
				[t("09:00"), "chambre_depute.cheminee", "shave"],
				[t("09:20"), "salle_a_manger.table_2", "eat"],
				[t("10:00"), "fumoir.fauteuils", "read"],
				[t("10:55"), "bureau.visiteur", "talk"],
				[t("11:30"), "jardin.allee", "walk"],
				[t("12:00"), "salon.cheminee", "drink"],
				[t("12:30"), "salle_a_manger.table_2", "eat"],
				[t("14:00"), "fumoir.fauteuils", "talk"],
				[t("14:58"), "hall.telephone", "phone"],
				[t("15:15"), "fumoir.fauteuils", "smoke"],
				[t("15:30"), "salon.foyer", "talk"],
				[t("16:55"), "jardin.kiosque", "talk"],
				[t("17:30"), "fumoir.bar", "drink"],
				[t("18:00"), "chambre_depute.cheminee", "dress"],
				[t("19:22"), "salon.invites_3", "drink"],
				[t("19:52"), "salle_a_manger.table_3", "eat"],
				[t("20:52"), "fumoir.bar_2", "drink"],
				[t("21:28"), "fumoir.fauteuils", "talk"],
				[t("21:42"), "cour.voitures", "talk"],
				[t("21:58"), "salle_de_bal.regie_3", "talk"],
				[t("22:20"), "salle_de_bal.piste_6", "dance"],
				[t("22:35"), "fumoir.fauteuils", "talk", ["event.italian_song.done"]],
				[t("23:00"), "fumoir.bar_2", "wait"],
				[t("23:26"), "serre.banc_2", "talk", ["wife_knows_plot"]],
				[t("23:36"), "salle_de_bal.galerie_milieu_2", "talk", ["heir_refuses"], ["heir_protected"]],
				[t("23:44"), "salle_de_bal.assistance_7", "listen"],
			],
		},
		{
			"id": "banker", "node": "Banker", "name": "NPC_BANKER", "color": Color(0.36, 0.33, 0.2), "pitch": 0.9,
			"intro": "person_banker", "speed": 2.2,
			"schedule": [
				[t("09:00"), "chambre_banquier.table", "count"],
				[t("09:20"), "salle_a_manger.table_3", "eat"],
				[t("10:00"), "bibliotheque.fauteuil", "read"],
				[t("10:58"), "salon.fauteuil_2", "rest"],
				[t("12:00"), "salon.fauteuil_2", "drink"],
				[t("12:30"), "salle_a_manger.table_3", "eat"],
				[t("14:00"), "fumoir.fauteuils_2", "talk"],
				[t("14:40"), "chambre_banquier.table", "work"],
				[t("15:00"), "bibliotheque.fauteuil", "sleep"],
				[t("16:31"), "hall.telephone", "phone"],
				[t("17:00"), "fumoir.billard", "play"],
				[t("18:00"), "chambre_banquier.table", "dress"],
				[t("19:22"), "salon.fauteuil_2", "drink"],
				[t("19:52"), "salle_a_manger.table_4", "eat"],
				[t("20:52"), "fumoir.billard", "drink"],
				[t("21:20"), "chambre_banquier.table", "rest"],
				[t("21:40"), "salle_de_bal.buffet_5", "drink"],
				[t("23:44"), "salle_de_bal.assistance_8", "listen"],
			],
			"deaths": [[t("21:30"), "chambre_banquier.table", "banker_dead"]],
		},
		{
			"id": "diplomat", "node": "Diplomat", "name": "NPC_DIPLOMAT", "color": Color(0.15, 0.3, 0.22), "pitch": 0.95,
			"intro": "person_diplomat",
			"schedule": [
				[t("09:00"), "chambre_diplomate.fenetre", "write"],
				[t("09:20"), "salle_a_manger.table_4", "eat"],
				[t("10:00"), "serre.orchidees_2", "walk"],
				[t("11:00"), "jardin.fontaine", "walk"],
				[t("12:00"), "salon.fenetre", "drink"],
				[t("12:30"), "salle_a_manger.table_4", "eat"],
				[t("14:00"), "salon.fenetre", "drink"],
				[t("15:30"), "bibliotheque.fauteuil_2", "read"],
				[t("15:58"), "hall.telephone", "phone"],
				[t("16:30"), "serre.orchidees", "walk"],
				[t("18:00"), "chambre_diplomate.fenetre", "dress"],
				[t("19:22"), "salon.invites_4", "drink"],
				[t("19:52"), "salle_a_manger.table_7", "eat"],
				[t("20:52"), "fumoir.billard_2", "drink"],
				[t("21:56"), "salle_de_bal.buffet_6", "watch"],
				[t("22:34"), "fumoir.fauteuils_2", "talk", ["event.italian_song.done"]],
				[t("23:00"), "salle_de_bal.buffet_6", "watch"],
				[t("23:44"), "salle_de_bal.assistance_9", "listen"],
			],
		},
		{
			"id": "journalist", "node": "Journalist", "name": "NPC_JOURNALIST", "color": Color(0.2, 0.36, 0.29), "pitch": 1.25,
			"intro": "person_journalist", "cover": "NPC_JOURNALIST_COVER", "true_name": "journalist_true_identity",
			"schedule": [
				[0, AWAY_SPOT, AWAY],
				[t("11:38"), "hall.centre", "arrive"],
				[t("12:00"), "salon.canape", "talk"],
				[t("12:30"), "salle_a_manger.table_5", "eat"],
				[t("14:00"), "salon.canape", "drink"],
				[t("14:28"), "hall.centre", "watch"],
				[t("15:00"), "bibliotheque.table_2", "write"],
				[t("15:40"), "couloir_famille.milieu", "snoop"],
				[t("16:00"), "salon.canape", "read"],
				[t("16:58"), "jardin.allee", "watch"],
				[t("17:25"), "terrasse.balustrade_3", "talk"],
				[t("18:00"), "chambre_journaliste.armoire", "dress"],
				[t("18:26"), "bibliotheque.table_2", "write"],
				[t("18:58"), "salon.canape", "read"],
				[t("19:52"), "salle_a_manger.table_5", "eat"],
				[t("20:44"), "bibliotheque.table_2", "listen"],
				[t("21:18"), "hall.vestiaire", "hide"],
				[t("21:34"), "salon.canape", "read"],
				[t("21:56"), "chambre_noire.cuves", "follow", ["event.journalist_lure.done"]],
				[t("21:58"), "salle_de_bal.piste_2", "watch", [], ["event.journalist_lure.done"]],
				[t("22:20"), "salle_de_bal.piste_2", "watch"],
				[t("23:46"), "salle_de_bal.assistance_1", "listen"],
				[t("00:00"), "salle_de_bal.pied_estrade_2", "panic", ["master_shot"]],
			],
			"deaths": [[t("22:10"), "chambre_noire.cuves", "journalist_dead"]],
		},
		{
			"id": "doctor", "node": "Doctor", "name": "NPC_DOCTOR", "color": Color(0.5, 0.5, 0.52), "pitch": 0.9,
			"intro": "person_doctor",
			"schedule": [
				[0, AWAY_SPOT, AWAY],
				[t("10:45"), "hall.attente_3", "arrive"],
				[t("10:58"), "salon.medecin", "talk"],
				[t("12:00"), "salon.invites_5", "drink"],
				[t("12:30"), "salle_a_manger.table_6", "eat"],
				[t("14:00"), "salon.invites_5", "drink"],
				[t("16:00"), "chambre_docteur.fauteuil", "sleep"],
				[t("19:22"), "salon.medecin", "drink"],
				[t("19:52"), "salle_a_manger.table_8", "eat"],
				[t("20:52"), "salon.invites_5", "drink"],
				[t("21:56"), "salle_de_bal.chaise", "sit"],
				[t("23:25"), "cour.grille", "leave", [], ["doctor_stays"]],
				[t("23:33"), AWAY_SPOT, AWAY, [], ["doctor_stays"]],
				[t("23:44"), "salle_de_bal.assistance_10", "listen", ["doctor_stays"]],
			],
		},
		{
			"id": "guest_marquise", "node": "GuestMarquise", "name": "NPC_GUEST_MARQUISE", "color": Color(0.46, 0.25, 0.5), "pitch": 1.4,
			"intro": "person_guest_marquise",
			"schedule": [
				[0, AWAY_SPOT, AWAY],
				[t("11:28"), "hall.attente_2", "arrive"],
				[t("12:00"), "salon.fauteuil_1", "drink"],
				[t("12:30"), "salle_a_manger.table_7", "eat"],
				[t("14:00"), "salon.fauteuil_1", "talk"],
				[t("16:00"), "serre.orchidees_2", "walk"],
				[t("17:15"), "salon.fauteuil_1", "drink"],
				[t("19:22"), "salon.invites", "chat"],
				[t("19:52"), "salle_a_manger.table_2", "eat"],
				[t("20:52"), "salon.fauteuil_1", "drink"],
				[t("21:56"), "salle_de_bal.piste_3", "dance"],
				[t("23:00"), "salle_de_bal.buffet", "eat"],
				[t("23:44"), "salle_de_bal.assistance_2", "listen"],
				[t("00:00"), "hall.centre", "panic", ["master_shot"]],
			],
		},
		{
			"id": "guest_general", "node": "GuestGeneral", "name": "NPC_GUEST_GENERAL", "color": Color(0.4, 0.38, 0.25), "pitch": 0.75,
			"intro": "person_guest_general",
			"schedule": [
				[0, AWAY_SPOT, AWAY],
				[t("11:28"), "hall.attente_3", "arrive"],
				[t("12:00"), "salon.invites_2", "drink"],
				[t("12:30"), "salle_a_manger.table_8", "eat"],
				[t("14:00"), "salon.invites_2", "talk"],
				[t("15:00"), "jardin.banc", "rest"],
				[t("17:00"), "fumoir.fauteuils", "smoke"],
				[t("19:22"), "salon.invites_2", "chat"],
				[t("19:52"), "salle_a_manger.table_6", "eat"],
				[t("20:52"), "fumoir.fauteuils_2", "smoke"],
				[t("21:56"), "salle_de_bal.assistance_6", "watch"],
				[t("23:44"), "salle_de_bal.assistance_3", "listen"],
				[t("00:00"), "salle_de_bal.porte", "panic", ["master_shot"]],
			],
		},
		{
			"id": "guest_aviator", "node": "GuestAviator", "name": "NPC_GUEST_AVIATOR", "color": Color(0.6, 0.45, 0.25), "pitch": 1.2,
			"intro": "person_guest_aviator",
			"schedule": [
				[0, AWAY_SPOT, AWAY],
				[t("11:28"), "hall.attente_4", "arrive"],
				[t("12:00"), "salon.invites", "drink"],
				[t("12:30"), "salle_a_manger.table_10", "eat"],
				[t("14:00"), "salon.invites", "talk"],
				[t("15:00"), "terrasse.fumeurs_2", "smoke"],
				[t("16:30"), "jardin.fontaine_3", "walk"],
				[t("18:00"), "salon.invites_6", "drink"],
				[t("19:52"), "salle_a_manger.table_9", "eat"],
				[t("20:52"), "salon.invites_6", "drink"],
				[t("21:56"), "salle_de_bal.piste_7", "dance"],
				[t("23:44"), "salle_de_bal.assistance_12", "listen"],
			],
		},
		{
			"id": "guest_notary", "node": "GuestNotary", "name": "NPC_GUEST_NOTARY", "color": Color(0.25, 0.25, 0.3), "pitch": 0.85,
			"intro": "person_guest_notary", "speed": 2.2,
			"schedule": [
				[0, AWAY_SPOT, AWAY],
				[t("11:28"), "hall.attente_5", "arrive"],
				[t("12:00"), "salon.invites_6", "drink"],
				[t("12:30"), "salle_a_manger.table_bout_2", "eat"],
				[t("14:00"), "bibliotheque.table", "read"],
				[t("16:00"), "terrasse.fumeurs", "smoke"],
				[t("18:00"), "salon.foyer", "drink"],
				[t("19:52"), "salle_a_manger.table_bout_2", "eat"],
				[t("20:52"), "fumoir.fenetre", "smoke"],
				[t("21:56"), "salle_de_bal.assistance_11", "watch"],
			],
		},
		{
			"id": "photographer", "node": "Photographer", "name": "NPC_PHOTOGRAPHER", "color": Color(0.42, 0.3, 0.2), "pitch": 1.0,
			"intro": "person_photographer",
			"schedule": [
				# Il attend le détective dans l'allée (boucle 1), puis à la grille (il se souvient).
				[0, "cour.allee", "photo"],
				[0, "cour.grille_2", "wait", ["photographer.relives"]],
				[t("09:55"), "salle_de_bal.photo", "photo"],
				[t("11:00"), "chambre_noire.etabli", "develop"],
				[t("12:30"), "salle_a_manger.desserte_2", "photo"],
				[t("14:05"), "fumoir.fauteuils_3", "talk"],
				[t("14:32"), "hall.palier", "photo"],
				[t("15:00"), "jardin.allee_2", "photo"],
				[t("16:00"), "chambre_noire.cuves", "develop"],
				[t("18:05"), "chambre_photographe.valise", "dress"],
				[t("18:22"), "salle_de_bal.photo", "photo"],
				[t("18:50"), "hall.telephone", "phone"],
				[t("19:10"), "chambre_noire.etabli", "develop"],
				[t("19:28"), "salon.fenetre", "photo"],
				[t("19:28"), "cuisine.fourneau", "work", ["photographer.relives"]],
				[t("19:45"), "salle_a_manger.desserte", "photo", ["photographer.relives"]],
				[t("19:56"), "salle_a_manger.desserte", "photo"],
				[t("20:56"), "chambre_noire.etabli", "develop"],
				# Démasqué (docs/mystere.md §5.6) : il ne fait plus semblant, il guette le détective.
				[t("21:00"), "hall.centre", "watch", ["photographer.knows_accusation"]],
				[t("21:34"), "salon.centre", "talk", ["photographer.knows_dossier"]],
				[t("21:56"), "chambre_noire.porte", "wait", ["event.journalist_lure.done"]],
				[t("21:58"), "salle_de_bal.photo", "photo", [], ["event.journalist_lure.done"]],
				[t("22:08"), "chambre_noire.etabli", "wait", ["photographer.knows_accusation"], ["event.journalist_lure.done"]],
				[t("22:20"), "salle_de_bal.photo", "photo", ["event.journalist_lure.done"]],
				[t("22:40"), "couloir_service.milieu", "watch", ["photographer.knows_accusation"]],
				[t("23:03"), "hall.horloge", "take_revolver", ["photographer.knows_singer"]],
				[t("23:12"), "salle_de_bal.photo", "photo", ["photographer.knows_singer"]],
				[t("23:30"), "salle_de_bal.photo", "photo", ["photographer.knows_accusation"]],
			],
			"deaths": [[t("00:00"), "salle_de_bal.photo", "photographer_dead"]],
		},
	]


## Le personnel et les techniciens.
static func _staff() -> Array[Dictionary]:
	return [
		{
			"id": "technician", "node": "Technician", "name": "NPC_TECHNICIAN", "color": Color(0.4, 0.42, 0.46), "pitch": 0.95,
			"intro": "person_technician",
			"schedule": [
				[0, AWAY_SPOT, AWAY],
				[t("09:58"), "salle_de_bal.regie", "work"],
				[t("12:00"), "cuisine.table_5", "eat"],
				[t("12:55"), "cour.poteau", "work"],
				[t("13:30"), "salle_de_bal.regie", "work"],
				[t("18:16"), "salle_de_bal.regie_2", "work"],
				[t("18:58"), "cuisine.table_3", "eat"],
				[t("19:28"), "salle_de_bal.regie", "work"],
				[t("23:13"), "cour.camionnette", "smoke"],
				[t("23:28"), "salle_de_bal.regie", "work"],
			],
		},
		{
			"id": "technician_2", "node": "Technician2", "name": "NPC_TECHNICIAN_2", "color": Color(0.5, 0.48, 0.4), "pitch": 1.15,
			"intro": "person_technician_2",
			"schedule": [
				[0, AWAY_SPOT, AWAY],
				[t("09:58"), "salle_de_bal.regie_4", "work"],
				[t("12:00"), "cuisine.table_6", "eat"],
				[t("13:00"), "salle_de_bal.regie_4", "work"],
				[t("18:58"), "cuisine.table_2", "eat"],
				[t("19:28"), "salle_de_bal.regie_4", "work"],
				[t("23:13"), "cuisine.table_6", "eat"],
				[t("23:28"), "salle_de_bal.regie_4", "work"],
			],
		},
		{
			"id": "chauffeur", "node": "Chauffeur", "name": "NPC_CHAUFFEUR", "color": Color(0.12, 0.12, 0.1), "pitch": 0.7,
			"intro": "person_chauffeur", "staff": true,
			"schedule": [
				[t("09:00"), "garage.etabli", "work"],
				[t("12:00"), "cuisine.banc_1", "eat"],
				[t("12:45"), "garage.voiture", "work"],
				[t("14:00"), "cour.voitures_2", "smoke"],
				[t("18:00"), "cuisine.banc_1", "eat"],
				[t("18:45"), "garage.etabli", "work"],
				[t("21:20"), "chambre_banquier.porte", "wait", ["pocket.ledger"]],
				[t("21:28"), "cour.voitures_2", "wait", [], ["pocket.ledger"]],
				[t("21:38"), "cour.voitures_2", "wait", ["pocket.ledger"]],
				[t("22:05"), "garage.etabli", "wait"],
				[t("22:25"), "cour.poteau", "work"],
				[t("22:50"), "jardin.fontaine_2", "wait", ["event.italian_song.done"]],
				[t("23:08"), "hall.entree", "guard", [], ["event.italian_song.done"]],
				[t("23:24"), "serre.allee", "wait", ["wife_knows_plot"]],
				[t("23:40"), "hall.entree", "guard"],
			],
		},
		{
			"id": "cook", "node": "Cook", "name": "NPC_COOK", "color": Color(0.85, 0.85, 0.8), "pitch": 1.25,
			"intro": "person_cook", "staff": true,
			"schedule": [[t("09:00"), "cuisine.fourneau_2", "cook"]],
		},
		{
			"id": "kitchen_maid", "node": "KitchenMaid", "name": "NPC_KITCHEN_MAID", "color": Color(0.7, 0.75, 0.8), "pitch": 1.45,
			"intro": "person_kitchen_maid", "staff": true,
			"schedule": [[t("09:00"), "cuisine.evier", "work"]],
		},
		{
			"id": "maid_guests", "node": "MaidGuests", "name": "NPC_MAID_GUESTS", "color": Color(0.18, 0.18, 0.25), "pitch": 1.35,
			"intro": "person_maid_guests", "staff": true,
			"schedule": [
				[t("09:00"), "office.table_3", "work"],
				[t("10:00"), "couloir_etage.fond", "work"],
				[t("12:00"), "office.table_3", "eat"],
				[t("18:00"), "couloir_etage.milieu_2", "work"],
				[t("19:30"), "office.table_3", "work"],
				[t("21:42"), "chambre_banquier.porte", "scream", ["banker_dead"]],
				[t("22:00"), "office.table_3", "work"],
			],
		},
		{
			"id": "maid_family", "node": "MaidFamily", "name": "NPC_MAID_FAMILY", "color": Color(0.22, 0.16, 0.2), "pitch": 1.3,
			"intro": "person_maid_family", "staff": true,
			"schedule": [
				[t("09:00"), "chambre_madame.lit", "work"],
				[t("10:00"), "couloir_famille.palier", "work"],
				[t("12:00"), "office.table_4", "eat"],
				[t("17:55"), "chambre_madame.lit", "help"],
				[t("19:30"), "office.table_4", "work"],
			],
		},
		{
			"id": "footman_1", "node": "Footman1", "name": "NPC_FOOTMAN_1", "color": Color(0.1, 0.12, 0.2), "pitch": 1.0,
			"intro": "person_footman_1", "staff": true,
			"schedule": [
				[t("09:00"), "salle_a_manger.service_2", "serve"],
				[t("10:00"), "hall.entree", "wait"],
				[t("12:00"), "salon.service_2", "serve"],
				[t("12:30"), "salle_a_manger.service_2", "serve"],
				[t("14:00"), "salon.service_2", "serve"],
				[t("15:00"), "hall.entree", "wait"],
				[t("19:22"), "salon.service_2", "serve"],
				[t("19:52"), "salle_a_manger.service_2", "serve"],
				[t("20:52"), "salon.service_2", "serve"],
				[t("21:52"), "salle_de_bal.buffet_7", "serve"],
			],
		},
		{
			"id": "footman_2", "node": "Footman2", "name": "NPC_FOOTMAN_2", "color": Color(0.1, 0.2, 0.12), "pitch": 1.08,
			"intro": "person_footman_2", "staff": true,
			"schedule": [
				[t("09:00"), "salle_a_manger.service_3", "serve"],
				[t("10:00"), "cour.service", "work"],
				[t("12:00"), "salon.service_3", "serve"],
				[t("12:30"), "salle_a_manger.service_3", "serve"],
				[t("14:00"), "cour.service", "work"],
				[t("19:22"), "salon.service_3", "serve"],
				[t("19:52"), "salle_a_manger.service_3", "serve"],
				[t("20:52"), "salon.service_3", "serve"],
				[t("21:52"), "salle_de_bal.porte", "serve"],
				[t("23:40"), "cour.perron", "wait"],
			],
		},
		{
			"id": "gardener", "node": "Gardener", "name": "NPC_GARDENER", "color": Color(0.3, 0.38, 0.2), "pitch": 0.88,
			"intro": "person_gardener", "staff": true,
			"schedule": [
				[t("09:00"), "jardin.massif", "work"],
				[t("11:00"), "serre.allee", "work"],
				[t("12:00"), "cuisine.table_4", "eat"],
				[t("13:00"), "jardin.massif", "work"],
				[t("15:00"), "cour.massif", "work"],
				[t("17:00"), AWAY_SPOT, AWAY],
			],
		},
	]


## L'orchestre (arrivé à 14h30) et sa chanteuse.
static func _band() -> Array[Dictionary]:
	return [
		{
			"id": "singer", "node": "Singer", "name": "NPC_SINGER", "color": Color(0.62, 0.08, 0.13), "pitch": 1.35,
			"intro": "person_singer",
			"schedule": [
				[0, AWAY_SPOT, AWAY],
				[t("14:28"), "hall.attente_2", "arrive"],
				[t("14:45"), "hall.horloge", "hide"],
				[t("15:00"), "salle_de_bal.estrade", "sing"],
				# Retenue à 14h45, elle cache son revolver dès qu'elle le peut.
				[t("15:00"), "hall.horloge", "hide", [], ["event.revolver_hidden.done"]],
				[t("16:30"), "loge.miroir", "rest"],
				[t("18:00"), "cuisine.table", "eat"],
				[t("18:12"), "jardin.fontaine", "talk"],
				[t("18:48"), "loge.miroir", "prepare"],
				[t("19:22"), "salon.chant", "sing"],
				[t("19:56"), "loge.miroir", "rest"],
				[t("21:56"), "salle_de_bal.estrade", "sing"],
				[t("23:13"), "loge.miroir", "prepare"],
				[t("23:13"), "jardin.fontaine", "smoke", ["event.italian_song.done"]],
				[t("23:30"), "hall.horloge", "take_revolver", [], ["singer_convinced"]],
				[t("23:32"), "salle_de_bal.galerie_coin", "wait", ["singer_armed"], ["singer_convinced"]],
				[t("23:32"), "salle_de_bal.pied_estrade", "distraught", ["singer_found_nothing"]],
				[t("23:44"), "salle_de_bal.pied_estrade", "listen", ["singer_convinced"]],
				# Convaincue, et sachant que Victor a piégé la bague : elle le vise, lui (fin « Œil pour œil »).
				[t("23:46"), "hall.horloge", "take_revolver", ["singer_targets_photographer"]],
				[t("23:50"), "salle_de_bal.galerie_balustrade", "aim", ["singer_armed_victor"]],
				[t("23:53"), "salle_de_bal.galerie_balustrade", "aim", ["singer_armed"], ["singer_convinced"]],
				[t("00:00"), "salle_de_bal.galerie_coin", "panic", ["master_shot"]],
			],
			"deaths": [[t("23:24"), "jardin.fontaine", "singer_dead"]],
		},
		{
			"id": "saxophonist", "node": "Saxophonist", "name": "NPC_SAXOPHONIST", "color": Color(0.86, 0.83, 0.74), "pitch": 1.05,
			"intro": "person_saxophonist",
			"schedule": [
				[0, AWAY_SPOT, AWAY],
				[t("14:28"), "hall.attente_4", "arrive"],
				[t("15:00"), "salle_de_bal.estrade_sax", "play"],
				[t("16:30"), "loge.repos_2", "rest"],
				[t("18:00"), "cuisine.table_2", "eat"],
				[t("18:12"), "jardin.fontaine_2", "talk"],
				[t("18:48"), "cuisine.table_4", "wait"],
				[t("19:22"), "salon.trio_sax", "play"],
				[t("19:56"), "cuisine.table_4", "eat"],
				[t("21:56"), "salle_de_bal.estrade_sax", "play"],
				[t("23:13"), "loge.repos", "rest"],
				[t("23:28"), "salle_de_bal.estrade_sax", "play"],
				[t("00:00"), "loge.repos", "panic", ["master_shot"]],
			],
		},
		{
			"id": "pianist", "node": "Pianist", "name": "NPC_PIANIST", "color": Color(0.75, 0.7, 0.62), "pitch": 1.12,
			"intro": "person_pianist",
			"schedule": [
				[0, AWAY_SPOT, AWAY],
				[t("14:28"), "hall.attente_5", "arrive"],
				[t("15:00"), "salle_de_bal.estrade_pianiste", "play"],
				[t("16:30"), "loge.repos_3", "rest"],
				[t("18:00"), "cuisine.banc_2", "eat"],
				[t("19:22"), "salon.piano", "play"],
				[t("19:56"), "cuisine.banc_2", "eat"],
				# La cave est restée ouverte : il y descend boire (docs/chronologie.md §6).
				[t("20:28"), "cave.vins", "drink", ["door.cave.unlocked"]],
				[t("21:05"), "cuisine.banc_2", "drunk", ["door.cave.unlocked"]],
				[t("21:56"), "salle_de_bal.estrade_pianiste", "play"],
				[t("23:13"), "loge.repos_3", "rest"],
				[t("23:28"), "salle_de_bal.estrade_pianiste", "play"],
			],
		},
		{
			"id": "bandleader", "node": "Bandleader", "name": "NPC_BANDLEADER", "color": Color(0.8, 0.78, 0.7), "pitch": 0.92,
			"intro": "person_bandleader",
			"schedule": [
				[0, AWAY_SPOT, AWAY],
				[t("14:28"), "hall.attente_6", "arrive"],
				[t("15:00"), "salle_de_bal.estrade_trompette", "play"],
				[t("16:30"), "loge.repos_4", "rest"],
				[t("18:00"), "cuisine.table_5", "eat"],
				[t("19:22"), "salon.trio_trompette", "play"],
				[t("19:56"), "cuisine.table_5", "eat"],
				[t("21:56"), "salle_de_bal.estrade_trompette", "play"],
				[t("23:13"), "loge.repos_4", "rest"],
				[t("23:28"), "salle_de_bal.estrade_trompette", "play"],
			],
		},
		{
			"id": "bassist", "node": "Bassist", "name": "NPC_BASSIST", "color": Color(0.78, 0.76, 0.7), "pitch": 0.82,
			"intro": "person_bassist",
			"schedule": [
				[0, AWAY_SPOT, AWAY],
				[t("14:28"), "hall.attente", "arrive"],
				[t("15:00"), "salle_de_bal.estrade_contrebasse", "play"],
				[t("16:30"), "loge.repos_5", "rest"],
				[t("18:00"), "cuisine.table_6", "eat"],
				[t("19:22"), "loge.repos_5", "rest"],
				[t("21:56"), "salle_de_bal.estrade_contrebasse", "play"],
				[t("23:13"), "loge.repos_5", "rest"],
				[t("23:28"), "salle_de_bal.estrade_contrebasse", "play"],
			],
		},
		{
			"id": "drummer", "node": "Drummer", "name": "NPC_DRUMMER", "color": Color(0.82, 0.8, 0.76), "pitch": 1.02,
			"intro": "person_drummer",
			"schedule": [
				[0, AWAY_SPOT, AWAY],
				[t("14:28"), "cour.perron_bas", "arrive"],
				[t("15:00"), "salle_de_bal.estrade_batterie", "play"],
				[t("16:30"), "jardin.massif", "rest"],
				[t("18:15"), "cuisine.table", "eat"],
				[t("19:22"), "loge.repos_2", "rest"],
				[t("21:56"), "salle_de_bal.estrade_batterie", "play"],
				[t("23:13"), "jardin.banc_2", "smoke"],
				[t("23:28"), "salle_de_bal.estrade_batterie", "play"],
			],
		},
	]


# --- Les événements du monde ---------------------------------------------------------------------

static func events() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	list.append_array(_day_events())
	list.append_array(_evening_events())
	list.append_array(_midnight_events())
	return list


## La journée, de 9h à 18h (docs/chronologie.md §3 et §4).
static func _day_events() -> Array[Dictionary]:
	return [
		{"id": "breakfast_talk", "at": t("09:25"), "who": [["master", "salle_a_manger"], ["deputy", "salle_a_manger"]], "delay": 15},
		# Retenu à 10h, le majordome remontera l'horloge à 23h15, et en mourra.
		{"id": "clock_winding", "at": t("10:00"), "who": [["butler", "hall.horloge_2"]], "delay": 10},
		{"id": "deputy_master_study", "at": t("11:00"), "who": [["master", "bureau"], ["deputy", "bureau"]], "delay": 10},
		# Dès la boucle 2, Victor note la journée à l'avance, au passé (docs/mystere.md §5.4).
		{"id": "photographer_writes_list", "at": t("11:08"), "req": ["photographer.relives"], "who": [["photographer", "chambre_noire.etabli"]], "delay": 60},
		{"id": "doctor_banker_heart", "at": t("11:02"), "who": [["doctor", "salon"], ["banker", "salon"]], "delay": 10},
		{"id": "heir_rehearsal", "at": t("14:16"), "who": [["heir", "bibliotheque.fenetre"]], "delay": 8},
		{"id": "deputy_banker_smoking_room", "at": t("14:16"), "who": [["deputy", "fumoir"], ["banker", "fumoir"]], "delay": 10},
		{"id": "photographer_all_set", "at": t("14:20"), "who": [["photographer", "fumoir"], ["deputy", "fumoir"]], "delay": 6},
		{"id": "telegram_arrives", "at": t("14:34"), "who": [["butler", "cour.grille"]], "delay": 6},
		{"id": "telegram_delivered", "at": t("15:01"), "req": ["event.telegram_arrives.done"], "who": [["butler", "hall"], ["deputy", "hall"]], "delay": 8,
			"effects": [["flag", "deputy_has_telegram"]]},
		{"id": "revolver_hidden", "at": t("14:45"), "who": [["singer", "hall.horloge"]], "delay": 90},
		{"id": "ledger_stored", "at": t("14:45"), "who": [["banker", "chambre_banquier"]], "delay": 10},
		# La cave reste ouverte de 15h00 à 15h20 : le majordome y descend une caisse de bordeaux.
		{"id": "cellar_opened", "at": t("14:58"), "delay": 0, "effects": [["unflag", "door.cave.locked"]]},
		{"id": "cellar_closed", "at": t("15:22"), "forbid": ["door.cave.unlocked"], "delay": 0, "effects": [["flag", "door.cave.locked"], ["unflag", "door.cave.open"]]},
		{"id": "deputy_phone_call", "at": t("15:00"), "who": [["deputy", "hall.telephone"]], "delay": 8,
			"effects": [["flag", "deputy_jacket_on_chair"]]},
		{"id": "deputy_takes_jacket", "at": t("15:15"), "req": ["deputy_jacket_on_chair"], "who": [["deputy", "fumoir"]], "delay": 10,
			"effects": [["unflag", "deputy_jacket_on_chair"]]},
		{"id": "master_heir_greenhouse", "at": t("15:46"), "who": [["master", "serre"], ["heir", "serre"]], "delay": 8},
		{"id": "diplomat_phone", "at": t("16:00"), "who": [["diplomat", "hall.telephone"]], "delay": 10},
		{"id": "journalist_wife_salon", "at": t("16:20"), "who": [["journalist", "salon"], ["wife", "salon"]], "delay": 10},
		{"id": "banker_phone_bank", "at": t("16:33"), "who": [["banker", "hall.telephone"]], "delay": 10},
		{"id": "wife_deputy_kiosk", "at": t("17:17"), "who": [["wife", "jardin"], ["deputy", "jardin"]], "delay": 8},
		{"id": "master_butler_tea", "at": t("17:00"), "who": [["master", "bureau"], ["butler", "bureau"]], "delay": 10},
		{"id": "journalist_heir_terrace", "at": t("17:30"), "who": [["journalist", "terrasse"], ["heir", "terrasse"]], "delay": 10},
		{"id": "master_valet_ring", "at": t("17:40"), "who": [["master", "chambre_maitre"], ["valet", "chambre_maitre"]], "delay": 10},
		{"id": "telegram_burnt", "at": t("18:15"), "who": [["deputy", "chambre_depute"]], "delay": 10},
	]


## La soirée (celle de la tranche verticale, et les autres victimes possibles, docs/mystere.md §10).
static func _evening_events() -> Array[Dictionary]:
	return [
		{"id": "mic_test", "at": t("18:25"), "who": [["master", "salle_de_bal.pupitre"], ["technician", "salle_de_bal"]], "delay": 10},
		{"id": "heir_mirror", "at": t("18:30"), "who": [["heir", "chambre_julien"]], "delay": 10},
		{"id": "fountain_talk", "at": t("18:34"), "who": [["singer", "jardin.fontaine"], ["saxophonist", "jardin.fontaine_2"]], "delay": 10},
		{"id": "photographer_phone", "at": t("19:02"), "forbid": ["photographer.saw_shot"], "who": [["photographer", "hall.telephone"]], "delay": 8},
		{"id": "photographer_phone_again", "at": t("18:58"), "req": ["photographer.saw_shot"], "who": [["photographer", "hall.telephone"]], "delay": 8},
		{"id": "photographer_burns_papers", "at": t("19:33"), "req": ["photographer.relives"], "who": [["photographer", "cuisine.fourneau"]], "delay": 10,
			"effects": [["flag", "darkroom_papers_burned"]]},
		{"id": "pianist_drinks", "at": t("20:35"), "req": ["door.cave.unlocked"], "who": [["pianist", "cave"]], "delay": 10,
			"effects": [["flag", "pianist_drunk"]]},
		{"id": "library_handover", "at": t("21:04"), "who": [["master", "bibliotheque"], ["journalist", "bibliotheque"]], "delay": 12},
		{"id": "dossier_hidden", "at": t("21:30"), "req": ["event.library_handover.done"], "who": [["journalist", "hall.vestiaire"]], "delay": 8},
		{"id": "banker_suicide", "at": t("21:30"), "req": ["pocket.ledger"], "who": [["banker", "chambre_banquier"], ["chauffeur", "chambre_banquier"]], "delay": 8,
			"effects": [["flag", "banker_dead"]]},
		{"id": "deputy_heir_smoking_room", "at": t("21:30"), "who": [["deputy", "fumoir"], ["heir", "fumoir"]], "delay": 10},
		{"id": "deputy_chauffeur_orders", "at": t("21:50"), "who": [["deputy", "cour"], ["chauffeur", "cour"]], "delay": 6},
		{"id": "journalist_lure", "at": t("21:48"), "req": ["photographer.knows_dossier"], "who": [["photographer", "salon"], ["journalist", "salon"]], "delay": 6},
		{"id": "deputy_technician_disc", "at": t("22:13"), "who": [["deputy", "salle_de_bal"], ["technician", "salle_de_bal"]], "delay": 6},
		{"id": "journalist_killed", "at": t("22:10"), "req": ["event.journalist_lure.done"], "who": [["photographer", "chambre_noire"], ["journalist", "chambre_noire"]], "delay": 8,
			"effects": [["flag", "journalist_dead"]]},
		{"id": "italian_song", "at": t("22:30"), "req": ["pianist_drunk"], "who": [["singer", "salle_de_bal.estrade"], ["diplomat", "salle_de_bal"]], "delay": 10},
		{"id": "diplomat_warns_deputy", "at": t("22:38"), "req": ["event.italian_song.done"], "who": [["diplomat", "fumoir"], ["deputy", "fumoir"]], "delay": 10},
		{"id": "phone_line_cut", "at": t("22:40"), "who": [["chauffeur", "cour.poteau"]], "delay": 8, "effects": [["flag", "phone_cut"]]},
		{"id": "photographer_takes_revolver", "at": t("23:08"), "req": ["photographer.knows_singer"], "forbid": ["pocket.revolver", "singer_armed"],
			"who": [["photographer", "hall.horloge"]], "delay": 6, "effects": [["flag", "photographer.took_revolver"]]},
		{"id": "clock_winding_late", "at": t("23:12"), "req": ["event.clock_winding.cancelled"], "who": [["butler", "hall.horloge_2"]], "delay": 5,
			"effects": [["flag", "butler_dead"]]},
		{"id": "master_takes_speech", "at": t("23:15"), "forbid": ["pocket.speech_draft"], "who": [["master", "bibliotheque.secretaire"]], "delay": 10},
		{"id": "singer_killed", "at": t("23:24"), "req": ["event.italian_song.done"], "who": [["singer", "jardin"], ["chauffeur", "jardin"]], "delay": 6,
			"effects": [["flag", "singer_dead"]]},
		{"id": "singer_takes_revolver", "at": t("23:33"), "forbid": ["singer_convinced", "pocket.revolver", "photographer.took_revolver"],
			"who": [["singer", "hall.horloge"]], "delay": 10, "effects": [["flag", "singer_armed"]]},
		{"id": "singer_finds_nothing", "at": t("23:33"), "req": ["pocket.revolver"], "forbid": ["singer_convinced"],
			"who": [["singer", "hall.horloge"]], "delay": 10, "effects": [["flag", "singer_found_nothing"]]},
		{"id": "singer_finds_nothing_2", "at": t("23:33"), "req": ["photographer.took_revolver"], "forbid": ["singer_convinced", "pocket.revolver"],
			"who": [["singer", "hall.horloge"]], "delay": 10, "effects": [["flag", "singer_found_nothing"]]},
		{"id": "wife_killed", "at": t("23:35"), "req": ["wife_knows_plot"], "who": [["wife", "serre"], ["chauffeur", "serre"]], "delay": 6,
			"effects": [["flag", "wife_dead"]]},
		{"id": "ring_needle", "at": t("23:40"), "forbid": ["ring_needle_disarmed", "ring_removed"], "delay": 0, "effects": [["flag", "master_poisoned"]]},
		{"id": "heir_pushed", "at": t("23:42"), "req": ["heir_refuses"], "forbid": ["heir_protected"], "who": [["heir", "salle_de_bal.galerie_milieu"], ["deputy", "salle_de_bal"]], "delay": 2,
			"effects": [["flag", "heir_dead"]]},
		{"id": "singer_takes_revolver_for_victor", "at": t("23:47"), "req": ["singer_targets_photographer"], "forbid": ["pocket.revolver", "photographer.took_revolver"],
			"who": [["singer", "hall.horloge"]], "delay": 4, "effects": [["flag", "singer_armed_victor"]]},
	]


## Minuit et les fins (docs/mystere.md §11 ; le choix de la fin : EndingRules).
static func _midnight_events() -> Array[Dictionary]:
	return [
		# Les explosifs de la cave, armés par le détective : tout saute pendant les douze coups.
		{"id": "cellar_explosion", "at": t("00:00"), "req": ["cellar_rigged"], "delay": 0,
			"effects": [["flag", "cellar_exploded"], ["flag", "master_dead"]]},
		{"id": "midnight_shot", "at": t("00:00"), "req": ["singer_armed"], "forbid": ["singer_convinced", "detective_shields_master", "cellar_rigged"],
			"who": [["singer", "salle_de_bal.galerie_balustrade", "cancel"], ["master", "salle_de_bal.pupitre", "cancel"]], "delay": 0,
			"effects": [["flag", "master_shot"], ["flag", "master_dead"]]},
		# Le détective, au pied de l'estrade, prend la balle à la place du maître.
		{"id": "sacrifice_shot", "at": t("00:00"), "req": ["singer_armed", "detective_shields_master"], "forbid": ["singer_convinced", "cellar_rigged"],
			"who": [["singer", "salle_de_bal.galerie_balustrade", "cancel"]], "delay": 0, "effects": [["flag", "detective_dead"]]},
		# Lucia tire sur Victor (fin « Œil pour œil »).
		{"id": "photographer_shot", "at": t("00:00"), "req": ["singer_armed_victor"], "forbid": ["cellar_rigged"],
			"who": [["singer", "salle_de_bal.galerie_balustrade", "cancel"]], "delay": 0, "effects": [["flag", "photographer_dead"]]},
		{"id": "master_speech", "at": t("00:01"), "forbid": ["master_dead"], "who": [["master", "salle_de_bal.pupitre", "cancel"]], "delay": 0},
		{"id": "backup_disc", "at": t("00:02"), "forbid": ["master_dead", "pocket.backup_disc"], "who": [["technician", "salle_de_bal"]], "delay": 1},
		{"id": "jeannot_reconnects", "at": t("00:02"), "req": ["pocket.backup_disc"], "forbid": ["master_dead"], "who": [["technician_2", "salle_de_bal"]], "delay": 1},
		{"id": "poison_collapse", "at": t("00:03"), "req": ["master_poisoned"], "forbid": ["master_dead"], "delay": 0,
			"effects": [["flag", "master_collapsed"], ["flag", "master_dead"]]},
		# Le porteur de la balise meurt et le lien n'est pas rompu : la boucle repart.
		{"id": "shot_rewind", "on": "master_shot", "forbid": ["beacon_link_broken"], "delay": 0, "effects": [["end", "target_died", 7.0]]},
		{"id": "explosion_rewind", "on": "cellar_exploded", "forbid": ["beacon_link_broken"], "delay": 0, "effects": [["end", "target_died", 6.0]]},
		{"id": "collapse_rewind", "on": "master_collapsed", "forbid": ["beacon_link_broken"], "delay": 0, "effects": [["end", "target_collapsed", 6.0]]},
		{"id": "detective_shot_rewind", "on": "detective_dead", "forbid": ["beacon_link_broken"], "delay": 0, "effects": [["end", "player_died", 5.0]]},
		# Le lien est rompu : la mort du maître est définitive, la journée finit tout de suite.
		{"id": "definitive_death", "on": "master_dead", "req": ["beacon_link_broken"], "delay": 0, "effects": [["day_end", 8.0]]},
		{"id": "day_end", "at": t("00:15"), "delay": 0, "effects": [["day_end", 0.0]]},
	]


# --- Les conversations écoutables -----------------------------------------------------------------

static func conversations() -> Array[Dictionary]:
	return [
		{"id": "breakfast_talk", "start": "event.breakfast_talk.done"},
		{"id": "deputy_master_study", "start": "event.deputy_master_study.done"},
		{"id": "doctor_banker_heart", "start": "event.doctor_banker_heart.done"},
		{"id": "heir_rehearsal", "start": "event.heir_rehearsal.done"},
		{"id": "deputy_banker_smoking_room", "start": "event.deputy_banker_smoking_room.done"},
		{"id": "photographer_all_set", "start": "event.photographer_all_set.done"},
		{"id": "deputy_phone_call", "start": "event.deputy_phone_call.done"},
		{"id": "master_heir_greenhouse", "start": "event.master_heir_greenhouse.done"},
		{"id": "diplomat_phone", "start": "event.diplomat_phone.done"},
		{"id": "journalist_wife_salon", "start": "event.journalist_wife_salon.done"},
		{"id": "banker_phone_bank", "start": "event.banker_phone_bank.done"},
		{"id": "wife_deputy_kiosk", "start": "event.wife_deputy_kiosk.done"},
		{"id": "master_butler_tea", "start": "event.master_butler_tea.done"},
		{"id": "journalist_heir_terrace", "start": "event.journalist_heir_terrace.done"},
		{"id": "master_valet_ring", "start": "event.master_valet_ring.done"},
		{"id": "master_mic_test", "start": "event.mic_test.done"},
		{"id": "heir_mirror", "start": "event.heir_mirror.done"},
		{"id": "fountain_talk", "start": "event.fountain_talk.done"},
		{"id": "photographer_phone", "start": "event.photographer_phone.done"},
		{"id": "photographer_phone_again", "start": "event.photographer_phone_again.done", "file": "photographer_phone", "cue": "again"},
		{"id": "library_handover", "start": "event.library_handover.done"},
		{"id": "deputy_heir_smoking_room", "start": "event.deputy_heir_smoking_room.done"},
		{"id": "deputy_chauffeur_orders", "start": "event.deputy_chauffeur_orders.done"},
		{"id": "journalist_lure", "start": "event.journalist_lure.done"},
		{"id": "deputy_technician_disc", "start": "event.deputy_technician_disc.done"},
		{"id": "italian_song", "start": "event.italian_song.done"},
		{"id": "diplomat_warns_deputy", "start": "event.diplomat_warns_deputy.done"},
		{"id": "master_mutter", "start": "event.master_takes_speech.done"},
		{"id": "ring_complaint", "start": "master_poisoned"},
		{"id": "singer_murmur", "start": "event.singer_takes_revolver.done"},
		{"id": "singer_nothing", "start": "singer_found_nothing"},
		{"id": "master_speech", "start": "event.master_speech.done"},
		{"id": "radio_signal", "start": "event.backup_disc.done"},
		{"id": "jeannot_reconnects", "start": "event.jeannot_reconnects.done"},
	]


# --- Les nœuds d'histoire du manoir (rangés sous « PlanStory ») ----------------------------------
## {"type": "approach", "name", "character", "cue", "radius", "from", "to", "req", "forbid", "done"} :
##   un personnage aborde le joueur (ApproachTalk).
## {"type": "presence", "name", "spot", "radius", "from", "to", "flag"} : le joueur se tient près
##   d'un spot pendant ce moment (PlayerPresence).

static func story_nodes() -> Array[Dictionary]:
	return [
		# Victor démasqué fait des rondes : s'il croise le détective, il réclame la montre.
		{"type": "approach", "name": "VictorForce", "character": "photographer", "cue": "force", "radius": 3.0,
			"from": t("21:00"), "to": t("23:40"), "req": ["photographer.knows_accusation"], "forbid": ["pact_accepted"], "done": "photographer.force_tried"},
		# Le détective au pied de l'estrade pendant les douze coups (fin « Le Sacrifice »).
		{"type": "presence", "name": "ShieldTheMaster", "spot": "salle_de_bal.pied_estrade_2", "radius": 2.5,
			"from": t("23:58"), "to": t("00:00"), "flag": "detective_shields_master"},
		# Les recoupements : assez de rumeurs qui vont dans le même sens, et le détective conclut.
		{"type": "deduction", "name": "DeduceMasterTurned", "clues": ["master_will_talk", "master_mic_test", "horlogers_exist"],
			"min": 3, "memory": "master_turned"},
		{"type": "deduction", "name": "DeduceDeputyIsChief", "clues": ["clock_talk", "agreed_text", "deputy_promises", "phone_cut", "backup_disc", "heir_reads_signal"],
			"min": 4, "memory": "deputy_is_chief"},
		{"type": "deduction", "name": "DeducePoison", "clues": ["digitalis_danger", "digitalis_flask", "ring_needle", "master_died_without_bullet"],
			"min": 3, "memory": "poison_digitalis"},
	]


# --- Les fiches de souvenirs et d'objets (seulement celles fabriquées par l'outil) -------------------
## Souvenir : {"id", "cat": "person"|"place"|"mystery", "chars": [...], "room": "", "at": minute, "resolves": [...]}.
## Titre et texte : MEM_<ID>_TITLE et MEM_<ID>_TEXT dans data/translations/ui.csv.

static func memories() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	# Les fiches des personnages ajoutés à la phase 7.
	for id: String in ["wife", "heir", "deputy", "banker", "diplomat", "doctor", "valet", "technician_2", "chauffeur", "cook",
			"kitchen_maid", "maid_guests", "maid_family", "footman_1", "footman_2", "gardener", "guest_aviator", "guest_notary",
			"pianist", "bandleader", "bassist", "drummer"]:
		list.append({"id": "person_" + id, "cat": "person", "chars": [id]})
	list.append_array([
		{"id": "signal_phrase", "cat": "mystery", "chars": ["heir", "deputy"], "room": "salle_a_manger"},
		{"id": "deputy_is_chief", "cat": "mystery", "chars": ["deputy"]},
		{"id": "photographer_is_horloger", "cat": "mystery", "chars": ["photographer", "deputy"], "room": "fumoir", "at": t("14:10")},
		{"id": "banker_ledger", "cat": "mystery", "chars": ["banker"], "room": "chambre_banquier"},
		{"id": "diplomat_arms", "cat": "mystery", "chars": ["diplomat"], "room": "hall", "at": t("16:00")},
		{"id": "wife_affair", "cat": "place", "chars": ["wife", "deputy"], "room": "jardin", "at": t("17:00")},
		{"id": "heir_reads_signal", "cat": "mystery", "chars": ["heir", "deputy"]},
		{"id": "phone_cut", "cat": "place", "chars": ["chauffeur"], "room": "cour", "at": t("23:00")},
		{"id": "arms_in_cellar", "cat": "mystery", "chars": ["deputy", "diplomat"], "room": "cave"},
		{"id": "telegram_dawn", "cat": "mystery", "chars": ["deputy", "diplomat"]},
		{"id": "agency_knew", "cat": "mystery", "chars": ["photographer"], "room": "bureau"},
		{"id": "detonators", "cat": "mystery", "chars": ["chauffeur"], "room": "garage"},
		{"id": "doctor_digitalis", "cat": "person", "chars": ["doctor", "banker"]},
		{"id": "singer_recognized", "cat": "place", "chars": ["singer", "diplomat"], "room": "salle_de_bal", "at": t("22:30")},
		{"id": "photographer_offers_pact", "cat": "mystery", "chars": ["photographer"]},
		{"id": "told_photographer_accusation", "cat": "mystery", "chars": ["photographer"]},
		# Les rumeurs : une phrase entendue, une impression. Elles posent la question, elles ne donnent
		# jamais la réponse (la réponse vient d'une preuve, ou d'un recoupement : « deduction »).
		{"id": "master_will_talk", "cat": "mystery", "chars": ["master", "wife", "butler"]},
		{"id": "agreed_text", "cat": "mystery", "chars": ["deputy", "master"], "room": "salle_a_manger"},
		{"id": "clock_talk", "cat": "mystery", "chars": ["deputy"]},
		{"id": "banker_delays_audit", "cat": "mystery", "chars": ["banker"], "room": "hall"},
		{"id": "digitalis_danger", "cat": "mystery", "chars": ["doctor", "banker"]},
		{"id": "photographer_list", "cat": "mystery", "chars": ["photographer"], "room": "chambre_noire"},
		{"id": "digitalis_flask", "cat": "mystery", "chars": ["photographer"], "room": "chambre_noire"},
		{"id": "deputy_promises", "cat": "mystery", "chars": ["deputy", "wife"], "room": "jardin", "at": t("17:00")},
		{"id": "master_warns_son", "cat": "mystery", "chars": ["master", "heir"], "room": "serre", "at": t("15:30")},
	])
	return list


## Objet : {"id", "owner": personnage}. Nom : ITEM_<ID> dans data/translations/ui.csv.
static func items() -> Array[Dictionary]:
	return [
		{"id": "ledger", "owner": "banker"},
		{"id": "detonator", "owner": "chauffeur"},
		{"id": "backup_disc", "owner": "technician"},
	]
