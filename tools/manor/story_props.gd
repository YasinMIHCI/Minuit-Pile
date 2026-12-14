class_name StoryProps
## Les objets de l'histoire (indices, documents, cachettes), avec leurs zones d'interaction :
## lire, examiner, fouiller, prendre, composer un code. Ils sont placés par le plan du manoir
## (ManorPlan.story). Depuis l'étape 7.12, ils ont un vrai modèle (BlockProps.model, fait par
## tools/blender/make_props.py) ; les blocs de la maquette restent la version de secours.
## Les papiers (lettres, croquis, photos) restent des feuilles simples.
## Leur face avant regarde -Z.

const INTERACTABLE_SCRIPT: String = "res://systems/interaction/interactable.gd"
const EXAMINABLE_SCRIPT: String = "res://systems/interaction/examinable.gd"
const READABLE_SCRIPT: String = "res://systems/interaction/readable.gd"
const PICKUP_SCRIPT: String = "res://systems/interaction/pickup.gd"
const SEARCHABLE_SCRIPT: String = "res://systems/interaction/searchable.gd"
const CODE_LOCK_SCRIPT: String = "res://systems/interaction/code_lock.gd"
const FLAG_VISIBILITY_SCRIPT: String = "res://systems/flags/flag_visibility.gd"
const FLAG_SWITCH_SCRIPT: String = "res://systems/interaction/flag_switch.gd"


## Construit l'objet type. Renvoie null si le type est inconnu.
static func make(b: ManorBuilder, type: String, params: Dictionary) -> Node3D:
	match type:
		"secretaire":
			return _secretaire(b, params)
		"clock_cache":
			return _clock_cache(b)
		"hatbox":
			return _hatbox(b)
		"book":
			return _book(b)
		"record_sleeve":
			return _record_sleeve(b)
		"photo_card":
			return _photo_card(b)
		"key_board":
			return _key_board(b)
		"sketch":
			return _sketch(b)
		"vial":
			return _vial(b)
		"suitcase":
			return _suitcase(b)
		"disc_case":
			return _disc_case(b)
		"ashes":
			return _ashes(b)
		"old_plan":
			return _old_plan(b)
		"clue":
			return _clue(b, params)
	return null


# --- Les objets -------------------------------------------------------------------

## Le secrétaire du maître (bibliothèque) : fermé par un code à 4 chiffres. Dedans, le brouillon
## du vrai discours. Sur l'abattant, l'agenda où le 12 juin est entouré.
static func _secretaire(b: ManorBuilder, params: Dictionary) -> Node3D:
	var body := _body()
	var v := _visual(body)
	if BlockProps.model(v, "secretaire") == null:
		b.add_box(v, "Lower", Vector3(0, 0.38, 0), Vector3(1.0, 0.76, 0.5), "wood_dark")
		b.add_box(v, "Flap", Vector3(0, 0.775, -0.44), Vector3(1.0, 0.03, 0.42), "wood_mid")
		b.add_box(v, "Upper", Vector3(0, 1.29, 0.07), Vector3(1.0, 1.0, 0.36), "wood_dark")
		b.add_box(v, "Shelf", Vector3(0, 1.02, 0.04), Vector3(0.94, 0.02, 0.28), "wood_mid")
		b.add_box(v, "Crown", Vector3(0, 1.82, 0.05), Vector3(1.08, 0.06, 0.42), "wood_mid")
		b.add_cylinder(v, "Inkwell", Vector3(0.35, 0.82, -0.52), 0.03, 0.035, 0.06, "ink", 8)
	var agenda := b.add_box(v, "Agenda", Vector3(-0.25, 0.805, -0.42), Vector3(0.16, 0.025, 0.22), "velvet_red")
	agenda.rotation_degrees.y = 8.0
	# Les portes fermées, et les mêmes portes ouvertes quand le code est bon.
	var closed := _flag_group(v, "ClosedDoors", StringName(params.get("open_flag", "secretaire.open")), false)
	for side: float in [-1.0, 1.0]:
		b.add_box(closed, "Door", Vector3(side * 0.25, 1.29, -0.125), Vector3(0.49, 0.95, 0.025), "wood_mid")
	b.add_box(closed, "Lock", Vector3(0, 1.29, -0.142), Vector3(0.06, 0.08, 0.01), "brass")
	var opened := _flag_group(v, "OpenDoors", StringName(params.get("open_flag", "secretaire.open")), true)
	for side: float in [-1.0, 1.0]:
		var leaf := b.add_box(opened, "Door", Vector3(side * 0.5, 1.29, -0.37), Vector3(0.49, 0.95, 0.025), "wood_mid")
		leaf.rotation_degrees.y = 90.0
	var draft := _flag_group(v, "Draft", &"event.master_takes_speech.done", false)
	# Posé en travers de l'étagère, pour rester derrière les portes fermées.
	var paper := b.add_box(draft, "Paper", Vector3(0.05, 1.035, 0.03), Vector3(0.21, 0.006, 0.29), "paper")
	paper.rotation_degrees.y = -80.0
	b.add_collision(body, "Body", Vector3(0, 0.4, -0.2), Vector3(1.0, 0.8, 0.9))
	b.add_collision(body, "Top", Vector3(0, 1.32, 0.05), Vector3(1.0, 1.04, 0.4))

	var lock := _interactable(body, "Lock", Vector3(0, 1.29, -0.2), Vector3(1.0, 0.95, 0.12), "ACTION_OPEN")
	lock.set(&"forbidden_flags", _names([String(params.get("open_flag", "secretaire.open"))]))
	_behavior(lock, CODE_LOCK_SCRIPT, "CodeLock", {
		"code": String(params.get("code", "1206")),
		"open_flag": StringName(params.get("open_flag", "secretaire.open")),
		"memory_id": &"safe_code",
	})
	var speech := _interactable(body, "SpeechDraft", Vector3(0, 1.1, -0.05), Vector3(0.9, 0.3, 0.3), "ACTION_READ", "ACTION_TAKE")
	speech.set(&"required_flag", StringName(params.get("open_flag", "secretaire.open")))
	speech.set(&"forbidden_flags", _names(["event.master_takes_speech.done"]))
	_behavior(speech, READABLE_SCRIPT, "Readable", {
		"title_key": "STORY_SPEECH_TITLE",
		"text_key": "STORY_SPEECH_TEXT",
		"memories": _names(["true_speech_draft", "master_turned"]),
		"handwritten": true,
		"suspicious": true,
	})
	_behavior(speech, PICKUP_SCRIPT, "Pickup", {"item_id": &"speech_draft", "visual": paper, "use_alt_action": true})
	var agenda_zone := _interactable(body, "AgendaBook", Vector3(-0.25, 0.84, -0.42), Vector3(0.32, 0.14, 0.3), "ACTION_READ")
	_behavior(agenda_zone, READABLE_SCRIPT, "Readable", {
		"title_key": "STORY_AGENDA_TITLE",
		"text_key": "STORY_AGENDA_TEXT",
		"memories": _names(["agenda_june_12"]),
		"handwritten": true,
		"suspicious": true,
	})
	return body


## Sur la grande horloge du hall (même place, face avant vers -Z) : la caisse qu'on fouille,
## et le revolver de Lucia, caché dans le socle, qu'on peut prendre une fois qu'on le sait.
static func _clock_cache(b: ManorBuilder) -> Node3D:
	var root := Node3D.new()
	# Le revolver n'est dans la caisse qu'après 14h45, quand Lucia l'y a caché.
	var revolver_group := _flag_group(root, "Hidden", &"event.revolver_hidden.done", true)
	var revolver := Node3D.new()
	revolver.name = &"Revolver"
	revolver_group.add_child(revolver)
	if BlockProps.model(revolver, "revolver", Vector3(0.04, 0.24, 0.0)) == null:
		b.add_box(revolver, "Frame", Vector3(0.05, 0.22, 0.0), Vector3(0.19, 0.11, 0.035), "iron")
		b.add_cylinder(revolver, "Barrel", Vector3(-0.08, 0.24, 0.0), 0.012, 0.012, 0.12, "iron", 6).rotation_degrees = Vector3(0, 0, 90)
	var case_zone := _interactable(root, "ClockCase", Vector3(0, 1.15, -0.25), Vector3(0.56, 1.25, 0.14), "ACTION_SEARCH")
	case_zone.set(&"required_flag", &"event.revolver_hidden.done")
	case_zone.set(&"forbidden_flags", _names(["singer_armed", "photographer.took_revolver"]))
	_behavior(case_zone, SEARCHABLE_SCRIPT, "Searchable", {"memory_id": &"revolver_in_clock"})
	var revolver_zone := _interactable(root, "Revolver", Vector3(0, 0.27, -0.27), Vector3(0.74, 0.5, 0.14), "ACTION_TAKE")
	revolver_zone.set(&"required_memory", &"revolver_in_clock")
	revolver_zone.set(&"required_flag", &"event.revolver_hidden.done")
	revolver_zone.set(&"forbidden_flags", _names(["singer_armed", "photographer.took_revolver", "singer_armed_victor"]))
	_behavior(revolver_zone, PICKUP_SCRIPT, "Pickup", {"item_id": &"revolver", "visual": revolver})
	return root


## Le carton à chapeau de Simone (vestiaire du hall) : le dossier noir y est caché après 21h25.
static func _hatbox(b: ManorBuilder) -> Node3D:
	var body := _body()
	var v := _visual(body)
	if BlockProps.model(v, "hatbox_console") == null:
		b.add_box(v, "Console", Vector3(0, 0.4, 0), Vector3(0.9, 0.8, 0.4), "wood_dark")
		b.add_cylinder(v, "Hatbox", Vector3(0.15, 0.91, 0), 0.2, 0.2, 0.22, "fabric_green", 16)
		b.add_cylinder(v, "Lid", Vector3(0.15, 1.03, 0), 0.21, 0.21, 0.03, "cloth_white", 16)
		b.add_cylinder(v, "SmallBox", Vector3(-0.25, 0.89, 0.02), 0.15, 0.15, 0.18, "cloth_white", 14)
	b.add_collision(body, "Body", Vector3(0, 0.5, 0), Vector3(0.9, 1.0, 0.4))
	var zone := _interactable(body, "Hatbox", Vector3(0.15, 0.95, -0.05), Vector3(0.46, 0.34, 0.46), "ACTION_SEARCH")
	zone.set(&"required_flag", &"event.dossier_hidden.done")
	_behavior(zone, READABLE_SCRIPT, "Readable", {
		"title_key": "STORY_DOSSIER_TITLE",
		"text_key": "STORY_DOSSIER_TEXT",
		"memories": _names(["horlogers_exist", "master_turned", "dossier_handover"]),
		"suspicious": true,
	})
	return body


## Les Misérables, tome III (bibliothèque), qui dépasse du rayonnage : les notes de Simone.
static func _book(b: ManorBuilder) -> Node3D:
	var root := Node3D.new()
	# Le dos du livre vers la pièce.
	var tome := BlockProps.model(root, "tome", Vector3(0, 0, -0.06))
	if tome != null:
		tome.rotation_degrees.y = 180.0
	else:
		b.add_box(root, "BookCover", Vector3(0, 0.12, -0.03), Vector3(0.05, 0.24, 0.17), "velvet_red")
		b.add_box(root, "Pages", Vector3(0, 0.12, -0.117), Vector3(0.04, 0.22, 0.004), "paper")
	var zone := _interactable(root, "Book", Vector3(0, 0.12, -0.08), Vector3(0.24, 0.3, 0.18), "ACTION_READ")
	_behavior(zone, READABLE_SCRIPT, "Readable", {
		"title_key": "STORY_NOTES_TITLE",
		"text_key": "STORY_NOTES_TEXT",
		"memories": _names(["journalist_true_identity", "horlogers_exist"]),
		"handwritten": true,
	})
	return root


## La pochette du disque « Lucia Bellandi canta » (salon), avec sa photo.
static func _record_sleeve(b: ManorBuilder) -> Node3D:
	var root := Node3D.new()
	var sleeve := Node3D.new()
	sleeve.name = &"Sleeve"
	root.add_child(sleeve)
	if BlockProps.model(sleeve, "record_sleeve") == null:
		b.add_box(sleeve, "Cover", Vector3(0, 0.004, 0), Vector3(0.31, 0.006, 0.31), "velvet_red")
		b.add_box(sleeve, "Portrait", Vector3(0.03, 0.008, 0.03), Vector3(0.15, 0.002, 0.17), "paper")
		b.add_box(sleeve, "Title", Vector3(0.0, 0.008, -0.11), Vector3(0.24, 0.002, 0.04), "gold")
	sleeve.rotation_degrees.y = 14.0
	var zone := _interactable(root, "RecordSleeve", Vector3(0, 0.05, 0), Vector3(0.4, 0.14, 0.4), "ACTION_EXAMINE")
	_behavior(zone, EXAMINABLE_SCRIPT, "Examinable", {
		"title_key": "STORY_RECORD_TITLE",
		"description_key": "STORY_RECORD_DESC",
		"visual": sleeve,
		"examine_rotation_degrees": Vector3(75, 0, 0),
		"memory_id": &"singer_true_identity",
	})
	return root


## La photo de Paolo glissée dans le cadre du miroir de Lucia (loge).
static func _photo_card(b: ManorBuilder) -> Node3D:
	var root := Node3D.new()
	var card := Node3D.new()
	card.name = &"Card"
	root.add_child(card)
	b.add_box(card, "Paper", Vector3(0, 0.08, 0), Vector3(0.12, 0.16, 0.004), "paper")
	b.add_box(card, "Picture", Vector3(0, 0.09, -0.003), Vector3(0.09, 0.1, 0.002), "slate")
	card.rotation_degrees.z = -7.0
	var zone := _interactable(root, "PhotoCard", Vector3(0, 0.08, -0.05), Vector3(0.22, 0.24, 0.1), "ACTION_EXAMINE")
	_behavior(zone, EXAMINABLE_SCRIPT, "Examinable", {
		"title_key": "STORY_PHOTO_TITLE",
		"description_key": "STORY_PHOTO_DESC",
		"visual": card,
		"memory_id": &"singer_true_identity",
	})
	return root


## Le vieux plan des Aubiers (1858) : un grand registre relié, ouvert sur la table de la
## bibliothèque. Les plans de l'architecte montrent l'escalier dérobé du bureau et la descente
## de l'office à la cave (docs/indices.md : les deux chemins par le plan).
static func _old_plan(b: ManorBuilder) -> Node3D:
	var root := Node3D.new()
	var book := Node3D.new()
	book.name = &"Book"
	root.add_child(book)
	# Deux pages ouvertes à plat, sur une reliure de cuir, et le plan jauni dessus.
	if BlockProps.model(book, "old_plan") == null:
		b.add_box(book, "Binding", Vector3(0, 0.012, 0), Vector3(0.66, 0.024, 0.46), "velvet_red")
		b.add_box(book, "PagesLeft", Vector3(-0.16, 0.03, 0), Vector3(0.3, 0.012, 0.42), "paper")
		b.add_box(book, "PagesRight", Vector3(0.16, 0.03, 0), Vector3(0.3, 0.012, 0.42), "paper")
		b.add_box(book, "Spine", Vector3(0, 0.03, 0), Vector3(0.012, 0.014, 0.42), "wood_dark")
	# Les murs du plan, à l'encre.
	for line: Array in [[-0.16, -0.12, 0.24, 0.004], [-0.16, 0.12, 0.24, 0.004], [-0.27, 0.0, 0.004, 0.24], [-0.06, 0.0, 0.004, 0.24],
			[0.16, -0.1, 0.24, 0.004], [0.16, 0.1, 0.24, 0.004], [0.05, 0.0, 0.004, 0.2], [0.27, 0.0, 0.004, 0.2], [0.16, 0.0, 0.004, 0.2]]:
		b.add_box(book, "Ink", Vector3(float(line[0]), 0.037, float(line[1])), Vector3(float(line[2]), 0.002, float(line[3])), "ink")
	# L'escalier dérobé, hachuré en rouge par l'architecte.
	b.add_box(book, "SecretStair", Vector3(-0.09, 0.037, 0.02), Vector3(0.03, 0.002, 0.14), "wine")
	b.add_box(book, "SecretStair2", Vector3(0.22, 0.037, -0.05), Vector3(0.08, 0.002, 0.025), "wine")
	var zone := _interactable(root, "OldPlan", Vector3(0, 0.08, 0), Vector3(0.72, 0.18, 0.52), "ACTION_READ")
	_behavior(zone, READABLE_SCRIPT, "Readable", {
		"title_key": "STORY_OLD_PLAN_TITLE",
		"text_key": "STORY_OLD_PLAN_TEXT",
		"memories": _names(["passage_library_study", "passage_cellar_office"]),
	})
	return root


## Le tableau des clés de l'office : la cave, la loge et la chambre noire.
static func _key_board(b: ManorBuilder) -> Node3D:
	var root := Node3D.new()
	var board := Node3D.new()
	board.name = &"Board"
	root.add_child(board)
	if BlockProps.model(board, "key_board") == null:
		b.add_box(board, "Plank", Vector3(0, 0.22, 0.0), Vector3(0.62, 0.46, 0.03), "wood_dark")
		b.add_box(board, "Frame", Vector3(0, 0.22, 0.012), Vector3(0.68, 0.52, 0.02), "wood_mid")
		for i: int in 4:
			b.add_box(board, "Label", Vector3(-0.22 + i * 0.147, 0.08, -0.018), Vector3(0.09, 0.03, 0.003), "paper")
			b.add_cylinder(board, "Hook", Vector3(-0.22 + i * 0.147, 0.3, -0.03), 0.008, 0.008, 0.04, "brass", 6).rotation_degrees = Vector3(90, 0, 0)
	var keys: Dictionary[String, Vector3] = {"CellarKey": Vector3(-0.22, 0.24, -0.035), "LogeKey": Vector3(-0.073, 0.24, -0.035), "DarkroomKey": Vector3(0.073, 0.24, -0.035)}
	var items: Dictionary[String, StringName] = {"CellarKey": &"cellar_key", "LogeKey": &"loge_key", "DarkroomKey": &"darkroom_key"}
	var examine := _interactable(root, "KeyBoard", Vector3(0, 0.4, -0.06), Vector3(0.66, 0.16, 0.1), "ACTION_EXAMINE")
	_behavior(examine, EXAMINABLE_SCRIPT, "Examinable", {
		"title_key": "STORY_KEYS_TITLE",
		"description_key": "STORY_KEYS_DESC",
		"visual": board,
		"memory_id": &"keys_board",
	})
	for key_name: String in keys:
		var key := Node3D.new()
		key.name = StringName(key_name + "Mesh")
		key.position = keys[key_name]
		root.add_child(key)
		if BlockProps.model(key, "key_brass" if key_name == "LogeKey" else "key_iron") == null:
			b.add_box(key, "Key", Vector3.ZERO, Vector3(0.025, 0.09, 0.008), "brass" if key_name == "LogeKey" else "iron")
		var zone := _interactable(root, key_name, keys[key_name] + Vector3(0, -0.02, -0.03), Vector3(0.14, 0.2, 0.1), "ACTION_TAKE")
		_behavior(zone, PICKUP_SCRIPT, "Pickup", {"item_id": items[key_name], "visual": key})
	return root


## Le croquis de la chevalière (établi de la chambre noire) : l'aiguille et son mécanisme.
static func _sketch(b: ManorBuilder) -> Node3D:
	var root := Node3D.new()
	# Dès la boucle 2, Victor brûle le croquis vers 19h30, s'il est encore là (docs/mystere.md §5.4).
	var sheet := _flag_group(root, "SketchSheet", &"darkroom_papers_burned", false)
	var paper := b.add_box(sheet, "SketchPaper", Vector3(0, 0.003, 0), Vector3(0.21, 0.004, 0.29), "paper")
	paper.rotation_degrees.y = 20.0
	if BlockProps.model(root, "sketch_tools") == null:
		b.add_cylinder(root, "Loupe", Vector3(0.14, 0.01, -0.12), 0.04, 0.04, 0.012, "glass", 12)
		b.add_box(root, "Tweezers", Vector3(-0.1, 0.005, 0.18), Vector3(0.01, 0.006, 0.12), "iron")
	var zone := _interactable(root, "Sketch", Vector3(0, 0.05, 0), Vector3(0.36, 0.12, 0.4), "ACTION_READ", "ACTION_TAKE")
	zone.set(&"forbidden_flags", _names(["darkroom_papers_burned"]))
	_behavior(zone, READABLE_SCRIPT, "Readable", {
		"title_key": "STORY_SKETCH_TITLE",
		"text_key": "STORY_SKETCH_TEXT",
		"memories": _names(["ring_needle"]),
		"handwritten": true,
		"suspicious": true,
	})
	_behavior(zone, PICKUP_SCRIPT, "Pickup", {"item_id": &"needle_sketch", "visual": paper, "use_alt_action": true})
	return root


## Le flacon vide de digitaline (établi de la chambre noire).
static func _vial(b: ManorBuilder) -> Node3D:
	var root := Node3D.new()
	var vial := Node3D.new()
	vial.name = &"VialGlass"
	root.add_child(vial)
	if BlockProps.model(vial, "vial") == null:
		b.add_cylinder(vial, "Glass", Vector3(0, 0.05, 0), 0.022, 0.026, 0.1, "glass", 10)
		b.add_cylinder(vial, "Cork", Vector3(0, 0.11, 0), 0.016, 0.016, 0.025, "wood_mid", 8)
		b.add_box(vial, "Label", Vector3(0, 0.05, -0.024), Vector3(0.03, 0.035, 0.002), "paper")
	var zone := _interactable(root, "Vial", Vector3(0, 0.06, 0), Vector3(0.16, 0.18, 0.16), "ACTION_EXAMINE")
	_behavior(zone, EXAMINABLE_SCRIPT, "Examinable", {
		"title_key": "STORY_VIAL_TITLE",
		"description_key": "STORY_VIAL_DESC",
		"visual": vial,
		"memory_id": &"poison_digitalis",
	})
	return root


## La valise du photographe (chambre noire) : la notice technique de l'Agence, et une épingle.
static func _suitcase(b: ManorBuilder) -> Node3D:
	var body := _body()
	var v := _visual(body)
	if BlockProps.model(v, "suitcase") == null:
		b.add_box(v, "Stand", Vector3(0, 0.2, 0), Vector3(0.66, 0.4, 0.38), "wood_mid")
		b.add_box(v, "Case", Vector3(0, 0.5, 0), Vector3(0.64, 0.2, 0.4), "car_black")
		b.add_box(v, "Strap", Vector3(0, 0.5, 0), Vector3(0.66, 0.205, 0.05), "brass")
		b.add_box(v, "Handle", Vector3(0, 0.5, -0.21), Vector3(0.14, 0.04, 0.03), "brass")
	b.add_collision(body, "Body", Vector3(0, 0.3, 0), Vector3(0.66, 0.6, 0.4))
	var zone := _interactable(body, "Suitcase", Vector3(0, 0.56, -0.04), Vector3(0.7, 0.28, 0.46), "ACTION_SEARCH", "ACTION_TAKE")
	_behavior(zone, READABLE_SCRIPT, "Readable", {
		"title_key": "STORY_NOTICE_TITLE",
		"text_key": "STORY_NOTICE_TEXT",
		"memories": _names(["ring_lock", "ring_unlock_method", "ring_needle", "hourglass_pin"]),
		"suspicious": true,
	})
	_behavior(zone, PICKUP_SCRIPT, "Pickup", {"item_id": &"agency_notice", "use_alt_action": true, "keep_interactable": true})
	return body


## Les cendres du fourneau de la cuisine : dès la boucle 2, Victor y brûle ses papiers vers
## 19h30. Un coin de papier a échappé au feu. Rien n'apparaît avant.
static func _ashes(b: ManorBuilder) -> Node3D:
	var root := Node3D.new()
	var heap := _flag_group(root, "BurntPapers", &"darkroom_papers_burned", true)
	if BlockProps.model(heap, "ashes_tray") == null:
		b.add_box(heap, "Tray", Vector3(0, 0.02, 0), Vector3(0.5, 0.04, 0.34), "iron")
		b.add_box(heap, "Ash", Vector3(0, 0.05, 0.02), Vector3(0.4, 0.03, 0.26), "soot")
		var scrap := b.add_box(heap, "Scrap", Vector3(0.12, 0.068, -0.06), Vector3(0.08, 0.004, 0.06), "paper")
		scrap.rotation_degrees.y = -25.0
	var zone := _interactable(root, "Ashes", Vector3(0, 0.08, 0), Vector3(0.6, 0.24, 0.44), "ACTION_EXAMINE")
	zone.set(&"required_flag", &"darkroom_papers_burned")
	_behavior(zone, READABLE_SCRIPT, "Readable", {
		"title_key": "STORY_ASHES_TITLE",
		"text_key": "STORY_ASHES_TEXT",
		"memories": _names(["burnt_papers"]),
	})
	return root


## La mallette de Marcel (régie) : un disque « Allocution – secours ».
static func _disc_case(b: ManorBuilder) -> Node3D:
	var body := _body()
	var v := _visual(body)
	if BlockProps.model(v, "disc_case") == null:
		b.add_box(v, "Case", Vector3(0, 0.19, 0), Vector3(0.46, 0.36, 0.12), "wood_dark")
		b.add_box(v, "Handle", Vector3(0, 0.39, 0), Vector3(0.12, 0.04, 0.03), "brass")
		b.add_box(v, "Label", Vector3(0.1, 0.24, -0.062), Vector3(0.12, 0.05, 0.003), "paper")
	b.add_collision(body, "Body", Vector3(0, 0.2, 0), Vector3(0.46, 0.4, 0.12))
	var zone := _interactable(body, "DiscCase", Vector3(0, 0.22, -0.06), Vector3(0.5, 0.44, 0.24), "ACTION_SEARCH")
	_behavior(zone, READABLE_SCRIPT, "Readable", {
		"title_key": "STORY_DISC_TITLE",
		"text_key": "STORY_DISC_TEXT",
		"memories": _names(["backup_disc_case"]),
		"suspicious": true,
	})
	return body


## Un indice générique, décrit entièrement par ses réglages (data/story, phase 7) :
## - "look": [[nom, [x, y, z], [l, h, p], matière], ...] : les blocs visibles ;
## - "model": un vrai modèle (assets/models/props/<id>) qui remplace les blocs de "look" ;
## - "show" / "hide": drapeau qui montre (ou cache) tout l'objet ;
## - "zone": [[x, y, z], [l, h, p]] et "action" (clé, ACTION_READ par défaut), "alt" ;
## - "req": drapeau requis, "forbid": [drapeaux], "need_memory": souvenir requis pour viser ;
## - "read": {"title", "text", "memories", "hand", "suspicious"} : un document ;
## - "pick": objet de la poche (prendre avec l'action secondaire si "read" existe aussi) ;
## - "switch": {"flags", "item", "consume", "message", "missing", "memories"} : une action.
static func _clue(b: ManorBuilder, params: Dictionary) -> Node3D:
	var root := Node3D.new()
	var look := Node3D.new()
	look.name = &"Look"
	root.add_child(look)
	if params.has("show"):
		_behavior(look, FLAG_VISIBILITY_SCRIPT, "FlagVisibility", {"flag": StringName(String(params["show"])), "visible_when_set": true})
	elif params.has("hide"):
		_behavior(look, FLAG_VISIBILITY_SCRIPT, "FlagVisibility", {"flag": StringName(String(params["hide"])), "visible_when_set": false})
	var has_model := params.has("model") and BlockProps.model(look, String(params["model"])) != null
	for part: Variant in [] if has_model else params.get("look", []) as Array:
		var row := part as Array
		var p := row[1] as Array
		var s := row[2] as Array
		b.add_box(look, String(row[0]), Vector3(p[0], p[1], p[2]), Vector3(s[0], s[1], s[2]), String(row[3]))
	var zone_data := params.get("zone", [[0, 0.1, 0], [0.4, 0.3, 0.4]]) as Array
	var center := zone_data[0] as Array
	var size := zone_data[1] as Array
	var has_read := params.has("read")
	var action := String(params.get("action", "ACTION_READ" if has_read else "ACTION_TAKE"))
	var alt := String(params.get("alt", "ACTION_TAKE" if has_read and params.has("pick") else ""))
	var zone := _interactable(root, String(params.get("zone_name", "Clue")), Vector3(center[0], center[1], center[2]), Vector3(size[0], size[1], size[2]), action, alt)
	if params.has("req"):
		zone.set(&"required_flag", StringName(String(params["req"])))
	if params.has("forbid"):
		zone.set(&"forbidden_flags", _names(params["forbid"] as Array))
	if params.has("need_memory"):
		zone.set(&"required_memory", StringName(String(params["need_memory"])))
	if has_read:
		var read := params["read"] as Dictionary
		_behavior(zone, READABLE_SCRIPT, "Readable", {
			"title_key": String(read["title"]),
			"text_key": String(read["text"]),
			"memories": _names(read.get("memories", []) as Array),
			"handwritten": bool(read.get("hand", false)),
			"suspicious": bool(read.get("suspicious", false)),
		})
	if params.has("pick"):
		_behavior(zone, PICKUP_SCRIPT, "Pickup", {"item_id": StringName(String(params["pick"])), "visual": look, "use_alt_action": has_read})
	if params.has("switch"):
		var sw := params["switch"] as Dictionary
		_behavior(zone, FLAG_SWITCH_SCRIPT, "FlagSwitch", {
			"flags": _names(sw.get("flags", []) as Array),
			"needed_item": StringName(String(sw.get("item", ""))),
			"consume_item": bool(sw.get("consume", false)),
			"message_key": String(sw.get("message", "")),
			"missing_key": String(sw.get("missing", "")),
			"memories": _names(sw.get("memories", []) as Array),
		})
	return root


# --- Outils -------------------------------------------------------------------------

static func _body() -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	return body


static func _visual(body: Node3D) -> Node3D:
	var visual := Node3D.new()
	visual.name = &"Visual"
	body.add_child(visual)
	return visual


## Un groupe de décor visible seulement quand le drapeau est levé (ou baissé).
static func _flag_group(parent: Node3D, group_name: String, flag: StringName, visible_when_set: bool) -> Node3D:
	var group := Node3D.new()
	group.name = StringName(group_name)
	parent.add_child(group)
	_behavior(group, FLAG_VISIBILITY_SCRIPT, "FlagVisibility", {"flag": flag, "visible_when_set": visible_when_set})
	return group


## Une zone qu'on vise (Interactable) avec sa forme.
static func _interactable(parent: Node3D, zone_name: String, center: Vector3, size: Vector3, action_key: String, alt_action_key: String = "") -> Area3D:
	var area := Area3D.new()
	area.set_script(load(INTERACTABLE_SCRIPT))
	area.name = StringName(zone_name)
	area.position = center
	area.collision_layer = 4
	area.collision_mask = 0
	area.monitoring = false
	area.set(&"action_key", action_key)
	area.set(&"alt_action_key", alt_action_key)
	parent.add_child(area)
	var shape := CollisionShape3D.new()
	shape.name = &"Shape"
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	area.add_child(shape)
	return area


## Un comportement (Readable, Pickup…) sous une zone, avec ses réglages.
static func _behavior(parent: Node, script_path: String, node_name: String, settings: Dictionary) -> Node:
	var node := Node.new()
	node.set_script(load(script_path))
	node.name = StringName(node_name)
	for property: Variant in settings:
		node.set(StringName(String(property)), settings[property])
	parent.add_child(node)
	return node


static func _names(values: Array) -> Array[StringName]:
	var result: Array[StringName] = []
	for value: Variant in values:
		result.append(StringName(String(value)))
	return result
