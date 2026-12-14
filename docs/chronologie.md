# Chronologie complète (étape 5.3)

Version 1.0, 11 décembre 2026. La journée du samedi 13 novembre 1937, de 9h00 à 0h15, pour tous les personnages.
Construite sur `docs/mystere.md` (la solution) et `docs/personnages.md` (qui est qui). Les identifiants d'informations entre crochets, comme `[revolver_in_clock]`, renvoient à `docs/indices.md`.

> **Mise à jour du 13 décembre 2026 (phase 7).** La journée jouée dans le jeu vient maintenant de `data/story/story_plan.gd`, qui fait foi. Quelques heures y ont bougé de quelques minutes pour que les personnages aient le temps de marcher d'une pièce à l'autre (par exemple : la répétition de Julien et le fumoir à 14h16, le télégramme à 14h34 puis 14h52, la serre à 15h46, le kiosque à 17h17, Morel coupe le téléphone à 22h40, Lucia étranglée à 23h24 et son revolver repris à 23h33). Lucia cache son revolver dans l'horloge à 14h45.

Tout ici est une **[Proposition]** de Claude, à valider ou corriger. C'est la base des emplois du temps (`Schedule`), des événements (`data/events/`) et des conversations (`data/conversations/`) qu'on fabriquera en phase 6.

---

## 1. Conventions

- **Heures** : temps de jeu, 9h00 = minute 0, minuit = 900, **fin de journée à 0h15 = 915** (voir `docs/mystere.md` §12).
- **Lieux** : des spots nommés `piece.repere`, comme dans le code actuel. Liste proposée pour le manoir complet (le plan exact sera fait à l'étape 6.1) :

| Zone | Pièce | Spots |
|---|---|---|
| Extérieur | `cour` | `grille`, `perron`, `voitures`, `poteau` (ligne téléphonique), `camionnette` (radio) |
| | `jardin` | `allee`, `fontaine`, `kiosque` |
| | `terrasse` | `balustrade` |
| | `garage` | `etabli` |
| Rez-de-chaussée | `hall` | `entree`, `accueil`, `horloge`, `escalier`, `telephone`, `vestiaire`, `palier` (en haut de l'escalier) |
| | `salon` | `cheminee`, `canape`, `fauteuil_1`, `fauteuil_2`, `fenetre`, `gramophone` |
| | `salle_a_manger` | `table`, `desserte` |
| | `salle_de_bal` | `estrade` (orchestre), `pupitre` (discours et micro), `piste`, `buffet`, `regie` (techniciens radio) |
| | `loge` | `miroir` (loge des artistes, derrière l'estrade) |
| | `bibliotheque` | `table`, `fauteuil`, `fenetre`, `rayonnage` (passage secret vers le bureau) |
| | `fumoir` | `billard`, `bar`, `fauteuils` |
| | `serre` | `banc`, `orchidees` |
| Aile de service | `office` | `table`, `tableau_cles` |
| | `cuisine` | `table`, `fourneau` |
| | `couloir_service` | `milieu` |
| | `chambre_noire` | `etabli`, `cuves` (ancienne lingerie, chambre noire du photographe) |
| 1er étage | `salle_de_bal` | `galerie_balustrade`, `galerie_coin` (la galerie, au-dessus de l'entrée de la salle de bal, accès par le palier) |
| | `couloir_etage` | `milieu` |
| | `bureau` | `bureau`, `coffre`, `bibliotheque` (passage secret), `fenetre`, `porte` |
| | Chambres | `chambre_maitre.coiffeuse`, `chambre_madame.coiffeuse`, `chambre_julien.lit`, `chambre_depute.cheminee`, `chambre_banquier.table`, `chambre_diplomate.fenetre`, `chambre_journaliste.armoire`, `chambre_photographe.valise`, `chambre_docteur.fauteuil` |
| Cave | `cave` | `vins`, `caisses`, `chaufferie`, `escalier_office` (passage secret vers l'office) |

- **Portes fermées à clé** : le bureau (clés : le maître, le majordome), la cave (tableau de l'office), la chambre noire (le photographe), les chambres des invités (leurs occupants, la femme de chambre Suzanne). Les domestiques et les maîtres ouvrent tout (règle actuelle).

---

## 2. Les grands moments
| Heure | Moment |
|---|---|
| 9h00 – 9h20 | Arrivée du détective, accueil au perron |
| 9h20 – 10h00 | Petit-déjeuner des invités logés au manoir |
| 10h00 – 12h00 | Installation de la radio, arrivées, promenades |
| 12h00 – 12h30 | Apéritif au salon |
| 12h30 – 14h00 | Déjeuner |
| 14h00 – 18h00 | Après-midi : café, fumoir, répétition de l'orchestre, parc |
| 18h00 – 19h30 | Chacun s'habille |
| 19h30 – 20h00 | Cocktail au salon (le trio de l'orchestre joue) |
| 20h00 – 21h00 | Dîner |
| 21h00 – 22h00 | Café et liqueurs (salon pour les dames, fumoir pour les messieurs) |
| 22h00 – 23h50 | Bal |
| 23h50 – 0h15 | Cérémonie : douze coups, discours en direct à la radio |

---

## 3. Les événements du monde
Un événement arrive à son heure, que le joueur soit là ou non. Les identifiants sont ceux des futures ressources `data/events/`.

| Heure | Id | Lieu | Ce qui se passe | Conditions et variantes |
|---|---|---|---|---|
| 9h00 | `gate_arrival` | `cour.grille` | Le détective passe la grille, les deux montres s'arment | Boucle 1 : en taxi |
| 10h00 | `clock_winding` | `hall.horloge` | Le majordome remonte la grande horloge | Annulé si le majordome est retenu ailleurs : il la remontera à 23h15 (`clock_winding_late`) |
| 10h00 | `radio_install` | `salle_de_bal.regie` | Les techniciens installent micro, amplificateur et tourne-disque | |
| 11h40 | `journalist_arrival` | `cour.perron` | La journaliste arrive en taxi | |
| 14h20 | `telegram_arrives` | `cour.grille` | Un petit télégraphiste apporte un télégramme pour le député ; le majordome le lui porte au fumoir à 14h25 | « LIVRAISON CONFIRMÉE POUR L'AUBE – MARSEILLE – R. » |
| 14h30 | `orchestra_arrival` | `hall.accueil` | L'orchestre arrive | |
| 14h45 | `revolver_hidden` | `hall.horloge` | La chanteuse cache son revolver dans la caisse de l'horloge (le hall est vide) | Si quelqu'un est dans le hall, elle attend qu'il parte (au plus tard 14h55) |
| 15h00 | `deputy_jacket` | `fumoir.fauteuils` | Le député téléphone ; sa veste reste sur le fauteuil, le télégramme dans la poche (jusqu'à 15h15) | |
| 15h00 | `butler_wine_crate` | `cave.vins` | Le majordome descend une caisse de vieux bordeaux pour l'aubergiste (fausse piste) | La cave reste ouverte de 15h00 à 15h20 |
| 18h15 | `telegram_burnt` | `chambre_depute.cheminee` | Le député brûle le télégramme ; un morceau échappe aux flammes | |
| 21h00 | `dossier_handover` | `bibliotheque.table` | Le maître remet le dossier noir à la journaliste | Si la journaliste est morte ou retenue, il le range dans son coffre à 21h25 |
| 21h30 | `banker_suicide` | `chambre_banquier.table` | Morel pend le banquier et maquille en suicide ; Suzanne découvre le corps à 21h45 | **Seulement** si le registre a disparu de sa serviette |
| 22h00 | `journalist_lured` | `chambre_noire.etabli` | Le photographe tue la journaliste et prend le dossier | **Seulement** si le joueur a dit au photographe qu'elle a le dossier, et que personne ne l'en empêche |
| 22h15 | `watch_trap` | `chambre_noire.etabli` | Le photographe attend le détective pour lui prendre sa montre | Le photographe se sait découvert (`docs/mystere.md` §5.6), et le détective vient seul |
| 22h30 | `italian_song` | `salle_de_bal.estrade` | Le pianiste ivre se trompe de programme : Lucia chante une chanson italienne, le diplomate reconnaît sa voix | **Seulement** si le pianiste est ivre (la cave était ouverte à 20h30) |
| 23h00 | `phone_line_cut` | `cour.poteau` | Morel coupe la ligne téléphonique vers Paris | La ligne radio, à part, continue |
| 23h15 | `regie_empty` | `salle_de_bal.regie` | Les deux techniciens s'absentent : la régie est vide jusqu'à 23h30 | |
| 23h15 | `clock_winding_late` | `hall.horloge` | Le majordome remonte l'horloge, trouve le revolver ; Lucia, qui traverse le hall, se jette sur lui ; il tombe dans l'escalier | **Seulement** si `clock_winding` a été annulé |
| 23h20 | `singer_killed` | `jardin.fontaine` | Morel étrangle Lucia pendant sa pause | **Seulement** si `italian_song` a eu lieu |
| 23h30 | `doctor_taxi` | `cour.grille` | Le taxi vient chercher le docteur, qui repart | Si on lui a demandé de rester jusqu'au discours, il renvoie le taxi |
| 23h30 | `master_takes_speech` | `bureau.coffre` | Le maître ouvre le coffre (code 1206) et prend son discours | |
| 23h35 | `wife_killed` | `serre.banc` | Hélène affronte le député à 23h30 ; Morel la tue | **Seulement** si Hélène a appris qu'on veut tuer son mari |
| 23h40 | `ring_needle` | `hall.escalier` | L'aiguille de la chevalière pique le maître : « Aïe… cette bague me pique. » | **Sauf** si l'aiguille a été désarmée |
| 23h44 | `heir_pushed` | `salle_de_bal.galerie_balustrade` | Le député pousse Julien de la galerie | **Seulement** si Julien sait ce que déclenche la phrase et a refusé de la lire |
| 23h48 | `singer_takes_revolver` | `hall.horloge` | Lucia reprend son revolver | Si le revolver a disparu, elle le cherche, puis monte quand même à la galerie, sans arme |
| 23h50 | `ceremony_gathering` | `salle_de_bal.pupitre` | Tout le monde se réunit, le maître monte sur l'estrade | |
| 0h00 | `midnight_shot` | `salle_de_bal.galerie_balustrade` | Au premier des douze coups, Lucia tire | Sauf si elle est convaincue, désarmée ou enfermée |
| 0h01 | `backup_disc` | `salle_de_bal.regie` | Le maître dévie du texte convenu ; Marcel coupe son micro et passe le disque du signal | Si le disque a été échangé : la radio diffuse du jazz, Jeannot rebranche le micro du maître |
| 0h03 | `poison_collapse` | `salle_de_bal.pupitre` | Le maître s'effondre (digitaline) | Seulement s'il a été piqué à 23h40 |
| 0h15 | `day_end` | partout | Fin de la journée : on regarde qui porte la balise et s'il est vivant (voir §9) | |

---

## 4. Les conversations écoutables
Elles ont lieu à leur heure. Arriver en retard fait rater le début. Derrière une porte, le son est étouffé.

| Heure | Id | Lieu | Qui | Ce qu'on y apprend |
|---|---|---|---|---|
| 9h10 | `master_greets_detective` | `cour.perron` | Maître, détective | « La chevalière ? C'est vous qui me l'avez apportée hier, non ? » `[ring_from_photographer]` (moitié) |
| 9h20 | `breakfast_talk` | `salle_a_manger.table` | Maître, Hélène, député, banquier, diplomate | L'annonce de minuit sera diffusée en direct ; le député insiste : « le texte convenu » `[signal_phrase]` (indice) |
| 10h45 | `photographer_briefing` | `jardin.allee` | Photographe, détective | La mission jusqu'à la fin de l'émission, la montre « de liaison » (« j'ai la jumelle de la tienne »), la chevalière à ne pas toucher `[ring_lock]` (moitié). Les mêmes mots à chaque boucle ; dès la boucle 2, il ajoute : « Ta montre retarde, prête-la-moi » `[photographer_wants_watch]` |
| 11h00 | `deputy_master_study` | `bureau.bureau` | Maître, député | « Vous lirez le texte convenu, Édouard ? – Je dirai ce qui doit être dit. » `[master_turned]` (indice), `[deputy_is_chief]` (indice) |
| 11h00 | `doctor_banker_heart` | `salon.fauteuil_2` | Docteur, banquier | Le banquier prend de la digitaline pour le cœur (fausse piste du poison) ; le docteur explique la dose mortelle `[poison_digitalis]` (indice) |
| 14h00 | `heir_rehearsal` | `bibliotheque.fenetre` | Julien, seul | Il répète son « toast » : « Il est minuit pile, mes amis, et la France se lève ! » `[signal_phrase]` |
| 14h00 | `deputy_banker_smoking_room` | `fumoir.fauteuils` | Député, banquier (photographe à 14h10) | Le registre, « l'aube », « le signal partira quoi qu'il arrive ». À 14h10, le photographe : « Tout est en place. » `[horlogers_exist]`, `[deputy_is_chief]`, `[banker_ledger]`, `[photographer_is_horloger]` |
| 14h00–17h00 | `jeannot_chatter` | `salle_de_bal.regie` | Jeannot et qui passe | La « ligne spéciale » des PTT ; « Marcel garde un disque comme un trésor, défense d'y toucher » `[backup_disc]` (indice) |
| 15h00 | `deputy_phone_call` | `hall.telephone` | Député (au téléphone) | « Les horloges seront à l'heure. Minuit pile. » `[horlogers_exist]` |
| 15h30 | `master_heir_greenhouse` | `serre.banc` | Maître, Julien | « Quitte ces gens, Julien. Tu ne sais pas ce qu'ils font. » `[master_turned]`, `[heir_reads_signal]` (indice) |
| 16h00 | `diplomat_phone` | `hall.telephone` | Diplomate (en italien) | « Il carico arriva all'alba. » Il faut une traduction (Simone, Bastide ou Lucia) `[diplomat_arms]` |
| 16h20 | `journalist_wife_salon` | `salon.canape` | Simone, Hélène | Hélène lâche : « Édouard dit qu'il va tout dire à minuit. Tout quoi ? » `[master_turned]` |
| 16h30 | `banker_phone_bank` | `hall.telephone` | Banquier (au téléphone) | « Retardez le contrôle des comptes jusqu'à lundi. » `[banker_ledger]` (indice) |
| 17h00 | `wife_deputy_kiosk` | `jardin.kiosque` | Hélène, député | Leur liaison `[wife_affair]` ; « Rien ne sera dit, ma chère. Rien. » `[deputy_is_chief]` |
| 17h00 | `master_butler_tea` | `bureau.bureau` | Maître, Bastide | « Ce soir, je perdrai tous mes amis, Honoré. Mais pas mon fils, j'espère. » `[master_turned]` |
| 17h15 | `singer_sax_fountain` | `jardin.fontaine` | Lucia, Toni (en italien) | « Stasera, al primo colpo. Dalla galleria. » `[singer_plan]` ; le nom de Paolo `[singer_true_identity]`. Traduction nécessaire |
| 17h30 | `master_mic_test` | `salle_de_bal.pupitre` | Maître, techniciens | Il teste le micro, puis murmure, micro coupé : « …et je nommerai chacun d'eux. » `[master_turned]` |
| 17h30 | `journalist_heir_terrace` | `terrasse.balustrade` | Simone, Julien | Ses dettes payées par Tessier ; « Si papa est souffrant, c'est moi qui lirai son hommage » `[heir_reads_signal]` |
| 18h00 | `photographer_phone` | `hall.telephone` | Photographe (au téléphone) | « La chevalière est en place. Rien ne bougera avant minuit. » `[ring_from_photographer]`, `[ring_needle]` (indice). Dès la boucle 2, s'il a vu le coup de feu, une phrase de plus : « L'Italienne, sur la galerie… Je m'en occupe. » `[photographer_phone_lucia]` |
| 18h05 | `master_valet_ring` | `chambre_maitre.coiffeuse` | Maître, Firmin | « Monsieur ne quitte jamais sa bague ? – Le ministère l'exige, Firmin. Même pour dormir. » `[ring_lock]` (indice) |
| 21h00 | `master_journalist_library` | `bibliotheque.table` | Maître, Simone | Le dossier noir, les noms, la cave, l'heure du coup d'État `[master_turned]`, `[horlogers_exist]`, `[arms_in_cellar]`, `[journalist_true_identity]`, `[dossier_handover]` |
| 21h30 | `deputy_heir_smoking_room` | `fumoir.fauteuils` | Député, Julien | « Si ton père faiblit, tu prends le micro et tu lis. Mot pour mot. » `[heir_reads_signal]` |
| 21h45 | `deputy_chauffeur_orders` | `cour.voitures` | Député, Morel | « À 23h, la ligne. Et tu gardes l'entrée. » `[phone_cut]` |
| 22h00 | `deputy_technician_disc` | `salle_de_bal.regie` | Député, Marcel | « S'il dévie d'un seul mot, tu coupes et tu passes le disque. » `[backup_disc]` |
| 23h00 | `banker_confession` | `salle_de_bal.buffet` | Banquier, détective | Seulement si on lui parle du registre et qu'il a bu : il avoue tout, en pleurant `[banker_ledger]`, `[horlogers_exist]` |

---

## 5. Les emplois du temps des personnages principaux
« Var. » = variante quand un drapeau change le programme.

### 5.1 Édouard Vasseur, le maître
| Heure | Lieu | Ce qu'il fait |
|---|---|---|
| 9h00 | `cour.perron` | Accueille les arrivants ; salue le détective à 9h10 |
| 9h20 | `salle_a_manger.table` | Petit-déjeuner |
| 10h00 | `salle_de_bal.regie` | Montre aux techniciens où mettre le micro |
| 10h30 | `bureau.bureau` | Travaille son discours, porte fermée à clé |
| 11h00 | `bureau.bureau` | Reçoit le député |
| 11h40 | `hall.accueil` | Accueille la journaliste |
| 12h00 | `salon.fauteuil_1` | Apéritif |
| 12h30 | `salle_a_manger.table` | Déjeuner |
| 14h00 | `salon.cheminee` | Café avec le général et l'aviatrice ; 14h30, accueille l'orchestre au hall, puis revient |
| 15h30 | `serre.banc` | Dispute avec Julien |
| 16h00 | `bureau.bureau` | Écrit, porte fermée |
| 17h00 | `bureau.bureau` | Thé avec Bastide |
| 17h30 | `salle_de_bal.pupitre` | Essai du micro |
| 18h00 | `chambre_maitre.coiffeuse` | S'habille avec Firmin |
| 19h30 | `salon.cheminee` | Cocktail |
| 20h00 | `salle_a_manger.table` | Dîner, en bout de table |
| 21h00 | `bibliotheque.table` | Remet le dossier noir à Simone |
| 21h25 | `fumoir.bar` | Cognac avec les messieurs |
| 22h00 | `salle_de_bal.piste` | Ouvre le bal avec Hélène |
| 22h15 | `salle_de_bal.buffet` | Reçoit les vœux |
| 23h25 | `bureau.coffre` | Monte prendre son discours dans le coffre |
| 23h40 | `hall.escalier` | Redescend ; piqûre de la bague |
| 23h50 | `salle_de_bal.pupitre` | Monte sur l'estrade |
| 0h00 | `salle_de_bal.pupitre` | Attend la fin des douze coups ; discours à 0h01 |

Var. : si le détective lui montre l'aiguille de la chevalière en privé, il accepte qu'on la déverrouille. Si on lui apporte la preuve que le photographe est un Horloger, il le nommera dans son discours.

### 5.2 Hélène Vasseur, l'épouse
| Heure | Lieu | Ce qu'elle fait |
|---|---|---|
| 9h00 | `chambre_madame.coiffeuse` | Se prépare |
| 9h20 | `salle_a_manger.table` | Petit-déjeuner |
| 10h00 | `serre.orchidees` | Visite la serre avec le diplomate (flirt mondain, fausse piste) |
| 10h45 | `salon.canape` | Plan de table avec Bastide |
| 11h40 | `hall.accueil` | Accueille la journaliste |
| 12h00 | `salon.canape` | Apéritif |
| 12h30 | `salle_a_manger.table` | Déjeuner |
| 14h00 | `salon.canape` | Café |
| 15h00 | `terrasse.balustrade` | Fume seule |
| 16h20 | `salon.canape` | Simone l'interroge |
| 17h00 | `jardin.kiosque` | Rendez-vous avec le député |
| 17h30 | `chambre_madame.coiffeuse` | Repos |
| 18h00 | `chambre_madame.coiffeuse` | S'habille avec Madeleine |
| 19h30 | `salon.canape` | Cocktail |
| 20h00 | `salle_a_manger.table` | Dîner |
| 21h00 | `salon.canape` | Café avec les dames |
| 22h00 | `salle_de_bal.piste` | Danse avec Édouard, puis avec le député à 22h30 |
| 23h00 | `salle_de_bal.buffet` | Champagne |
| 23h50 | `salle_de_bal.pupitre` | Au pied de l'estrade |

Var. : si elle apprend qu'on veut tuer son mari, elle va affronter le député dans la serre à 23h30 (`wife_killed`). Si on lui parle du coffre avec tact, elle donne le code.

### 5.3 Julien Vasseur, l'héritier
| Heure | Lieu | Ce qu'il fait |
|---|---|---|
| 9h00 | `chambre_julien.lit` | Dort |
| 10h30 | `fumoir.billard` | Billard, seul |
| 11h30 | `cour.voitures` | Bricole sa Bugatti |
| 12h40 | `salle_a_manger.table` | Déjeuner, en retard |
| 14h00 | `bibliotheque.fenetre` | Répète le « toast » à voix haute |
| 14h20 | `cour.voitures` | Sa voiture |
| 15h30 | `serre.banc` | Dispute avec son père |
| 16h00 | `chambre_julien.lit` | Boit, seul |
| 17h30 | `terrasse.balustrade` | Simone le fait parler |
| 18h00 | `chambre_julien.lit` | S'habille ; répète devant le miroir à 18h30 |
| 19h30 | `salon.fenetre` | Cocktail |
| 20h00 | `salle_a_manger.table` | Dîner, à côté de Simone |
| 21h00 | `salon.fenetre` | Café |
| 21h30 | `fumoir.fauteuils` | Le député lui rappelle sa mission |
| 22h00 | `salle_de_bal.piste` | Danse avec Simone |
| 23h00 | `salle_de_bal.buffet` | Boit |
| 23h50 | `salle_de_bal.pupitre` | Près de l'estrade, prêt à lire |

Var. : s'il apprend ce que déclenche la phrase (le télégramme, la cave, ou le récit de son père), il refuse de lire ; le député l'emmène « parler » sur la galerie à 23h40 (`heir_pushed`). Si on le protège ou s'il apprend la vérité après 23h44, il se range du côté de son père.

### 5.4 Gaston Mérindol, le député
| Heure | Lieu | Ce qu'il fait |
|---|---|---|
| 9h00 | `chambre_depute.cheminee` | Se rase |
| 9h20 | `salle_a_manger.table` | Petit-déjeuner |
| 10h00 | `fumoir.fauteuils` | Lit les journaux |
| 11h00 | `bureau.bureau` | Chez le maître |
| 11h30 | `jardin.allee` | Promenade avec le général |
| 12h00 | `salon.cheminee` | Apéritif |
| 12h30 | `salle_a_manger.table` | Déjeuner |
| 14h00 | `fumoir.fauteuils` | Avec le banquier ; reçoit le télégramme à 14h25 |
| 15h00 | `hall.telephone` | Appelle Paris (veste laissée au fumoir) |
| 15h15 | `fumoir.fauteuils` | Reprend sa veste |
| 15h30 | `salon.cheminee` | Pérore |
| 17h00 | `jardin.kiosque` | Hélène |
| 17h30 | `fumoir.bar` | Whisky |
| 18h00 | `chambre_depute.cheminee` | S'habille, brûle le télégramme à 18h15 |
| 19h30 | `salon.cheminee` | Cocktail |
| 20h00 | `salle_a_manger.table` | Dîner, à droite d'Hélène |
| 21h00 | `fumoir.bar` | Cognac |
| 21h30 | `fumoir.fauteuils` | Julien |
| 21h45 | `cour.voitures` | Ordres à Morel |
| 22h00 | `salle_de_bal.regie` | Ordres à Marcel |
| 22h30 | `salle_de_bal.piste` | Danse avec Hélène |
| 23h00 | `fumoir.bar` | Attend |
| 23h50 | `salle_de_bal.pupitre` | Au premier rang |

Var. : si le diplomate reconnaît Lucia, il le rejoint au fumoir à 22h40 et envoie Morel. Si Julien refuse de lire, galerie à 23h40. Si Hélène vient l'affronter, serre à 23h30.

### 5.5 Albert Tessier, le banquier
| Heure | Lieu | Ce qu'il fait |
|---|---|---|
| 9h00 | `chambre_banquier.table` | Compte et recompte |
| 9h20 | `salle_a_manger.table` | Petit-déjeuner |
| 10h00 | `bibliotheque.fauteuil` | Lit les cours de la Bourse |
| 11h00 | `salon.fauteuil_2` | Le docteur prend son pouls |
| 12h00 | `salon.fauteuil_2` | Apéritif (trop) |
| 12h30 | `salle_a_manger.table` | Déjeuner |
| 14h00 | `fumoir.fauteuils` | Avec le député |
| 14h45 | `chambre_banquier.table` | Range le registre dans sa serviette de cuir |
| 15h00 | `bibliotheque.fauteuil` | Somnole |
| 16h30 | `hall.telephone` | Appelle sa banque |
| 17h00 | `fumoir.billard` | Billard seul, boit |
| 18h00 | `chambre_banquier.table` | S'habille |
| 19h30 | `salon.fauteuil_2` | Cocktail |
| 20h00 | `salle_a_manger.table` | Dîner |
| 21h00 | `fumoir.bar` | Cognac |
| 21h20 | `chambre_banquier.table` | Monte prendre ses gouttes |
| 21h40 | `salle_de_bal.buffet` | Boit, seul |
| 23h50 | `salle_de_bal.pupitre` | Au fond |

Var. : si le registre a disparu, il cherche partout à 21h20, et Morel le tue à 21h30 (`banker_suicide`). Ivre au buffet à 23h, il avoue tout si on lui parle du registre.

### 5.6 Le comte Ricardi, le diplomate
| Heure | Lieu | Ce qu'il fait |
|---|---|---|
| 9h00 | `chambre_diplomate.fenetre` | Correspondance |
| 9h20 | `salle_a_manger.table` | Petit-déjeuner |
| 10h00 | `serre.orchidees` | Avec Hélène |
| 11h00 | `jardin.fontaine` | Promenade |
| 12h00 | `salon.fenetre` | Apéritif |
| 12h30 | `salle_a_manger.table` | Déjeuner |
| 14h00 | `salon.fenetre` | Café (Lucia se fige en le voyant, à 14h30) |
| 15h30 | `bibliotheque.fauteuil` | Lit |
| 16h00 | `hall.telephone` | Appelle l'ambassade en italien |
| 16h30 | `serre.orchidees` | Orchidées |
| 18h00 | `chambre_diplomate.fenetre` | S'habille |
| 19h30 | `salon.fenetre` | Cocktail |
| 20h00 | `salle_a_manger.table` | Dîner |
| 21h00 | `fumoir.bar` | Cognac |
| 22h00 | `salle_de_bal.buffet` | Bal (ne danse pas) |
| 23h50 | `salle_de_bal.pupitre` | Au deuxième rang |

Var. : s'il entend la chanson italienne à 22h30, il va voir le député au fumoir à 22h40.

### 5.7 Simone Arnal, la journaliste
| Heure | Lieu | Ce qu'elle fait |
|---|---|---|
| 11h40 | `cour.perron` | Arrive en taxi |
| 11h45 | `hall.accueil` | Accueillie par le maître et Hélène |
| 12h00 | `salon.canape` | Fait parler la marquise |
| 12h30 | `salle_a_manger.table` | Déjeuner |
| 14h00 | `salon.canape` | Café |
| 14h30 | `hall.accueil` | Observe l'arrivée de l'orchestre, prend des notes |
| 15h00 | `bibliotheque.table` | Cache ses notes dans un livre (*Les Misérables*, tome III) |
| 15h40 | `bureau.porte` | Essaie la porte du bureau, vide et fermée (le maître est à la serre) |
| 16h20 | `salon.canape` | Interroge Hélène |
| 17h00 | `jardin.allee` | Observe le kiosque de loin |
| 17h30 | `terrasse.balustrade` | Fait parler Julien |
| 18h00 | `chambre_journaliste.armoire` | S'habille |
| 19h30 | `salon.canape` | Cocktail |
| 20h00 | `salle_a_manger.table` | Dîner, à côté de Julien |
| 21h00 | `bibliotheque.table` | Reçoit le dossier noir |
| 21h25 | `chambre_journaliste.armoire` | Cache le dossier dans un carton à chapeau |
| 21h40 | `salon.canape` | Café |
| 22h00 | `salle_de_bal.piste` | Danse avec Julien |
| 23h50 | `salle_de_bal.pupitre` | Carnet à la main |

Var. : si le photographe sait qu'elle a le dossier, il l'aborde au salon à 21h50 (« J'ai des photos du député, venez ») et la tue à la chambre noire à 22h00.

### 5.8 Lucia Bellandi, la chanteuse
| Heure | Lieu | Ce qu'elle fait |
|---|---|---|
| 14h30 | `hall.accueil` | Arrive avec l'orchestre ; se fige en voyant le diplomate |
| 14h45 | `hall.horloge` | Cache le revolver dans la caisse de l'horloge |
| 15h00 | `salle_de_bal.estrade` | Répétition |
| 16h30 | `loge.miroir` | Repos |
| 17h15 | `jardin.fontaine` | Parle italien avec Toni |
| 18h00 | `cuisine.table` | Dîner des musiciens |
| 19h30 | `salon.gramophone` | Chante avec le trio pour le cocktail |
| 20h00 | `loge.miroir` | Se prépare |
| 22h00 | `salle_de_bal.estrade` | Premier tour de chant |
| 23h00 | `salle_de_bal.estrade` | Deuxième tour |
| 23h15 | `jardin.fontaine` | Pause cigarette (passe par le hall) |
| 23h30 | `salle_de_bal.estrade` | Dernier tour |
| 23h45 | `loge.miroir` | Quitte la scène |
| 23h48 | `hall.horloge` | Reprend le revolver |
| 23h52 | `salle_de_bal.galerie_coin` | Attend dans l'ombre |
| 0h00 | `salle_de_bal.galerie_balustrade` | Tire au premier coup |

Var. :
- **Convaincue** (on lui a montré le brouillon du vrai discours) : elle ne prend pas le revolver et reste au pied de l'estrade, près de Simone.
- **Convaincue et informée sur le photographe** (son épingle en sablier et l'aiguille) : elle prend le revolver et tire sur le photographe à 0h00 (fin « Œil pour œil »).
- **Convaincue et informée sur le diplomate** (le télégramme signé R. ou le registre) : elle tire sur le diplomate.
- **Revolver disparu** : elle le cherche à 23h48, puis monte à la galerie sans arme.
- **Enfermée dans la loge** : elle y reste.

### 5.9 Honoré Bastide, le majordome
| Heure | Lieu | Ce qu'il fait |
|---|---|---|
| 9h00 | `cour.perron` | Accueil |
| 9h20 | `salle_a_manger.desserte` | Sert le petit-déjeuner |
| 10h00 | `hall.horloge` | Remonte l'horloge |
| 10h15 | `office.table` | Argenterie |
| 10h45 | `salon.canape` | Plan de table avec Madame |
| 11h40 | `hall.accueil` | Accueil de la journaliste |
| 12h30 | `salle_a_manger.desserte` | Service du déjeuner |
| 14h00 | `office.table` | |
| 14h20 | `cour.grille` | Reçoit le télégramme, le porte au fumoir à 14h25 |
| 14h30 | `hall.accueil` | Accueille l'orchestre, puis retourne à l'office à 14h40 |
| 15h00 | `cave.vins` | Descend sa caisse de bordeaux (fausse piste) |
| 15h20 | `office.table` | |
| 17h00 | `bureau.bureau` | Thé du maître |
| 17h20 | `office.table` | |
| 18h00 | `couloir_etage.milieu` | Vérifie les chambres |
| 19h30 | `salon.cheminee` | Cocktail |
| 20h00 | `salle_a_manger.desserte` | Dîner |
| 21h00 | `office.table` | |
| 22h00 | `salle_de_bal.buffet` | Bal |
| 23h50 | `salle_de_bal.pupitre` | Près de la porte |

Var. : retenu à 10h00, il remonte l'horloge à 23h15 (`clock_winding_late`) et en meurt.

### 5.10 Victor Lanier, le photographe
Base (boucle 1, et ce qui ne change pas ensuite) :

| Heure | Lieu | Ce qu'il fait |
|---|---|---|
| 8h30 | `chambre_noire.cuves` | Arrivé tôt, installe sa chambre noire |
| 9h05 | `cour.perron` | Accueille le détective |
| 9h20 | `salle_a_manger.desserte` | Photographie le petit-déjeuner |
| 10h00 | `salle_de_bal.regie` | Photographie l'installation |
| 10h45 | `jardin.allee` | Prend le détective à part |
| 11h00 | `chambre_noire.etabli` | Travaille (porte fermée à clé) |
| 12h30 | `salle_a_manger.desserte` | Photos du déjeuner |
| 14h10 | `fumoir.fauteuils` | Passe dire « Tout est en place » au député (cinq secondes) |
| 14h30 | `hall.accueil` | Photographie l'orchestre |
| 15h00 | `jardin.allee` | Photo de groupe dans le parc |
| 16h00 | `chambre_noire.cuves` | Développe |
| 18h00 | `hall.telephone` | Appelle « Paris » |
| 18h10 | `chambre_photographe.valise` | S'habille |
| 19h30 | `salon.cheminee` | Photos du cocktail |
| 20h00 | `salle_a_manger.desserte` | Photos du dîner |
| 21h00 | `chambre_noire.etabli` | Travaille |
| 22h00 | `salle_de_bal.piste` | Photos du bal |
| 23h45 | `salle_de_bal.pupitre` | Se place pour la photo du discours |
| 0h00 | `salle_de_bal.pupitre` | Flash au premier coup |

Ses variantes sont au §7.

---

## 6. Les figurants
| Qui | Programme |
|---|---|
| **Morel** (chauffeur du député) | 9h `garage.etabli` · 12h et 18h `cuisine.table` (repas du personnel) · 14h `cour.voitures` · 21h45 ordres du député · 23h00 coupe la ligne au `cour.poteau` · 23h50 garde le `hall.entree`. Var. : 21h30 banquier, 23h20 Lucia, 23h35 Hélène ; quand le photographe se sait découvert : rondes avec lui |
| **Marcel** (technicien, Horloger) | 10h installe à la `salle_de_bal.regie` · 12h `cuisine.table` · 13h ligne spéciale au `cour.poteau` · 14h–23h15 régie (dîner à 18h) · 23h15 fume à la `cour.camionnette` · 23h30 régie · 0h01 coupe le micro et passe le disque |
| **Jeannot** (technicien, honnête) | Comme Marcel, mais mange à la `cuisine.table` de 23h15 à 23h30 · 0h01 rebranche le micro si le disque a été échangé |
| **Dr Aubert** | 10h45 arrive · 11h pouls du banquier · 12h30 déjeuner · 14h salon · 16h sieste (`chambre_docteur.fauteuil`) · 19h30 cocktail · 20h dîner · 22h bal (assis) · 23h30 repart en taxi. Var. : reste si on le lui demande, et reconnaît la digitaline à 0h03 |
| **Toni** (saxophone) | Avec l'orchestre ; 17h15 `jardin.fontaine` avec Lucia |
| **Lulu** (piano) | Avec l'orchestre. Var. : si la cave est ouverte à 20h30, il s'y glisse, boit, et se trompe de chanson à 22h30 |
| **Max, Dédé, Sam** (orchestre) | 14h30 arrivée · 15h–16h30 répétition · 18h cuisine · 19h30 trio au salon (Max, Lulu, Toni) · 22h–23h45 bal (pause 23h15–23h30) |
| **Gégène** (taxi) | Boucle 1 : amène le détective à 9h00 · 11h40 amène Simone · 23h30 vient chercher le docteur à la `cour.grille` |
| **Firmin** (valet du maître) | 9h–18h `chambre_maitre` et `office` · 18h00 habille le maître |
| **Mme Germaine, Paulette** (cuisine) | Toute la journée à la `cuisine` ; repas du personnel à 12h et 18h |
| **Suzanne, Madeleine** (femmes de chambre) | Font les chambres de 10h à 12h et de 18h à 19h30. Suzanne découvre le banquier à 21h45 (variante) |
| **Raymond, Lucien** (valets de pied) | Service des repas et du buffet du bal |
| **Auguste** (jardinier) | Parc et serre de 9h à 17h |
| **Invités secondaires** (marquise, aviatrice, général, notaire) | Arrivent à 11h30, suivent les repas, le café au salon, le bal. La marquise raconte les ragots sur Lucia ; le notaire, le nouveau testament (fausse piste) ; le général, ses sympathies pour les ligues (fausse piste) |

---

## 7. Le photographe, boucle après boucle
Rappel (`docs/mystere.md` §5) : il revit la soirée et le cache. Chaque boucle, il refait le programme de base (§5.10), avec les mêmes répliques, sauf là où il doit préparer un coup. Ce qu'il sait, il l'a vu ou on le lui a dit.

| Quand | Ce qui change dans son programme | L'erreur qu'on peut repérer |
|---|---|---|
| **Boucle 1** | Le programme de base. Au jardin à 10h45, il explique la mission à demi-mot : protéger le maître jusqu'à la fin de l'émission, la montre « de liaison » (« j'ai la jumelle de la tienne »), la chevalière remise hier, à ne pas toucher. | — |
| **Dès la boucle 2** | 9h05 : il attend le détective à la grille, en avance. Même accueil, mêmes mots, puis : « Ta montre retarde. Prête-la-moi, je la règle sur la mienne. » Elle ne retarde pas. | Il est en avance, il veut ta montre `[photographer_wants_watch]` |
| **Dès la boucle 2, s'il a vu le coup de feu** | 18h00, au téléphone : une phrase de plus, « L'Italienne, sur la galerie… Je m'en occupe. Ne me demandez pas comment je le sais. » | `[photographer_phone_lucia]` |
| **Dès la boucle 2** | 16h00 : au lieu de développer, il brûle ses papiers (et le croquis de l'aiguille, s'il est encore à la chambre noire) dans le fourneau de la cuisine. Un coin échappe au feu. | `[photographer_burning]`, `[burnt_papers]` |
| **Quand tu lui redis une chose apprise dans une autre boucle** | Il fait mine de l'apprendre, avec les mêmes mots que la première fois. Parfois, il finit ta phrase avant toi, puis se rattrape. | `[photographer_slip]` |
| **Quand il se sait découvert** (`docs/mystere.md` §5.6) | Il ne joue plus la comédie. 21h50 au salon : il te propose un marché (fin « Le Pacte ») ; si tu refuses : « Alors viens à la chambre noire à 22h15, j'ai une photo à te montrer. » Il t'y attend jusqu'à 22h30 (`watch_trap`). Avec Morel, il fait des rondes de 21h à 23h40 : 21h `couloir_service` · 21h30 `cave.escalier_office` · 22h15 `hall.palier` · 22h45 `bibliotheque` · 23h15 `hall.horloge`. S'il te croise seul, il te prend ta montre. | — |


**Ce que tu lui as dit** (souvenirs spéciaux « Dit à Victor »). Tu peux le lui redire dans une boucle suivante : il fait mine de l'apprendre.

| Si tu lui as dit… | … alors, à chaque boucle suivante |
|---|---|
| que Simone a le dossier | il la tue à 22h00 (`journalist_lured`) |
| qu'il existe un disque de secours | il le déplace à la chambre noire à 21h10, pour le protéger |
| où est le passage de la bibliothèque | il s'en sert pour ses rondes |
| que la chanteuse va tirer | il prend le revolver lui-même à 23h03, en collègue modèle : ça ne lui coûte rien, son aiguille fera le travail |
| **un mensonge** (« le dossier est caché à la cave ») | il va le chercher à la cave à 22h00, au lieu de tuer Simone. Il voit qu'il n'y a rien : dans les boucles suivantes, le mensonge ne marche plus |

---

## 8. Minuit, seconde par seconde
| Moment | Si rien n'a changé (boucle 1) | Tir empêché, poison actif | Tir et poison empêchés, disque en place | Tout empêché (vraie fin) |
|---|---|---|---|---|
| 23h59 | Le maître tapote le micro | idem | idem | idem |
| 0h00 | 1er coup, flash du photographe, coup de feu depuis la galerie. Le maître tombe. Panique. | 1er coup, flash, pas de tir. Le maître attend la fin des douze coups. | idem | idem |
| 0h00 + 20 s | La montre se déclenche : retour à 9h00 | — | — | — |
| 0h01 | — | « Mes amis, ce soir je devais prononcer une phrase. Je ne la prononcerai pas. » Marcel coupe le micro, le disque diffuse le signal. | idem | Marcel coupe le micro… et la radio diffuse du jazz. Jeannot rebranche le micro du maître. |
| 0h02 | — | Il commence à nommer les Horlogers présents. | idem | idem, **en direct dans toute la France** |
| 0h03 | — | Il s'effondre. Si le docteur est là : « Digitaline ! » 20 s plus tard, la montre se déclenche. | Il continue. Le député tente de sortir, Morel garde l'entrée. | Il nomme aussi le photographe, si on lui en a donné la preuve. |
| 0h12 | — | — | « Les preuves sont entre les mains de la presse. » | idem |
| 0h15 | — | — | Journée définitive (voir §9) | Journée définitive (voir §9) |

---

## 9. À 0h15 : quelle fin ?
La journée devient définitive quand le porteur de la chevalière est vivant à 0h15, ou quand le lien a été rompu avant (`docs/mystere.md` §4.1). La fin se choisit dans cet ordre :

| Ordre | Si… | Fin |
|---|---|---|
| 1 | Boucle 1, le détective n'est jamais descendu du taxi | **Le Taxi** |
| 2 | Les explosifs de la cave ont sauté | **Le Massacre** |
| 3 | Le détective a donné sa montre au photographe contre son marché | **Le Pacte** |
| 4 | Le détective a quitté le domaine avant minuit | **La Fuite** (variante heureuse s'il est parti avec Simone et le dossier) |
| 5 | Le maître est mort sans la chevalière (déverrouillée par toi, ou par le photographe avec ta montre) | **Minuit pile** |
| 6 | Le détective est mort sans sa montre sur lui, le maître est vivant | **Le Sacrifice** |
| 7 | Le photographe est mort (tué par toi ou par Lucia), le maître est vivant | **Œil pour œil** |
| 8 | Le maître est vivant, le disque a diffusé le signal | **Le Coupable** |
| 9 | Le maître est vivant et a parlé en direct | **La Voix de la France** (l'épilogue change si Simone, Julien ou d'autres sont morts, ou si le photographe n'a pas été nommé) |
