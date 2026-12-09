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
    schedule/      emplois du temps des personnages
    events/        événements du monde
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
  data/            tableaux (chronologie, souvenirs, traductions)
  assets/          modèles, textures, sons, polices (suivis par Git LFS)
  tests/           tests GUT
  addons/          extensions
docs/              documents de conception (hors du jeu)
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

### 5.2 L'emploi du temps
- Une ressource `Schedule` contient une liste de `ScheduleEntry` : heure de début, spot, activité (`talk`, `drink`, `read`, `sleep`…), conditions requises, conditions interdites.
- **Principe central : l'activité d'un personnage se calcule à partir de l'heure et des drapeaux du monde.** C'est la dernière entrée déjà commencée dont les conditions sont remplies. C'est une simple fonction, facile à tester.
- Ce principe donne, sans travail supplémentaire :
  - le saut dans le temps et l'attente cohérents ;
  - la simulation des personnages que le joueur ne voit pas ;
  - des personnages qui reprennent leur programme après une interruption.
- Les variantes (« si sa robe est tachée, elle monte se changer ») sont des entrées avec conditions, écrites à la main.

### 5.3 Deux niveaux de simulation
- **Simulation abstraite** (personnage loin ou hors de vue, ou pendant l'attente) : on sait seulement où il devrait être. S'il est en chemin, on estime où il en est.
- **Simulation complète** (personnage proche du joueur) : vraie navigation (`NavigationAgent3D` sur une `NavigationRegion3D`), animations, évitement des autres.
- On passe de l'abstrait au complet en faisant apparaître le personnage à sa position calculée, hors du champ de vision du joueur.

### 5.4 Le comportement de détail
Une petite machine à états maison : `Idle` (attendre), `Walk` (marcher), `Talk` (parler), `Activity` (faire son activité), `React` (réagir au joueur ou à un événement).

### 5.5 Les interruptions
- Un personnage qui parle avec le joueur est **occupé**. Le temps continue, il prend du retard.
- Chaque événement qui a besoin de lui précise quoi faire s'il est absent : **reporté** ou **annulé**. On peut donc retenir quelqu'un pour lui faire rater un rendez-vous.
- Une fois libéré, il reprend l'activité qui correspond à l'heure actuelle et se dépêche, ou réapparaît plus loin s'il est hors de vue.

---

## 6. Les événements du monde
- Une ressource `WorldEvent` contient un déclencheur (une heure ou un drapeau), des conditions, les participants (avec « si absent : reporté ou annulé ») et des effets : poser un drapeau, lancer une conversation, ouvrir une porte, faire mourir quelqu'un…
- **Le meurtre de minuit est un événement comme les autres**, avec ses conditions. Pour l'empêcher, le joueur change les drapeaux qui le rendent possible.
- **Toutes les fins de boucle passent par `Loop.end_loop(reason)`**, avec une raison : `TARGET_DIED`, `PLAYER_DIED`, `COVER_BLOWN`, `MANUAL`… (conception §2.2).
- Chaque raison joue sa propre courte séquence avant le retour à 9h. Pour ajouter un nouveau cas d'échec, il suffit d'ajouter une raison.

---

## 7. Dialogues et conversations écoutables
- **Dialogues avec le joueur** : un fichier `.dialogue` par personnage ou par scène (Dialogue Manager). Les conditions lisent `Memory` et `WorldState`, et un dialogue peut ajouter un souvenir.
- **Conversations entre personnages** : lancées par un `WorldEvent` et jouées ligne par ligne avec un minutage. Elles avancent même si le joueur est absent, il peut donc arriver au milieu. Son en 3D, et sous-titres si le joueur est à portée.
- **Derrière une porte** : portée réduite, son étouffé, sous-titres incomplets.
- **Souvenirs comme sujets** : le menu « Parler de… » liste les souvenirs auxquels le personnage réagit.

---

## 8. Les souvenirs
- Une ressource `MemoryDef` contient : identifiant, titre et texte (clés de traduction), catégorie (personne, lieu et heure, mystère), liens (personnes, pièces, heure) et éventuellement une image.
- `Memory.learn("telegramme_banquier")` ajoute le souvenir, affiche la petite note à l'écran et sauvegarde.
- Toutes les définitions sont regroupées dans `data/memories/`, ce qui permet à un test de vérifier que chaque souvenir peut être obtenu.

---

## 9. Traductions
- **Langue source : le français.**
- Interface et souvenirs : clés de traduction `tr("MEM_TELEGRAMME_TITRE")` dans des fichiers CSV de `data/translations/`, avec une colonne `fr` et une colonne `en`.
- Dialogues : Dialogue Manager génère lui-même les clés et les fichiers de traduction.
- **Aucun texte visible écrit en dur dans le code.**

---

## 10. Rendu
- **Contours encrés** : shader de post-traitement sur un quad plein écran. Il lit la profondeur et les normales de la scène et trace un trait noir là où elles changent brusquement. L'épaisseur et la couleur sont réglables.
- **Cel-shading** : un shader commun avec une fonction `light()` à 2 ou 3 paliers, appliqué automatiquement aux modèles importés.
- **Éclairage dynamique simple** : soleil par les fenêtres qui tourne de 9h à 18h, puis lampes la nuit. Le cel-shading n'a pas besoin d'éclairage global réaliste.
- **Performances** (30 personnages) : occlusion par pièce (`OccluderInstance3D`), LOD automatique des maillages, animations coupées hors de vue (`VisibleOnScreenNotifier3D`), navigation fine seulement près du joueur.

---

## 11. Debug et tests
- **Console en jeu** (touche `²` ou F1, `help` pour tout lister) : `time 21:30`, `speed 20`, `tp salon`, `tp 0 0 3`, `look`, `walk`, `interact`, `waituntil 13:00`, `learn <id>`, `memories`, `flag set <nom>`, `flags`, `rewind`, `save wipe`, `state`, `capture`. Plus tard : `npc where`.
- **Affichage de debug** (F3) : heure, numéro de boucle, vitesse, position et état du joueur, drapeaux, souvenirs. Plus tard : nom et activité au-dessus de chaque personnage.
- **Scénario automatique** : `--debug-run="tp salon; sleep 1; capture C:/chemin/image.png; quit"` après `--` sur la ligne de commande lance des commandes de console au démarrage. Claude s'en sert pour tester le jeu en vrai et prendre des captures.
- **Outil dans l'éditeur** : la chronologie de tous les personnages sous forme de diagramme de Gantt.
- **Tests GUT** : calcul des emplois du temps, journée complète simulée à grande vitesse (ordre des événements, personne à deux endroits à la fois), vérification que chaque souvenir peut être obtenu.

---

## 12. Sauvegarde
- `user://save.json` contient les souvenirs, le nombre de boucles, les fins vues et les réglages.
- [Proposition] **Pas de sauvegarde au milieu d'une boucle**, comme dans Outer Wilds : quand on relance le jeu, on reprend au début d'une boucle avec tous ses souvenirs.

---

## 13. Assets 3D : la chaîne de fabrication
1. **Génération par une IA spécialisée** : Meshy, Tripo, Rodin, Hunyuan3D, ou le connecteur Blender de l'app Claude (génération et bibliothèques Poly Haven, Sketchfab, Poly Pizza).
2. **Nettoyage dans Blender** :
   - échelle (1 unité = 1 m) et origine au sol ;
   - réduction du nombre de polygones ;
   - matériaux simplifiés.
3. **Export en `.glb`** (format glTF) dans `assets/`.
4. **Personnages** : un squelette humanoïde commun (Mixamo ou AccuRIG). Godot reconnaît ce squelette (`SkeletonProfileHumanoid`), ce qui permet de partager toutes les animations.
5. **Budget indicatif** : petit objet < 2 000 triangles, meuble < 10 000, personnage < 20 000.
6. Les règles détaillées et des modèles de prompts pour les IA seront dans `docs/pipeline_assets.md` (étape 4.2).
7. **Licences** : vérifier les droits commerciaux de chaque outil. Steam demande de déclarer l'usage d'IA générative.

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
| 2 `player` | 2 | le joueur (masque : 1 + 4 = 9) |
| 3 `interaction` | 4 | zones des objets interactifs (`Interactable`) |
| 4 `props` | 8 | objets qu'on peut pousser (masque : 1 + 2 + 8 = 11) |

Le rayon de visée du joueur (`Interactor`) touche les couches 1 et 3 : un mur cache donc l'objet qui est derrière.

### 14.3 Composants d'interaction
- `Interactable` (`Area3D`, couche 3) : ce qu'on vise. Il porte la clé du verbe affiché (`ACTION_EXAMINE`, `ACTION_SIT`) et émet `interacted(joueur)`.
- Ses enfants ajoutent un comportement : `Examinable` (titre, description, visuel à tourner en main, souvenir à apprendre) ou `Seat` (point d'assise).
- Pour un nouveau type d'objet, on écrit un nouveau composant enfant, sans toucher au joueur.

### 14.4 Spots
Un spot est un `Marker3D` avec le script `Spot` et un `spot_id` (`salon.fauteuil_2`). `Spot.find_in_tree(arbre, "salon")` trouve un spot exact ou le premier spot de la pièce.
