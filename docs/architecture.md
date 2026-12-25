# Architecture technique

Version 0.1, 9 décembre 2026. Ce document décrit **comment** le jeu est construit dans Godot. Le *quoi* est dans [conception.md](conception.md).

---

## 1. Choix de base
| Sujet | Choix | Pourquoi |
|---|---|---|
| Moteur | Godot **4.7.2** | Version installée sur le PC fixe, poste principal |
| Rendu | **Forward+** | Le shader de contours a besoin des normales de la scène, disponibles seulement en Forward+ |
| Langage | **GDScript, typé** (`var age: int`) | Rapide à itérer. Le typage repère les erreurs plus tôt |
| Noms dans le code | Anglais (`npc_schedule`) | Cohérent avec l'API de Godot |
| Commentaires | Français | Pour que tu puisses suivre |
| Dialogues | Extension **Dialogue Manager** 4.2.0 (Nathan Hoad) | Fichiers texte, conditions sur l'état du jeu, traduction intégrée |
| Tests | Extension **GUT** 9.7.1 | Tests automatiques écrits en GDScript. Réglages dans `.gutconfig.json` |
| Le reste | Fait maison (console, machine à états…) | Moins de dépendances à maintenir |
| Versions | **Git + Git LFS** (déjà installés) | Retour en arrière possible. LFS pour les gros fichiers |
| Contrôles | Clavier et souris d'abord | Manette plus tard, grâce aux actions de l'InputMap |

---

## 2. Arborescence du projet
```
res://
  autoload/        singletons toujours chargés (voir §3)
  systems/
    time/          horloge, attente
    loop/          fin de boucle, retour à 9h
    schedule/      emplois du temps des personnages, spots
    events/        événements du monde et leur chef d'orchestre
    flags/         drapeaux avec leur minute (FlagSet), affichage selon un drapeau
    navigation/    calcul des chemins (NavPaths)
    memory/        définition des souvenirs
    dialogue/      intégration Dialogue Manager, conversations écoutables
    interaction/   composants : objet interactif, porte, objet à prendre…
  player/          contrôleur 1re personne, montre, carnet
  npc/             scène générique de personnage, comportements
  characters/      un dossier par personnage : emploi du temps, dialogues, modèle
  world/
    manor/         scène du manoir assemblée
    rooms/         une scène par pièce
    props/         meubles et objets réutilisables (fauteuil, horloge, vase…)
    materials/     matériaux provisoires de la maquette en blocs
  ui/              interface, carnet, menus
  shaders/         contours encrés, cel-shading
  data/            traductions, événements du monde (data/events/*.tres), souvenirs
  assets/          modèles, textures, sons, polices (suivis par Git LFS), crédits dans CREDITS.csv
  tests/           tests GUT
  tools/           scripts d'outils : Blender (tools/blender/), import (tools/import/), conversions
  addons/          extensions (Dialogue Manager, GUT, minuit_tools = nos outils d'éditeur)
docs/              documents de conception (hors du jeu)
sources/           modèles bruts avant nettoyage (ignorés par Godot)
```

---

## 3. Les singletons (autoloads)
| Nom | Rôle | Survit à la boucle ? |
|---|---|---|
| `Clock` | Temps de jeu, vitesse, signaux « minute passée » et « heure passée » | Non, remis à 9h00 |
| `Loop` | Numéro de boucle, déclenche la fin et le redémarrage | Le compteur, oui |
| `Memory` | Les souvenirs que le joueur connaît | **Oui** (sauvegardé) |
| `WorldState` | Drapeaux de la boucle en cours (verre renversé, porte verrouillée, qui est mort…) | **Non** |
| `Save` | Lit et écrit `user://save.json` | — |
| `Settings` | Options : vitesse du temps, langue, sensibilité, sous-titres | Oui |
| `Debug` | Console et affichage de debug, désactivés dans la version finale | — |

### La règle d'or
> **Seuls `Memory`, `Settings` et le compteur de `Loop` survivent à la boucle. Tout le reste repart de zéro.**

Le redémarrage recharge la scène du manoir (`get_tree().reload_current_scene()`). Les singletons survivent au rechargement : `WorldState` et `Clock` se vident eux-mêmes sur le signal `loop_started`. Un test automatique vérifie qu'aucun autre état ne passe d'une boucle à l'autre.

Ordre de chargement (dans `project.godot`) : `DialogueManager`, `Settings`, `Memory`, `WorldState`, `Clock`, `Save`, `Loop`, `Debug`. `Save` relit la sauvegarde avant que `Loop` n'annonce la première boucle.

Déroulé d'une fin de boucle (`Loop.end_loop(reason)`) : l'horloge s'arrête, signal `loop_ending`, fondu au noir avec la phrase de la raison, `advance_to_next_loop()` (compteur + 1, signal `loop_started`, sauvegarde), rechargement de la scène, fondu d'ouverture sur « 9h00 », l'horloge repart.

---

## 4. Le temps
- **Unité unique : la minute de jeu, un entier.** 0 = 9h00, 900 = minuit.
- `real_seconds_per_game_hour = 120` dans les réglages (1 h de jeu = 2 min réelles).
- Signaux `minute_passed(minute)` et `hour_passed(hour)`.
- **Attendre** = `Clock.wait_until(minute)` : seul le temps de jeu passe x30 (`Settings.wait_time_scale`), la physique et les animations restent à vitesse normale. L'attente s'arrête pile à l'heure visée, puis le temps repart à x1.
- Signaux en plus : `day_ended` (minuit), `time_jumped` (saut de debug), `wait_started` / `wait_ended`.
- Le temps continue pendant les dialogues ([Proposition] de la conception, §3.2).

---

## 5. Les personnages (PNJ)

### 5.1 Les points de passage (« spots »)
Ce sont des repères nommés placés dans les pièces (`Marker3D`), par exemple `salon.fauteuil_2` ou `bibliotheque.fenetre`. Les emplois du temps visent des spots, jamais des coordonnées : on peut ainsi déplacer un meuble sans rien casser.

### 5.1 bis Un personnage = une fiche + une scène générique
- `characters/<id>/<id>.tres` est une fiche `CharacterDef` : identifiant, clé du nom (`NPC_TEST_BUTLER`), couleur provisoire, vitesse de marche (mètres par minute de jeu), emploi du temps, fichier `.dialogue`. Un personnage qui se présente sous un **faux nom** a aussi `cover_name_key` et `true_name_memory` : `CharacterLibrary.get_display_name` donne le faux nom tant que le joueur ne connaît pas ce souvenir (Simone « Arnaud » devient Simone Arnal).
- `npc/npc.tscn` est la scène générique (capsule provisoire) : on l'instancie dans le manoir et on lui donne une fiche.

### 5.2 L'emploi du temps
- Une ressource `Schedule` contient une liste de `ScheduleEntry` : heure de début, spot, activité (`talk`, `drink`, `read`, `sleep`…), conditions requises, conditions interdites.
- **Principe central : l'activité d'un personnage se calcule à partir de l'heure et des drapeaux du monde.** C'est la dernière entrée déjà commencée dont les conditions sont remplies. C'est une simple fonction, facile à tester.
- Ce principe donne, sans travail supplémentaire :
  - le saut dans le temps et l'attente cohérents ;
  - la simulation des personnages que le joueur ne voit pas ;
  - des personnages qui reprennent leur programme après une interruption.
- Les variantes (« si sa robe est tachée, elle monte se changer ») sont des entrées avec conditions, écrites à la main.
- Chaque drapeau garde **la minute où il a été posé** (`FlagSet`). Une variante commence donc à cette minute-là : si la robe est tachée à 9h30, l'invitée part se changer à 9h30, même quand on saute directement à 15h.
- À heure de début égale, l'entrée la plus bas dans la liste gagne (on écrit la variante après l'entrée normale).
- Le **planificateur** (`NpcPlanner`) rejoue la journée en « trajets » (`NpcLeg`) : chaque changement de programme lance un trajet depuis l'endroit où le personnage était, à sa vitesse, le long du chemin de la zone de marche. On obtient sa position à n'importe quelle minute, sans rien stocker d'autre que l'heure et les drapeaux. Les trajets sont gardés en cache tant que les drapeaux ne changent pas.

### 5.3 Deux niveaux de simulation
- **Simulation abstraite** (personnage loin ou hors de vue, ou pendant l'attente) : on sait seulement où il devrait être. S'il est en chemin, on estime où il en est.
- **Simulation complète** (personnage proche du joueur) : vraie navigation (`NavigationAgent3D` sur une `NavigationRegion3D`), animations, évitement des autres.
- On passe de l'abstrait au complet en faisant apparaître le personnage à sa position calculée, hors du champ de vision du joueur.
- En pratique (`Npc`) : complet à moins de 14 m du joueur à vitesse normale, ou s'il est retenu ; abstrait sinon (et pendant l'attente accélérée). S'il est en retard sur son plan et sous les yeux du joueur, il reste en complet et se dépêche. Un saut dans le temps le replace sur son plan.
- En complet, il monte les marches (petit pas vers le haut quand il bute) et revient sur la zone de marche quand il quitte un fauteuil.
- La **zone de marche** (`NavigationRegion3D` « Navigation » du manoir, script `ManorNavigation`) est calculée au lancement à partir des formes de collision des nœuds du groupe `navigation_source` (le hall et le salon), puis gardée en mémoire pour les boucles suivantes.

### 5.4 Le comportement de détail
Une petite machine à états maison : `Idle` (attendre), `Walk` (marcher), `Talk` (parler), `Activity` (faire son activité), `React` (réagir au joueur ou à un événement).

### 5.5 Les interruptions
- Un personnage qui parle avec le joueur est **occupé**. Le temps continue, il prend du retard.
- Chaque événement qui a besoin de lui précise quoi faire s'il est absent : **reporté** ou **annulé**. On peut donc retenir quelqu'un pour lui faire rater un rendez-vous.
- Une fois libéré, il reprend l'activité qui correspond à l'heure actuelle et se dépêche, ou réapparaît plus loin s'il est hors de vue.
- Pour respecter la règle d'or, « retenu » n'est pas un état caché : ce sont deux drapeaux, `npc.<id>.held` et `npc.<id>.released`, qui contiennent la position et la minute. Le planificateur en tient compte comme du reste.
- Parler : `Talkable` (enfant de l'`Interactable` du personnage) appelle `Player.talk(npc)` ; le joueur passe en état `TALKING`, la bulle `DialogueBalloon` lit le fichier `.dialogue`, et la fin de la conversation relâche le personnage.

---

## 6. Les événements du monde
- Une ressource `WorldEvent` contient un déclencheur (une heure ou un drapeau), des conditions, les participants (avec « si absent : reporté ou annulé ») et des effets : poser un drapeau, lancer une conversation, ouvrir une porte, faire mourir quelqu'un…
- **Le meurtre de minuit est un événement comme les autres**, avec ses conditions. Pour l'empêcher, le joueur change les drapeaux qui le rendent possible.
- Les événements sont des fichiers `data/events/*.tres`, branchés sur le chef d'orchestre `EventDirector` du manoir. À chaque minute, il demande à chaque événement sa décision (`WorldEvent.decide` : rien, attendre, a lieu, annulé) ; c'est la même règle que dans l'outil de chronologie.
- Le résultat est écrit dans les drapeaux, avec sa minute : `event.<id>.done` ou `event.<id>.cancelled`. Les emplois du temps peuvent s'en servir comme conditions (« si le thé est annulé, l'invitée va se plaindre »).
- Un événement déclenché par un drapeau (le verre renversé) est examiné tout de suite, sans attendre la minute suivante.
- Lors d'un saut dans le temps, le chef d'orchestre rejoue chaque minute sautée d'après les plans des personnages : on obtient le même monde qu'en vivant la journée.
- Effets disponibles : `SetFlagEffect` (poser un drapeau) et `EndLoopEffect` (finir la boucle). Pour un nouvel effet, on ajoute une ressource fille de `EventEffect`.
- `Loop` garde une fin à minuit de secours, seulement pour une scène sans chef d'orchestre.
- **Toutes les fins de boucle passent par `Loop.end_loop(reason)`**, avec une raison : `TARGET_DIED`, `PLAYER_DIED`, `COVER_BLOWN`, `MANUAL`… (conception §2.2).
- Chaque raison joue sa propre courte séquence avant le retour à 9h. Pour ajouter un nouveau cas d'échec, il suffit d'ajouter une raison.

---

## 7. Dialogues et conversations écoutables
- **Dialogues avec le joueur** : un fichier `.dialogue` par personnage (`characters/<id>/<id>.dialogue`, Dialogue Manager), ouvert avec un `DialogueContext` qui donne aux conditions `flag("…")`, `knows("…")` et `learn("…")`. La bulle (`ui/dialogue/dialogue_balloon.tscn`) a le style Art déco : nom en cartouche doré, réponses numérotées I, II, III (touches 1, 2, 3 ou clic). Parler retient le personnage (§5.5).
- **Conversations entre personnages** (`Conversation`, ressource dans `data/conversations/`) : un fichier `.dialogue` pour le texte, et un drapeau de départ (souvent la fin d'un événement). Le `ConversationDirector` du manoir calcule la réplique en cours à partir de (minute, drapeaux) : elle avance même si le joueur est absent, il peut arriver au milieu. Retenir un des personnages qui parlent l'interrompt (drapeau avec sa minute).
- **Ce qu'on entend** (`ConversationDirector.compute_hearing`) : clair à moins de 9 m sans obstacle ; étouffé derrière une porte fermée à moins de 7,5 m ; rien à travers un mur, trop loin, ou pendant une attente. Sous-titres en bas de l'écran (`ui/subtitles`). Étouffé, environ la moitié des mots est remplacée par « … » (`Muffle`), mais les mots en **gras** (les informations importantes) restent lisibles.
- **Écouter sans avoir accès à la pièce** : si la porte est verrouillée et que le joueur n'a pas la clé en poche, même les mots en gras manquent et on n'apprend rien (décision du 2026-12-10).
- **Souvenirs comme sujets** : la réponse « Parler de… » (`[#topics]`) liste les souvenirs connus auxquels le personnage réagit, c'est-à-dire ceux qui ont un titre `~ topic_<souvenir>` dans son fichier.

---

## 8. Les souvenirs et le carnet
- Une ressource `MemoryDef` (`data/memories/<id>.tres`) contient : identifiant, titre et texte (clés de traduction), catégorie (personne, lieu et heure, mystère), personnages et pièce liés, minute éventuelle, et les mystères qu'elle résout.
- `Memory.learn(&"tea_at_1030")` ajoute le souvenir (il survit à la boucle) et la note manuscrite glisse à l'écran (`ui/memory_note`), une note après l'autre.
- On apprend un souvenir en examinant un objet (`Examinable`), dans un dialogue (`do learn(...)`), en entendant une réplique marquée `[#memory=…]`, ou en fouillant (`Searchable`).
- **Carnet du détective** (touche Tab, `ui/notebook`) : trois onglets Personnes / Lieux et heures / Mystères, remplis automatiquement à partir des souvenirs connus (`NotebookModel`). Il met le jeu en pause.
- Le test `test_memory_defs.gd` vérifie que chaque souvenir a sa fiche traduite, que chaque souvenir cité existe, et que chacun peut être appris quelque part.

---

## 9. Traductions
- **Langue source : le français**, traduction anglaise. La langue se choisit dans le menu pause (Échap) et se garde dans la sauvegarde (`Settings.locale`).
- Interface, souvenirs et objets : clés `tr("NOTEBOOK_TITLE")` dans `data/translations/ui.csv` (colonnes `keys,fr,en`).
- Dialogues et conversations : chaque réplique et chaque réponse porte un identifiant `[ID:BUTLER_GREETING]`. Leur tableau est `data/translations/dialogue.csv` (colonnes `keys,?context,fr,en`, contexte `dialogue`, celui de Dialogue Manager). La colonne `fr` est recopiée depuis les fichiers `.dialogue` par l'outil `tools/sync_dialogue_translations.gd` ; la colonne `en` s'écrit à la main. Un test vérifie que le tableau est à jour.
- **Aucun texte visible écrit en dur dans le code.**

---

## 10. Rendu
Fait à l'étape 4.1 (fichiers dans `shaders/`).
- **Cel-shading** (`toon.gdshader`, `toon_transparent.gdshader`, code commun dans `toon_common.gdshaderinc`) : une fonction `light()` à 3 tons (ombre, demi-teinte, lumière) avec des bords nets. Réglages du groupe « toon » : seuils, demi-teinte, douceur des bords, petit reflet net (`gloss`) pour le laiton, le verre et le vernis.
  - `ToonMaterial` (`shaders/toon_material.gd`) fabrique ces matériaux : `make(couleur)`, `from_standard(matériau)`.
  - Les matériaux du blockout (`world/materials/*.tres`) ont été convertis par `tools/convert_materials_to_toon.gd`.
  - Les modèles importés de `assets/models/` sont convertis automatiquement à l'import (`tools/import/asset_post_import.gd`, réglé par défaut dans `project.godot`).
  - L'ombre est bleutée (lumière ambiante froide), la lumière crème.
- **Contours encrés** (`ink_outline.gdshader`, nœud `InkOutline`) : post-traitement sur un quad plein écran, enfant de la caméra du joueur et de celle de l'examen. Il lit la profondeur (silhouettes) et les normales (arêtes vives) et trace un trait d'encre de 2 pixels, qui s'efface au loin (20 à 50 m). Hachures dans les ombres prêtes mais désactivées.
  - Console : `style outline on|off`, `style hatch on|off`, `style thickness <pixels>`.
- **Moulures murales** (`world/props/wall_panel.tscn`) : cadres décoratifs, qui cachent aussi les bords des panneaux secrets.
- **Éclairage dynamique simple** : soleil par les fenêtres qui tourne de 9h à 18h, puis lampes la nuit. Le cel-shading n'a pas besoin d'éclairage global réaliste.
- **Qui fait de l'ombre pour quelle lampe** : `ShadowLayers` (`systems/render/shadow_layers.gd`). Le générateur range les meubles de chaque pièce dans des couches ; la lune et chaque lustre à ombre ne regardent que les leurs. Une aiguille ou un balancier d'horloge ne fait pas d'ombre : il obligerait à la recalculer à chaque image.
- **Performances** (30 personnages) : occlusion par pièce (`OccluderInstance3D`), LOD automatique des maillages, animations coupées hors de vue (`VisibleOnScreenNotifier3D`), navigation fine seulement près du joueur.

---

## 11. Debug et tests
- **Console en jeu** (touche `²` ou F1, `help` pour tout lister) : `time 21:30`, `speed 20`, `tp salon`, `tp 0 0 3`, `tp test_butler` (face à un personnage), `look`, `walk`, `interact`, `alt` (touche F), `waituntil 13:00`, `learn <id>`, `memories`, `flag set <nom>`, `flags` (avec leur minute), `npc` (où est chacun), `hold <personnage> [minutes]`, `events` (état des événements), `conv` (état des conversations), `notebook [1-3]`, `watch` (sortir la montre), `pocket [add|remove <objet>]`, `style …` (rendu, §10), `lang fr|en`, `navpath <spot> <spot>`, `use <objet> [alt]` (agir sur un objet nommé sans le viser ; `alt` = sa deuxième action), `code <chiffres>`, `read`, `say [n]` (avancer un dialogue, choisir la réponse n), `intro`, `endings`, `rewind`, `save wipe` (partie neuve), `state`, `capture`.
- **Affichage de debug** (F3) : heure, numéro de boucle, vitesse, position et état du joueur, une ligne par personnage, drapeaux, souvenirs. Au-dessus de chaque personnage : son nom, son activité, son spot et son niveau de simulation.
- **Scénario automatique** : `--debug-run="tp salon; sleep 1; capture C:/chemin/image.png; quit"` après `--` sur la ligne de commande lance des commandes de console au démarrage. Claude s'en sert pour tester le jeu en vrai et prendre des captures. Ces parties ont leur propre sauvegarde (`user://debug_run_save.json`), et un écran de fin s'y ferme tout seul au bout d'une seconde.
- **Outil dans l'éditeur** : le panneau « Chronologie » (extension `addons/minuit_tools`, en bas de l'éditeur) montre la journée de chaque personnage et le sort de chaque événement en diagramme de Gantt. On coche les actions du joueur (« salon_glass_spilled » à 9h30) pour voir ce qui change. Les trajets y sont en ligne droite, donc un peu optimistes. Le calcul (`TimelineModel`) utilise le même planificateur et la même règle d'événement que le jeu.
- **Tests GUT** : calcul des emplois du temps, journée complète simulée à grande vitesse (ordre des événements, personne à deux endroits à la fois), vérification que chaque souvenir peut être obtenu. Les tests utilisent leur propre sauvegarde (crochets `tests/hooks/`).
  - **Parties jouées comme un joueur** (`tests/test_slice_playthrough.gd`) : le vrai manoir est chargé, le test se place devant les objets, agit dessus, choisit des réponses dans les dialogues et saute dans le temps ; les fins de boucle sont seulement notées (`Loop.dry_run`). Quatorze parties, dont la solution complète de la tranche et cinq parties sur Victor caché.
  - Les objets du manoir doivent avoir un nom unique parmi leurs voisins : sinon Godot les renomme (`@Area3D@19`) et ni la console ni les tests ne les retrouvent (test dans `tests/test_scenes.gd`).

---

## 12. Sauvegarde
- `user://save.json` contient les souvenirs, le nombre de boucles, les fins vues et les réglages.
- [Proposition] **Pas de sauvegarde au milieu d'une boucle**, comme dans Outer Wilds : quand on relance le jeu, on reprend au début d'une boucle avec tous ses souvenirs.

---

## 13. Assets 3D : la chaîne de fabrication
Le mode d'emploi complet est dans `docs/pipeline_assets.md`. En bref :
1. **Source** : IA spécialisée (Meshy, Tripo, Rodin, Hunyuan3D) ou bibliothèque libre (Poly Haven, Kenney, Quaternius). Fichier brut dans `sources/models/<nom>/` (ignoré par Godot).
2. **Nettoyage dans Blender**, automatique : `tools/blender/clean_asset.py` (échelle en mètres, origine au sol, face vers -Z, réduction des triangles, matériaux simplifiés, textures 1024 max), export `.glb` dans `assets/models/props/` ou `assets/models/characters/`.
3. **Import dans Godot**, automatique : cel-shading et ombres (§10).
4. **Scène de jeu** dans `world/props/` : collision, interaction, et le `.glb` sous `Visual/Model`. Premier exemple : le fauteuil club (`world/props/armchair.tscn`, modèle fait par `tools/blender/make_deco_armchair.py`).
5. **Personnages** : la fiche (`CharacterDef.model`) donne le modèle ; sans modèle, c'est une capsule. `CharacterAnimator` (`npc/character_animator.gd`) joue l'animation qui correspond à l'état (marcher, attendre, parler, ou une animation qui porte le nom de l'activité). Squelette humanoïde commun (`SkeletonProfileHumanoid`) pour partager les animations.
6. **Budgets** : petit objet < 2 000 triangles, meuble < 10 000, personnage < 20 000.
7. **Licences** : une ligne par fichier dans `assets/CREDITS.csv` (chemin, titre, auteur, source, licence). `tests/test_assets.gd` vérifie les crédits, le cel-shading et les budgets. Steam demande de déclarer l'usage d'IA générative.

### 13.1 Interface Art déco (étape 4.3)
- `DecoStyle` (`ui/theme/deco_style.gd`) : couleurs, polices et habillages communs (dialogue, sous-titres, carnet, menu pause).
- Polices libres (OFL) dans `assets/fonts/` : Limelight (affiche, grands titres), Josefin Sans (noms, onglets), EB Garamond (texte), Caveat (écriture du détective). Si un fichier manque, une police de Windows la remplace.
- Montre à gousset (`player/pocket_watch.gd`) dessinée en 2D : lunette à gradins, cadran en soleil, chiffres d'affiche, aiguilles en losange, petite trotteuse. Console : `watch`.

---

## 14. Repères techniques (posés en phase 1)

### 14.1 Touches (actions de l'InputMap)
Les touches sont définies par leur **position physique** sur le clavier : ZQSD marche donc en AZERTY comme WASD en QWERTY, et l'affichage montre la bonne lettre (`InputLabels`).

| Action | Touche (AZERTY) |
|---|---|
| `move_forward` / `move_back` / `move_left` / `move_right` | Z / S / Q / D |
| `sprint` | Maj |
| `crouch` | Ctrl ou C |
| `interact` | E |
| `toggle_watch` | T |
| `rewind` | R (maintenu 2 s, montre sortie) |
| `pause` | Échap |
| `debug_console` / `debug_overlay` | `²` ou F1 / F3 |

### 14.2 Couches physiques
| Couche | Valeur | Qui |
|---|---|---|
| 1 `world` | 1 | murs, sols, meubles fixes |
| 2 `player` | 2 | le joueur (masque : 1 + 8 + 16 + 32 = 57) |
| 3 `interaction` | 4 | zones des objets interactifs (`Interactable`), y compris celle des personnages |
| 4 `props` | 8 | objets qu'on peut pousser (masque : 1 + 2 + 8 + 16 = 27) |
| 5 `npc` | 16 | les personnages (masque : 1 + 2 = 3 : ils passent à travers les portes) |
| 6 `doors` | 32 | les battants des portes (aussi ce qui étouffe le son) |

Le rayon de visée du joueur (`Interactor`) touche les couches 1, 3 et 6 (masque 37) : un mur ou une porte fermée cache donc l'objet qui est derrière. Attention : la zone d'action d'une porte doit dépasser de son battant, sinon le rayon s'arrête sur le battant.

### 14.3 Composants d'interaction
- `Interactable` (`Area3D`, couche 3) : ce qu'on vise. Il porte la clé du verbe affiché (`ACTION_EXAMINE`, `ACTION_SIT`) et émet `interacted(joueur)`.
- Ses enfants ajoutent un comportement : `Examinable` (titre, description, visuel à tourner en main, souvenir à apprendre), `Seat` (point d'assise), `FlagAction` (pose un drapeau), `Pickup` (prendre un objet), `Searchable` (fouiller).
- Pour un nouveau type d'objet, on écrit un nouveau composant enfant, sans toucher au joueur.

### 14.4 Spots
Un spot est un `Marker3D` avec le script `Spot` et un `spot_id` (`salon.fauteuil_2`). `Spot.find_in_tree(arbre, "salon")` trouve un spot exact ou le premier spot de la pièce. `Spot.matches(id, "salon")` dit si un spot correspond à un spot exact ou à une pièce entière (utilisé par les participants des événements).

### 14.5 Drapeaux et objets liés aux drapeaux
- `FlagSet` : valeur + minute de chaque drapeau, et un compteur de modifications (`revision`) pour les caches. `WorldState.flags` en est un.
- Un drapeau compte comme « levé » sauf s'il vaut `false` ou `null` (un nombre, même 0, compte).
- `FlagAction` (enfant d'un `Interactable`) pose un drapeau quand on agit (le verre à renverser). `FlagVisibility` montre ou cache son parent selon un drapeau (verre debout / verre renversé).

### 14.6 La poche et les objets (phase 3)
- Les objets sont décrits dans `data/items/<id>.tres` (`ItemDef` : nom traduit, propriétaire). `ItemLibrary` les charge.
- La poche (`Pocket`, 3 places) est rangée dans les drapeaux `pocket.<objet>` : elle se vide donc à chaque boucle, comme le reste du monde.
- `Pickup` (enfant d'un `Interactable`) : prendre l'objet. Prendre un objet qui appartient à quelqu'un sous les yeux d'un personnage, c'est un vol : couverture grillée.

### 14.7 Portes (phase 3)
- `world/props/door.tscn` (porte normale), `secret_door.tscn` (panneau du hall), `bookcase_door.tscn` (bibliothèque du bureau). Script `Door`.
- État dans les drapeaux `door.<id>.open` et `door.<id>.locked` (drapeau absent = valeur de départ).
- Verrouiller ou déverrouiller : touche F (`alt_interact`), il faut la clé en poche (`key_item`). Verrouiller une pièce occupée y **enferme** les personnages (drapeaux `npc.<id>.locked_in` et `npc.<id>.freed`) : ils attendent près de la porte, puis rattrapent leur programme une fois libérés.
- Les personnages ouvrent les portes en passant, même verrouillées (ils ont les clés de la maison), sauf s'ils sont enfermés. Les portes secrètes ne s'ouvrent pas pour eux (`opens_for_npcs = false`) et n'apparaissent qu'avec le bon souvenir (`required_memory`).
- Les battants doivent déborder un peu dans le mur et dépasser de quelques millimètres devant : deux faces exactement superposées scintillent à l'écran.

### 14.8 Témoins, couverture grillée et zones privées (phase 3)
- `Witnesses.can_see(personnage, cible)` : champ de vision de 120° à 10 m, sans mur ni porte entre les deux.
- `Witnesses.blow_cover()` : message « Pris sur le fait » puis `Loop.end_loop(COVER_BLOWN)`. Utilisé par `Pickup` (vol) et `Searchable` (fouiller sous les yeux de quelqu'un).
- `PrivateZone` (`Area3D` qui couvre une pièce) : si un domestique (`is_staff`) ou un des `owners` voit le joueur pendant 0,75 s, il le raccompagne au salon (+10 minutes). Ce n'est pas une fin de boucle.
- Pour les tests, `Loop.dry_run` remplace la vraie fin de boucle par une simple liste (`dry_run_reasons`). `GlobalStateGuard` l'active pendant les tests.

### 14.9 Les morceaux d'histoire de la tranche (phase 6)
Dans `systems/story/` et `systems/memory/`, des nœuds simples posés sous `Story` dans `world/manor/manor.tscn` :
- `ApproachTalk` : un personnage aborde le joueur quand il s'approche (rayon, heures, drapeaux requis ou interdits, drapeau « c'est fait »). Exemple : l'accueil de Victor.
- `RoomWitness` : le joueur apprend un souvenir s'il est dans une pièce pendant qu'un drapeau est levé (le corps de Simone). Conditions en plus, facultatives : connaître un souvenir (`required_memory`) et aucun drapeau de `forbidden_flags` levé.
- `Deduction` : quand le joueur connaît `min_clues` indices parmi `clue_memories`, il apprend la conclusion (`memory_id`) ; dès le premier indice, la question (`mystery_memory_id`) s'ouvre dans le carnet. Exemple : deux erreurs de Victor donnent « Victor se souvient ».
- `PhotographerMind` : la seule exception à la règle « état = heure + drapeaux ». Victor revit la soirée en secret (`docs/mystere.md` §5) : ce nœud traduit la boucle et les souvenirs du joueur en drapeaux, au début de la boucle puis quand le joueur lui raconte quelque chose. `photographer.relives` (dès la boucle 2), `photographer.saw_shot` (s'il a vu le coup de feu de minuit dans une boucle passée), `photographer.knows_<sujet>` (souvenir `told_photographer_<sujet>`). Ses dialogues posent eux-mêmes `photographer.told_<sujet>` : « déjà dit ce soir ». Son emploi du temps, ses événements et ses répliques ne lisent que ces drapeaux.
- `MidnightSequence` et `TaxiIntro` : la scène de minuit et l'arrivée en taxi.

### 14.10 L'histoire entière comme données (phase 7)
- `data/story/story_plan.gd` (`StoryPlan`) décrit **toute** la journée : les 31 personnages et leurs emplois du temps de 9h à 0h15 (`deaths` : minute, spot et drapeau d'une mort possible ; activité `away` au spot `avenue.arret` = le personnage n'est pas au manoir, il est caché), les événements (`at` minute ou `on` drapeau, `req`/`forbid`, `who`, `delay`, effets `flag`/`unflag`/`end`/`ending`/`day_end`), les conversations, les souvenirs, les objets et les « nœuds d'histoire » (`ApproachTalk`, `PlayerPresence`).
- `tools/story/build_story.gd` fabrique à partir de ce fichier les `.tres` (personnages, événements, conversations, souvenirs, objets) et met à jour `world/manor/manor.tscn`. On ne modifie jamais ces `.tres` à la main : on change le plan, puis on relance l'outil, puis `build_manor.gd` si des spots ou des objets ont changé.
- Les objets-indices génériques viennent de `tools/manor/story_props.gd` (type `clue` : boîtes, lecture, prise, `FlagSwitch` qui pose des drapeaux avec un objet de la poche).
- `EndingRules.pick` choisit la fin à partir des drapeaux ; `EndingScreen` ajoute les épilogues (`EndingRules.epilogue_keys`).

### 14.11 Lumière, son, menus (phase 7)
- `DayLight` (nœud du manoir) règle le soleil/la lune, le ciel, l'ambiance, le brouillard et la force des lampes à partir de l'heure (`DayLight.sample(minute)`).
- `Ambience` (nœud du manoir) mélange vent, oiseaux, grillons, murmure de foule et l'orchestre (sur le pianiste), d'après l'heure, la pièce du joueur et les personnages proches. Les sons viennent d'`AmbienceSynth` (calculés) ou de `assets/audio/<nom>.ogg` s'il existe. Canaux de son : `AudioBuses` (Master, Music, Effects, Ambience, Voices).
- La scène de départ est `ui/title_screen.tscn` (`TitleScreen`) ; une partie scriptée (`--debug-run`) passe tout de suite au manoir. `LoopManager.TITLE_SCENE` sert au « Menu principal ».
- `OptionsPanel` (écran-titre et pause) modifie `Settings`, qui applique tout dans `apply()` (volumes, plein écran, taille de l'interface, qualité, touches) et prévient par le signal `changed`.

### 14.12 Le confort et la vie du jeu (étape 8.7 bis)
Rien ici ne touche à l'histoire : pas de drapeau, pas de souvenir, rien à remettre à zéro.
- **Mouvement** : la simulation tourne à 60 pas par seconde, l'image à autant que l'écran le permet. `CameraFeel` (joueur) et `Npc._process` lissent entre deux pas. `CameraFeel` ajoute la marche, la respiration, le choc d'une réception, le zoom d'une conversation ; `Settings.camera_motion` (0 à 1) règle tout ça, 0 = caméra immobile.
- **Interface** : le singleton `UiFeel` (`autoload/ui_feedback.gd`) donne un son et un mouvement à **tous** les boutons du jeu, sans code dans les menus ; `UiFeel.play(&"pen")` joue un son d'interface. `UiMotion` a les petites animations (`appear`, `deal`, `cascade`, `pulse`). Les fermetures restent instantanées.
- **Viser et prendre** : `Crosshair`, `ActionPrompt` (touches en laiton), `TargetHighlight` (liseré d'or sur les petits objets visés), `PickupFlight` (l'objet file vers la poche).
- **Moments** : `Letterbox` (bandes noires d'une conversation), `RoomTitle` (nom d'une pièce à la première visite de la séance), `TensionOverlay` (de 23h45 à minuit, calculée par `tension_at(minute)`), `LoopRecap` (entre deux boucles : souvenirs appris, question ouverte).
- **Le décor vit** : `LivingEffect` (posé par `BlockProps._add_life` : feu, bougies, vapeur, papillons de nuit, fontaine) et `WorldLife` (nœud du manoir : poussière dedans, feuilles mortes dehors). Ses lumières sont dans le groupe `living_lights`, que `DayLight` laisse tranquille. Ce script ne doit nommer aucun singleton : l'outil qui fabrique le manoir tourne sans eux.
- **Regard** : `HeadLook` (sous le squelette) tourne la tête d'un personnage proche vers la caméra. Purement visuel, ce qu'il a vraiment vu (`Witnesses`) ne change pas.
- Les sons calculés sont dans `SfxSynth` ; `SfxSynth.warm_up()` et `Sfx.warm_up()` les préparent au lancement, pour ne jamais arrêter l'image en pleine partie.

### 14.13 Les meubles qui s'ouvrent (étape 8.7 quater)
- **Découpe** : `FurnitureParts` décrit les tiroirs et les portes de chaque modèle. À l'import, un nœud `Split` caché reçoit le corps percé et chaque partie avec son dedans. Meuble fermé : le modèle entier est dessiné (un seul maillage). À la première ouverture, on passe au modèle démonté.
- **En jeu** : `OpenableFurniture` (posé par `OpeningProps`) ouvre et ferme ; chaque partie a un `Openable` qu'on vise. L'état est dans les drapeaux du monde : tout se referme à 9h.
- **Contenu** : dans `ManorPlan`, `"finds": [find("Drawer1", "Nom", "letter", "CLE", ["souvenir"])]`. Les textes sont `STORY_<CLE>_TITLE` et `STORY_<CLE>_TEXT`. Une trouvaille ne peut pas être visée tant que sa partie est fermée. Les tiroirs sans trouvaille ont un remplissage (`FurnitureFiller`).
- Lire une trouvaille sous les yeux de quelqu'un grille la couverture, sauf si la trouvaille est `"public": true`.
- Console : `use <pièce>/<meuble><partie>`, par exemple `use office/DresserDrawer3`.

### 14.14 Le parc et le ciel (étape 8.7 quater)
- **Tracé** : `GardenPlan` (`world/manor/garden_plan.gd`) : allées, massifs, arbres, vigne vierge, objets. `ManorPlan.floor_at` s'en sert pour le bruit des pas.
- **Fabrication** : `GardenBuilder` (lancé par `build_manor.gd`) écrit `world/manor/ground_mask.res` (l'image du sol : gravier, terre, feuilles mortes, taches de la pelouse) et `garden.scn` (les places des plantes). Le hasard part toujours de la même graine : le parc est toujours le même.
- **Un seul sol** : allées et massifs sont peints par `shaders/ground.gdshader`, rien n'est posé dessus (deux sols superposés scintillent en OpenGL).
- **Plantes** : `GardenPlants`, un `MultiMesh` par espèce et par coin du parc. `GraphicsQuality` règle leur nombre (`plants`) et leur portée (`plant_range`) ; les arbres restent toujours. En OpenGL, chaque plante reçoit aussi une couleur blanche, sinon Godot lit la teinte au mauvais endroit.
- **Ciel** : `SkyDome` (créé par `DayLight`) : nuages en aplats, collines boisées, étoiles la nuit.
- Un outil lancé avec `-s` (fabrication du manoir ou de l'histoire) ne doit jamais nommer un script qui parle aux singletons du jeu : il le charge pendant l'exécution avec `load()`.
