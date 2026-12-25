# Feuille de route

Chaque étape est prévue pour **un prompt**, parfois deux. Pour lancer la suivante, il suffit d'écrire « étape 1.3 » ou simplement « continue ».

À chaque étape, Claude :
1. réalise l'étape et la teste ;
2. explique **comment vérifier dans Godot** ;
3. coche la case ci-dessous et met à jour `CLAUDE.md` ;
4. propose un commit Git, c'est-à-dire un point de sauvegarde sur lequel on peut revenir.

S'il faut trancher une question de design en chemin, Claude pose la question avant d'avancer.

**Phase 8 (le 2026-12-17) : 8.1 à 8.6 faites** (manette, options d'affichage, identité, solidité, succès Steam, finitions de sortie), plus une passe « jouable sur les petits PC » (8.6 bis ; version 0.9.1 dans `release/`). Restent le décor dense (tes modèles), les playtests et le côté Steam.

**La phase 7 est faite** (vrais personnages, vrai manoir et vraie musique compris, le 2026-12-14). Reste en suspens : les trames dans les ombres (7.13, à décider). Une première version jouable pour Windows est dans `release/` (15 décembre 2026), refaite le même jour après une grosse optimisation (qualité basse automatique sur les portables). Le playtest 6.7 est toujours reporté (mode d'emploi dans `docs/tranche_verticale.md` §7) : c'est la prochaine chose à faire, avec le jalon F.

---

## Phase 0 : Mise en place
- [x] **0.1 Créer le projet Godot.**
  - Projet Forward+ avec l'arborescence de l'architecture (§2).
  - Dépôt Git avec Git LFS, `.gitignore` et `.gitattributes`.
  - *Vérifier* : le projet s'ouvre dans Godot.
- [x] **0.2 Installer les extensions** Dialogue Manager et GUT.
  - *Vérifier* : un premier test automatique passe.

## Phase 1 : Le cœur — se promener, voir le temps passer, recommencer
- [x] **1.1 Contrôleur 1re personne** (marcher, regarder, s'accroupir) et maquette en blocs du hall et du salon.
  - *Vérifier* : on se promène dans les deux pièces.
- [x] **1.2 Interaction.** Viser un objet, voir « E : Examiner », l'examiner en le tournant en main.
- [x] **1.3 Horloge**, montre à gousset (une touche pour la sortir) et grande horloge du hall qui sonne les heures.
  - *Vérifier* : 1 h de jeu dure 2 min.
- [x] **1.4 Attendre.** S'asseoir dans un fauteuil et choisir l'heure jusqu'à laquelle attendre.
- [x] **1.5 La boucle.**
  - Fin de boucle avec une raison (minuit, remontoir manuel), courte séquence, retour à 9h00.
  - `Memory` survit à la boucle, `WorldState` repart de zéro, sauvegarde sur le disque.
  - *Vérifier* : un souvenir de test survit à la boucle, et un objet déplacé revient à sa place.
- [x] **1.6 Console et affichage de debug** (sauter dans le temps, accélérer).

**Jalon A : une boucle vide mais jouable.** Atteint le 2026-12-09.

## Phase 2 : Un monde qui vit sans toi
- [x] **2.1 Spots et emplois du temps.** Un personnage provisoire (une capsule) va de pièce en pièce selon son programme.
- [x] **2.2 Simulation hors de vue**, attente et saut dans le temps cohérents.
  - *Vérifier* : on saute à 15h et le personnage est au bon endroit.
- [x] **2.3 Événements du monde, drapeaux et variantes.** Premier exemple : le verre renversé qui change un emploi du temps.
- [x] **2.4 Interruptions.** Le joueur retient un personnage, et chaque événement est reporté ou annulé selon sa règle.
- [x] **2.5 Tests automatiques.** Une journée complète simulée en quelques secondes.
- [x] **2.6 Outil de chronologie (diagramme de Gantt)** dans l'éditeur.

**Jalon B : trois personnages provisoires vivent leur journée de 9h à minuit.** Atteint le 2026-12-09.

## Phase 3 : Enquêter
- [x] **3.1 Dialogues à choix** (Dialogue Manager) avec une interface aux couleurs des années 30.
- [x] **3.2 Conversations écoutables** : son 3D, sous-titres, arrivée en cours de conversation, écoute derrière une porte.
- [x] **3.3 Souvenirs** : définitions, apprentissage, note manuscrite à l'écran.
- [x] **3.4 Carnet du détective** (Personnes / Lieux et heures / Mystères), rempli automatiquement.
- [x] **3.5 Souvenirs comme sujets de dialogue** (« Parler de… »).
- [x] **3.6 Actions qui changent la journée** (prendre, voler, renverser, verrouiller, enfermer) et petite poche d'objets.
- [x] **3.7 Zones privées, couverture grillée (fin de boucle) et passages secrets**, en version simple.
- [x] **3.8 Traductions FR/EN** branchées, avec choix de la langue dans les options.

**Jalon C : tous les systèmes du jeu existent.** Atteint le 2026-12-10.

## Phase 4 : Identité visuelle
- [x] **4.1 Shader de contours encrés et cel-shading**, testés sur la maquette en blocs.
- [x] **4.2 Premier asset complet.** Un meuble et un personnage générés par IA, nettoyés dans Blender, intégrés dans Godot avec le style. Rédaction de `docs/pipeline_assets.md`.
- [x] **4.3 Interface Art déco** : polices, carnet, montre.

**Jalon D : le style visuel est validé.** Atteint le 2026-12-11 (validé « pour l'instant » : on l'améliorera plus tard ; le personnage vient d'une bibliothèque CC0, Quaternius, et le fauteuil d'un script Blender, pas encore d'asset généré par IA).

## Phase 5 : Écrire le mystère
Cette phase peut se faire **à tout moment, en parallèle des phases 1 à 4**. Elle doit être finie avant la phase 6.
- [x] **5.1 Le cœur du mystère** : qui tue, pourquoi, comment, l'annonce de minuit, le personnage qui se souvient, les fins. Claude propose, tu choisis. Fait le 2026-12-11 : `docs/mystere.md`.
- [x] **5.2 Bible des personnages** : les 10 principaux et les figurants. Fait le 2026-12-11 : `docs/personnages.md`.
- [x] **5.3 Chronologie complète** : tableau de 9h à minuit pour tous les personnages. Fait le 2026-12-11 : `docs/chronologie.md`.
- [x] **5.4 Graphe des indices** : chaque information cruciale doit être accessible par plusieurs chemins. Fait le 2026-12-11 : `docs/indices.md` (avec une proposition de contenu pour la tranche verticale).

**Phase 5 finie le 2026-12-11.** Les noms, horaires et indices sont des propositions de Claude, à relire.

## Phase 6 : Tranche verticale (un petit morceau du jeu, fini)
Le contenu :
- le rez-de-chaussée seulement ;
- de 18h à minuit ;
- 5 ou 6 personnages ;
- une chaîne d'indices complète qui permet d'empêcher le meurtre ;
- l'agent infiltré et l'intro en taxi.

Les étapes :
- [x] **6.1 Maquette en blocs du rez-de-chaussée complet**, sur un plan validé ensemble.
- [x] **6.2 Personnages de la tranche** : emplois du temps, conversations, dialogues.
- [x] **6.3 Intro en taxi** (première boucle uniquement).
- [x] **6.4 Séquence de minuit** (panique) et effet visuel de la montre.
- [x] **6.5 Première rencontre avec l'agent infiltré.** En boucle 1, Victor attend au milieu de l'allée et t'aborde à 6 m ; dès la boucle 2, il t'attend à la grille.
- [x] **6.6 Parties de test automatiques, puis corrections.** Neuf parties jouées par le code comme un joueur (`tests/test_slice_playthrough.gd`), la solution complète jouée dans une vraie fenêtre, et le document de la tranche : `docs/tranche_verticale.md`.
- [x] **6.6 bis Victor, l'ennemi caché** (demande de l'utilisateur, 12 décembre). Il revit la soirée sans le dire, ne sait que ce qu'il a vu ou ce qu'on lui a dit, et se trahit par des erreurs (`docs/mystere.md` §5). Dans la tranche : la montre réclamée dès la boucle 2, ce qu'on lui redit, le téléphone, les papiers brûlés, Simone tuée sans qu'on lui ait rien dit, la déduction « Victor se souvient ». Cinq parties de test en plus.
- [ ] **6.7 Playtest** avec 2 ou 3 personnes qui ne connaissent pas l'histoire, puis corrections.
  - C'est toi qui organises les parties (mode d'emploi : `docs/tranche_verticale.md` §7). Claude fait ensuite les corrections.

**Jalon E : la tranche verticale est amusante.** On décide alors de lancer la production complète, ou de corriger d'abord le cœur du jeu.

## Phase 7 : Production complète
Tout le jeu : la journée de 9h à minuit et quart, dans le manoir entier, avec les 10 personnages principaux, les figurants et toutes les fins. On garde la méthode de la tranche : d'abord en blocs et en capsules, vérifié de bout en bout par des tests, puis l'habillage.

Cette phase est longue : certaines étapes prendront plus d'un prompt (Claude les enchaîne et te dit quand vérifier). Les étapes de l'habillage (7.11 à 7.15) peuvent avancer en parallèle de celles de l'histoire (7.4 à 7.10), comme la phase 5. Les corrections du playtest (6.7) peuvent ajouter ou changer des étapes ici.

### Le manoir entier
- [x] **7.1 Plan complet du manoir** (fait le 2026-12-12, dessin **à valider** : `docs/plan_complet.md`), validé ensemble : l'étage (chambres des invités, appartements et bureau du maître avec son coffre, salles de bains, débarras), la cave (cave à vin, chaufferie, réserves), le grand escalier et l'escalier de service, le petit grenier s'il sert l'histoire. Les spots de `docs/chronologie.md` placés sur le plan.
  - *Vérifier* : une image du plan de chaque niveau, et l'outil Chronologie trouve tous les spots.
- [x] **7.2 Maquette en blocs de l'étage et de la cave** (fait le 2026-12-12) : escaliers praticables, zone de marche sur plusieurs niveaux, portes et clés.
  - *Vérifier* : tu montes et descends partout ; un personnage va tout seul de la cave à l'étage.
- [x] **7.3 Les 2 passages secrets** (bibliothèque ↔ bureau du maître, cave ↔ office) et les zones privées de l'étage (chambres, bureau). (fait le 2026-12-12, choix **à valider** : `docs/plan_complet.md`)
  - *Vérifier* : un passage n'apparaît qu'une fois qu'on connaît son existence.

### Toute la journée, tous les personnages
- [x] **7.4 Les 5 principaux qui manquent** : Hélène et Julien Vasseur, le député Mérindol, le banquier Tessier, le comte Ricardi. Fiches, dialogues FR/EN, emplois du temps du soir. (fait le 2026-12-13, choix **à valider** : journal §9 de la conception)
- [x] **7.5 La journée de 9h à 18h** pour tous les personnages : l'arrivée en taxi à 9h, les emplois du temps, les événements et les conversations de `docs/chronologie.md`. (fait le 2026-12-13, choix **à valider** : journal §9 de la conception)
  - *Vérifier* : l'outil Chronologie montre la journée entière sans trou ni chevauchement.
- [x] **7.6 Les 20 figurants** (`docs/chronologie.md` §6) : domestiques, musiciens, invités secondaires, avec des comportements simples (servir, jouer, danser, bavarder en groupe), et assez légers pour garder le jeu fluide. (fait le 2026-12-13, choix **à valider** : journal §9 de la conception)
- [x] **7.7 La couche 3 : le complot et le traître.** Les indices et documents de `docs/indices.md` (les Horlogers, le chef et le traître, le registre du banquier, le disque de secours, les armes et les explosifs de la cave), et les autres victimes possibles (`docs/mystere.md` §10). (fait le 2026-12-13, choix **à valider** : journal §9 de la conception)
- [x] **7.8 Le photographe complet** : l'ennemi caché sur toute la journée (`docs/mystere.md` §5) : ses écarts d'une boucle à l'autre, tout ce qu'il fait de ce que tu lui dis, ce qu'il fait quand il se sait découvert, et son marché. (fait le 2026-12-13, choix **à valider** : journal §9 de la conception)
- [x] **7.9 Toutes les fins** (`docs/mystere.md` §11) : la journée définitive, le choix de la fin à 0h15, les épilogues, « revenir à la dernière boucle ». (fait le 2026-12-13, choix **à valider** : journal §9 de la conception)
- [x] **7.10 Vérification de toute l'histoire** : la journée complète simulée par les tests, une partie automatique par fin, chasse aux incohérences. (fait le 2026-12-13, choix **à valider** : journal §9 de la conception)
  - *Vérifier* : tous les tests passent ; chaque fin s'atteint par le chemin écrit dans `docs/indices.md`.

**Jalon F : tout le jeu se joue de 9h à 0h15, en blocs et en capsules, avec toutes les fins.** On refait un playtest avec de nouvelles personnes.

### L'habillage
- [x] **7.11 Les vrais personnages** : un squelette commun, une tenue et une tête par personnage (bibliothèques libres de droits ou IA), les animations partagées (marcher, s'asseoir, parler, servir, danser, paniquer, tomber). (fait le 2026-12-14 : `tools/blender/make_characters.py` habille les 30 personnages sur les corps des « Universal Base Characters » de Quaternius (CC0), les animations partagées viennent de l'« Universal Animation Library » (CC0) ; les personnages s'assoient sur les chaises, bancs et canapés (`world/props/npc_seat.gd`). Choix **à valider** : journal §9 de la conception)
- [x] **7.12 Le vrai manoir** : murs, moulures, sols, portes et fenêtres Art déco, meubles, et un modèle pour chaque objet-indice. (fait le 2026-12-14 : motifs des sols et des papiers peints dans le shader, 60 modèles faits par `tools/blender/make_props.py` (meubles, voitures, luminaires, objets-indices), plinthes, cimaises, corniches, chambranles, fenêtres à petits bois et rideaux posés par le générateur du manoir ; rien n'a été téléchargé. Choix **à valider** : journal §9 de la conception)
- [x] **7.13 La lumière de la journée** : le soleil de 9h à la nuit, une palette par moment (matin clair et froid, après-midi doré, nuit bleutée avec lampes chaudes), et peut-être des trames dans les ombres (à décider). (fait le 2026-12-13 : `systems/time/day_light.gd` ; sans trames dans les ombres, à décider)
- [x] **7.14 Le son** : ambiance de chaque pièce, bruitages (pas, portes, verres), brouhaha de foule en 3D, la grande horloge, la radio. (fait le 2026-12-13 : ambiances calculées par le jeu, vent, oiseaux, grillons, murmure de foule, `systems/audio/` ; le 2026-12-15 : vrais bruitages téléchargés avec ton accord, `systems/audio/sfx.gd` : pas selon le sol, portes, serrures, objets ramassés, papiers, verres, couverts et casseroles)
- [ ] **7.20 Le décor dense** (demande de l'utilisateur, 2026-12-15 : le manoir fait vide) : environ 77 objets de plus (radiateurs, appliques, plantes, bustes, pilastres, mobilier de toutes les chambres…), des tableaux et des tapis, et peut-être une coque extérieure. Images faites par Higgsfield, modèles 3D par Meshy, prompts et liste dans `docs/decor_ia.md` ; Claude nettoie, pose et crédite.
  - *Vérifier* : chaque pièce a ses murs habillés (appliques, tableaux, radiateurs) et ses coins remplis ; l'étage est meublé ; `perf` reste correct en qualité basse.
- [x] **7.15 La musique** jouée dans le monde : jazz et swing de l'orchestre, gramophone, radio (libres de droits). (fait le 2026-12-14 : 10 morceaux de Kevin MacLeod (CC BY 4.0, crédités) dans `assets/audio/music/`, joués par l'orchestre, le gramophone du salon, la TSF de l'office et la régie (`systems/audio/world_music.gd`) ; le son vient de l'instrument)

### Menus, confort, langues
- [x] **7.16 Écran titre et menus** : Nouvelle partie, Continuer, Options, Crédits, Quitter ; menu pause complet ; confirmation avant d'effacer une partie. (fait le 2026-12-13 : `ui/title_screen.tscn` est la scène de départ)
- [x] **7.17 Options** : volumes, image (plein écran, résolution, qualité), souris (sensibilité, inverser), touches modifiables, secousse de l'image oui/non, vitesse du texte. (fait le 2026-12-13 : `ui/options_panel.gd` ; pas de choix de résolution, la qualité règle la résolution du rendu 3D)
- [x] **7.18 Accessibilité** : taille et fond des sous-titres, couleurs lisibles par les daltoniens, mouvements réduits, viseur plus visible, indication de la direction des voix. (fait le 2026-12-13 : taille des textes, fond opaque, viseur visible, direction des voix, sans secousses ni flashs ; l'interface ne repose jamais sur la couleur seule)
- [x] **7.19 Traduction anglaise complète** : relecture de tous les textes, vérification automatique (aucun texte sans traduction, longueurs qui tiennent à l'écran). (fait le 2026-12-13 : tous les textes ont leur anglais, vérifié par les tests ; relecture humaine des longueurs à faire au playtest)

**Jalon G : le jeu complet est beau, réglable et traduit.** On passe à la finition.

## Phase 8 : Finition et sortie
(Découpée le 2026-12-17, à la demande de l'utilisateur : « continuer jusqu'à un jeu qui peut sortir sur Steam », puis « tout ce qu'il manque avant de sortir officiellement ».)
- [x] **8.1 Jouer à la manette** (Xbox, PlayStation, Steam Deck) : boutons de chaque action, regard au stick droit (vitesse réglable), réponses des dialogues à la croix, carnet, examen d'un objet, cadenas, options ; les touches affichées suivent l'appareil utilisé ; vibration au coup de feu. (fait le 2026-12-17 : `autoload/gamepad.gd`)
- [x] **8.2 Options d'affichage** : taille de la fenêtre, synchronisation verticale, limite d'images par seconde, luminosité ; Alt+Entrée et F11 pour le plein écran. (fait le 2026-12-17)
- [x] **8.3 Identité** : icône Art déco (aussi dans le `.exe`), écran de démarrage, version 0.9.0 sur l'écran-titre, Crédits → Licences (Godot, ses bibliothèques, Dialogue Manager), `LICENCES.txt` à côté du jeu, dossier de sauvegarde à lui (`%APPDATA%\MinuitPile`, l'ancienne sauvegarde est reprise). (fait le 2026-12-17 : `tools/release/`)
- [x] **8.4 Solidité et premiers pas** : sauvegarde écrite sans risque avec copie de secours, pause quand on change de fenêtre, conseils des premiers pas (une fois chacun), langue de Windows au premier lancement, titre de la fenêtre traduit. (fait le 2026-12-17 : `ui/tutorial_hints.gd`)
- [x] **8.5 Steam** : 15 succès suivis par le jeu (`autoload/achievements.gd`), lien facultatif avec Steam (`systems/platform/steam_bridge.gd`, il faudra GodotSteam), dossier `docs/steam/` (mode d'emploi, textes FR/EN de la page, succès, images, captures automatiques, scripts SteamPipe). (fait le 2026-12-17)
- [x] **8.6 Finitions de sortie** : écran de chargement (montre qui tourne, conseils), avertissement du premier lancement (flashs, fiction), galerie des fins vues, liste des commandes dans la pause, pause si la manette est débranchée. (fait le 2026-12-17)
- [x] **8.6 bis Jouable sur les petits PC** (demande de l'utilisateur : « jouable et fluide sur un maximum de PC, même les plus modestes ») : 4 niveaux de qualité (minimale, basse, moyenne, haute) et qualité automatique qui baisse toute seule si le jeu rame ; plus de sondes de reflets (500 Mo de mémoire vidéo) mais une lumière d'ambiance par pièce lue par le cel-shading ; ombre de la lune coupée dans les pièces aux qualités basses ; textures des personnages compressées ; voix préparées au chargement (plus d'à-coup quand quelqu'un parle) ; mode compatibilité OpenGL (contours compris) choisi dans les options, conseillé si le jeu rame encore, et pris tout seul si le jeu plante au démarrage ; commandes de console `perf`, `bench` et `vram`. (fait le 2026-12-17 : `systems/render/`, `tests/test_low_end.gd`)
- [ ] **8.7 Le décor dense** (étape 7.20, avec les modèles IA de l'utilisateur). Premier lot fait le 2026-12-24 : 10 objets posés (`docs/decor_ia.md` §4.0) et la façade du manoir ; **lot 2 fait le même jour** (18 modèles faits par script d'après les images : hall, salon, salle de bal, salle à manger, §4.3) ; **lots 3 à 6 faits le même jour** (48 modèles : fumoir, bibliothèque, bureau, chambres, salles de bains, service, cave, loge, serre, jardin, garage, §4.4 à 4.7) ; il reste les tableaux et les tapis (§5), puis refaire les captures de la page Steam (`sh tools/steam/make_screenshots.sh`).
- [x] **8.7 bis Fluidité et « game juice »** (demande de l'utilisateur : plus fluide sans être moins beau, et donner envie de rester) : ombres recalculées seulement quand il faut, mouvement lissé entre deux pas de simulation ; caméra vivante (réglable), viseur, touches en laiton, liseré d'or, sons et mouvements de tous les menus, bandes noires et murmures dans les conversations, regards, feu, bougies, fontaine, feuilles mortes, tension avant minuit, nom des pièces, bilan entre deux boucles, écran-titre animé. (fait le 2026-12-24)
- [x] **8.7 ter Version 0.9.2** : Windows et Linux, faites le 2026-12-24 (`release/`, commande unique `sh tools/release/make_release.sh windows|linux`). Reste à faire par l'utilisateur ou un testeur : lancer la version Linux sur un vrai Linux ou un Steam Deck (8.8).
- [x] **8.7 quater Retours du premier playtest de l'utilisateur** (fait les 24 et 25 décembre 2026) : personnages qui s'asseyaient dans le vide ou se téléportaient pendant une conversation ; frottement permanent ; bugs de texture (seuils, façade, lampe, radiateur, traits d'encre au loin) ; révélations trop rapides (rumeurs, puis déductions) ; carnet en schéma, comme dans Outer Wilds ; tiroirs et placards qui s'ouvrent, avec des trouvailles utiles ; parc entier (allées, massifs, roseraie, arbres, herbe, croquet) et ciel dessiné. **À valider par l'utilisateur en jeu.**
- [ ] **8.8 Playtests** (6.7, au moins trois personnes) et corrections.
- [ ] **8.9 GodotSteam** (téléchargement à accepter) et un essai lancé depuis Steam.
- [ ] **8.10 Côté Steam, par l'utilisateur** : compte Steamworks, Steam Direct, page, images, bande-annonce, envoi de la version (voir `docs/steam/README.md`).
