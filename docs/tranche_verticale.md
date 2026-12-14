# La tranche verticale (phase 6)

Un petit morceau du jeu, fini et jouable du début à la fin : la soirée du samedi 13 novembre 1937 aux Aubiers, de 18h00 à minuit et quart, au rez-de-chaussée. Elle sert à répondre à une seule question, celle du **jalon E** : *est-ce que c'est amusant ?*

> **Attention, ce document dévoile toute la solution de la tranche (§4).** Ne le montre pas aux personnes qui vont tester le jeu.

---

## 1. Ce qu'il y a dedans

### Le lieu
Le rez-de-chaussée des Aubiers, en blocs (scène `world/manor/manor.tscn`, construite par `tools/manor/build_manor.gd` à partir du plan `world/manor/manor_plan.gd`) :
- **dedans** : hall (grande horloge, vestiaire, téléphone), salon, salle à manger, fumoir, bibliothèque (secrétaire du maître), salle de bal (estrade, micro, régie de la radio, galerie en mezzanine), loge des artistes, serre, et l'aile de service (couloir de service, office, cuisine, chambre noire du photographe), garage ;
- **dehors** : l'avenue, la grille, la cour d'honneur, la terrasse, le jardin (fontaine, kiosque, haies).

Depuis l'étape 7.2 (phase 7), le manoir a aussi son étage et sa cave en blocs (plan : `docs/plan_complet.md`). Ils ne servent pas encore à l'histoire de la tranche : les portes du palier sont ouvertes, les chambres des invités, le bureau et la cave sont fermés à clé. Depuis l'étape 7.3, les deux passages secrets ont leurs portes cachées (un rayonnage dans la bibliothèque et dans le bureau, un panneau du mur dans l'office et dans la cave) : on ne peut les ouvrir qu'une fois qu'on sait qu'ils existent (Bastide quand on lui parle du maître, ou le vieux plan des Aubiers sur la table de la bibliothèque). L'étage a ses zones privées (le bureau, les chambres).

### L'heure
De **18h00 à 0h15**. Une heure de jeu dure 2 minutes : une soirée entière dure donc environ **13 minutes** sans s'asseoir. À partir de 23h59, le temps ralentit (une minute de jeu dure 13 secondes) pour qu'on suive les douze coups, le discours et la suite. On peut avancer plus vite en s'asseyant dans un fauteuil (attente par pas de 30 minutes).

### Les personnages
| Personnage | Qui c'est (vraiment) |
|---|---|
| **Henri Lacombe** (toi) | Détective, envoyé par « le ministère » avec une étrange montre à gousset |
| **Édouard Vasseur** | Le maître de maison, roi de la TSF : à minuit, il parle en direct à la radio |
| **Victor Lanier** | Le photographe de la soirée, ton contact… et l'ennemi caché, qui revit la soirée lui aussi sans le dire |
| **Lucie Belle** | La chanteuse de l'orchestre, en réalité Lucia Bellandi, qui veut venger son frère |
| **Toni** | Le saxophoniste, l'ami de Lucia |
| **Bastide** | Le majordome |
| **Simone Arnal** | Une invitée qui lit beaucoup… en réalité une journaliste, sous un faux nom |
| **Marcel** | Le technicien de la radio, à sa régie |
| **La marquise de Saint-Aulaire** et **le général Brécourt** | Deux invités |
| **Gégène** | Le chauffeur de taxi (intro de la première boucle) |

Les personnages sont encore des capsules de couleur, sauf le majordome (un vrai modèle animé).

### Le mystère de la tranche
Deux couches sur les trois du jeu complet (`docs/mystere.md`) : **le coup de feu** (couche 1) et **le poison** (couche 2). La couche 3 (le complot des Horlogers et le traître) est seulement annoncée par la fin « À suivre… ».

### Les façons dont une soirée se termine
| Ce qui arrive | Message | Suite |
|---|---|---|
| Le maître est abattu à minuit | « Minuit sonne. » | retour à 18h00, boucle suivante |
| Le maître s'effondre à 0h03 (poison) | « Le maître s'effondre. » | boucle suivante |
| On arrache la chevalière | « La chevalière se détache. Son cœur s'arrête. » | boucle suivante |
| On est pris sur le fait (vol, fouille) | « Ta couverture est grillée. » | boucle suivante |
| R maintenu 2 s, montre sortie | « Tu presses le remontoir de la montre. » | boucle suivante |
| La soirée atteint 0h15 | — | boucle suivante |
| **Fin « Le Taxi »** | on ne descend jamais du taxi (boucle 1) | écran de fin |
| **Fin « Minuit pile »** | on prête sa montre à Victor (boucle 2 et plus) | écran de fin |
| **Fin « À suivre… »** | le maître est vivant après minuit, mais la radio diffuse le signal | écran de fin |

Après un écran de fin, « Revenir à la dernière boucle » relance la soirée, souvenirs compris.

---

## 2. Comment lancer et jouer

**Lancer** : ouvre le projet dans Godot 4.7.2 et appuie sur **F5** (la scène principale est le vrai manoir). Pour repartir d'une partie neuve : ouvre la console et tape `save wipe`.

**Les touches** (clavier AZERTY) :
| Touche | Action |
|---|---|
| Z Q S D + souris | Se déplacer, regarder |
| Maj | Courir |
| Ctrl ou C | S'accroupir |
| E | Agir : examiner, lire, fouiller, prendre, parler, s'asseoir, ouvrir une porte |
| F | Deuxième action : prendre un document (après l'avoir lu avec E), verrouiller ou déverrouiller une porte dont on a la clé |
| T | Sortir la montre (lire l'heure) |
| R maintenu 2 s (montre sortie) | Remonter la montre : la boucle recommence tout de suite |
| Tab | Le carnet (personnes, lieux et heures, mystères) |
| Échap | Pause (dont le choix de la langue) |
| ² ou F1 | Console de debug |
| F3 | Affichage de debug |

**Ce que tu gardes d'une boucle à l'autre** : seulement ce que tu as appris (le carnet). Les objets, les portes ouvertes et tout le reste reviennent comme à 18h00.

---

## 3. La soirée sans le détective
Ce qui se passe si on ne fait rien (les heures de la tranche sont resserrées par rapport à `docs/chronologie.md`, pour tenir dans la soirée).

| Heure | Ce qui se passe |
|---|---|
| 18h00 | Le maître et Bastide accueillent les invités au perron ; Victor photographie les arrivées dans l'allée |
| 18h25 | Le maître essaie le micro sur l'estrade |
| 18h34 | **À la fontaine, Lucia et Toni se parlent en italien** : « au premier coup de minuit », « l'horloge », « la galerie » |
| 18h40 – 19h28 | Le maître écrit au secrétaire de la bibliothèque (seul à partir de 18h58) |
| 19h02 | Victor téléphone depuis le hall |
| 19h10 – 19h28 | Victor développe ses photos dans la chambre noire |
| 19h22 | Lucia chante au salon |
| 19h56 | Dîner |
| 20h56 – 21h34 | Victor de nouveau à la chambre noire |
| 21h04 | Dans la bibliothèque, le maître remet un dossier noir à Simone |
| 21h30 | Simone cache le dossier dans un carton à chapeau, au vestiaire du hall |
| 21h56 | Le bal commence, Lucia chante |
| 23h02 – 23h22 | Le maître reprend le brouillon de son discours au secrétaire (seul) |
| 23h20 – 23h29 | **Lucia reprend son revolver caché dans la grande horloge du hall** |
| 23h32 | Lucia, armée, attend dans un coin de la galerie |
| 23h40 | **L'aiguille cachée dans la chevalière pique le doigt du maître** (digitaline) |
| 23h45 | Le maître va au micro ; tout le monde se réunit dans la salle de bal |
| 0h00 | **Lucia tire depuis la galerie.** Panique, puis retour à 18h00 |

Dès la boucle 2, Victor change quelques petites choses (la grille, la montre, le téléphone, le fourneau) : voir §4, « Victor, l'ennemi caché ».

---

## 4. La solution (spoilers)

### Couche 1 : le coup de feu
**Qui et comment** : Lucia, depuis la galerie de la salle de bal, au premier coup de minuit, avec le revolver qu'elle a caché dans la grande horloge du hall.

**Les indices** :
- la conversation en italien à la fontaine (18h34), en s'approchant sans se faire remarquer ;
- la pochette de disque au salon, ou la photo de Paolo dans la loge : « Lucie Belle » s'appelle en réalité Lucia Bellandi ;
- le coup de feu lui-même, vu depuis la salle de bal : il part de la galerie ;
- fouiller la grande horloge du hall (E) : un revolver est caché dans le coffre.

**Deux façons de l'arrêter** :
1. **Prendre le revolver** dans l'horloge (la fouiller d'abord, puis le prendre) **avant 23h20**, sans témoin. Lucia ne trouve rien et ne tire pas.
2. **Convaincre Lucia** : quand tu es seul avec elle (dans sa loge, de 18h48 à 19h22 ou de 19h56 à 21h56), montre-lui le **brouillon du discours**. Il est dans le secrétaire de la bibliothèque, fermé par un code : **1206**, le 12 juin entouré dans l'agenda du maître, posé sur le secrétaire. Elle comprend que le maître va dénoncer les Horlogers, et renonce. (L'appeler par son vrai nom, seul à seule, lui fait seulement raconter son plan.)

### Couche 2 : le poison
**Qui et comment** : la chevalière que tu as remise au maître « de la part du ministère » (c'est Victor qui te l'avait confiée) cache une aiguille, armée pour 23h40. Même sans coup de feu, le maître s'effondre à 0h03.

**Les indices** (dans la chambre noire de Victor, au bout du couloir de service) :
- la porte est fermée à clé : la clé est accrochée au **tableau de l'office** (Bastide n'y est pas de 18h00 à 18h15, ni de 19h22 à 20h52) ; à la porte, F pour déverrouiller, E pour ouvrir ;
- évite Victor : il y développe ses photos de 19h10 à 19h28 et de 20h56 à 21h34 ;
- **dès la boucle 2, il brûle le croquis vers 19h30**, dans le fourneau de la cuisine : prends-le avant, ou montre la notice au maître à la place ;
- sur l'établi : le **croquis de la chevalière** (l'aiguille) et le **flacon de digitaline** ;
- dans la valise : la **notice de l'Agence** (la chevalière est verrouillée sur le pouls du maître ; deux pressions sur le poussoir de ta montre la déverrouillent) et une épingle en forme de sablier.

**L'arrêter** : prends le croquis ou la notice (vise-les et appuie sur F), et va voir le maître **quand il est seul** : à la bibliothèque de 18h58 à 19h28, ou de 23h02 à 23h22. Montre-lui le document : il te fait confiance. Choisis ensuite « Déverrouiller la chevalière avec ta montre » : tu retires l'aiguille. **Avant 23h40**, sinon c'est trop tard.

**Le piège** : « Lui arracher la chevalière ». Elle est verrouillée sur son cœur : il meurt, la boucle recommence.

### Victor, l'ennemi caché
- **Boucle 1** : il t'attend au milieu de l'allée et t'aborde quand tu t'approches (à 6 m). Il te rappelle la mission : garder Vasseur en vie jusqu'à minuit et quart (la fin de l'émission), ne pas toucher à la chevalière (« j'ai la jumelle de ta montre »), le discours de minuit à la radio.
- **Dès la boucle 2, il revit la soirée lui aussi… et le cache.** Il t'attend à la grille au lieu de l'allée, te récite le même accueil mot pour mot, puis veut « régler » ta montre : « elle retarde ». **Ne la lui donne jamais** : fin « Minuit pile », la partie est perdue.
- **Il ne sait que ce qu'il a vu ou ce que tu lui as dit, et il n'oublie jamais** :
  - lui parler du dossier de Simone : il attire Simone dans la chambre noire et la tue (22h10), ce soir-là et tous les suivants ;
  - lui parler du revolver ou du plan de Lucia : il prend le revolver avant elle (23h03) ; plus de coup de feu, mais le poison reste ;
  - lui parler de la chevalière : « contrôlée au laboratoire »… et, dès la boucle 2, il veut ta montre pour « vérifier ».
- **Tu peux lui redire ce qu'il sait déjà** : le même soir, il te fait remarquer que tu radotes ; un autre soir, il fait mine de l'apprendre… et parfois se trahit.
- **Ses erreurs** (la première ouvre la question « Que sait Victor ? » dans le carnet ; deux erreurs différentes donnent « Victor se souvient ») :
  - redis-lui le plan de Lucia, ou parle-lui du coup de feu : il termine ta phrase, ou décrit la chute du maître avant qu'elle ait eu lieu, puis se rattrape ;
  - au téléphone du hall (vers 19h00), s'il a vu un coup de feu dans une soirée passée : « L'Italienne, sur la galerie… Je m'en occupe. Ne me demandez pas comment je le sais. » ;
  - Simone meurt alors que, ce soir-là, tu ne lui avais rien dit du dossier ;
  - vers 19h30, au lieu de photographier depuis la fenêtre du salon, il brûle ses papiers dans le fourneau de la cuisine. Un coin échappe au feu : examine le fourneau.

### La fin de la tranche : « À suivre… »
Dans la même boucle : **pas de coup de feu** (revolver pris ou Lucia convaincue) **et l'aiguille retirée avant 23h40**. Le maître commence son discours à minuit… puis, à 0h02, la radio diffuse sa voix enregistrée des mois plus tôt : le signal des Horlogers part quand même. Écran « À suivre… ».

**Le chemin le plus court** (c'est celui que jouent les tests automatiques) :
1. 18h00 : file à l'office, prends la clé de la chambre noire au tableau.
2. Couloir de service : déverrouille (F) et ouvre (E) la porte de la chambre noire. Lis le croquis (E) et prends-le (F), puis lis la notice dans la valise.
3. Vers 19h00 : à la bibliothèque, le maître est seul au secrétaire. Montre-lui le croquis, puis déverrouille la chevalière.
4. Avant 23h20 : fouille la grande horloge du hall, prends le revolver.
5. Va à la salle de bal pour minuit et regarde.

---

## 5. Ce qui reste provisoire
- Les choix de la phase 6 sont dans le journal de `docs/conception.md` (§9) : **à relire et valider**.
- Les personnages sont des capsules ; le manoir est en blocs, sans textures ; le taxi est un bloc.
- Pas de musique ; quelques sons synthétiques seulement (horloge, coup de feu, cris, voix « bla-bla »).
- Les dialogues existent en français et en anglais, mais l'anglais n'a pas été relu par un anglophone.

---

## 6. Vérifier dans Godot (pour toi)
- **F5** : le carton-titre, le taxi, Gégène, la grille. Descends du taxi, marche dans l'allée : Victor t'aborde.
- **Les tests** : `tests/test_slice_playthrough.gd` joue quatorze parties comme un joueur (la soirée sans rien faire, la rencontre avec Victor, l'italien à la fontaine, le revolver, Lucia convaincue, Simone tuée par la faute de Victor, la chevalière arrachée, la montre prêtée, le chemin complet jusqu'à « À suivre… », et cinq parties sur Victor caché : la montre à la grille, ce qu'on lui redit, Simone tuée sans qu'on lui ait rien dit, le téléphone, les papiers brûlés). `tests/test_hidden_photographer.gd` vérifie ce qu'il sait d'une boucle à l'autre. Dans Godot : onglet **GUT** en bas, puis *Run All*.
- **Sauter à un moment** avec la console (² ou F1) :
  - `save wipe` : partie neuve ;
  - `time 23:58` puis `tp salle_de_bal.piste` : voir minuit depuis la piste de danse ;
  - `time 18:33` puis `tp jardin.allee` : écouter la fontaine ;
  - `npc` : où est chacun ; `memories` : ce que tu sais ; `flags` : ce qui s'est passé ;
  - `use ClockCase` puis `use Revolver` : agir sur un objet sans le viser ; `use Sketch alt` : sa deuxième action ;
  - Victor caché : `rewind` (boucle suivante), puis reste à la grille : il te récite son accueil et veut ta montre (`say` pour avancer, `say 2` pour garder ta montre). `time 19:25` puis `tp cuisine.table_2` puis `time 19:37` : il brûle ses papiers ; `use Ashes` : le coin de papier.

---

## 7. Le playtest avec 2 ou 3 personnes (étape 6.7)
C'est **toi** qui organises ces parties. Le but : voir si des gens qui ne connaissent pas l'histoire comprennent la boucle, cherchent, trouvent, et ont envie de continuer.

### Avant
- Choisis 2 ou 3 personnes qui n'ont jamais vu le jeu ni ces documents.
- Lance le jeu, ouvre la console et tape `save wipe`, puis referme-la (² ou F1). Mets le son.
- Donne-leur seulement le tableau des touches (§2) et cette phrase : *« Tu es un détective invité à une soirée. Joue comme tu veux, et dis à voix haute ce que tu penses. »*
- Prévois **45 minutes à 1 heure** par personne.

### Pendant
- **N'aide pas.** Ne réponds pas aux questions sur l'histoire. Note plutôt la question.
- Si la personne tourne en rond depuis plus de 10 minutes, donne **un seul** indice, dans l'ordre :
  1. « La grande horloge du hall a peut-être quelque chose à cacher. »
  2. « Ce que tu apprends reste dans ton carnet d'une boucle à l'autre. »
  3. « Le photographe a une chambre noire, au fond du couloir de service. »
  4. « Le maître parle plus volontiers quand il est seul. »
- Note, avec l'heure réelle :
  - quand elle comprend que la soirée recommence, et ce qu'elle garde ;
  - ce qu'elle trouve (revolver, fontaine, chambre noire, croquis, brouillon, code) et dans quel ordre ;
  - ce qu'elle raconte à Victor, et si elle se méfie de lui ; quelles erreurs de Victor elle remarque (la grille, la montre, le téléphone, le fourneau, ses phrases terminées) ;
  - les moments où elle est perdue, agacée, ou au contraire contente (« ah ! ») ;
  - les bugs (où, quoi, à quelle heure du jeu) ;
  - la fin atteinte, s'il y en a une.

### Après : les questions
1. Raconte-moi l'histoire telle que tu l'as comprise.
2. Qu'est-ce qui t'a donné envie de continuer ?
3. À quel moment t'es-tu senti perdu ou bloqué ?
4. As-tu compris ce que tu gardais d'une boucle à l'autre ?
5. Victor : ami ou ennemi ? Pourquoi ? As-tu compris qu'il revivait la soirée, lui aussi ? Qu'est-ce qui te l'a fait comprendre ?
6. Le carnet t'a-t-il aidé ? Qu'aurais-tu voulu y trouver ?
7. Le rythme : la soirée était-elle trop longue, trop courte ? As-tu utilisé les fauteuils pour attendre ?
8. De 1 à 10 : envie de jouer au jeu complet (la journée entière, de 9h à minuit) ?

### Ensuite
Envoie-moi tes notes telles quelles. Je trie les problèmes (bugs, choses incomprises, moments ennuyeux), je fais les corrections, puis on décide ensemble du **jalon E** : lancer la production complète (phase 7), ou corriger d'abord le cœur du jeu.
