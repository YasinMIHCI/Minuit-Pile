extends GutTest
## La mémoire du joueur (ce qui survit à la boucle). On teste une instance neuve, hors de l'arbre.

var _memory: MemoryStore


func before_each() -> void:
	_memory = MemoryStore.new()
	_memory.warn_unknown = false
	autofree(_memory)
	watch_signals(_memory)


func test_learn_a_new_memory() -> void:
	assert_true(_memory.learn(&"poison_bottle"))
	assert_true(_memory.knows(&"poison_bottle"))
	assert_eq(_memory.get_count(), 1)
	assert_signal_emitted_with_parameters(_memory, "memory_learned", [&"poison_bottle"])


func test_learning_twice_does_nothing() -> void:
	_memory.learn(&"poison_bottle")
	assert_false(_memory.learn(&"poison_bottle"))
	assert_eq(_memory.get_count(), 1)
	assert_signal_emit_count(_memory, "memory_learned", 1)


func test_empty_id_is_refused() -> void:
	assert_false(_memory.learn(&""))
	assert_eq(_memory.get_count(), 0)


func test_known_ids() -> void:
	_memory.learn(&"a")
	_memory.learn(&"b")
	var ids := _memory.get_known_ids()
	assert_eq(ids.size(), 2)
	assert_has(ids, &"a")
	assert_has(ids, &"b")


func test_save_data_round_trip() -> void:
	_memory.learn(&"a")
	_memory.learn(&"b")
	var data := _memory.to_save_data()
	var other := MemoryStore.new()
	autofree(other)
	other.load_save_data(data)
	assert_true(other.knows(&"a"))
	assert_true(other.knows(&"b"))
	assert_eq(other.get_count(), 2)


func test_load_ignores_bad_entries() -> void:
	_memory.learn(&"old")
	_memory.load_save_data(["good", 42, "", null])
	assert_eq(_memory.get_count(), 1)
	assert_true(_memory.knows(&"good"))
	assert_false(_memory.knows(&"old"), "le chargement remplace les souvenirs")


func test_forget_all() -> void:
	_memory.learn(&"a")
	_memory.forget_all()
	assert_eq(_memory.get_count(), 0)
