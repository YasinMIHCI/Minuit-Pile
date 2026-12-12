extends GutTest
## Victor, l'ennemi caché qui revit la soirée (docs/mystere.md §5) : ce qu'il sait d'une boucle
## à l'autre, les erreurs qui le trahissent, la déduction du détective, et le faux nom de Simone.

const PHOTOGRAPHER_DIALOGUE: String = "res://characters/photographer/photographer.dialogue"

var _guard := GlobalStateGuard.new()


func before_each() -> void:
	_guard.capture()
	Memory.forget_all()
	WorldState.reset()
	TranslationServer.set_locale("fr")


func after_each() -> void:
	_guard.restore()


# --- Ce qu'il sait ---------------------------------------------------------------------

func test_he_relives_the_evening_from_loop_two() -> void:
	Loop.loop_number = 1
	PhotographerMind.refresh(0)
	assert_false(WorldState.is_flag_set(PhotographerMind.RELIVES_FLAG), "boucle 1 : il découvre la soirée")
	Loop.loop_number = 2
	PhotographerMind.refresh(0)
	assert_true(WorldState.is_flag_set(PhotographerMind.RELIVES_FLAG), "boucle 2 : il la revit")
	assert_false(WorldState.is_flag_set(PhotographerMind.SAW_SHOT_FLAG), "le coup de feu, seulement s'il a eu lieu")


func test_he_remembers_the_shot_he_saw() -> void:
	# Il est toujours dans la salle de bal à minuit : s'il y a eu un coup de feu, il l'a vu.
	Memory.learn(PhotographerMind.SHOT_MEMORY)
	Loop.loop_number = 1
	PhotographerMind.refresh(0)
	assert_false(WorldState.is_flag_set(PhotographerMind.SAW_SHOT_FLAG), "pendant la boucle même, rien ne change")
	Loop.loop_number = 2
	PhotographerMind.refresh(0)
	assert_true(WorldState.is_flag_set(PhotographerMind.SAW_SHOT_FLAG), "au réveil suivant, il s'en souvient")


func test_he_never_forgets_what_he_was_told() -> void:
	Loop.loop_number = 3
	Memory.learn(&"told_photographer_dossier")
	PhotographerMind.refresh(0)
	assert_true(WorldState.is_flag_set(&"photographer.knows_dossier"), "il s'en sert dans toutes les soirées")
	assert_false(WorldState.is_flag_set(&"photographer.told_dossier"), "mais ce soir, on ne lui a rien dit")


func test_every_retold_topic_has_its_three_answers() -> void:
	# Un sujet qu'on peut lui raconter : la première fois, « déjà dit » dans la même soirée,
	# et ce qu'il répond quand on le lui a dit dans une autre soirée (il fait semblant).
	var text := FileAccess.get_file_as_string(PHOTOGRAPHER_DIALOGUE)
	for topic: String in ["dossier", "singer", "needle"]:
		assert_true(text.contains("set_flag(\"photographer.told_%s\")" % topic), "%s : retenu pour la soirée" % topic)
		assert_true(text.contains("if flag(\"photographer.told_%s\")" % topic), "%s : « tu me l'as déjà dit »" % topic)
		assert_true(text.contains("learn(\"told_photographer_%s\")" % topic), "%s : il ne l'oublie jamais" % topic)


# --- Ses erreurs et la déduction ---------------------------------------------------------

func test_two_mistakes_reveal_that_he_remembers() -> void:
	var deduction := Deduction.new()
	deduction.clue_memories.assign([&"photographer_slip", &"photographer_burning"])
	deduction.memory_id = &"photographer_remembers"
	deduction.mystery_memory_id = &"mystery_victor_knows"
	add_child_autofree(deduction)
	assert_false(Memory.knows(&"mystery_victor_knows"), "aucun indice : aucune question")
	Memory.learn(&"photographer_slip")
	assert_true(Memory.knows(&"mystery_victor_knows"), "une erreur : une question dans le carnet")
	assert_false(Memory.knows(&"photographer_remembers"), "une seule ne suffit pas")
	Memory.learn(&"photographer_burning")
	assert_true(Memory.knows(&"photographer_remembers"), "deux erreurs : il revit la soirée, lui aussi")


func test_the_deduction_counts_what_was_known_before() -> void:
	# Les indices appris dans d'autres boucles comptent dès le début de la soirée.
	Memory.learn(&"photographer_phone_lucia")
	Memory.learn(&"photographer_knew_dossier")
	var deduction := Deduction.new()
	deduction.clue_memories.assign([&"photographer_phone_lucia", &"photographer_knew_dossier"])
	deduction.memory_id = &"photographer_remembers"
	add_child_autofree(deduction)
	assert_true(Memory.knows(&"photographer_remembers"))


func test_the_remembers_memory_answers_the_question() -> void:
	var conclusion := MemoryLibrary.get_def(&"photographer_remembers")
	assert_has(conclusion.resolves, &"mystery_victor_knows", "« Que sait Victor ? » trouve sa réponse")
	assert_eq(conclusion.category, MemoryDef.Category.PERSON, "c'est ce qu'on sait de Victor")


func test_simone_dead_though_victor_was_not_told_tonight() -> void:
	var witness := RoomWitness.new()
	witness.room = "chambre_noire"
	witness.flag = &"journalist_dead"
	witness.memory_id = &"photographer_knew_dossier"
	witness.required_memory = &"told_photographer_dossier"
	witness.forbidden_flags.assign([&"photographer.told_dossier"])
	WorldState.set_flag(&"journalist_dead", true, 780)
	assert_false(witness.is_visible_now(), "on ne lui a jamais parlé du dossier")
	Memory.learn(&"told_photographer_dossier")
	assert_true(witness.is_visible_now(), "on le lui avait dit… dans une autre soirée")
	WorldState.set_flag(&"photographer.told_dossier", true, 700)
	assert_false(witness.is_visible_now(), "on le lui a dit ce soir : rien d'étrange")
	witness.free()


# --- Le faux nom de Simone ----------------------------------------------------------------

func test_simone_goes_by_a_cover_name() -> void:
	var def := CharacterLibrary.get_def(&"journalist")
	assert_ne(tr(def.cover_name_key), def.cover_name_key, "le faux nom est traduit")
	assert_eq(CharacterLibrary.get_display_name(&"journalist"), "Simone Arnaud", "elle se présente sous un faux nom")
	Memory.learn(def.true_name_memory)
	assert_eq(CharacterLibrary.get_display_name(&"journalist"), "Simone Arnal", "son vrai nom, une fois découvert")
	assert_eq(CharacterLibrary.get_display_name(&"photographer"), "Victor Lanier", "les autres n'ont pas de faux nom")
