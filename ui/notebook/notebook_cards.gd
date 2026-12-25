class_name NotebookCards
extends RefCounted
## Le schéma du carnet (étape 8.7 quater, demande du joueur : « comme Outer Wilds ») : des fiches reliées par
## des flèches. Une fiche regroupe les souvenirs d'un même sujet (« La chevalière », « Le député ») ;
## une flèche dit « ceci mène à cela ». Aucun texte ici : que la carte du mystère et des calculs simples.
##
## États d'une fiche : absente (on n'en sait rien), « rumeur » (une flèche y mène mais on n'en sait
## rien : un point d'interrogation), connue. Les grandes questions gardent leur point
## d'interrogation tant qu'elles ne sont pas résolues.

enum State { HIDDEN, RUMOR, KNOWN }

## La couleur de chaque fil de l'enquête.
const COLORS: Dictionary[String, Color] = {
	"truth": Color(0.42, 0.66, 0.84),  # ce que prépare le maître
	"shot": Color(0.87, 0.4, 0.3),  # le coup de feu
	"poison": Color(0.42, 0.72, 0.47),  # le poison
	"plot": Color(0.9, 0.67, 0.27),  # le complot
	"victor": Color(0.64, 0.51, 0.87),  # Victor
	"house": Color(0.68, 0.66, 0.6),  # la maison et ses gens
}
## Taille d'une fiche, et d'une grande question.
const CARD_SIZE: Vector2 = Vector2(172, 146)
const BIG_SIZE: Vector2 = Vector2(228, 194)
const PICTURE_PATH: String = "res://assets/ui/notebook/%s.png"


## Les fiches : { id, group, at (le milieu, sur le schéma), facts: souvenirs, person: personnage, big,
## solved_by: souvenirs qui répondent tous à la grande question }.
## Le titre d'une fiche de personnage est son nom ; sinon c'est le texte CARD_<ID>.
static func get_cards() -> Array[Dictionary]:
	return [
		# --- Ce que prépare le maître
		_card("announcement", "truth", 0, 0, ["mystery_midnight_announcement", "midnight_broadcast", "master_will_talk", "master_mic_test", "master_turned"], {"big": true, "solved_by": ["master_turned"]}),
		_card("master", "truth", 0, -260, ["person_master"], {"person": "master"}),
		_card("desk", "truth", -250, -330, ["agenda_june_12", "married_june_12", "safe_code"]),
		_card("draft", "truth", -250, -140, ["true_speech_draft"]),
		_card("wife", "truth", 250, -410, ["person_wife", "wife_affair"], {"person": "wife"}),
		_card("journalist", "truth", 500, -450, ["person_journalist", "journalist_true_identity"], {"person": "journalist"}),
		_card("dossier", "truth", 750, -400, ["dossier_handover", "dossier_in_hatbox"]),
		# --- Le coup de feu
		_card("shot", "shot", -640, 0, ["shot_from_gallery", "mystery_who_shoots", "singer_plan"], {"big": true, "solved_by": ["singer_plan"]}),
		_card("singer", "shot", -400, 50, ["person_singer", "singer_true_identity", "singer_believes_signal", "singer_recognized"], {"person": "singer"}),
		_card("clock", "shot", -890, -110, ["revolver_in_clock", "singer_took_revolver"]),
		_card("fountain", "shot", -890, 90, ["italian_words_fountain"]),
		# --- Le poison
		_card("collapse", "poison", -480, 390, ["master_died_without_bullet", "mystery_why_collapse", "poison_digitalis"], {"big": true, "solved_by": ["poison_digitalis", "ring_needle"]}),
		_card("ring", "poison", -220, 260, ["ring_from_photographer", "ring_lock", "ring_pricked", "ring_needle", "ring_unlock_method"]),
		_card("digitalis", "poison", -230, 470, ["digitalis_danger", "digitalis_flask", "doctor_digitalis"]),
		_card("doctor", "poison", -460, 610, ["person_doctor"], {"person": "doctor"}),
		# --- Le complot
		_card("horlogers", "plot", 850, 80, ["clock_talk", "horlogers_exist", "telegram_dawn"], {"big": true, "solved_by": ["horlogers_exist"]}),
		_card("deputy", "plot", 480, 60, ["person_deputy", "deputy_promises", "deputy_is_chief"], {"person": "deputy"}),
		_card("heir", "plot", 450, -250, ["person_heir", "master_warns_son", "heir_reads_signal"], {"person": "heir"}),
		_card("signal", "plot", 655, -140, ["agreed_text", "signal_phrase"]),
		_card("disc", "plot", 1010, -180, ["backup_disc_case", "backup_disc"]),
		_card("banker", "plot", 1130, 30, ["person_banker", "banker_delays_audit", "banker_ledger"], {"person": "banker"}),
		_card("diplomat", "plot", 1130, 240, ["person_diplomat", "diplomat_arms"], {"person": "diplomat"}),
		_card("cellar", "plot", 860, 330, ["arms_in_cellar"]),
		_card("chauffeur", "plot", 750, 540, ["person_chauffeur", "phone_cut", "detonators"], {"person": "chauffeur"}),
		# --- Victor
		_card("mission", "victor", 0, 240, ["mission_briefing"]),
		_card("victor", "victor", 245, 400, ["person_photographer", "photographer_wants_watch", "mystery_victor_knows", "photographer_slip", "photographer_list", "photographer_remembers", "photographer_offers_pact"], {"big": true, "solved_by": ["photographer_remembers"]}),
		_card("telephone", "victor", 480, 280, ["photographer_phone", "photographer_phone_lucia"]),
		_card("smoking_room", "victor", 510, 490, ["photographer_is_horloger", "hourglass_pin", "agency_knew"]),
		_card("confidences", "victor", 10, 470, ["told_photographer_dossier", "told_photographer_singer", "told_photographer_needle", "told_photographer_accusation"]),
		_card("darkroom", "victor", 130, 680, ["journalist_lured", "journalist_found_dead", "photographer_knew_dossier"]),
		_card("ashes", "victor", 370, 680, ["photographer_burning", "burnt_papers"]),
		# --- La maison et ses gens
		_card("butler", "house", 0, -480, ["person_butler", "keys_board"], {"person": "butler"}),
		_card("passages", "house", -250, -540, ["passage_library_study", "passage_cellar_office"]),
		_card("band", "house", -520, -290, ["person_saxophonist", "person_bandleader", "person_pianist", "person_bassist", "person_drummer"]),
		_card("staff", "house", -520, -510, ["person_valet", "person_cook", "person_kitchen_maid", "person_maid_guests", "person_maid_family", "person_footman_1", "person_footman_2", "person_gardener"]),
		_card("guests", "house", -770, -430, ["person_guest_marquise", "person_guest_general", "person_guest_aviator", "person_guest_notary"]),
		_card("technicians", "house", 1010, -390, ["person_technician", "person_technician_2"]),
	]


## Les flèches : { from, to, by: il suffit de connaître un de ces souvenirs pour la tracer }.
static func get_links() -> Array[Dictionary]:
	return [
		_link("mission", "announcement", ["mission_briefing", "midnight_broadcast"]),
		_link("mission", "victor", ["mission_briefing"]),
		_link("mission", "ring", ["ring_from_photographer", "ring_lock"]),
		_link("master", "announcement", ["person_master", "master_will_talk"]),
		_link("master", "desk", ["agenda_june_12", "married_june_12"]),
		_link("desk", "draft", ["safe_code"]),
		_link("draft", "announcement", ["true_speech_draft"]),
		_link("wife", "master", ["person_wife"]),
		_link("wife", "deputy", ["wife_affair", "deputy_promises"]),
		_link("butler", "master", ["person_butler"]),
		_link("butler", "passages", ["passage_library_study", "passage_cellar_office"]),
		_link("journalist", "dossier", ["dossier_handover", "dossier_in_hatbox"]),
		_link("dossier", "horlogers", ["dossier_handover"]),
		_link("shot", "clock", ["revolver_in_clock", "singer_took_revolver"]),
		_link("clock", "singer", ["singer_took_revolver"]),
		_link("fountain", "shot", ["italian_words_fountain"]),
		_link("singer", "shot", ["singer_plan"]),
		_link("singer", "announcement", ["singer_believes_signal"]),
		_link("band", "singer", ["person_saxophonist"]),
		_link("shot", "collapse", ["master_died_without_bullet"]),
		_link("collapse", "ring", ["ring_pricked", "ring_needle"]),
		_link("collapse", "digitalis", ["digitalis_danger", "digitalis_flask"]),
		_link("doctor", "digitalis", ["digitalis_danger", "doctor_digitalis"]),
		_link("digitalis", "darkroom", ["digitalis_flask"]),
		_link("deputy", "signal", ["agreed_text", "signal_phrase"]),
		_link("deputy", "horlogers", ["clock_talk", "deputy_is_chief", "telegram_dawn"]),
		_link("heir", "signal", ["heir_reads_signal", "master_warns_son"]),
		_link("signal", "disc", ["backup_disc"]),
		_link("technicians", "disc", ["backup_disc_case", "backup_disc"]),
		_link("banker", "horlogers", ["banker_ledger"]),
		_link("diplomat", "cellar", ["diplomat_arms"]),
		_link("horlogers", "cellar", ["arms_in_cellar"]),
		_link("deputy", "chauffeur", ["phone_cut"]),
		_link("victor", "telephone", ["photographer_phone", "photographer_phone_lucia"]),
		_link("victor", "smoking_room", ["photographer_is_horloger", "hourglass_pin"]),
		_link("smoking_room", "horlogers", ["photographer_is_horloger", "hourglass_pin"]),
		_link("victor", "confidences", ["told_photographer_dossier", "told_photographer_singer", "told_photographer_needle", "told_photographer_accusation"]),
		_link("victor", "darkroom", ["journalist_lured", "journalist_found_dead"]),
		_link("victor", "ashes", ["photographer_burning", "burnt_papers"]),
	]


static func _card(id: String, group: String, x: float, y: float, facts: Array, options: Dictionary = {}) -> Dictionary:
	var names: Array[StringName] = []
	for fact: String in facts:
		names.append(StringName(fact))
	var solved_by: Array[StringName] = []
	for fact: String in options.get("solved_by", []) as Array:
		solved_by.append(StringName(fact))
	return {"id": id, "group": group, "at": Vector2(x, y), "facts": names, "big": bool(options.get("big", false)),
		"person": StringName(String(options.get("person", ""))), "solved_by": solved_by}


static func _link(from: String, to: String, by: Array) -> Dictionary:
	var names: Array[StringName] = []
	for memory: String in by:
		names.append(StringName(memory))
	return {"from": from, "to": to, "by": names}


## Le schéma tel que le joueur le connaît : { cards, links }. Chaque fiche visible reçoit en plus
## « state », « known » (les souvenirs connus), « missing » (combien il en reste) et « open » (une
## grande question sans réponse).
static func build(known: Array[StringName]) -> Dictionary:
	var visible: Dictionary[String, Dictionary] = {}
	var all: Dictionary[String, Dictionary] = {}
	for card: Dictionary in get_cards():
		all[String(card["id"])] = card
		var facts: Array[StringName] = []
		for fact: StringName in card["facts"]:
			if known.has(fact):
				facts.append(fact)
		if not facts.is_empty():
			visible[String(card["id"])] = _shown(card, State.KNOWN, facts, known)
	var links: Array[Dictionary] = []
	for link: Dictionary in get_links():
		if not (link["by"] as Array[StringName]).any(func(memory: StringName) -> bool: return known.has(memory)):
			continue
		for end: String in [link["from"], link["to"]]:
			if not visible.has(end):
				visible[end] = _shown(all[end], State.RUMOR, [] as Array[StringName], known)
		links.append(link)
	var cards: Array[Dictionary] = []
	cards.assign(visible.values())
	return {"cards": cards, "links": links}


static func _shown(card: Dictionary, state: State, facts: Array[StringName], known: Array[StringName]) -> Dictionary:
	var result := card.duplicate()
	var solved_by: Array[StringName] = card["solved_by"]
	result["state"] = state
	result["known"] = facts
	result["missing"] = (card["facts"] as Array).size() - facts.size()
	result["open"] = not solved_by.is_empty() and not solved_by.all(func(memory: StringName) -> bool: return known.has(memory))
	return result


## La fiche qui contient ce souvenir ({} s'il n'y en a pas).
static func find_card(memory_id: StringName) -> Dictionary:
	for card: Dictionary in get_cards():
		if (card["facts"] as Array[StringName]).has(memory_id):
			return card
	return {}


static func get_title(card: Dictionary) -> String:
	var person: StringName = card["person"]
	if person != &"":
		return CharacterLibrary.get_display_name(person)
	return String(TranslationServer.translate("CARD_" + String(card["id"]).to_upper()))


static func get_color(card: Dictionary) -> Color:
	return COLORS.get(String(card.get("group", "house")), COLORS["house"])


static func size_of(card: Dictionary) -> Vector2:
	return BIG_SIZE if bool(card["big"]) else CARD_SIZE


static var _pictures: Dictionary[String, Texture2D] = {}


## L'image d'une fiche (null si elle n'a pas encore été fabriquée : tools/ui/make_notebook_pictures.gd).
static func get_picture(card_id: String) -> Texture2D:
	if not _pictures.has(card_id):
		var path := PICTURE_PATH % card_id
		_pictures[card_id] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _pictures[card_id]
