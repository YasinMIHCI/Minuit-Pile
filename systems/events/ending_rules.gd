class_name EndingRules
## Le choix de la fin, quand la journée devient définitive (docs/chronologie.md §9).
## Tout se lit dans les drapeaux de la boucle : c'est une simple fonction, la même en jeu et dans
## l'outil de chronologie.
##
## La journée devient définitive si le porteur de la chevalière est vivant à 0h15, ou si le lien
## entre la montre et la balise a été rompu avant (chevalière retirée, montre donnée, détective
## parti) : drapeau beacon_link_broken.

## Drapeaux lus (posés par les événements, les dialogues et les actions du joueur).
const MASTER_DEAD: StringName = &"master_dead"
const LINK_BROKEN: StringName = &"beacon_link_broken"
const CELLAR_EXPLODED: StringName = &"cellar_exploded"
const PACT_ACCEPTED: StringName = &"pact_accepted"
const DETECTIVE_LEFT: StringName = &"detective_left"
const DETECTIVE_DEAD: StringName = &"detective_dead"
const WATCH_GIVEN: StringName = &"watch_given"
const PHOTOGRAPHER_DEAD: StringName = &"photographer_dead"
const SIGNAL_BROADCAST: StringName = &"event.backup_disc.done"
const FLED_WITH_SIMONE: StringName = &"fled_with_simone"
const PHOTOGRAPHER_NAMED: StringName = &"photographer_named"
const MASTER_COLLAPSED: StringName = &"master_collapsed"

## Les fins, dans l'ordre où on les essaie.
const ENDINGS: Array[StringName] = [
	&"taxi", &"massacre", &"pacte", &"fuite", &"minuit_pile", &"sacrifice",
	&"oeil_pour_oeil", &"coupable", &"voix_de_la_france",
]


## La fin de la journée, ou vide si la boucle doit repartir (le porteur de la balise est mort
## sans que le lien soit rompu).
static func pick(flags: FlagSet) -> StringName:
	var master_dead := flags.is_flag_set(MASTER_DEAD)
	var link_broken := flags.is_flag_set(LINK_BROKEN)
	if master_dead and not link_broken:
		return &""
	if flags.is_flag_set(CELLAR_EXPLODED):
		return &"massacre"
	if flags.is_flag_set(PACT_ACCEPTED):
		return &"pacte"
	if flags.is_flag_set(DETECTIVE_LEFT):
		return &"fuite"
	if master_dead:
		return &"minuit_pile"
	if flags.is_flag_set(DETECTIVE_DEAD):
		return &"sacrifice"
	if flags.is_flag_set(PHOTOGRAPHER_DEAD):
		return &"oeil_pour_oeil"
	if flags.is_flag_set(SIGNAL_BROADCAST):
		return &"coupable"
	return &"voix_de_la_france"


## La raison de la fin de boucle quand la journée ne peut pas devenir définitive.
static func rewind_reason(flags: FlagSet) -> LoopManager.EndReason:
	if flags.is_flag_set(MASTER_COLLAPSED):
		return LoopManager.EndReason.TARGET_COLLAPSED
	return LoopManager.EndReason.TARGET_DIED


## Les lignes d'épilogue à ajouter au texte d'une fin (clés de traduction), selon le sort des autres.
static func epilogue_keys(ending_id: StringName, flags: FlagSet) -> Array[String]:
	var keys: Array[String] = []
	if ending_id == &"fuite" and flags.is_flag_set(FLED_WITH_SIMONE):
		keys.append("EPILOGUE_FLED_WITH_SIMONE")
	if ending_id in [&"voix_de_la_france", &"coupable", &"oeil_pour_oeil", &"sacrifice"]:
		if flags.is_flag_set(PHOTOGRAPHER_NAMED):
			keys.append("EPILOGUE_VICTOR_ARRESTED")
		elif not flags.is_flag_set(PHOTOGRAPHER_DEAD):
			keys.append("EPILOGUE_VICTOR_FREE")
	for victim: Array in [[&"journalist_dead", "EPILOGUE_SIMONE_DEAD"], [&"heir_dead", "EPILOGUE_JULIEN_DEAD"],
			[&"wife_dead", "EPILOGUE_HELENE_DEAD"], [&"banker_dead", "EPILOGUE_TESSIER_DEAD"],
			[&"butler_dead", "EPILOGUE_BASTIDE_DEAD"], [&"singer_dead", "EPILOGUE_LUCIA_DEAD"],
			[&"diplomat_dead", "EPILOGUE_RICARDI_DEAD"]]:
		if flags.is_flag_set(victim[0]) and ending_id != &"massacre":
			keys.append(String(victim[1]))
	return keys
