# CLAUDE.md

Jeu d'enquête à la première personne avec boucle temporelle, dans un manoir des années 30 (titre provisoire « Minuit Pile »). Moteur : Godot 4.7.2, GDScript.

## Qui fait quoi
- L'utilisateur est **développeur solo débutant**. Claude écrit le code, les outils et les tests, de A à Z.
- **Toujours répondre en français, en tutoyant, simplement.** À la fin de chaque étape, dire précisément comment vérifier le résultat dans Godot.
- Les modèles 3D, textures et animations viennent d'**autres IA spécialisées** ou de bibliothèques CC0. Claude s'occupe de la chaîne de fabrication et de l'intégration.

## Documents de référence (à lire avant de travailler)
- `docs/conception.md` : le jeu (vision, fiction de la boucle, mécaniques, monde, style, questions ouvertes)
- `docs/architecture.md` : comment c'est construit dans Godot
- `docs/feuille_de_route.md` : les étapes. **« Continue » veut dire : faire la prochaine case non cochée.**

## Règles du code
- GDScript **typé statiquement**. Identifiants en anglais (`snake_case` pour les variables et fonctions, `PascalCase` pour les classes et les nœuds). **Commentaires en français.**
- **Aucun texte visible en dur** : tout passe par `tr()` ou Dialogue Manager. Langue source FR, traduction EN.
- **Temps de jeu = minutes entières depuis 9h00** (0 = 9h00, 900 = minuit).
- **Règle d'or de la boucle** : seuls `Memory`, `Settings` et le compteur de `Loop` survivent au retour à 9h. Tout le reste est remis à zéro.
- **L'état d'un personnage se calcule à partir de (heure, drapeaux de `WorldState`).** Pas d'état caché qu'on ne pourrait pas recalculer.
- On assemble des composants réutilisables plutôt qu'empiler l'héritage.
- Les emplois du temps visent des **spots** nommés (`salon.fauteuil_2`), jamais des coordonnées.

## Façon de travailler
- Une étape de la feuille de route = une unité de travail. À la fin : tester, cocher la case, mettre à jour la section « État actuel » ci-dessous, **proposer** un commit (ne pas commiter sans accord).
- Une question de design en chemin se pose à l'utilisateur avant d'avancer. Les décisions prises vont dans le journal de `docs/conception.md` (§9).
- Godot n'est pas dans le PATH : Claude le lance par son chemin complet (voir « Outils sur cette machine »), avec l'exécutable `_console` pour lire les erreurs.
- Après chaque étape qui touche au code : relancer l'import puis les tests GUT (commandes ci-dessous). Tout doit passer avant de cocher la case.

## État actuel
- 2026-12-09 : documents de conception v0.1 rédigés.
- 2026-12-09 : étape 0.1 faite. Projet Godot « Minuit Pile » (Forward+, fenêtre 1280x720, rendu 1920x1080, langue de secours FR), arborescence avec `.gitkeep`, dépôt Git (branche `main`) avec Git LFS. Import sans erreur.
- 2026-12-09 : projet déplacé du portable vers le PC fixe (poste principal). Le `.git` copié avait perdu ses dossiers vides `objects/` et `refs/` : réparé avec `git init` (aucun commit n'existait). Passage à **Godot 4.7.2**, la version installée ici.
- 2026-12-09 : étape 0.2 faite. Extensions dans `addons/` : **Dialogue Manager 4.2.0** (singleton `DialogueManager`) et **GUT 9.7.1** (branche faite pour Godot 4.7), activées dans `project.godot`. Réglages GUT dans `.gutconfig.json` (dossier `res://tests/`, préfixe `test_`). Premier test `tests/test_project_setup.gd` : 4/4 passent.
- 2026-12-09 : **phase 1 faite (étapes 1.1 à 1.6), jalon A atteint.** Manoir de test (`world/manor/manor.tscn`) : hall (escalier, grande horloge qui sonne) et salon (cheminée, 2 fauteuils, carton d'invitation = souvenir de test `test_invitation`). Joueur 1re personne (marcher, courir, s'accroupir, pousser le pouf), viser + examiner en main, montre à gousset (T), attente assise par pas de 30 min, fin de boucle (minuit ou R maintenu) avec retour à 9h00 et sauvegarde `user://save.json`. Console de debug et scénarios `--debug-run`. 81 tests GUT passent. Choix provisoires listés dans le journal de `docs/conception.md` (§9), **à faire valider par l'utilisateur**.
- Toujours aucun commit : ni `user.name` ni `user.email` ne sont configurés dans Git sur ce PC.
- **Prochaine étape : 2.1.**

## Outils sur cette machine (PC fixe, RTX 5070)
- Godot 4.7.2 : dossier `C:\Users\yasmi\Downloads\Godot_v4.7.2-stable_win64.exe\` (c'est un dossier malgré son nom). Dedans : `Godot_v4.7.2-stable_win64.exe` (éditeur) et `Godot_v4.7.2-stable_win64_console.exe` (pour la ligne de commande).
  - Importer sans ouvrir l'éditeur : `<console.exe> --headless --path <projet> --import`
  - Lancer les tests : `<console.exe> --headless --path <projet> -s res://addons/gut/gut_cmdln.gd` (code de sortie 0 = tout passe)
  - Jouer un scénario : `<console.exe> [--headless] --path <projet> -- --debug-run="tp salon; sleep 1; capture <chemin>.png; state; quit"` (commandes de la console séparées par `;`). Sans `--headless`, une fenêtre s'ouvre et `capture` enregistre des images à regarder.
  - Lancer Godot par l'outil Bash (pas PowerShell, qui transforme les messages de Godot en erreurs) et retirer les codes couleur avec `sed 's/\x1b\[[0-9;]*m//g'`.
- Git 2.55 et Git LFS 3.7.1 (LFS activé seulement pour ce dépôt, avec `git lfs install --local`).
