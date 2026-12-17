# Sortir Minuit Pile sur Steam : le mode d'emploi

Ce dossier contient tout ce que Claude a pu préparer. Le reste demande **ton compte, ton
identité et ton argent** : Claude ne peut pas le faire à ta place.

| Fichier | Ce qu'il contient |
|---|---|
| `page_steam.md` | les textes de la page (FR/EN), tags, déclaration sur l'IA, configuration requise |
| `succes.md` | les 15 succès à saisir dans Steamworks |
| `images.md` | les images demandées par Steam, leurs tailles, les prompts pour les faire dessiner |
| `images/` | l'icône (256 × 256) et 8 captures d'écran 1920 × 1080 (provisoires) |
| `steampipe/` | les deux scripts pour envoyer le jeu sur Steam |

## Ce qui est prêt dans le jeu
- Jeu complet en français et en anglais, écran-titre, options, sauvegarde automatique (avec copie
  de secours si le fichier s'abîme), dossier de sauvegarde à lui : `%APPDATA%\MinuitPile`.
- Manette (Xbox, PlayStation, Steam Deck) : tout le jeu se joue sans clavier ; les boutons
  affichés suivent l'appareil utilisé.
- Options d'affichage : plein écran, taille de fenêtre, synchronisation verticale, limite
  d'images par seconde, luminosité, qualité (basse automatique sur les PC portables).
- Pause automatique quand on change de fenêtre ou qu'on ouvre la surcouche Steam.
- Conseils des premiers pas (une seule fois chacun, désactivables).
- Icône de l'exe, écran de démarrage, numéro de version (0.9.0), crédits et licences (celle de
  Godot est obligatoire : elle est dans Crédits → Licences).
- Succès : le jeu les suit tout seul ; ils partent vers Steam dès que GodotSteam est installé
  (voir plus bas). Sans GodotSteam, le jeu marche normalement.

## Ce qui reste à faire avant de sortir
1. **Le décor dense** (étape 7.20, tes modèles Meshy), puis refaire les captures d'écran.
2. **Les playtests** (étape 6.7) : au moins trois personnes qui ne connaissent pas le jeu.
3. **Une bande-annonce** : 30 à 90 secondes, 1920 × 1080, MP4. Les premières secondes comptent.
4. Les images de la page (`images.md`).

## Les étapes sur Steam (dans l'ordre)
1. **Créer un compte Steamworks** sur partner.steamgames.com avec ton compte Steam. Il faut
   remplir tes informations bancaires et fiscales et vérifier ton identité (quelques jours).
2. **Payer le Steam Direct** : 100 dollars par jeu, remboursés quand le jeu dépasse 1 000 dollars
   de ventes. Il faut ensuite attendre **30 jours** avant de pouvoir sortir le jeu.
3. **Créer l'application** : Steamworks te donne un **App ID** (un nombre). Garde-le : il va dans
   les scripts SteamPipe et dans GodotSteam.
4. **Remplir la page** avec `page_steam.md` et `images.md`, répondre à l'enquête sur le contenu
   (avec la déclaration sur l'IA), choisir le prix. Envoyer la page en vérification (Valve répond
   en quelques jours).
5. **Ouvrir la page « Prochainement »** le plus tôt possible : les listes de souhaits font la
   visibilité du jour de sortie. Au moins **deux semaines** avant la sortie.
6. **Saisir les succès** (`succes.md`) et leurs icônes.
7. **Steam Cloud** (facultatif, conseillé) : Steamworks → Application → Steam Cloud →
   Auto-Cloud. Racine : `WinAppDataRoaming`, sous-dossier `MinuitPile`, fichiers `save.json`.
   Le joueur retrouve alors sa partie sur un autre PC ou sur le Steam Deck.
8. **Envoyer le jeu** (voir « Envoyer une version » plus bas), puis demander la vérification du
   jeu. Valve vérifie qu'il se lance et que la page correspond.
9. **Steam Deck** : Valve teste le jeu tout seul après la sortie (ou avant, sur demande). Le jeu
   est prêt pour la note « Vérifié » : manette complète, textes lisibles en 1280 × 800, pas de
   lanceur. La version Windows tourne sur le Deck grâce à Proton.
10. **Sortir le jeu** : un bouton dans Steamworks, le jour choisi.

## Brancher les succès sur Steam (GodotSteam)
Le jeu parle à Steam grâce à **GodotSteam** (extension libre, licence MIT, de Gramps). Elle n'est
pas encore dans le projet : il faut la télécharger (demande à Claude, il te dira quel fichier et
d'où). Ensuite :
1. décompresser son dossier `addons/godotsteam` dans `addons/` ;
2. créer un fichier `steam_appid.txt` à la racine du projet avec ton App ID dedans (pour tester
   depuis l'éditeur, Steam ouvert) ;
3. lancer le jeu depuis Steam : les succès se débloquent (le code est déjà dans
   `systems/platform/steam_bridge.gd` et `autoload/achievements.gd`).

## Envoyer une version (SteamPipe)
1. Exporter le jeu : `Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release
   "Windows" builds/windows/MinuitPile.exe`.
2. Télécharger le **SDK Steamworks** (page Steamworks → SDK), il contient `steamcmd`.
3. Dans `steampipe/app_build.vdf` et `depot_build_windows.vdf`, remplacer `0000000` par ton
   App ID et `0000001` par ton Depot ID (Steamworks → SteamPipe → Dépôts).
4. Dans un terminal, dans le dossier `tools\ContentBuilder\builder` du SDK :
   `steamcmd.exe +login <ton_identifiant> +run_app_build <chemin du projet>\docs\steam\steampipe\app_build.vdf +quit`
5. Dans Steamworks → SteamPipe → Versions, mettre la nouvelle version sur la branche `default`.
