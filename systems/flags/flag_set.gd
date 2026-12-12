@tool
class_name FlagSet
extends RefCounted
## Un ensemble de drapeaux. Chaque drapeau retient aussi la minute de jeu où il a été posé :
## un emploi du temps peut ainsi savoir depuis quand « la robe est tachée ».
## WorldState en contient un. L'outil de chronologie en fabrique pour ses essais.

## Augmente à chaque changement : un calcul mis en cache sait ainsi s'il est périmé.
var revision: int = 0

var _values: Dictionary[StringName, Variant] = {}
var _minutes: Dictionary[StringName, int] = {}


## Pose un drapeau à une minute donnée. Renvoie false si rien n'a changé.
func set_flag(flag: StringName, value: Variant, minute: int) -> bool:
	if _values.has(flag) and is_same(_values[flag], value):
		return false
	_values[flag] = value
	_minutes[flag] = maxi(minute, 0)
	revision += 1
	return true


## Efface un drapeau. Renvoie false s'il n'existait pas.
func clear_flag(flag: StringName) -> bool:
	if not _values.erase(flag):
		return false
	_minutes.erase(flag)
	revision += 1
	return true


func get_flag(flag: StringName, default_value: Variant = null) -> Variant:
	return _values.get(flag, default_value)


func has_flag(flag: StringName) -> bool:
	return _values.has(flag)


## Vrai si le drapeau existe et ne vaut ni false ni null.
func is_flag_set(flag: StringName) -> bool:
	return _values.has(flag) and is_truthy(_values[flag])


## Vrai si le drapeau était levé à cette minute (posé à cette minute ou avant).
## Limite connue : on ne garde que le dernier changement d'un drapeau, pas tout son historique.
func is_flag_set_at(flag: StringName, minute: int) -> bool:
	return is_flag_set(flag) and _minutes.get(flag, 0) <= minute


## Minute où le drapeau a été posé, ou -1 s'il n'existe pas.
func get_flag_minute(flag: StringName) -> int:
	return _minutes.get(flag, -1)


## Copie de toutes les valeurs.
func get_all() -> Dictionary[StringName, Variant]:
	return _values.duplicate()


func clear() -> void:
	if _values.is_empty():
		return
	_values.clear()
	_minutes.clear()
	revision += 1


static func is_truthy(value: Variant) -> bool:
	# Règle de la phase 1 : seuls false et null comptent comme « baissé ».
	# Un nombre (même 0), un texte ou une position comptent comme « posé ».
	if value is bool:
		return value
	return value != null
