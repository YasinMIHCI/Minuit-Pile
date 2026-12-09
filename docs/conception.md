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
- Elle est liée à une **balise** portée par la cible. [Proposition] : une épingle de cravate ou une chevalière offerte au maître de maison.
- La montre renvoie la conscience de celui qui la porte à l'instant où elle a été armée : **9h00 précises, au passage de la grille du manoir**.

**Quand la montre se déclenche [Décidé]**
1. **Le cœur de la cible s'arrête.**
2. **Le cœur du détective s'arrête** : il meurt, comme dans Outer Wilds.
3. **Le détective appuie lui-même sur le remontoir.** C'est le « protocole de repli » de l'Agence : si la mission est compromise, on recommence.

**Le protocole de repli se déclenche dès que la mission échoue [Décidé]**
- Le détective est **démasqué** : sa couverture est grillée.
- D'autres échecs du même genre [À développer] : arrêté par la police, enfermé jusqu'à minuit, expulsé du manoir, accusation publique d'un innocent…
- Dans la fiction, le détective se voit perdu et presse discrètement le remontoir.

**[Proposition] Le joueur peut aussi presser le remontoir quand il veut** pour relancer la boucle, comme la méditation d'Outer Wilds. Ça évite d'attendre minuit quand on a obtenu ce qu'on voulait.

Ce que ces règles donnent au gameplay :
- Si rien ne change, la boucle se termine à minuit. Elle peut aussi se terminer **plus tôt** : la cible meurt avant, le détective meurt, ou il est démasqué.
- **Si quelqu'un d'autre meurt, la montre ne réagit pas.** La journée continue, avec ce mort en plus. Ça répond en partie à la question 5 : une autre victime est possible sans casser la logique.
- **Si la cible survit à minuit, la montre s'arrête et la boucle est brisée.** C'est la base des fins.
- **La découverte se fait par étapes.** On trouve d'abord une montre étrange dans sa poche, dont l'aiguille saute. Puis l'agent infiltré en explique peu à peu l'existence.

### 2.3 Pourquoi le meurtre a lieu à minuit [Proposition]
- La fête célèbre l'**anniversaire du maître de maison**, qui a promis une **« annonce importante » à minuit**.
- À minuit, tout le monde est réuni pour son discours et la **grande horloge du hall sonne les douze coups**. Le bruit couvre le coup de feu.
- Ce que contient l'annonce est l'un des grands mystères du jeu, et probablement le mobile.

### 2.4 Le personnage qui se souvient [À développer]
Idée retenue (question 2), avec deux pistes à creuser :
- **Piste 1 : une seconde montre.** L'Agence a fabriqué deux prototypes et le second a disparu. Quelqu'un à la fête le porte, lié à une autre personne. Lui aussi revit la journée et s'adapte d'une boucle à l'autre.
- **Piste 2 : un lien avec les autres victimes.** Si ce personnage tente de changer les choses de son côté, cela pourrait expliquer pourquoi, dans certaines boucles, quelqu'un d'autre meurt (question 5).

### 2.5 Les fins [À développer]
Plusieurs fins sont prévues. Pistes :
- La cible meurt : la boucle continue (ce n'est pas une fin).
- La cible est sauvée mais le coupable reste inconnu : fin incomplète.
- La cible est sauvée et le coupable démasqué : la bonne fin.
- Une fin cachée liée au personnage qui se souvient.

### 2.6 Époque et contexte
- **[Décidé] Les années 30.**
- **[Proposition] Un pays européen fictif inspiré de la France des années 30** : crise économique, scandales financiers, ligues politiques, grèves, tensions internationales. Un pays fictif donne une totale liberté sans erreur historique.
- Le contexte politique arrive par **la radio des salons, les journaux qui traînent, les télégrammes, le téléphone et les conversations des invités**.

---

## 3. La boucle de jeu

### 3.1 Déroulé d'une journée [Proposition]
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
- **[Proposition] Une petite poche physique** pour quelques objets ramassés (clé, lettre, verre). Elle se vide à chaque boucle. À ne pas confondre avec l'inventaire de souvenirs.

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
- Si un domestique te surprend simplement là où tu ne devrais pas être, il te raccompagne poliment au salon. Tu perds du temps, c'est tout. Pas de jauge de suspicion.
- **Être pris sur le fait pour quelque chose de grave grille ta couverture et termine la boucle** : fouiller le bureau du maître, voler sous les yeux de quelqu'un, être surpris par l'assassin… [À développer : la liste exacte des situations.]
- Pour entrer sans être vu, on s'appuie sur la connaissance : horaires (la cuisine est vide pendant le service), clés, passages secrets.

### 4.7 Passages secrets [Décidé : 2 pour l'instant]
Aucun marqueur à l'écran : on les trouve grâce à ce qu'on a appris.

---

## 5. Le monde

### 5.1 Le manoir [Décidé : 2 étages, une cave, 2 passages secrets]
[Proposition] Répartition des pièces :
- **Rez-de-chaussée** : hall d'entrée avec la grande horloge, grand salon et salle de bal, salle à manger, bibliothèque, fumoir et billard, cuisines et office, serre.
- **1er étage** : chambres des invités, appartements et bureau du maître, salles de bains.
- **2e étage** : chambres du personnel, débarras, grenier.
- **Cave** : cave à vin, chaufferie, réserves.
- **Passages secrets (idées)** : bibliothèque ↔ bureau du maître, cave ↔ office.

### 5.2 Les personnages [Décidé : environ 10 principaux et 20 figurants]
[Proposition] Première distribution, à retravailler (étape 5.2 de la feuille de route) :

| # | Rôle | Tension possible |
|---|---|---|
| 1 | **Le maître de maison** (la cible) | Industriel influent, il fête son anniversaire et promet une annonce à minuit |
| 2 | Son épouse | Un mariage de façade ? |
| 3 | L'héritier (fils ou neveu) | Criblé de dettes de jeu |
| 4 | Le député | Courtise le maître pour financer son parti |
| 5 | Le banquier | Associé inquiet, au bord du scandale |
| 6 | La journaliste | Venue sous un faux prétexte, elle enquête sur un scandale |
| 7 | La chanteuse de l'orchestre | Une ancienne liaison du maître ? |
| 8 | Le diplomate étranger | Négociations discrètes (armes ? traité ?) |
| 9 | Le majordome | Connaît tous les secrets de la maison |
| 10 | **L'agent infiltré** | Collègue du détective, déguisé en photographe de la soirée |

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
1. « 2 étages » : rez-de-chaussée + 2 étages, ou rez-de-chaussée + 1 étage ?
2. Pays fictif ou France réelle ?
3. Le cœur du mystère : qui tue, pourquoi, comment, et ce que contient l'annonce de minuit. **À écrire avant la production du contenu (étape 5.1).**
4. Le personnage qui se souvient (seconde montre ?).
5. Les autres victimes possibles et leurs conditions.
6. La liste des fins.
7. La taille de la poche physique.
8. Le titre définitif.

## 9. Journal des décisions
| Date | Décision |
|---|---|
| 2026-12-09 | Boucle expliquée par la montre de l'Agence (option A). Vue 1re personne. Années 30. FR + EN. Carnet rempli automatiquement. Seule la connaissance survit. Le taxi n'apparaît qu'à la 1re boucle. Style polar illustré à contours noirs. |
| 2026-12-09 | La boucle se termine aussi si le détective meurt ou est démasqué (protocole de repli : le remontoir de la montre). D'autres échecs de mission pourront s'ajouter. |
| 2026-12-09 | Le PC fixe devient le poste principal. Passage de Godot 4.6.2 à **Godot 4.7.2**, la version installée dessus (le projet était encore vide, donc sans risque). |
| 2026-12-09 | Phase 1, choix **provisoires, à valider** : touches ZQSD + souris, Maj pour courir, Ctrl ou C pour s'accroupir, E pour agir, T pour sortir la montre, **R maintenu 2 s (montre sortie) = remontoir manuel**. Pas d'horloge à l'écran : on lit l'heure sur la montre. La grande horloge du hall sonne les heures (un seul coup pendant une attente). Attente par pas de 30 min, temps x30. À minuit, fin de boucle « cible morte » codée en dur (deviendra un événement du monde en phase 2). Un carton d'invitation sur le guéridon du salon sert de souvenir de test. |
