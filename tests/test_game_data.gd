extends GutTest
## Les données du jeu se tiennent, dans chaque manoir (le vrai et la maquette de test) :
## personnages, emplois du temps, spots, événements, drapeaux.
## Ce test attrape les fautes de frappe (un spot ou un drapeau mal écrit) avant qu'on joue.

const CHARACTERS_DIR: String = "res://characters"
const EVENTS_DIR: String = "res://data/events"
const ITEMS_DIR: String = "res://data/items"
const MANOR_SCENE: String = "res://world/manor/manor.tscn"
const TEST_MANOR_SCENE: String = "res://world/test_manor/test_manor.tscn"
## Les drapeaux posés par les dialogues : « do set_flag("singer_convinced") ».
const DIALOGUE_FLAG_PATTERN: String = "set_flag\\(\"([a-z0-9_.]+)\"\\)"
const SKIPPED_DIRS: PackedStringArray = ["res://addons", "res://tests", "res://.godot"]

var _manors: Dictionary[String, Node] = {}


func before_all() -> void:
	for path: String in [MANOR_SCENE, TEST_MANOR_SCENE]:
		_manors[path] = (load(path) as PackedScene).instantiate()


func after_all() -> void:
	for manor: Node in _manors.values():
		manor.free()


func test_characters_are_complete() -> void:
	var characters := _load_all_characters()
	assert_gt(characters.size(), 8, "les personnages de la tranche et ceux de la maquette")
	var ids: Array[StringName] = []
	for def: CharacterDef in characters:
		assert_false(def.character_id.is_empty())
		assert_does_not_have(ids, def.character_id, "identifiant unique : %s" % def.character_id)
		ids.append(def.character_id)
		assert_not_null(def.schedule, "%s a un emploi du temps" % def.character_id)
		assert_not_null(def.dialogue, "%s a un dialogue" % def.character_id)
		assert_gt(def.walk_speed, 0.0)
		assert_not_null(def.schedule.get_first_entry(), "%s a une entrée sans condition" % def.character_id)


func test_every_character_lives_in_a_manor() -> void:
	var placed: Array[CharacterDef] = []
	for path: String in _manors:
		placed.append_array(_manor_characters(_manors[path]))
	for def: CharacterDef in _load_all_characters():
		assert_has(placed, def, "%s est placé dans un manoir" % def.character_id)


func test_the_slice_has_its_cast() -> void:
	var ids: Array[StringName] = []
	for def: CharacterDef in _manor_characters(_manors[MANOR_SCENE]):
		ids.append(def.character_id)
	for character_id: StringName in [&"master", &"photographer", &"singer", &"butler", &"journalist", &"technician"]:
		assert_has(ids, character_id)


func test_character_names_are_translated() -> void:
	var locale := TranslationServer.get_locale()
	for def: CharacterDef in _load_all_characters():
		for language: String in ["fr", "en"]:
			TranslationServer.set_locale(language)
			assert_ne(tr(def.name_key), def.name_key, "%s traduit en %s" % [def.name_key, language])
	TranslationServer.set_locale(locale)


func test_every_scheduled_spot_exists_in_its_manor() -> void:
	for path: String in _manors:
		var spots := _manor_spot_ids(_manors[path])
		for def: CharacterDef in _manor_characters(_manors[path]):
			for entry: ScheduleEntry in def.schedule.entries:
				assert_has(spots, entry.spot_id, "%s : spot %s (%s)" % [def.character_id, entry.spot_id, path.get_file()])


func test_every_event_file_is_in_a_director() -> void:
	var in_directors: Array[String] = []
	for path: String in _manors:
		for event: WorldEvent in _manor_events(_manors[path]):
			in_directors.append(event.resource_path)
	var ids: Array[StringName] = []
	for event: WorldEvent in _load_all_events(EVENTS_DIR):
		assert_has(in_directors, event.resource_path, "événement branché : " + event.resource_path)
		assert_does_not_have(ids, event.event_id, "identifiant unique : %s" % event.event_id)
		ids.append(event.event_id)
		assert_true(event.trigger_minute >= 0 or not event.trigger_flag.is_empty(), "%s a un déclencheur" % event.event_id)


func test_event_participants_exist_in_their_manor() -> void:
	for path: String in _manors:
		var characters: Array[StringName] = []
		for def: CharacterDef in _manor_characters(_manors[path]):
			characters.append(def.character_id)
		var spots := _manor_spot_ids(_manors[path])
		for event: WorldEvent in _manor_events(_manors[path]):
			for participant: EventParticipant in event.participants:
				assert_has(characters, participant.character_id, "%s : personnage %s" % [event.event_id, participant.character_id])
				var found := false
				for spot_id: StringName in spots:
					if Spot.matches(spot_id, participant.spot_query):
						found = true
				assert_true(found, "%s : le lieu « %s » existe" % [event.event_id, participant.spot_query])


func test_every_conversation_has_present_speakers() -> void:
	for path: String in _manors:
		var characters: Array[StringName] = []
		for def: CharacterDef in _manor_characters(_manors[path]):
			characters.append(def.character_id)
		var voices: Array[StringName] = []
		for node: Node in _manors[path].find_children("*", "", true, false):
			if node is VoiceSource:
				voices.append((node as VoiceSource).voice_id)
		var director := _manors[path].get_node(^"ConversationDirector") as ConversationDirector
		for conversation: Conversation in director.conversations:
			for speaker: StringName in conversation.get_speakers():
				assert_true(characters.has(speaker) or voices.has(speaker), "%s : qui est %s ?" % [conversation.conversation_id, speaker])


func test_every_condition_flag_can_be_raised() -> void:
	# Un drapeau utilisé dans une condition doit être posé quelque part : par un événement,
	# un objet du manoir, un dialogue, la poche, ou ce dont se souvient le photographe.
	var from_dialogues := _dialogue_flags()
	for path: String in _manors:
		var manor := _manors[path]
		var produced: Array[StringName] = from_dialogues.duplicate()
		var used: Array[StringName] = []
		for event: WorldEvent in _manor_events(manor):
			produced.append(event.get_done_flag())
			produced.append(event.get_cancelled_flag())
			for effect: EventEffect in event.effects:
				if effect is SetFlagEffect:
					produced.append((effect as SetFlagEffect).flag)
			used.append_array(event.required_flags)
			used.append_array(event.forbidden_flags)
			if not event.trigger_flag.is_empty():
				used.append(event.trigger_flag)
		for item_id: StringName in _item_ids():
			produced.append(Pocket.get_flag(item_id))
		produced.append(PhotographerMind.RELIVES_FLAG)
		produced.append(PhotographerMind.SAW_SHOT_FLAG)
		for memory_id: StringName in MemoryLibrary.get_all():
			var known_flag := PhotographerMind.get_flag_for(memory_id)
			if known_flag != &"":
				produced.append(known_flag)
		for node: Node in manor.find_children("*", "", true, false):
			if node is FlagAction:
				produced.append((node as FlagAction).flag)
			elif node is FlagSwitch:
				produced.append_array((node as FlagSwitch).flags)
			elif node is PlayerPresence:
				produced.append((node as PlayerPresence).flag)
			elif node is Door:
				produced.append((node as Door).get_unlocked_flag())
				produced.append((node as Door).get_locked_flag())
				produced.append((node as Door).get_open_flag())
			elif node is CodeLock:
				produced.append((node as CodeLock).open_flag)
			elif node is ApproachTalk:
				produced.append((node as ApproachTalk).done_flag)
				used.append_array((node as ApproachTalk).required_flags)
				used.append_array((node as ApproachTalk).forbidden_flags)
			elif node is Interactable:
				if (node as Interactable).required_flag != &"":
					used.append((node as Interactable).required_flag)
				used.append_array((node as Interactable).forbidden_flags)
			elif node is FlagVisibility:
				used.append((node as FlagVisibility).flag)
			elif node is RoomWitness:
				used.append((node as RoomWitness).flag)
				used.append_array((node as RoomWitness).forbidden_flags)
		for def: CharacterDef in _manor_characters(manor):
			used.append_array(def.schedule.get_condition_flags())
		for flag: StringName in used:
			assert_has(produced, flag, "le drapeau %s peut être posé (%s)" % [flag, path.get_file()])


func test_midnight_murder_ends_the_test_loop() -> void:
	var murder := load(EVENTS_DIR + "/midnight_murder.tres") as WorldEvent
	assert_eq(murder.trigger_minute, GameClock.MIDNIGHT)
	assert_true(_ends_loop(murder, LoopManager.EndReason.TARGET_DIED))


func test_the_slice_has_its_three_outcomes() -> void:
	var by_id: Dictionary[StringName, WorldEvent] = {}
	for event: WorldEvent in _manor_events(_manors[MANOR_SCENE]):
		by_id[event.event_id] = event
	assert_true(_ends_loop(by_id[&"shot_rewind"], LoopManager.EndReason.TARGET_DIED), "la balle de minuit")
	assert_eq(by_id[&"midnight_shot"].trigger_minute, GameClock.MIDNIGHT)
	assert_true(_ends_loop(by_id[&"collapse_rewind"], LoopManager.EndReason.TARGET_COLLAPSED), "le poison à 0h03")
	var day_end := false
	for effect: EventEffect in by_id[&"day_end"].effects:
		if effect is DayEndEffect:
			day_end = true
	assert_true(day_end, "à minuit et quart, la fin se choisit d'après les drapeaux")


# --- Outils du test -------------------------------------------------------------

func _ends_loop(event: WorldEvent, reason: LoopManager.EndReason) -> bool:
	for effect: EventEffect in event.effects:
		if effect is EndLoopEffect and (effect as EndLoopEffect).reason == reason:
			return true
	return false


func _load_all_characters() -> Array[CharacterDef]:
	var result: Array[CharacterDef] = []
	for folder: String in DirAccess.get_directories_at(CHARACTERS_DIR):
		for file: String in DirAccess.get_files_at(CHARACTERS_DIR.path_join(folder)):
			if file.get_extension() == "tres":
				var def := load(CHARACTERS_DIR.path_join(folder).path_join(file)) as CharacterDef
				if def != null:
					result.append(def)
	return result


func _load_all_events(dir_path: String) -> Array[WorldEvent]:
	var result: Array[WorldEvent] = []
	for file: String in DirAccess.get_files_at(dir_path):
		if file.get_extension() == "tres":
			var event := load(dir_path.path_join(file)) as WorldEvent
			assert_not_null(event, "événement lisible : " + file)
			if event != null:
				result.append(event)
	for sub_dir: String in DirAccess.get_directories_at(dir_path):
		result.append_array(_load_all_events(dir_path.path_join(sub_dir)))
	return result


func _manor_characters(manor: Node) -> Array[CharacterDef]:
	var result: Array[CharacterDef] = []
	for node: Node in manor.find_children("*", "", true, false):
		if not node is Npc:
			continue
		var def := (node as Npc).character
		if def != null and not result.has(def):
			result.append(def)
	return result


func _manor_events(manor: Node) -> Array[WorldEvent]:
	var director := manor.get_node(^"EventDirector") as EventDirector
	return director.events


func _manor_spot_ids(manor: Node) -> Array[StringName]:
	var result: Array[StringName] = []
	for node: Node in manor.find_children("*", "", true, false):
		if node is Spot:
			result.append((node as Spot).spot_id)
	return result


func _item_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for file: String in DirAccess.get_files_at(ITEMS_DIR):
		if file.get_extension() == "tres":
			var def := load(ITEMS_DIR.path_join(file)) as ItemDef
			if def != null:
				result.append(def.item_id)
	return result


func _dialogue_flags() -> Array[StringName]:
	var result: Array[StringName] = []
	var regex := RegEx.create_from_string(DIALOGUE_FLAG_PATTERN)
	for path: String in _list_dialogue_files("res://"):
		for found: RegExMatch in regex.search_all(FileAccess.get_file_as_string(path)):
			result.append(StringName(found.get_string(1)))
	return result


func _list_dialogue_files(dir_path: String) -> PackedStringArray:
	var files := PackedStringArray()
	if SKIPPED_DIRS.has(dir_path.trim_suffix("/")):
		return files
	for file_name: String in DirAccess.get_files_at(dir_path):
		if file_name.get_extension() == "dialogue":
			files.append(dir_path.path_join(file_name))
	for sub_dir: String in DirAccess.get_directories_at(dir_path):
		if not sub_dir.begins_with("."):
			files.append_array(_list_dialogue_files(dir_path.path_join(sub_dir)))
	return files
