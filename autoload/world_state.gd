class_name WorldStateStore
extends Node
## Les drapeaux de la boucle en cours (singleton « WorldState ») :
## verre renversé, porte verrouillée, qui est mort...
## Chaque drapeau retient la minute de jeu où il a été posé.
## Tout est effacé au début de chaque boucle.

## Émis quand un drapeau change. value vaut null quand le drapeau est effacé.
signal flag_changed(flag: StringName, value: Variant)
## Émis quand tous les drapeaux viennent d'être effacés.
signal flags_reset

## Les drapeaux eux-mêmes. Les emplois du temps et les événements les lisent directement.
var flags: FlagSet = FlagSet.new()


func _ready() -> void:
	Loop.loop_started.connect(_on_loop_started)


## Pose un drapeau. Sans valeur, il vaut true. Sans minute, c'est la minute actuelle de l'horloge.
func set_flag(flag: StringName, value: Variant = true, at_minute: int = -1) -> void:
	var minute := at_minute if at_minute >= 0 else Clock.minute
	if flags.set_flag(flag, value, minute):
		flag_changed.emit(flag, value)


func get_flag(flag: StringName, default_value: Variant = null) -> Variant:
	return flags.get_flag(flag, default_value)


func has_flag(flag: StringName) -> bool:
	return flags.has_flag(flag)


## Vrai si le drapeau existe et ne vaut ni false ni null.
func is_flag_set(flag: StringName) -> bool:
	return flags.is_flag_set(flag)


## Minute de jeu où le drapeau a été posé, ou -1.
func get_flag_minute(flag: StringName) -> int:
	return flags.get_flag_minute(flag)


func clear_flag(flag: StringName) -> void:
	if flags.clear_flag(flag):
		flag_changed.emit(flag, null)


## Copie de tous les drapeaux (pour le debug).
func get_all() -> Dictionary[StringName, Variant]:
	return flags.get_all()


## Efface tous les drapeaux.
func reset() -> void:
	flags.clear()
	flags_reset.emit()


func _on_loop_started(_loop_number: int) -> void:
	reset()
