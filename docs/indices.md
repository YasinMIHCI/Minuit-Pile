# Graphe des indices (étape 5.4)

Version 1.0, 11 décembre 2026. Construit sur `docs/mystere.md`, `docs/personnages.md` et `docs/chronologie.md`.
Tout est une **[Proposition]** de Claude, à valider.

---

## 1. Les règles du graphe
1. **Chaque information cruciale s'apprend par au moins deux chemins**, si possible trois, de natures différentes : écouter une conversation, lire un document, fouiller un lieu, observer un événement, faire parler quelqu'un (« Parler de… »).
2. **Aucun chemin unique** : si le joueur rate une conversation, un objet ou une personne prend le relais.
3. **Pas de cercle bloquant** : on ne doit jamais avoir besoin de A pour apprendre B et de B pour apprendre A.
4. Les identifiants ci-dessous (`revolver_in_clock`…) deviendront les souvenirs de `data/memories/`. Ils sont déjà cités dans `docs/chronologie.md`.
5. **Une rumeur n'est pas une réponse** (retour du premier playtest, 24 décembre 2026) : une phrase vague (« il va tout dire ») ouvre une question, elle n'apprend jamais la réponse complète. La réponse vient d'une **preuve** (document, objet, scène où tout est dit) ou d'un **recoupement** : assez de rumeurs qui vont dans le même sens (`Deduction`, §3 bis).
6. **Les objets clés** (le registre, le télégramme, le brouillon du discours, le disque…) vont dans la poche de 5 objets. Les montrer à quelqu'un fait partie des solutions.

---

## 2. Les objets et documents à trouver
| Objet | Où, quand | Ce qu'il apprend |
|---|---|---|
| **Le revolver de Lucia** | Caisse de la grande horloge du hall, de 14h45 à 23h48 | `revolver_in_clock` |
| **Le télégramme** | Poche de la veste du député, au fumoir, de 15h00 à 15h15 ; un morceau à demi brûlé dans la cheminée de sa chambre après 18h15 | `horlogers_exist`, `diplomat_arms` (signé « R. »), `arms_in_cellar` (indice) |
| **Le registre des versements** | Serviette de cuir du banquier, dans sa chambre, après 14h45 | `banker_ledger`, `horlogers_exist`, `diplomat_arms`, `photographer_is_horloger` (une ligne « Section Agence – V. L. ») |
| **Le dossier noir** | Coffre du bureau jusqu'à 21h ; carton à chapeau de Simone après 21h25 | `horlogers_exist`, `deputy_is_chief`, `arms_in_cellar`, `master_turned`, `signal_phrase` (le sens de la phrase), copie du discours |
| **Le brouillon du vrai discours** | Coffre du bureau (code 1206), jusqu'à 23h30 | `master_turned`, preuve pour convaincre Lucia |
| **Le texte du « toast »** | Poche de Julien ; sur sa table de nuit de 18h à 18h30 | `signal_phrase` (le texte) |
| **La notice technique de l'Agence** | Valise du photographe, dans sa chambre (sauf de 18h10 à 19h30, quand il s'habille). Dans la tranche verticale : à la chambre noire | `ring_lock`, `ring_unlock_method`, `ring_needle` (annotation « aiguille armée – 23h40 »). Elle parle aussi du « protocole de repli » (couche 3 : l'Agence savait) |
| **L'établi de la chambre noire** | Chambre noire (fermée à clé ; le photographe y est à 11h, 16h, 21h) : croquis de la chevalière avec l'aiguille, outils d'horloger, flacon vide de digitaline. Dès la boucle 2, le photographe brûle le croquis à 16h00 (tranche : 19h30) : il faut le prendre avant, ou montrer la notice | `ring_needle`, `poison_digitalis` |
| **L'épingle en sablier** | Valise du photographe ; revers du député et du banquier ; casquette de Morel | `photographer_is_horloger`, `horlogers_exist` (reconnaître le signe) |
| **Le disque de secours** | Mallette de Marcel, à la régie (« Allocution – secours ») | `backup_disc` |
| **Les caisses « pièces de TSF »** | Cave (fermée ; ouverte de 15h00 à 15h20, ou clé de l'office) | `arms_in_cellar` |
| **Les détonateurs** | Caisse à outils de Morel, établi du garage | `cellar_detonators` (fin « Le Massacre ») |
| **Le disque « Lucia Bellandi canta »** | Meuble à disques du salon, avec sa photo sur la pochette | `singer_true_identity` |
| **La photo de Paolo** | Loge des artistes, glissée dans le miroir de Lucia | `singer_true_identity` |
| **Les notes de Simone** | Bibliothèque, dans *Les Misérables*, tome III, après 15h | `journalist_true_identity`, `horlogers_exist` (indice) |
| **La carte de presse de Simone** | Sa chambre, poche de son manteau | `journalist_true_identity` |
| **L'agenda du maître** | Tiroir du bureau : « 12 juin » entouré à chaque année | `safe_code` (à déduire) |
| **Le vieux plan des Aubiers (1858)** | Bibliothèque, grand registre relié ouvert sur la table | `passage_library_study`, `passage_cellar_office` |
| **La sacoche du docteur** | Sa chambre : digitaline pour le cœur du banquier | Fausse piste (voir §6) |
| **La liste de Victor** | Chambre noire, placard, dès la boucle 2, après 11h08 : ses photos de la journée, racontées au passé | `photographer_list` |
| **La consigne de Morel** | Garage, tiroir de l'établi | `phone_cut` |
| **Le carnet de la cuisinière** | Office, tiroir du vaisselier | `keys_board` |
| **Le brouillon du discours du lendemain** | Chambre du député, secrétaire | `clock_talk` (rumeur) |
| **La lettre jamais envoyée** | Bureau, tiroir | `master_will_talk` (rumeur) |
| **La lettre italienne** | Chambre du diplomate, secrétaire | `diplomat_arms` |
| **La lettre de la banque**, **l'ordonnance** | Chambre du banquier, commode et table de nuit | `banker_delays_audit`, `doctor_digitalis` |
| **Le calepin du docteur** | Sa chambre, secrétaire | `digitalis_danger` |
| **Le mot de Julien**, **les lettres d'Hélène**, **la photo de mariage** | Chambres de Julien, de Madame, du maître | `heir_reads_signal`, `wife_affair`, `married_june_12` |
| **Des clés de rechange** | Celle du bureau dans la coiffeuse de Madame, celle de la chambre noire dans l'armoire du débarras | Un autre chemin vers deux pièces fermées |
| **Sans souvenir, mais ils orientent** | Registre du téléphone et plan de table (hall), bon de livraison (office), carte du port (bibliothèque), billet de train (loge), coupure de presse et factures (bureau) | Des heures et des lieux à recouper |
| **La première page du carnet** | Dans le carnet du détective dès le début | `ring_from_photographer` |

---

## 3. Les informations cruciales et leurs chemins

### Couche 1 : le coup de feu
| Id | Information | Chemins (au moins deux) |
|---|---|---|
| `revolver_in_clock` | Un revolver est caché dans la caisse de l'horloge du hall | 1. Voir Lucia le cacher à 14h45 · 2. Fouiller la caisse de l'horloge après 14h45 · 3. Voir Lucia le reprendre à 23h48 · 4. Variante : le majordome le trouve à 23h15 |
| `singer_plan` | Lucia tirera depuis la galerie au premier coup de minuit | 1. Être dans la salle de bal à 0h00 : le tir vient d'en haut · 2. Conversation italienne de 17h15, traduite · 3. Voir Lucia monter à la galerie à 23h52 · 4. Toni, si on lui parle du revolver |
| `singer_true_identity` | « Lucie Belle » est Lucia Bellandi, exilée, sœur de Paolo assassiné le 9 juin | 1. Le disque du salon (photo sur la pochette) · 2. La photo de Paolo dans la loge · 3. Conversation de 17h15, traduite · 4. Simone, si on lui parle de Lucia |
| `singer_believes_signal` | Lucia croit que le maître va donner le signal | 1. Lucia elle-même, si on lui parle du revolver ou de son frère · 2. Toni · 3. Conversation de 17h15, traduite |
| `italian_translation` | Comprendre l'italien des conversations | 1. Simone · 2. Bastide (un peu) · 3. Lucia, une fois en confiance (pour le téléphone du diplomate) |
| `master_turned` | Le maître va dénoncer le complot | 1. Bibliothèque, 21h00 · 2. Le brouillon du discours · 3. Le dossier noir · 4. Le maître, si on lui parle de Bellandi · 5. Le début du discours, à minuit · 6. Recoupement : `master_will_talk` + `master_mic_test` + `horlogers_exist` |
| `true_speech_draft` | Le brouillon du vrai discours (preuve à montrer) | 1. Le coffre du bureau · 2. La copie dans le dossier noir (après 21h) · 3. Le maître lui-même le montre, s'il te fait confiance |
| `safe_code` | Le code du coffre : 1206 | 1. Hélène, si on lui parle du coffre · 2. Regarder le maître l'ouvrir à 23h30, par le passage secret · 3. L'agenda (« 12 juin ») et Bastide (« Monsieur n'oublie jamais le 12 juin, son premier mariage ») |

### Couche 2 : le poison
| Id | Information | Chemins |
|---|---|---|
| `master_died_without_bullet` | Il est mort sans balle | 1. Voir l'effondrement de 0h03 · 2. Le docteur, s'il est resté : « Aucune blessure » |
| `poison_digitalis` | Il a été empoisonné à la digitaline | Recoupement de trois indices parmi : `digitalis_danger` (le docteur) · `digitalis_flask` (le flacon vide de la chambre noire) · `ring_needle` · `master_died_without_bullet` |
| `ring_needle` | La chevalière cache une aiguille qui pique à 23h40 | 1. Le croquis de la chambre noire · 2. L'annotation de la notice technique · 3. Examiner la main du maître après 0h03 (une piqûre au doigt de la bague) · 4. Entendre « cette bague me pique » à 23h40, puis l'examiner · 5. Examiner la chevalière déverrouillée |
| `ring_from_photographer` | C'est le détective qui a remis la chevalière, confiée par le photographe | 1. La première page du carnet · 2. Le maître à 9h10 · 3. Le photographe à 10h45 (boucle 1) |
| `ring_lock` | La chevalière est verrouillée : l'arracher relance la boucle | 1. Le photographe, à votre rencontre (« N'y touche pas ») · 2. La notice technique · 3. Firmin à 18h05 (indice) et l'expérience : essayer de l'enlever relance la boucle |
| `ring_unlock_method` | Comment la déverrouiller avec la montre | 1. La notice technique · 2. Le photographe, dès la boucle 2, si on lui en parle (il espère qu'on lui prête la montre pour le faire) · 3. Le maître, s'il te fait confiance (« Vos gens m'ont montré : deux pressions sur le poussoir, tout près de la bague ») |

### Couche 3 : le complot et le traître
| Id | Information | Chemins |
|---|---|---|
| `horlogers_exist` | Les Horlogers existent et frappent cette nuit | 1. Fumoir, 14h00 · 2. Les caisses de la cave · 3. Le télégramme · 4. Le registre · 5. Bibliothèque, 21h00 · 6. Confession du banquier, 23h00 · 7. Les notes de Simone |
| `deputy_is_chief` | Le député dirige l'opération | 1. Le télégramme · 2. Confession du banquier, 23h00 · 3. Recoupement de quatre indices parmi : `clock_talk`, `agreed_text`, `deputy_promises`, `phone_cut`, `backup_disc`, `heir_reads_signal` |
| `arms_in_cellar` | La cave est pleine d'armes et d'explosifs | 1. Ouvrir les caisses de la cave · 2. Bibliothèque, 21h00 · 3. Le télégramme (« livraison ») et Bastide (« les caisses de Monsieur, arrivées jeudi ») |
| `signal_phrase` | La phrase-signal, et qu'elle déclenche le coup d'État | Le texte : 1. Julien à 14h00 · 2. Julien devant son miroir à 18h30 · 3. Le texte du toast. Le sens : 1. Le dossier noir · 2. Confession du banquier · 3. Régie, 22h00 · 4. Le maître, s'il te fait confiance |
| `heir_reads_signal` | Julien lira le texte si son père tombe | 1. Terrasse, 17h30 · 2. Fumoir, 21h30 · 3. Julien lui-même (indice : la serre, `master_warns_son`) |
| `backup_disc` | Un disque de secours diffusera le signal si le maître dévie | 1. Régie, 22h00 · 2. L'entendre à la radio à 0h02 (indices : la mallette de Marcel, ou Jeannot qui bavarde, `backup_disc_case`) · 4. Le maître, s'il te fait confiance (« Le disque du printemps ? Je le croyais détruit ! ») |
| `regie_empty_window` | La régie est vide de 23h15 à 23h30 | 1. Être là à 23h15 · 2. Jeannot (« je mange à 23h15, Marcel fume ») · 3. Voir Marcel fumer dans la cour |
| `photographer_is_horloger` | Le photographe est un Horloger | 1. Fumoir, 14h10 (« Tout est en place ») · 2. L'épingle en sablier dans sa valise · 3. La ligne « Section Agence – V. L. » du registre · 4. Le voir faire ses rondes avec Morel (quand il se sait découvert) |
| `photographer_remembers` | Le photographe revit la journée, en secret | Il ne le dit jamais : le détective comprend quand il a repéré **deux** de ses erreurs (`docs/mystere.md` §5.4) : 1. Il finit ta phrase quand tu lui redis une chose `[photographer_slip]` · 2. Au téléphone, il parle de l'Italienne sur la galerie `[photographer_phone_lucia]` · 3. Simone meurt alors que tu ne lui as rien dit dans cette boucle `[photographer_knew_dossier]` · 4. Il brûle des papiers à la cuisine au lieu de prendre ses photos `[photographer_burning]`. Indices en plus, qui ne suffisent pas seuls : il t'attend à la grille ; il veut régler ta montre `[photographer_wants_watch]` |
| `journalist_true_identity` | Simone est une vraie journaliste de *L'Éveil*, alliée | 1. Ses notes dans *Les Misérables* · 2. Sa carte de presse · 3. Bibliothèque, 21h00 |
| `dossier_handover` | Le maître lui confie le dossier noir à 21h | 1. Voir la scène à 21h00 · 2. Simone, si elle a confiance · 3. Le maître, s'il a confiance · 4. Trouver le dossier dans le carton à chapeau |
| `diplomat_arms` | Le diplomate fournit les armes et a fait tuer Paolo | 1. Le télégramme signé « R. » · 2. Le téléphone de 16h00, traduit · 3. Le registre · 4. Lucia, en confiance |
| `wife_affair` | Hélène et le député sont amants | 1. Kiosque, 17h00 · 2. Madeleine, la femme de chambre · 3. Simone |
| `phone_cut` | La ligne vers Paris sera coupée à 23h | 1. Cour, 21h45 · 2. Voir Morel au poteau à 23h · 3. Essayer le téléphone après 23h |
| `banker_ledger` | Le banquier garde le registre des Horlogers | 1. Fumoir, 14h00 · 2. Le registre, dans sa serviette (indice : son téléphone de 16h30, `banker_delays_audit`) |

### 3 bis. Les rumeurs
Elles posent une question. Le carnet les montre avec un « ? » tant que la réponse n'est pas connue.
| Id | Ce qu'on entend | Où | Mène à |
|---|---|---|---|
| `master_will_talk` | « Il va tout dire à minuit », « je perdrai tous mes amis » | Hélène · salon, 16h20 · bureau, 11h00 · thé, 17h00 | `master_turned` |
| `agreed_text` | Le « texte convenu », mot pour mot | Petit-déjeuner · bureau, 11h00 | `signal_phrase`, `deputy_is_chief` |
| `clock_talk` | « Les horloges seront à l'heure », « les montres qui retardent » | Bureau, 10h · téléphone du député, 15h00 | `horlogers_exist`, `deputy_is_chief` |
| `banker_delays_audit` | « Retardez le contrôle des comptes » | Téléphone du banquier, 16h30 | `banker_ledger` |
| `digitalis_danger` | À forte dose, la digitaline arrête le cœur sans trace | Le docteur · conversation de 11h00 | `poison_digitalis` |
| `digitalis_flask` | Un flacon vide, dans la chambre noire de Victor | Chambre noire | `poison_digitalis` |
| `deputy_promises` | « Rien ne sera dit. Demain, la France sera à nous » | Kiosque, 17h00 | `deputy_is_chief` |
| `master_warns_son` | « S'ils te tendent un papier, ne le lis pas » | Serre, 15h30 | `heir_reads_signal` |

### Pour se déplacer
| Id | Information | Chemins |
|---|---|---|
| `passage_library_study` | Le passage secret bibliothèque ↔ bureau | 1. Bastide, quand on lui parle du maître (« c'est par là qu'il monte à son bureau, quand il ne veut croiser personne ») · 2. Le vieux plan des Aubiers · 3. Julien (« on y jouait, enfants ») |
| `passage_cellar_office` | Le passage secret cave ↔ office | 1. Suivre Bastide à 15h00 (il l'emprunte avec sa caisse) · 2. Le vieux plan des Aubiers |
| `keys_board` | Les clés de la cave et de la loge sont au tableau de l'office | 1. Voir Bastide s'en servir · 2. Mme Germaine (« tout est au tableau, chez M. Bastide ») |

---

## 4. Le graphe
Une flèche veut dire « aide à découvrir ». Les couleurs suivent les couches.

```mermaid
flowchart LR
  subgraph C1[Couche 1 : le coup de feu]
    revolver[revolver_in_clock]
    plan[singer_plan]
    ident[singer_true_identity]
    believes[singer_believes_signal]
    turned[master_turned]
    draft[true_speech_draft]
    code[safe_code]
  end
  subgraph C2[Couche 2 : le poison]
    nobullet[master_died_without_bullet]
    digit[poison_digitalis]
    needle[ring_needle]
    gift[ring_from_photographer]
    lock[ring_lock]
    unlock[ring_unlock_method]
  end
  subgraph C3[Couche 3 : le complot et le traître]
    horl[horlogers_exist]
    chief[deputy_is_chief]
    cellar[arms_in_cellar]
    phrase[signal_phrase]
    disc[backup_disc]
    window[regie_empty_window]
    traitor[photographer_is_horloger]
    dossier[dossier_handover]
  end
  revolver --> plan
  plan --> ident --> believes
  believes --> turned
  code --> draft --> turned
  plan -->|tir empêché| nobullet
  nobullet --> digit --> needle
  gift --> needle
  needle --> lock --> unlock
  needle --> traitor
  horl --> chief --> phrase --> disc --> window
  turned --> dossier --> horl
  dossier --> cellar
  traitor --> horl
```

---

## 5. Ce qu'il faut pour chaque fin

### La vraie fin : « La Voix de la France »
Tout dans la même boucle :

| # | À faire | Il faut savoir | Quand, où |
|---|---|---|---|
| 1 | **Désarmer l'aiguille.** Montrer au maître la preuve de l'aiguille (croquis ou notice), en privé. Il accepte : déverrouiller la chevalière avec la montre, l'examiner, la désarmer, la remettre et la reverrouiller. | `ring_needle`, `ring_lock`, `ring_unlock_method` | Le maître est seul au bureau de 16h00 à 17h00 et à 23h25. Avant 23h40. |
| 2 | **Empêcher le tir.** Montrer à Lucia le brouillon du vrai discours (le mieux), ou lui prendre son revolver, ou l'enfermer dans sa loge. | `singer_plan`, `singer_believes_signal`, `true_speech_draft` (ou `revolver_in_clock`, ou `keys_board`) | Lucia est seule à la loge de 16h30 à 17h15 et de 20h à 22h, au jardin à 23h15. Avant 23h45. |
| 3 | **Neutraliser le disque.** L'échanger contre un disque de jazz du gramophone du salon, ou convaincre Jeannot de le retirer. | `backup_disc`, `regie_empty_window` (ou `signal_phrase` pour convaincre Jeannot) | Régie vide de 23h15 à 23h30. |
| 4 | **Garder Simone en vie.** Ne pas avoir dit au photographe qu'elle a le dossier, ou lui avoir menti, ou la retenir loin de la chambre noire à 21h50. | `dossier_handover` | Avant 22h00. |
| 5 | **Garder ta montre.** Ne jamais la prêter au photographe (même « pour la régler »), ne pas retirer la chevalière, ne pas quitter le domaine. Une fois qu'il se sait découvert : ne pas aller seul à la chambre noire, éviter ses rondes, refuser son marché. | `photographer_is_horloger` | Toute la soirée. |
| 6 | **Faire nommer le photographe.** Donner au maître une preuve (l'épingle en sablier ou le registre). | `photographer_is_horloger` | Avant 23h50. |

Si l'étape 4 ou 6 manque, c'est quand même « La Voix de la France », avec un épilogue plus sombre.

### Les autres fins
| Fin | Il faut savoir | Il faut faire |
|---|---|---|
| **Le Coupable** | Comme la vraie fin, sauf le disque | Étapes 1, 2, 5 (et 6 pour l'arrestation) |
| **Œil pour œil** | `ring_needle`, `photographer_is_horloger` ; pour Lucia : `singer_true_identity` | Étapes 1 et 2, puis tuer le photographe : avec le revolver de Lucia, ou en montrant à Lucia les preuves contre lui (elle tire sur lui) |
| **Minuit pile** | `ring_unlock_method` | Déverrouiller et retirer toi-même la chevalière avant la mort du maître, ou prêter ta montre au photographe, ou te la faire prendre |
| **Le Pacte** | Rien (il le propose quand il se sait découvert) | Accepter son marché à 21h50 |
| **La Fuite** | `dossier_handover` | Quitter le domaine avec Simone et le dossier, par le taxi de 23h30 ou la Bugatti de Julien |
| **Le Massacre** | `arms_in_cellar`, `cellar_detonators`, `ring_unlock_method` | Détacher la chevalière, régler les détonateurs, cave ouverte, avant minuit |
| **Le Sacrifice** | `ring_needle`, `singer_plan` | Désarmer l'aiguille, confier ta montre (à Simone ou au maître), te placer devant le maître à 0h00 |
| **Le Taxi** | Rien | Boucle 1 : refuser de descendre du taxi |

---

## 6. Les fausses pistes, et comment elles se dissipent
| Fausse piste | Ce qui la rend crédible | Ce qui la dissipe |
|---|---|---|
| Julien veut tuer son père pour l'héritage | Ses dettes, la dispute de la serre, il sera près du pupitre | Ses dettes sont payées (registre) ; il aime son père (serre) ; il n'a pas d'arme |
| Hélène, épouse délaissée et infidèle | Chambre à part, liaison avec le député | Elle n'a rien contre son mari ; elle le défend si elle apprend le danger |
| Le banquier empoisonneur | Il a de la digitaline ! | Son flacon est plein (sacoche du docteur) ; le poison vient de la chambre noire |
| Le docteur empoisonneur | Sa sacoche contient de la digitaline | Il repart à 23h30 ; il reconnaît lui-même le poison s'il reste |
| Bastide et la cave | Il descend des caisses en cachette et ment | Ce sont des bouteilles qu'il vend à l'aubergiste ; ses caisses sont légères |
| Le nouveau testament (notaire) | Le maître a changé son testament la semaine dernière | Il lègue une part à ses ouvriers, rien de suspect |
| Le général des ligues | Il dit du bien des ligues à table | Il n'est pas Horloger, il n'a pas l'épingle |
| Lucia, ancienne maîtresse jalouse | Les ragots de la marquise | Elle tire, mais pour la politique, pas par jalousie |
| Simone, la menteuse | Faux nom, fausse revue, fouille partout | Ses notes et sa carte de presse : c'est une alliée |

---

## 7. Vérification
Chaque information cruciale a au moins deux chemins :

| Information | Chemins | | Information | Chemins |
|---|---|---|---|---|
| `revolver_in_clock` | 4 | | `horlogers_exist` | 7 |
| `singer_plan` | 4 | | `deputy_is_chief` | 6 |
| `singer_true_identity` | 4 | | `arms_in_cellar` | 3 |
| `singer_believes_signal` | 3 | | `signal_phrase` | 3 + 4 |
| `italian_translation` | 3 | | `heir_reads_signal` | 3 |
| `master_turned` | 7 | | `backup_disc` | 4 |
| `true_speech_draft` | 3 | | `regie_empty_window` | 3 |
| `safe_code` | 3 | | `photographer_is_horloger` | 4 |
| `master_died_without_bullet` | 2 | | `journalist_true_identity` | 3 |
| `poison_digitalis` | 3 | | `dossier_handover` | 4 |
| `ring_needle` | 5 | | `diplomat_arms` | 4 |
| `ring_from_photographer` | 3 | | `phone_cut` | 3 |
| `ring_lock` | 3 | | `banker_ledger` | 4 |
| `ring_unlock_method` | 3 | | `passage_library_study` | 3 |
| `keys_board` | 2 | | `passage_cellar_office` | 2 |
| `photographer_remembers` | 4 (il en faut 2) | | | |

Pas de cercle bloquant : la couche 1 s'ouvre sans rien savoir (le coup de feu, l'horloge, le disque du salon) ; la couche 2 s'ouvre dès qu'on empêche le tir **ou** en fouillant la chambre noire ; la couche 3 s'ouvre dès les conversations de l'après-midi.

---

## 8. Proposition pour la tranche verticale (phase 6)
La feuille de route prévoit : rez-de-chaussée seulement, de 18h à minuit, 5 ou 6 personnages, une chaîne d'indices complète qui permet d'empêcher le meurtre.

- **Personnages** : le maître, le photographe, Lucia, Bastide, Simone, et Marcel en figurant.
- **Lieux** : hall (avec l'horloge), salon, salle de bal (avec une galerie en mezzanine), bibliothèque, aile de service (office, chambre noire). Le bureau et son coffre sont remplacés par le secrétaire de la bibliothèque.
- **La chaîne** : couche 1 (le revolver, Lucia, le brouillon du discours) puis couche 2 (la chambre noire, l'aiguille, la notice, déverrouiller la chevalière). Le photographe cache qu'il se souvient et se trahit par ses erreurs (`docs/mystere.md` §5.4). Sa valise est à la chambre noire (la tranche n'a pas d'étage).
- **La fin de la tranche** : le maître survit à minuit et commence son discours… puis la radio diffuse le signal : « À suivre ». La couche 3 est seulement annoncée.
