class_name ShadowLayers
## Quel meuble fait de l'ombre pour quelle lumière (optimisation, sans rien changer à l'image).
##
## Une lampe qui a une ombre redessine tout ce qui est à sa portée, même à travers les murs : le
## lustre du hall recalculait l'ombre des lits de l'étage. Et la lune redessinait les tonneaux d'une
## cave sans fenêtre. Chaque pièce range donc ses meubles dans des couches de rendu (« layers ») et
## chaque lumière ne regarde que les siennes (Light3D.shadow_caster_mask) :
## - couche 1 : murs, sols, portes, personnages. Tout le monde les voit ;
## - couche 2 : les meubles que la lune et le soleil peuvent toucher (dehors, ou pièce à fenêtre) ;
## - couches 3 et suivantes : une par lustre qui fait de l'ombre, pour les meubles de sa pièce et des
##   pièces ouvertes sur elle ;
## - couche 20 : les meubles qu'aucune de ces lumières ne touche.
## Les caméras voient toutes les couches : rien ne disparaît.
##
## ManorBuilder calcule les couches et les note sur le nœud « Props » de chaque pièce (META) ;
## GraphicsQuality les donne aux objets au chargement.

const META: StringName = &"shadow_layers"
const EVERYTHING: int = 1
const SUNLIT: int = 1 << 1
const FIRST_LAMP: int = 1 << 2
const MAX_LAMPS: int = 16
const NONE: int = 1 << 19
## Ce que regardent la lune et le soleil.
const SUN_MASK: int = EVERYTHING | SUNLIT


## La couche du lustre numéro index (dans l'ordre du plan), ou 0 s'il y en a trop.
static func lamp_layer(index: int) -> int:
	return FIRST_LAMP << index if index >= 0 and index < MAX_LAMPS else 0
