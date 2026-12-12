@tool
class_name EventEffect
extends Resource
## Ce qui se passe quand un événement a lieu. Chaque sorte d'effet est une petite ressource
## (poser un drapeau, finir la boucle...). Pour un nouvel effet, on ajoute une ressource fille.
##
## Le « contexte » est celui qui joue l'événement : le chef d'orchestre en jeu (EventDirector),
## ou l'outil de chronologie dans l'éditeur (TimelineModel). Les deux savent répondre à
## set_world_flag(flag, valeur, minute) et request_loop_end(raison).


## Applique l'effet. minute = la minute de jeu où l'événement a lieu.
func apply(_context: Object, _minute: int) -> void:
	pass


## Courte description pour le debug et l'outil de chronologie.
func describe() -> String:
	return ""
