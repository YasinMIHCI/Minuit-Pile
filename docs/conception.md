# Document de conception

**Titre provisoire : « Minuit Pile » (EN : *Midnight Sharp*)**
Version 0.1, 9 décembre 2026.

Légende utilisée dans ce document :
- **[Décidé]** : choix validé, on construit dessus.
- **[Proposition]** : idée de Claude à valider ou modifier.
- **[À développer]** : question ouverte, à trancher plus tard.

---

## 1. Vision

> Un jeu d'enquête à la première personne dans un manoir des années 30. La même journée de fête se répète de 9h à minuit. Le monde vit sa vie sans toi, et seule ta connaissance progresse, jusqu'au jour où tu peux empêcher le meurtre.

### Les 4 piliers
1. **Un monde qui vit sans toi.** Une horloge unique, chaque personnage suit son propre emploi du temps, les événements arrivent que tu sois là ou non.
2. **La connaissance est la seule progression.** Rien ne survit à la boucle, sauf ce que tu as appris (tes « souvenirs »).
3. **Observer, écouter, déduire.** On agit pour révéler et pour dévier le cours de la journée, jamais pour combattre.
4. **Une ambiance de polar illustré des années 30.** Contours noirs façon BD, Art déco, jazz.

### Fiche technique [Décidé]
| | |
|---|---|
| Moteur | Godot 4.7.2 |
| Vue | Première personne |
| Plateforme | PC (Windows), Steam à terme |
| Langues | Français + anglais, jeu complet |
| Équipe | Un développeur solo (débutant) + Claude pour le code |
| Assets 3D | Générés par d'autres IA spécialisées puis intégrés |

---

## 2. Histoire et fiction de la boucle

### 2.1 Situation de départ [Décidé]
- Le joueur incarne un détective qui se rend à une grande fête réservée à des personnes riches et influentes.
- **On n'explique rien au départ.** Le joueur découvre sa mission en explorant, en particulier quand l'agent infiltré le prend à part.
- **Première boucle uniquement : l'intro en taxi.** Le chauffeur discute avec le détective. Il ne sait rien de la mission mais sait que la fête réunit des gens importants.
- **Les boucles suivantes commencent directement dans le manoir**, à 9h00.
- À minuit, le maître des lieux meurt. Tout le monde panique, puis retour à 9h00.

### 2.2 Le mécanisme de la boucle : la montre de l'Agence [Décidé : option A]
- Le détective porte une **montre à gousset prototype** fournie par son agence.
- Elle est liée à une **balise** portée par la cible : **une chevalière** offerte au maître « par le ministère », que le détective lui a remise la veille au soir [Décidé avec le mystère, voir `docs/mystere.md` §4].
- La montre renvoie la conscience de celui qui la porte à l'instant où elle a été armée : **9h00 précises, au passage de la grille du manoir**.
- **L'Agence le sait, mais elle ne l'a dit à personne** : ni au détective, ni à son collègue (elle se méfiait d'une fuite chez elle). Détails dans `docs/mystere.md` §4.3.

**Quand la montre se déclenche [Décidé]**
1. **Le cœur de la cible s'arrête.**
2. **Le cœur du détective s'arrête** : il meurt, comme dans Outer Wilds.
3. **Le détective appuie lui-même sur le remontoir.** C'est le « protocole de repli » : l'Agence lui a seulement dit « si tout est perdu, presse le remontoir à fond ». Il croyait envoyer un signal de détresse ; en fait, on recommence.

**Le protocole de repli se déclenche dès que la mission échoue [Décidé]**
- Le détective est **démasqué** : sa couverture est grillée.
- D'autres échecs du même genre [À développer] : arrêté par la police, enfermé jusqu'à minuit, expulsé du manoir, accusation publique d'un innocent…
- Dans la fiction, le détective se voit perdu et presse discrètement le remontoir.

**[Proposition] Le joueur peut aussi presser le remontoir quand il veut** pour relancer la boucle, comme la méditation d'Outer Wilds. Ça évite d'attendre minuit quand on a obtenu ce qu'on voulait.

Ce que ces règles donnent au gameplay :
- Si rien ne change, la boucle se termine à minuit. Elle peut aussi se terminer **plus tôt** : la cible meurt avant, le détective meurt, ou il est démasqué.
- **Si quelqu'un d'autre meurt, la montre ne réagit pas.** La journée continue, avec ce mort en plus.
- **Les autres victimes [Décidé]** : il peut y en avoir beaucoup, mais chacune ne meurt que dans des conditions très précises (souvent une chaîne de 2 ou 3 changements dans la même journée). Faire mourir une personne est difficile ; les faire toutes mourir dans la même boucle l'est encore plus.
- **Si la cible est vivante à minuit et quart (la fin de l'émission de radio), la montre s'arrête et la boucle est brisée.** C'est la base des fins.
- **La découverte se fait par étapes.** On trouve d'abord une montre étrange dans sa poche, dont l'aiguille saute. L'agent infiltré n'en explique que l'usage officiel (une montre de liaison, reliée à la balise). Ce qu'elle fait vraiment, personne ne le dit : on le découvre en revivant la soirée.

### 2.3 Pourquoi le meurtre a lieu à minuit [Décidé]
- La fête célèbre les **soixante ans du maître de maison**, qui a promis une **« annonce importante » à minuit**, diffusée en direct à la radio.
- Cette annonce est le cœur du mystère : **toute la solution est dans `docs/mystere.md`** (qui tue, pourquoi, comment, ce que contient l'annonce).

### 2.4 Le personnage qui se souvient [Décidé : un ennemi]
**Le photographe**, collègue du détective, porte une seconde montre (la « montre témoin », « la jumelle de la tienne »). Il revit la journée lui aussi, mais **il le cache** : il joue le collègue qui découvre tout avec toi et te manipule pour avoir ta montre. On le démasque à ses erreurs d'une boucle à l'autre (il n'est pas au même endroit à la même heure, il finit tes phrases, il sait ce que tu ne lui as pas encore dit). Ce qu'il sait, il l'a vu ou on le lui a dit. Détails dans `docs/mystere.md` §5.

### 2.5 Les fins
**[Décidé] Les fins voulues** (le détail dépend de la piste d'intrigue choisie) :
Le détail de chaque fin est dans `docs/mystere.md` §11.
- le maître meurt ;
- le maître survit et on arrête le meurtrier ;
- le maître survit et on tue le tueur ;
- le détective meurt ;
- le détective s'enfuit ;
- on fait mourir beaucoup de gens ;
- on s'allie au méchant en échange d'argent ;
- d'autres à trouver (propositions dans `docs/pistes_intrigue.md`).

La mort de la cible *avec la balise sur elle* n'est pas une fin : la boucle recommence.

**[Décidé] Règles qui rendent ces fins possibles** (précisées dans `docs/mystere.md` §4.1) :
- La montre suit la balise, pas la personne : si on retire la balise au maître, sa mort ne relance plus la boucle.
- La journée devient définitive si, à minuit et quart, le porteur de la balise est vivant, ou si le lien est rompu avant (balise retirée ou détruite, montre cassée ou donnée, détective parti du domaine).
- Une fin n'efface rien : après l'épilogue, on peut « revenir à la dernière boucle », souvenirs compris.
- Fin secrète du taxi (première boucle) : le détective ne descend jamais du taxi.

### 2.6 Époque et contexte
- **[Décidé] Les années 30.**
- **[Décidé] La France réelle.** Les personnages, la famille et les sociétés secrètes sont inventés ; les faits réels (crise, scandales, ligues, grèves, menace de guerre) servent de toile de fond. **Le jeu se passe le samedi 13 novembre 1937** (complot inspiré de la Cagoule réelle). Il faudra vérifier les détails historiques qu'on cite.
- Le contexte politique arrive par **la radio des salons, les journaux qui traînent, les télégrammes, le téléphone et les conversations des invités**.

---

## 3. La boucle de jeu

### 3.1 Déroulé d'une journée [Proposition, détaillée dans `docs/chronologie.md`]
| Heure | Moment | Exemples |
|---|---|---|
| 9h – 12h | Arrivées et installation | Accueil dans le hall, petit-déjeuner, les invités découvrent leurs chambres |
| 12h – 14h | Déjeuner | Grande salle à manger, plan de table |
| 14h – 18h | Après-midi | Salon de jeux, billard, bibliothèque, serre |
| 18h – 20h | Préparatifs | Les invités se changent, cocktail |
| 20h – 22h | Dîner | |
| 22h – 0h | Bal | Orchestre, puis discours et douze coups de minuit |

### 3.2 Le temps [Décidé]
- 15 h de jeu pour environ 30 min réelles : **1 h de jeu = 2 min réelles**, réglable.
- **[Proposition] La montre à gousset sert d'horloge.** On la sort pour lire l'heure, sans horloge affichée à l'écran. Une option d'accessibilité pourra l'afficher.
- **[Proposition] Repère sonore** : la grande horloge du hall sonne chaque heure.
- **Attendre [Décidé]** : on s'assoit (fauteuil, banc, bar) pour faire avancer le temps vite jusqu'à l'heure choisie. Le monde continue de vivre, en accéléré.
- **[Proposition] Le temps continue de passer pendant les dialogues**, comme dans Outer Wilds. Ça garde la tension et permet de retenir quelqu'un pour lui faire rater un rendez-vous.

### 3.3 Fin d'une boucle
- **Mort de la cible** (à minuit si rien ne change) : environ 20 s de panique, puis l'effet de la montre, puis retour à 9h00.
- **Mort du détective** : effet de la montre, puis retour à 9h00.
- **Détective démasqué, ou autre échec de mission** : courte scène où il est pris, il presse le remontoir, puis effet de la montre.
- **[Proposition] Remontoir manuel** : le joueur relance la boucle quand il veut.

### 3.4 Ce qui survit à la boucle [Décidé]
**Uniquement la connaissance : les souvenirs.** Tout le reste revient comme au départ : objets, portes, positions et états des personnages.

---

## 4. Mécaniques

### 4.1 Se déplacer et interagir
- Vue à la 1re personne : marcher, courir un peu, s'accroupir.
- On vise un objet et on appuie sur une touche : examiner (tourner l'objet en main), prendre, utiliser.
- **[Décidé] Une petite poche physique de 5 objets** (clé, lettre, verre…), nombre qui peut encore changer. Elle se vide à chaque boucle. À ne pas confondre avec l'inventaire de souvenirs.

### 4.2 Écouter [Décidé]
- Les conversations entre personnages se déroulent selon leur emploi du temps, **que le joueur soit là ou non**.
- Son en 3D et sous-titres quand on est assez proche. Si on arrive en retard, on rate le début.
- **[Proposition] On peut écouter derrière une porte** : son étouffé et sous-titres incomplets.

### 4.3 Dialogues à choix [Décidé]
- Avec certains personnages, on choisit ses répliques.
- **[Proposition] Les souvenirs servent de sujets de conversation** : « Parler de… » permet d'aborder avec un personnage une chose apprise, même dans une boucle précédente. C'est ce qui ouvre de nouvelles réponses.

### 4.4 Souvenirs et carnet [Décidé : rempli automatiquement]
- Chaque information utile devient un **souvenir**, ajouté automatiquement avec une petite note manuscrite à l'écran.
- **[Proposition] Le carnet de détective a trois onglets :**
  - **Personnes** : une fiche par invité, qui se complète.
  - **Lieux et heures** : ce qui se passe où et quand, pour préparer la boucle suivante.
  - **Mystères** : les questions ouvertes (« Qui a envoyé le télégramme ? ») qui se résolvent peu à peu.
- **[Proposition] Un repère « il reste quelque chose à découvrir ici »** sur les fiches incomplètes.

### 4.5 Changer le cours de la journée [Décidé]
- On peut voler, renverser, verrouiller, enfermer, déplacer, couper le téléphone, etc.
- Chaque action modifie l'état du monde, et les personnages concernés suivent alors une variante de leur emploi du temps, écrite à la main.
- **Tout est annulé à la boucle suivante.**
- Exemple : on renverse un verre sur la robe d'une invitée. Elle monte se changer, sa chambre n'est plus libre et la conversation qu'elle devait avoir au salon n'a pas lieu.

### 4.6 Zones privées [Proposition légère]
- Cuisines, bureau du maître, chambres, cave.
- Si un domestique (ou l'occupant de la pièce) te surprend simplement là où tu ne devrais pas être, il te raccompagne poliment : au salon ou au hall, ou dans le couloir quand c'est une chambre. Tu perds du temps, c'est tout. Pas de jauge de suspicion.
- **Être pris sur le fait pour quelque chose de grave grille ta couverture et termine la boucle** : fouiller le bureau du maître, voler sous les yeux de quelqu'un, être surpris par l'assassin… [À développer : la liste exacte des situations.]
- Pour entrer sans être vu, on s'appuie sur la connaissance : horaires (la cuisine est vide pendant le service), clés, passages secrets.

### 4.7 Passages secrets [Décidé : 2 pour l'instant]
Aucun marqueur à l'écran : on les trouve grâce à ce qu'on a appris.
- Bibliothèque ↔ bureau du maître (un rayonnage qui pivote à chaque bout) ; office ↔ cave (un panneau du mur, invisible quand il est fermé).
- Tant qu'on ne connaît pas leur existence, on ne peut pas les ouvrir : on ne peut même pas les viser.

---

## 5. Le monde

### 5.1 Le manoir [Décidé : rez-de-chaussée + 1 étage, tous deux vastes ; une cave ; 2 passages secrets]
C'est réaliste : beaucoup de châteaux et de manoirs français ont un rez-de-chaussée et un seul grand étage, avec le toit au-dessus.

[Proposition] Répartition des pièces :
- **Rez-de-chaussée** : hall d'entrée avec la grande horloge, grand salon et salle de bal, salle à manger, bibliothèque, fumoir et billard, serre, et une **aile de service** (cuisines, office, chambres du personnel).
- **1er étage** : chambres des invités, appartements et bureau du maître, salles de bains, débarras.
- **Sous le toit** : un petit grenier d'une ou deux pièces, seulement s'il sert l'histoire (une cachette, un indice). Ce n'est pas un étage complet.
- **Cave** : cave à vin, chaufferie, réserves.
- **Passages secrets (idées)** : bibliothèque ↔ bureau du maître, cave ↔ office.

### 5.2 Les personnages [Décidé : environ 10 principaux et 20 figurants]
La bible complète est dans `docs/personnages.md` (apparence, secrets, voix) ; leurs journées dans `docs/chronologie.md`. Résumé :

| # | Personnage | Rôle |
|---|---|---|
| 1 | **Édouard Vasseur** | Le maître de maison (la cible), roi de la TSF, 60 ans |
| 2 | Hélène Vasseur | Son épouse |
| 3 | Julien Vasseur | L'héritier |
| 4 | Gaston Mérindol | Le député, chef des Horlogers sur place |
| 5 | Albert Tessier | Le banquier, trésorier des Horlogers |
| 6 | Le comte Massimo Ricardi | Le diplomate italien, fournisseur d'armes |
| 7 | Simone Arnal | La journaliste, sous un faux nom |
| 8 | Lucia Bellandi, « Lucie Belle » | La chanteuse de l'orchestre |
| 9 | Honoré Bastide | Le majordome |
| 10 | **Victor Lanier** | Le photographe : l'agent infiltré, la taupe, l'ennemi qui se souvient |

Le détective s'appelle **Henri Lacombe**. Le manoir s'appelle **les Aubiers**, près de Senlis.
Les figurants sont des serveurs, des musiciens et des invités secondaires. Le chauffeur de taxi n'apparaît que dans l'intro.

---

## 6. Direction artistique [Décidé : polar illustré, contours noirs]
- **Contours noirs encrés** autour des personnages et des objets.
- **Ombres en aplats** de 2 ou 3 tons (« cel-shading »).
- **Une palette par moment de la journée** : matin clair et froid, après-midi doré, nuit bleutée avec lampes chaudes.
- **Identité propre : l'Art déco des années 30.** Formes géométriques, laiton, marbre, typographies d'époque. Rendu BD dans l'esprit de Blue Prince, sans le copier.
- [Proposition] Des trames et hachures dans les ombres, pour un effet « imprimé ».
- **Style stylisé et textures simples.** C'est volontaire : les modèles générés par différentes IA paraîtront ainsi cohérents entre eux.
- **Personnages** : un seul squelette commun, avec des variantes de tenue, de tête et de couleurs, pour que toutes les animations soient partagées.

## 7. Audio [Proposition]
- **Musique d'époque jouée dans le monde** : jazz et swing (orchestre du bal, gramophones, radio). Quand l'orchestre commence, on sait aussi quelle heure il est.
- Brouhaha de foule en 3D, et la grande horloge qui sonne les heures.
- Pas de voix enregistrées au début. Doublage éventuel plus tard.

---

## 8. Questions ouvertes
Réponses de l'utilisateur du 2026-12-10, reportées dans les sections concernées.
1. ~~Nombre d'étages~~ : rez-de-chaussée + 1 étage, vastes (§5.1).
2. ~~Pays fictif ou France réelle~~ : France réelle (§2.6).
3. ~~Le cœur du mystère~~ : piste A « Le Signal » + le poison de la piste B, écrit dans `docs/mystere.md`.
4. ~~Le personnage qui se souvient~~ : oui, un ennemi, le photographe (§2.4).
5. ~~Les autres victimes~~ : beaucoup possibles, conditions très précises (§2.2). La liste exacte vient avec la piste.
6. ~~La liste des fins~~ : liste voulue en §2.5, le détail vient avec la piste.
7. ~~La taille de la poche~~ : 5 objets, peut changer (§4.1).
8. **Le titre définitif** : pas encore.

## 9. Journal des décisions
| Date | Décision |
|---|---|
| 2026-12-09 | Boucle expliquée par la montre de l'Agence (option A). Vue 1re personne. Années 30. FR + EN. Carnet rempli automatiquement. Seule la connaissance survit. Le taxi n'apparaît qu'à la 1re boucle. Style polar illustré à contours noirs. |
| 2026-12-09 | La boucle se termine aussi si le détective meurt ou est démasqué (protocole de repli : le remontoir de la montre). D'autres échecs de mission pourront s'ajouter. |
| 2026-12-09 | Le PC fixe devient le poste principal. Passage de Godot 4.6.2 à **Godot 4.7.2**, la version installée dessus (le projet était encore vide, donc sans risque). |
| 2026-12-09 | Phase 2, choix **provisoires, à valider** : trois personnages de test en capsules de couleur (le majordome, l'invitée, le maître de maison = la cible), avec un petit dialogue chacun. Ils marchent à 2,6 m par minute de jeu (environ 1,3 m/s). Pendant une conversation, le temps continue et le personnage est retenu ; relâché, il se dépêche (x1,5) pour rattraper son programme. Simulation « complète » à moins de 14 m du joueur, « abstraite » au-delà et pendant l'attente. Événements de test : la grande horloge remontée à 10h00 (annulé si le majordome n'est pas là), le thé à 10h30 (reporté jusqu'à 20 min, puis annulé : l'invitée va se plaindre), le verre renversé (« E : Renverser le verre ») qui tache la robe de l'invitée si elle est à la fenêtre du salon (elle monte se changer). Le meurtre de minuit est maintenant un événement du monde. |
| 2026-12-09 | Phase 1, choix **provisoires, à valider** : touches ZQSD + souris, Maj pour courir, Ctrl ou C pour s'accroupir, E pour agir, T pour sortir la montre, **R maintenu 2 s (montre sortie) = remontoir manuel**. Pas d'horloge à l'écran : on lit l'heure sur la montre. La grande horloge du hall sonne les heures (un seul coup pendant une attente). Attente par pas de 30 min, temps x30. À minuit, fin de boucle « cible morte » codée en dur (deviendra un événement du monde en phase 2). Un carton d'invitation sur le guéridon du salon sert de souvenir de test. |
| 2026-12-10 | Phase 3. **Validé par l'utilisateur** : le carnet met le jeu en pause ; une réplique entendue étouffée derrière une porte apprend son souvenir, **sauf si on n'a pas accès à la pièce** (porte verrouillée et pas la clé en poche : on entend des voix sans saisir les mots importants) ; les domestiques et les maîtres ouvrent les portes même verrouillées (ils ont les clés, à revoir peut-être plus tard). Choix **provisoires, à valider** : touche Tab pour le carnet, F pour verrouiller ou déverrouiller, poche de 3 objets ; prendre un objet qui appartient à quelqu'un sous les yeux d'un personnage = vol = couverture grillée (fin de boucle) ; fouiller sous les yeux de quelqu'un = couverture grillée ; zone privée (bureau du maître) : un domestique ou le propriétaire qui te voit 0,75 s te raccompagne au salon et tu perds 10 minutes, sans fin de boucle ; verrouiller une pièce occupée y enferme les personnages ; les passages secrets n'apparaissent qu'une fois qu'on en connaît l'existence. |
| 2026-12-10 | Phase 4, choix **provisoires, à valider** : cel-shading à 3 tons (ombre bleutée, demi-teinte, lumière crème) aux bords nets ; petit reflet net seulement sur le laiton, le verre, le marbre et le vernis ; trait d'encre de 2 pixels sur les silhouettes et les arêtes vives, qui s'efface au loin ; hachures dans les ombres prêtes mais **désactivées** (à essayer : `style hatch on`) ; moulures murales dans le hall (elles cachent aussi le panneau secret) ; premier meuble « maison » : un fauteuil club Art déco en velours rouge, bois sombre et liseré de laiton. Interface : Limelight pour les grands titres, Josefin Sans pour les noms, EB Garamond pour le texte, Caveat pour l'écriture du détective ; montre en or à lunette à gradins, cadran en soleil, chiffres 12-3-9 et petite trotteuse (elle tourne une fois par minute de jeu). |
| 2026-12-10 | **Réponses aux questions ouvertes.** Manoir : rez-de-chaussée + 1 étage, vastes (le personnel loge dans l'aile de service, petit grenier seulement s'il sert l'histoire). France réelle, avec personnages et sociétés secrètes inventés. Beaucoup d'autres victimes possibles, chacune dans des conditions très précises. Fins voulues : le maître meurt, on arrête le meurtrier, on tue le tueur, on meurt, on s'enfuit, on fait mourir beaucoup de gens, on s'allie au méchant pour de l'argent. Poche de 5 objets. Trois pistes d'intrigue proposées dans `docs/pistes_intrigue.md`. |
| 2026-12-11 | **Étape 5.1 : le cœur du mystère.** Choix de l'utilisateur : piste A « Le Signal » (complot des Horlogers, signal radio de minuit, 13 novembre 1937) avec le poison de la piste B en deuxième couche ; le personnage qui se souvient est un **ennemi** : le photographe (montre témoin), qui veut la montre du détective ; règles des fins validées (la montre suit la balise, une fin n'efface rien). Ajouts de Claude, **à valider** : la balise est une chevalière remise la veille par le détective, verrouillée sur le cœur de son porteur (l'arracher relance la boucle, seule la montre du détective la déverrouille) ; ce qu'on dit au photographe, il ne l'oublie jamais ; la journée finit à minuit et quart. Jalon D validé « pour l'instant », le style sera amélioré plus tard. Tout est dans `docs/mystere.md`. |
| 2026-12-11 | **Phase 5 finie.** Bible des personnages (`docs/personnages.md`), chronologie complète de 9h à 0h15 avec événements, conversations et variantes (`docs/chronologie.md`), graphe des indices où chaque information cruciale a au moins deux chemins (`docs/indices.md`). Choix **provisoires, à valider** : tous les noms (Vasseur, Lanier, Lacombe, les Aubiers…), les horaires, les objets-indices, le code du coffre (1206), les trois étapes du photographe et ce qu'il fait de ce qu'on lui dit, l'ordre de choix des fins à 0h15, et le contenu proposé pour la tranche verticale (couches 1 et 2, la couche 3 seulement annoncée). |
| 2026-12-11 | **Phase 6, étapes 6.1 à 6.4 (choix provisoires, à valider).** Tranche verticale : rez-de-chaussée, soirée de 18h00 à 0h15, 9 personnages (6 principaux + le saxophoniste, la marquise et le général), horaires resserrés par rapport à `docs/chronologie.md` pour tenir dans la soirée (le maître attend son discours près du piano de 23h22 à 23h45 au lieu du hall, pour que Lucia puisse reprendre son revolver sans témoin). Intro : carton-titre « Minuit Pile » avec le lieu et la date, Gégène parle du « beau monde » invité ; refuser deux fois de descendre puis « Ramenez-moi à Senlis » donne la fin « Le Taxi ». Minuit : le temps ralentit à partir de 23h59, l'image tremble au coup de feu (proche), la panique dure une dizaine de secondes avant le retour en arrière ; Victor ne panique pas (il photographie), le technicien reste à sa régie. La montre du retour en arrière est la même montre Art déco que celle du détective, dans un halo doré. Style : les flaques de lumière des lampes ont maintenant des bords adoucis ; la lune garde ses ombres nettes. |
| 2026-12-12 | **Phase 6, étapes 6.5 et 6.6 (choix provisoires, à valider).** Première rencontre : en boucle 1, Victor attend au milieu de l'allée (il photographie les arrivées) et t'aborde quand tu passes à moins de 6 m ; il rappelle la mission (garder Vasseur en vie jusqu'à minuit et quart, la chevalière est la balise, n'y pas toucher) et le discours de minuit à la radio. Dès la boucle 2, il attend à la grille. L'étape « playtest » est coupée en deux : 6.6 (parties de test automatiques et corrections, faite par Claude) et 6.7 (playtest avec 2 ou 3 personnes, organisé par l'utilisateur, mode d'emploi dans `docs/tranche_verticale.md`). Phase 7 découpée en 19 étapes (manoir entier, toute la journée et tous les personnages, habillage, menus et langues), avec deux jalons : F (tout le jeu jouable en blocs, toutes les fins) et G (le jeu complet beau, réglable et traduit) : **proposition, à valider**. |
| 2026-12-12 | **Victor, l'ennemi caché (refonte du photographe, `docs/mystere.md` v1.1).** **Décidé par l'utilisateur** : Victor ne doit pas être lisible ; il revit la soirée lui aussi mais le cache, nous manipule, rejoue ses boucles passées et fait des erreurs (à telle heure il est ailleurs pour préparer un coup) ; on peut lui redire ce qu'on lui a déjà dit, il fait semblant de ne pas savoir. **L'Agence savait** ce que font les montres mais ne l'a dit ni au détective ni à Victor. Victor **ne sait que ce qu'il a vu ou ce qu'on lui a dit**. Réplique discrète du briefing : « J'ai la jumelle de ta montre ». **Minuit et quart** : l'émission spéciale dure de minuit à 0h15, puis la station coupe l'antenne ; la réserve de marche des montres est armée à 9h00 à la grille et s'épuise à 0h15. Petites incohérences corrigées : le revolver est caché à 14h45, Paolo Bellandi est tué près de Paris le 9 juin, Simone se présente comme « Simone Arnaud, d'Élégances » (son vrai nom, Arnal, se découvre ; le maître l'appelle « mademoiselle Arnal », un indice), le maître est marié depuis vingt-six ans (pas trente). **Propositions de Claude, à valider** : la raison du secret de l'Agence (une fuite qu'elle soupçonnait, un prototype jamais essayé ; seul le chef du service savait ; le « protocole de repli » de la notice) ; dans la tranche, ses erreurs sont : terminer ta phrase quand tu lui redis une chose dite un autre soir (ou décrire la chute du maître avant minuit), au téléphone de 19h00 « L'Italienne, sur la galerie… Je m'en occupe » s'il a vu un coup de feu, tuer Simone alors que tu ne lui as rien dit ce soir-là, et brûler ses papiers (dont le croquis de l'aiguille) au fourneau de la cuisine vers 19h30 au lieu de photographier depuis la fenêtre du salon ; il en faut **deux différentes** pour apprendre « Victor se souvient », la première ouvre la question « Que sait Victor ? » ; il te demande ta montre dès la boucle 2 (« elle retarde ») ; la même soirée, il te fait remarquer que tu radotes. |
| 2026-12-12 | **Phase 7, étapes 7.1 et 7.2 : l'étage et la cave, en blocs** (`docs/plan_complet.md`, images `docs/plan_*.svg`). Choix **provisoires, à valider** : l'aile ouest de l'étage pour la famille (bureau du maître au-dessus de la bibliothèque, chambres du maître, de madame et de Julien, une salle de bains), l'aile est pour les six invités logés (député, diplomate, banquier, docteur, journaliste, photographe), une salle de bains des invités et un débarras ; escalier de service en deux volées entre le couloir de service et le couloir des invités ; une seule grande cave sous l'aile est (vins, caisses sous l'estrade, chaufferie), avec une descente fermée à clé depuis la cour (clé au tableau de l'office) ; le passage de la bibliothèque monte droit au bureau (la bibliothèque devient une pièce en L, sa porte vers la salle de bal se déplace) ; celui de l'office descend à la cave. Les portes du palier ne sont plus fermées à clé ; les chambres des invités, le bureau et la cave le sont. Pas de grenier. Corrigé : on ne pouvait pas monter le grand escalier (le joueur bute contre les marches) : une pente invisible est posée sous chaque escalier. |
| 2026-12-12 | **Phase 7, étape 7.3 : les passages secrets et les zones privées de l'étage** (`docs/plan_complet.md`). Choix **provisoires, à valider** : côté bibliothèque et bureau, la porte cachée est un petit rayonnage encastré qui pivote vers la pièce ; côté office et cave, un panneau du mur, au ras et de sa couleur, qu'on pousse vers le passage. On ne peut viser une porte cachée qu'une fois son souvenir connu. Indice de Bastide déplacé dans « Parler de… → Monsieur » (« C'est par là qu'il monte à son bureau, quand il ne veut croiser personne ») ; le vieux plan des Aubiers est un registre ouvert sur la table de la bibliothèque. Pour l'instant, **les personnages ne marchent pas dans les passages** (retirés de leur zone de marche) : on leur ouvrira un chemin à eux seuls quand l'histoire en aura besoin (Bastide à 15h00, Victor). Zones privées : le bureau (le maître ; retour au hall), les chambres et la salle de bains de la famille, les six chambres d'invités (leur occupant ; retour dans le couloir), la cave (les domestiques ; retour au hall) ; ni le débarras ni la salle de bains des invités. Le message dit où l'on est ramené. Corrigé en chemin : des traits de la mauvaise couleur dans certains angles de murs. |
| 2026-12-13 | **Phase 7, étapes 7.4 à 7.10 : toute la journée, tous les personnages, toutes les fins.** Choix **provisoires, à valider** : l'histoire entière est décrite dans un seul fichier de données, `data/story/story_plan.gd`, dont l'outil `tools/story/build_story.gd` fabrique les personnages, les événements et les conversations ; la journée commence à 9h00 (les 9 heures avant 18h sont jouables) ; 31 personnages (10 principaux, le valet, 20 figurants nommés : Firmin, Jeannot, Morel le chauffeur, Germaine, Paulette, Suzanne, Madeleine, Raymond, Lucien, Auguste, Dorian l'aviateur, maître Fontaine le notaire, et l'orchestre Lulu, Max, Dédé, Sam) ; un personnage peut être « absent » du manoir (la journaliste arrive à 11h38) et il est alors caché ; un mort ou un absent ne voit plus rien. Lucia cache son revolver dans l'horloge à 14h45 (avant, la cachette est vide). Ouvrir une porte à clé pose le drapeau `door.<id>.unlocked`. Les autres victimes : le banquier pendu à 21h30 si on vole son registre, Simone à la chambre noire, Lucia étranglée à la fontaine à 23h24 si la cave est restée ouverte (Lulu y boit, chante en italien, le comte la reconnaît), Hélène à la serre si on la prévient, Julien poussé de la galerie s'il refuse de lire (sauf si on le protège), Bastide qui tombe de l'escalier si on le retient à 10h. Les fins : le maître meurt et le lien n'est pas rompu → la boucle repart ; lien rompu (chevalière retirée, montre donnée à un allié, fuite avec Simone) → mort définitive et fin. « Massacre » : armer les caisses de la cave avec un détonateur du garage (la balle n'est alors plus tirée) ; « Sacrifice » : se tenir au pied de l'estrade de 23h58 à minuit ; « Œil pour œil » : Lucia, convaincue que Victor a piégé la bague, le vise lui ; « Pacte » et « Minuit pile » : par les dialogues de Victor ; « Fuite » : par Simone ; « Le Coupable » : le disque de secours passe à la radio ; « La Voix de la France » : on a pris le disque, Jeannot rebranche le micro. Des épilogues disent le sort des autres victimes. Pendant une fouille, une porte laissée ouverte laisse voir le joueur depuis la pièce voisine (la cuisine pleine à 18h). Morel coupe le téléphone à 22h40 (plutôt que 23h, pour avoir le temps d'aller à la fontaine). |
| 2026-12-13 | **Phase 7, l'habillage et les menus (7.13, 7.14, 7.16 à 7.19).** Choix **provisoires, à valider** : la lumière suit l'heure (soleil à l'est à 9h, au sud à midi, couchant rouge vers 19h, lune après 20h15 ; les lampes sont faibles le jour) ; les sons d'ambiance et une boucle de swing pour l'orchestre sont **fabriqués par le jeu** en attendant de vrais enregistrements libres (un fichier `assets/audio/<nom>.ogg` remplacera le son du même nom : `wind`, `birds`, `crickets`, `murmur`, `band`) ; l'orchestre ne s'entend que quand Lulu joue, et vient de lui. Le jeu s'ouvre sur un écran-titre (Continuer, Nouvelle partie avec confirmation, Options, Crédits, Quitter, nombre de fins découvertes) ; « Menu principal » dans la pause et à la fin d'une partie (au lieu de quitter le jeu). Options : langue, 5 volumes, sensibilité et inversion de la souris, champ de vision, durée d'une heure de jeu, taille des textes, vitesse du texte, qualité (résolution du rendu 3D), plein écran, touches modifiables ; accessibilité : sans secousses, sans flashs (le flash de Victor est atténué), fond opaque des sous-titres, viseur plus visible, flèche ‹ › quand une voix vient de côté. Pas de choix de résolution de la fenêtre. |
| 2026-12-14 | **Phase 7, l'habillage : les vrais personnages, le vrai manoir, la musique (7.11, 7.12, 7.15).** Téléchargements **acceptés par l'utilisateur** : les corps, coiffures et animations de Quaternius (CC0) et 10 morceaux de Kevin MacLeod (CC BY 4.0, crédités à l'écran-titre). Choix **provisoires, à valider** : les 30 personnages partagent un seul squelette et une seule bibliothèque d'animations ; leur tenue (couleurs, jupe, habit à basques, tablier, chapeau, lunettes, moustache…) est fabriquée par `tools/blender/make_characters.py` ; l'orchestre est en vestes ivoire. Un personnage arrivé sur un spot qui a une chaise, un banc ou un canapé à moins de 75 cm s'assoit (sauf pour danser, paniquer, viser, servir, fouiller, se cacher, ou mort) ; il parle assis s'il mange, trinque ou bavarde. La musique vient de son instrument : l'orchestre joue quand le pianiste joue et commence toujours par « Hot Swing » (on reconnaît l'heure à l'oreille), le gramophone du salon passe des rags de 14h30 à 19h30, la TSF de l'office joue Satie de 9h à 22h, et la régie diffuse du jazz à minuit deux si on a pris le disque du signal. Le manoir : **aucun téléchargement**, tout est fait par des scripts dans le style du jeu (`tools/blender/make_props.py`, 60 modèles) ; motifs dessinés par le shader (parquet en chevrons, damier de marbre au hall, papiers peints à éventails, rayures, treillis, boiseries, pierre de taille) ; plinthes partout sauf la cave et la chambre noire, cimaise dans le salon, la salle à manger, le fumoir, la loge et les pièces crème (hall, chambres), corniche à gradins dans les pièces de maître ; chambranles Art déco à couronnement ; fenêtres crème à petits bois avec imposte, rideaux verts (salon, bibliothèque, bureau), dorés (salle de bal, salle à manger) ou rouges (ailleurs), pas de rideaux côté service ; lustres à vasques dans les grandes pièces, suspensions de verre ailleurs, abat-jour émaillés verts dans le service, ampoules nues à la cave, lampadaires et lampe de banquier. La grande table de la salle à manger passe à 6 m (10 chaises et deux fauteuils aux bouts) pour qu'on puisse en faire le tour ; la table de l'office est recentrée. Les papiers (lettres, croquis, photos, télégramme) restent des feuilles simples. |
| 2026-12-15 | **Les vrais bruitages et la première version jouable.** Téléchargements **demandés par l'utilisateur** : 74 bruitages libres depuis OpenGameArt (Kenney et rubberduck en CC0, les pas de congusbongus en CC BY 3.0, crédités) et les modèles d'export de Godot. Choix **provisoires, à valider** : les pas changent selon le sol (parquet, carrelage, marbre et pierre, gravier des allées, herbe) ; plus doux accroupi, plus forts en courant ; on entend les pas des personnages à moins de 12 m ; une porte claque en s'ouvrant et en se fermant (aussi pour un personnage), un passage secret grince, une porte verrouillée fait jouer sa poignée, la clé fait claquer la serrure ; ramasser un objet et lire un papier font un petit bruit ; les invités qui boivent font tinter leur verre, ceux qui mangent leurs couverts, la cuisinière ses casseroles (un bruit toutes les 4 à 11 s). Le coup de feu, le tic-tac et le souffle du retour en arrière restent calculés par le jeu. La version Windows est un `.exe` avec un `.pck` à côté (pas un seul fichier) : le jeu n'est pas signé, et le `.pck` peut aussi se lancer avec le Godot officiel quand Windows bloque le `.exe`. Les versions jouables sont rangées dans `release/` du dépôt (fichiers suivis par Git LFS). |
| 2026-12-15 | **Grosse mise à jour d'optimisation** (demande de l'utilisateur : le jeu rame sur son portable). Mesuré avec la nouvelle commande de console `perf`. Choix **provisoires, à valider** : la qualité de l'image a trois niveaux (`systems/render/graphics_quality.gd`). **Basse** : rendu 3D à 60 % agrandi par FSR, sans anticrénelage, sans occlusion ambiante, sans halo, ombres de la lune jusqu'à 22 m, lampes sans ombre, petits objets (moins de 1,6 m) cachés au-delà de 20 m, personnages au-delà de 40 m, lampes éteintes en douceur au-delà de 20 m. **Moyenne** : 80 % avec FSR, halo, ombres jusqu'à 40 m. **Haute** : comme avant. Tant que le joueur n'a pas choisi dans les Options, le jeu prend la qualité basse sur une puce graphique intégrée et la haute sinon, à chaque lancement (une ancienne sauvegarde ne l'impose plus). Le manoir : les morceaux en blocs de même matière sont fusionnés (1940 maillages → 576) et chaque pièce a un occulteur fait de ses murs, sols et plafonds (Godot ne dessine plus ce qu'ils cachent) ; les collisions ne changent pas. Les personnages loin du joueur (plus de 25 m, hors simulation complète) ne se mettent à jour que 4 fois par seconde, et ceux qu'on ne voit pas (hors du champ ou à plus de 45 m) ne s'animent plus. Les portes regardent 10 fois par seconde si un personnage arrive ; les conversations sont recalculées 10 fois par seconde, et aussitôt à chaque nouvelle minute ou drapeau. Au plus 4 pas de physique par image. Résultat sur le PC fixe, qualité haute : physique 1 à 4 ms au lieu de 4 à 6 ms, dehors 2650 objets dessinés au lieu de 6700 ; en qualité basse, la carte graphique travaille 3 fois moins. |
| 2026-12-15 | **Le décor dense passe par l'IA** (demande de l'utilisateur : le manoir fait vide, il veut le niveau de détail de Blue Prince et générer les modèles avec Higgsfield puis Meshy). Choix **provisoires, à valider** : l'intérieur reste fabriqué par le générateur du manoir (Meshy fait l'extérieur d'une forme, pas des pièces où l'on marche) ; Meshy sert au décor posé dedans (77 objets en 6 lots, par effet sur l'image), Higgsfield seul aux tableaux et aux tapis (images 2D) ; une coque extérieure (façade, toit) est possible, sur un prompt qui donne les mesures du plan, et c'est alors le plan qui déplace ses fenêtres sur celles de la coque. Le manoir reste Napoléon III rénové en Art déco : on prend à Blue Prince son niveau de détail, pas son apparence. Tout est dans `docs/decor_ia.md`. |
| 2026-12-17 | **Phase 8, préparer la sortie sur Steam** (demande de l'utilisateur : « continuer jusqu'à un jeu qui peut sortir sur Steam », puis « tout ce qu'il manque avant de sortir officiellement », sans attendre les modèles Meshy). Choix **provisoires, à valider** : manette à la disposition Xbox (A agir, X deuxième action, Y montre, Vue carnet, Menu pause, LB ou L3 courir, LT s'accroupir, RB ou RT maintenu revenir à 9h00, LB/RB onglets), regard au stick droit à 150°/s avec une courbe douce ; les boutons de la manette ne se changent pas dans le jeu (Steam Input s'en charge). Version **0.9.0**. Le jeu range ses fichiers dans `%APPDATA%\MinuitPile` (l'ancienne sauvegarde est copiée la première fois). Au premier lancement : la langue de Windows (anglais si ce n'est pas le français) et un avertissement (coup de feu, flash, secousses, œuvre de fiction) qui permet de couper flashs et secousses. 15 succès (une par fin, deuxième journée, vingtième journée, les deux passages secrets, « Victor se souvient », la moitié des souvenirs, toutes les fins sauf le taxi), gardés dans la sauvegarde et envoyés à Steam quand GodotSteam sera installé. Conseils des premiers pas (marcher, agir, courir et s'accroupir, la montre, le carnet), une fois chacun. Pause quand on change de fenêtre, qu'on ouvre la surcouche Steam ou que la manette se débranche. Écran de chargement avec des conseils ; le manoir reste en mémoire pour des retours à 9h00 rapides. Textes de la page Steam, déclaration sur l'IA et configuration requise proposés dans `docs/steam/page_steam.md`. Les crédits ne citent pas encore de nom d'auteur : à toi de dire comment tu veux apparaître. |
| 2026-12-17 | **Jouable sur les petits PC** (demande de l'utilisateur : « le rendre jouable et fluide sur un maximum de PC, même les plus modestes »). Mesuré avec les nouvelles commandes de console `perf`, `bench` (8 endroits du manoir, résultat dans un fichier) et `vram`. Choix **provisoires, à valider** : la qualité de l'image a **4 niveaux** : minimale (rendu à 50 %, ombres de la lune courtes et dures, pas d'ombre des lampes), basse (60 %), moyenne (80 %, ombres des lampes, halo), haute (100 %, tout) ; une ancienne qualité choisie est reprise (basse → basse, haute → haute). Premier lancement : minimale sans vraie carte graphique, basse sur une puce intégrée ou en mode compatibilité, haute sinon. **Qualité automatique** (option cochée tant que le joueur n'a pas choisi la qualité) : si le jeu tourne sous 27 images par seconde pendant 5 secondes (la médiane : un à-coup isolé ne compte pas), la qualité baisse d'un cran, un message le dit, et elle ne remonte plus aux lancements suivants ; déjà au plus bas, le jeu conseille une fois le mode compatibilité. Aux qualités minimale et basse, **la lune et le soleil n'éclairent que dehors** : dans les pièces, on ne voit que la lumière des lampes et la couleur d'ambiance de la pièce (de jour, les pièces sont un peu moins éclatantes), et l'ombre de la lune est coupée quand on est dedans (jusqu'à 1 800 appels de dessin de moins). Les **37 sondes de reflets** du manoir (500 Mo de mémoire vidéo, elles ne servaient qu'à donner sa couleur d'ambiance à chaque pièce) sont remplacées par une petite image des pièces lue par le cel-shading (`AmbientZone`) : même rendu à l'œil. Les textures des personnages sont compressées pour la carte graphique (mémoire vidéo en qualité haute : 1 152 → 455 Mo ; 250 Mo en minimale). Le murmure des voix est calculé pendant le chargement (il faisait un arrêt de 20 ms quand quelqu'un prenait la parole), à 11 025 Hz (même son). **Mode compatibilité (OpenGL)** pour les PC sans Vulkan ou trop faibles : les contours encrés y marchent maintenant (les normales sont déduites de la profondeur) ; case dans les options, effet au lancement suivant (fichier `renderer.cfg` du dossier de sauvegarde, lu par Godot au démarrage) ; si le jeu exporté plante pendant son démarrage, il passe tout seul dans ce mode, se relance et le dit. Version **0.9.1**. Pas fait : rien de mesuré sur une vraie petite machine (à faire aux playtests) ; les rares images de 30 à 50 ms vues sur le PC de développement viennent de Windows, pas du jeu. |
| 2026-12-24 | **Le premier lot de décor et la façade (8.7, choix provisoires, à valider).** L'utilisateur a déposé 8 modèles Hunyuan3D et 3 images. La façade est **découpée en morceaux** posés autour des vraies fenêtres et portes, au lieu d'une coque entière ; grand toit à la Mansart, fronton à horloge au-dessus de l'entrée et côté terrasse, petit toit sur la tour de l'escalier de service. Au-dessus de la cuisine, où il n'y a pas d'étage, des murs avec de fausses fenêtres ferment le volume ; la fenêtre du débarras, qui donnait là, est supprimée. Les appliques et les lampes de table brillent mais n'éclairent pas (trop de lampes coûteraient cher aux petits PC). Corrigé en passant : un personnage pouvait tourner autour de sa place sans arriver quand le temps s'accélère ; en OpenGL et qualité minimale, l'extérieur était noir. |
| 2026-12-24 | **Le deuxième lot de décor (8.7, choix provisoires, à valider).** L'utilisateur a donné 18 images ; les modèles sont **faits par script** d'après elles. Places choisies par Claude : deux ancêtres de part et d'autre de l'arcade de la salle de bal et deux dans la bibliothèque, une dame sur le palier et une au salon, le bronze au hall, au salon et au bureau ; pilastres autour des arcades, de la cheminée et entre les fenêtres (deux l'un sur l'autre dans les pièces hautes) ; table dressée pour douze ; soleil doré derrière l'orchestre ; guéridons sous la galerie, le long du mur et sur la galerie pour laisser la piste libre. Pilastres à 4,15 m (au lieu de 4,3) pour passer sous la galerie. L'encre des contours devient discrète sur les objets dont les détails sont peints. Les bougies des candélabres ne sont pas allumées. |
| 2026-12-24 | **Les lots 3 à 6 du décor (8.7, choix provisoires, à valider).** 48 modèles **faits par script** d'après les images de l'utilisateur ; `tire_stack` n'avait pas d'image, il est fait d'après sa description. Les places sont choisies par Claude d'après `docs/decor_ia.md`. |
| 2026-12-24 | **Fluidité et « game juice » (8.7 bis, choix provisoires, à valider).** Demande de l'utilisateur : plus fluide sans être moins beau, et donner envie de rester. La caméra balance un peu en marchant, respire et se resserre pendant une conversation ; nouvelle option « Mouvements de la caméra » (0 = aucun). Un objet visé s'entoure d'un liseré d'or (seulement les petits objets : ça montre ce qui se prend, à garder ou non selon la difficulté voulue). Le nom d'une pièce s'affiche une fois par séance de jeu. **Entre deux boucles, un bilan** : les souvenirs appris, les mystères éclaircis, une question encore ouverte et le compte des souvenirs (« 8 sur 106 ») ; on le passe avec E ou un clic, il ne s'affiche pas si on n'a rien appris et qu'aucune question n'est ouverte. De 23h45 à minuit, les bords de l'image s'assombrissent, la montre fait tic-tac puis le cœur bat (les battements de l'image suivent l'option des flashs). Le feu brûle toute la journée dans les deux cheminées ; **les bougies des candélabres s'allument à 18h30** (avant, elles étaient éteintes) ; papillons de nuit aux lampadaires dès 20h, feuilles mortes dehors (on est en novembre, donc pas de lucioles). Les personnages proches tournent la tête vers le détective : c'est seulement visuel. La serre a maintenant une armature de fer et un verre plus transparent. Écran-titre : la grande montre arrêtée à 23h59, dont l'aiguille frémit vers minuit et retombe, avec la Gymnopédie tout bas. |
| 2026-12-25 | **Retours du premier playtest de l'utilisateur (8.7 quater, choix provisoires, à valider).** Ses demandes : corriger les bugs, un jardin rempli, un carnet en schéma comme dans Outer Wilds, moins de révélations d'un coup, plus de frottement permanent, des meubles qui s'ouvrent avec des choses utiles dedans. **Révélations** : une conversation du matin donne une *rumeur* (« ? » dans le carnet), jamais la réponse ; il faut une preuve, ou recouper deux rumeurs (nœuds `Deduction`). **Carnet** : une fiche par personne ou par secret, reliée par des flèches, et une frise de la journée. **Fouille** : 13 modèles de meubles s'ouvrent ; tout se referme à 9h ; lire les papiers de quelqu'un devant lui grille la couverture ; aucun secret central n'est donné par un tiroir seul. **Victor** : dès la boucle 2, une liste de sa main avec des heures à venir (une erreur de plus, qui trahit qu'il se souvient). **Parc** : un 13 novembre, arbres roux, chrysanthèmes et dernières roses ; roseraie à l'ouest, croquet et kiosque à l'est, promenade autour de la maison et sentier du bois ; bordures de buis qu'on contourne. **Ciel** : nuages en aplats, collines, étoiles. |
