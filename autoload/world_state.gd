class_name WorldStateStore
extends Node
## Les drapeaux de la boucle en cours (singleton « WorldState ») :
## verre renversé, porte verrouillée, qui est mort...
## Tout est effacé au début de chaque boucle.

## Émis quand un drapeau change. value vaut null quand le drapeau est effacé.
signal flag_changed(flag: StringName, value: Variant)
## Émis quand tous les drapeaux viennent d'être effacés.
signal flags_reset

var _flags: Dictionary[StringName, Variant] = {}


func _ready() -> void:
	Loop.loop_started.connect(_on_loop_started)


## Pose un drapeau. Sans valeur, il vaut true.
func set_flag(flag: StringName, value: Variant = true) -> void:
	if _flags.has(flag) and is_same(_flags[flag], value):
		return
	_flags[flag] = value
	flag_changed.emit(flag, value)


func get_flag(flag: StringName, default_value: Variant = null) -> Variant:
	return _flags.get(flag, default_value)


func has_flag(flag: StringName) -> bool:
	return _flags.has(flag)


## Vrai si le drapeau existe et ne vaut pas false.
func is_flag_set(flag: StringName) -> bool:
	if not _flags.has(flag):
		return false
	var value: Variant = _flags[flag]
	if value is bool:
		return value
	return value != null


func clear_flag(flag: StringName) -> void:
	if _flags.erase(flag):
		flag_changed.emit(flag, null)


## Copie de tous les drapeaux (pour le debug).
func get_all() -> Dictionary[StringName, Variant]:
	return _flags.duplicate()


## Efface tous les drapeaux.
func reset() -> void:
	_flags.clear()
	flags_reset.emit()


func _on_loop_started(_loop_number: int) -> void:
	reset()
