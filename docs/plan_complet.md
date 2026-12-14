# Plan complet du manoir (étapes 7.1 et 7.2)

Version 1.0, 12 décembre 2026. **Construit** en blocs dans le jeu ; le dessin reste une **proposition de Claude, à valider** (le plan peut encore bouger : on change `world/manor/manor_plan.gd`, puis on relance `tools/manor/build_manor.gd`).

Images, une par niveau (à ouvrir dans un navigateur, elles se refont avec `tools/manor/plan_to_svg.gd`) :
`docs/plan_cave.svg`, `docs/plan_rdc.svg`, `docs/plan_etage.svg`.

Rectangles en mètres : `[x_min, z_min, x_max, z_max]` (x vers l'est, z vers le sud). Les murs se calculent sur une grille de 50 cm : toutes les limites de pièces tombent sur un multiple de 0,5.

## Les niveaux
| Niveau | Sol | Hauteur sous plafond |
|---|---|---|
| Cave | -3,2 m | 2,4 m (plafond à -0,8, dalle jusqu'à -0,6 : juste sous le plancher du rez-de-chaussée) |
| Rez-de-chaussée | 0 | 4,3 m (plafond de 10 cm sous l'étage) |
| Étage | 4,5 m | 3,6 m (plafond à 8,1) |

Le hall et la salle de bal gardent leur double hauteur (rez-de-chaussée + étage). Les cages d'escalier aussi.
Pas de grenier : il ne sert pas l'histoire pour l'instant.

## L'étage
**Aile ouest (la famille)**, au-dessus du fumoir et de la bibliothèque :
- `couloir_famille` en L : [-9,-11,-6,4] + [-9,-13,-7.5,-11] ; porte `etage_ouest` depuis le palier [-6,-6.5].
- `bureau` [-16,-20,-7.5,-13] : porte fermée à clé [-8.2,-13] (clé `study_key` : le maître, le majordome). Coffre-fort contre le mur ouest, bureau au milieu, deux bibliothèques.
- `chambre_maitre` [-16,-13,-9,-7.5], `salle_de_bains` [-16,-7.5,-9,-4.5], `chambre_madame` [-16,-4.5,-9,0], `chambre_julien` [-16,0,-9,4] : portes sur le couloir, pas fermées à clé.

**Aile est (les invités)**, au-dessus du salon, de la salle à manger et de la loge :
- `couloir_etage` en T : [6,-8,8.5,-3.5] + [6,-3.5,28,-1] + [14,-20,16,-3.5] ; porte `etage_est` depuis le palier [6,-6.5].
- Côté cour : `chambre_depute` [6,-1,11.5,4] (cheminée), `chambre_diplomate` [11.5,-1,17,4], `chambre_banquier` [17,-1,22.5,4] (table), `chambre_docteur` [22.5,-1,28,4] (fauteuil).
- Côté nord : `salle_de_bains_invites` [8.5,-8,14,-3.5] (sans fenêtre, contre la salle de bal), `chambre_journaliste` [16,-8,22,-3.5] (armoire), `chambre_photographe` [22,-8,28,-3.5] (valise).
- `debarras` [16,-20,18,-8], au-dessus de la loge.
- Les six chambres des invités sont fermées à clé (clés `key_chambre_…` : leur occupant et la femme de chambre ; ces clés n'existent pas encore comme objets).

Les portes du palier (`etage_est`, `etage_ouest`) étaient fermées à clé dans la tranche ; elles sont maintenant simplement fermées.

## Les escaliers
Le joueur ne sait pas enjamber une marche : sous chaque escalier, une **pente invisible** posée sur le nez des marches le fait monter en glissant (le grand escalier de la tranche ne se montait pas, c'est corrigé). Toutes les pentes font moins de 40°.
- **Grand escalier** : celui qui existe (hall → palier), 20 marches.
- **Escalier de service** : cage `escalier_service` [14,-26,18,-20] sur deux niveaux. Porte depuis le couloir de service [18,-21]. Première volée de 8 marches vers le nord (x 16 → 18), palier à 1,8 m au fond, deuxième volée de 12 marches vers le sud (x 14 → 16), arrivée par une arcade [15,-20] dans la branche nord du couloir des invités.
- **Passage secret bibliothèque ↔ bureau** : cage `passage_bibliotheque` [-7.5,-20,-6,-11] sur deux niveaux. Entrée côté bibliothèque [-7.5,-11.7], une volée droite de 20 marches vers le nord, palier à 4,5 m, sortie dans le bureau [-7.5,-19.3].
  La bibliothèque devient une pièce en L : [-16,-20,-7.5,-8] + [-7.5,-11,-6,-8]. Sa porte vers la salle de bal passe en [-6,-9.5]. Le rayonnage au livre (*Les Misérables*) passe sur le mur x = -7,5 ; le spot `bibliotheque.rayonnage` est devant l'entrée du passage.
- Les portes cachées des deux passages sont décrites plus bas (étape 7.3).

*Écart avec le brouillon* : le passage s'arrêtait à z = -13, mais une volée de 4,5 m de haut en 5 m de long faisait une pente trop raide (plus de 45°, on ne la monte pas). Il descend donc jusqu'à z = -11 et le couloir de la famille prend la forme d'un L pour garder la porte du bureau.

## La cave
- `cave` [6,-20,28,-9.5] : sous l'est de la salle de bal (les caisses sous l'estrade, pour la fin « Le Massacre »), la loge, le couloir de service, l'office et la cuisine. Casiers à bouteilles au nord-ouest, caisses sous l'estrade, chaudière et caisse de charbon sous la cuisine, un établi.
- **Passage secret cave ↔ office** : cage `passage_office` [20,-9.5,28,-8] sur deux niveaux. Entrée dans l'office [20.7,-9.5], palier, volée de 14 marches vers l'est, sortie dans la cave [26.2,-9.5]. L'office devient [20,-14,28,-9.5] (son grand meuble passe en [26.6,-9.9], l'arcade du couloir de service en [20,-11.6]).
- **Accès normal** : la descente de cave depuis la cour de service, cage `descente_cave` [28,-14.5,30,-8.5]. Porte fermée à clé en haut [29,-8.5] (clé `cellar_key`, au tableau de l'office, avec celles de la loge et de la chambre noire) ; 12 marches vers le nord ; en bas, une ouverture vers la cave [28,-13.6]. La fenêtre de l'office [28,-11] a disparu.

## Les passages secrets et les zones privées (étape 7.3)
**Les portes cachées** (en violet sur les plans en image). Chaque passage a une porte à chaque bout. On ne peut la viser (« E : Ouvrir ») qu'une fois qu'on connaît le souvenir du passage ; avant, c'est un meuble ou un mur comme les autres. Les personnages ne les ouvrent pas en passant.
| Porte | Où | Ce qu'on voit | Elle s'ouvre… | Souvenir |
|---|---|---|---|---|
| `passage_bibliotheque` | bibliothèque [-7.5,-11.7], mur est | un petit rayonnage encastré | vers la bibliothèque (on le tire) | `passage_library_study` |
| `passage_bureau` | bureau [-7.5,-19.3], mur est | un petit rayonnage encastré | vers le bureau, contre le mur nord | `passage_library_study` |
| `passage_office` | office [20.7,-9.5], mur sud | rien : un panneau du mur, au ras, de la couleur du mur | vers le passage (on le pousse) | `passage_cellar_office` |
| `passage_cave` | cave [26.2,-9.5], mur sud | rien : un panneau du mur de la cave | vers le passage (on le pousse) | `passage_cellar_office` |

Le sens d'ouverture est choisi pour ne jamais boucher l'escalier du passage. Les spots `bibliotheque.rayonnage` (-9,0 ; -12,9) et `bureau.bibliotheque` (-9,0 ; -18,3) ont reculé, hors du chemin du rayonnage qui pivote.

**Comment on apprend l'existence des passages** (`docs/indices.md` §3) :
- *Bastide*, quand on lui parle du maître (« Parler de… » → Monsieur) : « C'est par là qu'il monte à son bureau, quand il ne veut croiser personne. » → passage de la bibliothèque.
- *Le vieux plan des Aubiers (1858)*, un grand registre ouvert sur la table de la bibliothèque (-11,7 ; -14,15) → les deux passages.
- Plus tard : Julien (étape 7.4) et suivre Bastide à 15h00 (étape 7.5).

**Les personnages n'y marchent pas, pour l'instant** : les deux cages (pièces marquées `"secret"` dans le plan) sont retirées de leur zone de marche. Quand l'histoire en aura besoin (Bastide à 15h00, Victor si on lui montre le passage : étapes 7.5 et 7.8), on leur ouvrira un chemin à eux seuls.

**Les zones privées.** On y est raccompagné si un domestique, ou l'occupant de la pièce, t'y voit (pas de jauge de suspicion) :
| Pièce | Qui ne veut pas du détective (en plus des domestiques) | On est ramené… |
|---|---|---|
| `bureau` | le maître | au hall |
| `chambre_maitre` | le maître | dans le couloir de la famille |
| `chambre_madame`, `chambre_julien` | Hélène (`wife`), Julien (`heir`) | dans le couloir de la famille |
| `salle_de_bains` (de la famille) | le maître, Hélène, Julien | dans le couloir de la famille |
| les six chambres des invités | leur occupant (`deputy`, `diplomat`, `banker`, `doctor`, `journalist`, `photographer`) | dans le couloir des invités |
| `cave` | (les domestiques seulement) | au hall |
| déjà là : `cuisine`, `office` ; `chambre_noire` (Victor) | | au hall ; dans le couloir de service |

Le message dit maintenant où l'on est ramené (« … te raccompagne poliment jusqu'au hall », « … te reconduit poliment dans le couloir »). Le débarras et la salle de bains des invités ne sont pas privés. Les identifiants `wife`, `heir`, `deputy`, `banker`, `diplomat` arrivent avec leurs personnages à l'étape 7.4, `doctor` à l'étape 7.6.

## Les spots
Tous ceux de `docs/chronologie.md` §1, plus quelques-uns pour aller et venir :
- étage : `couloir_famille.milieu`, `couloir_etage.milieu`, `couloir_etage.escalier`, `bureau.bureau`, `bureau.coffre`, `bureau.bibliotheque`, `bureau.fenetre`, `bureau.porte`, `chambre_maitre.coiffeuse`, `chambre_madame.coiffeuse`, `chambre_julien.lit`, `chambre_depute.cheminee`, `chambre_diplomate.fenetre`, `chambre_banquier.table`, `chambre_docteur.fauteuil`, `chambre_journaliste.armoire`, `chambre_photographe.valise`, `debarras.fond` ;
- escalier de service : `escalier_service.bas` ;
- cave : `cave.vins`, `cave.caisses`, `cave.chaufferie`, `cave.escalier_office`, `cave.descente`.
- La galerie garde ses noms du jeu, `salle_de_bal.galerie_balustrade` et `salle_de_bal.galerie_coin` (la chronologie a été alignée).

## Petites retouches du rez-de-chaussée
- La serre passe de 5 m à 4,3 m de haut (sinon ses murs dépasseraient dans l'étage).
- Une plante de la salle de bal recule (-5,4 ; -11,4) pour dégager la nouvelle porte de la bibliothèque.

## Ce qui a changé dans le générateur
1. **Niveaux** (`ManorPlan._levels`) : cave, rez-de-chaussée, étage. Une pièce compte dans chaque niveau qu'elle occupe ; les murs se calculent sur une grille par niveau.
2. **Hauteur des murs** : chaque pièce compte pour la part de sa hauteur dans le niveau ; un mur extérieur du rez-de-chaussée descend au sol du jardin (-0,6), un mur extérieur de l'étage commence à 4,3, un mur de la cave monte jusqu'à -0,6.
3. **Pièces en plusieurs rectangles** (clé `more`) : murs, dalles, sondes de lumière, zones privées, `ManorPlan.room_at`.
4. **Dalles** : plafond de 10 cm (4,3 → 4,4) sous l'étage, plancher de l'étage de 4,4 à 4,5.
5. **Ouvertures** : chacune va dans le mur du niveau qui contient son bas (sol de la première pièce nommée + appui).
6. **Sol du jardin** troué au-dessus des pièces enterrées.
7. **`room_at`** : du sol - 0,3 au plafond.
8. **Zone de marche** : calculée de -4 m à 12 m de haut.
9. **Images** : un plan SVG par niveau.
10. **Nouveaux meubles en blocs** : lit, armoire, coffre-fort, baignoire, chaudière, casier à bouteilles.
11. **Pentes invisibles** sous les escaliers (voir plus haut).
12. **Portes secrètes** (étape 7.3) : `ManorPlan.secret_door` ; une porte peut présenter son autre face (`flip`), avoir un sens d'ouverture (`swing`), une matière de panneau (`panel_mat`) et un souvenir obligatoire (`memory`). Les portes secrètes n'ont pas de chambranle.
13. **Pièces `secret`** : retirées de la zone de marche des personnages (`ManorBuilder.closed_areas`).
14. **Angles des murs** : un mur dépassait d'une demi-épaisseur à chaque bout, si bien que dans certains angles deux faces de couleurs différentes se superposaient (un trait de la mauvaise couleur, par exemple crème dans la bibliothèque). Maintenant il s'arrête 2 mm avant la face du mur voisin, et ne dépasse pas du tout là où un autre mur continue sur la même ligne.

Corrigé en chemin, ailleurs dans le jeu : une porte s'ouvrait toute seule quand un personnage passait à moins de 1,6 m **à n'importe quel étage** (les invités du salon ouvraient les chambres du dessus), et un personnage pouvait se croire arrivé en passant sous son spot de l'étage. Les deux tiennent maintenant compte de la hauteur.
