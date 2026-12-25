# Minuit Pile : versions jouables

| Version | Date | Système | Fichier |
|---|---|---|---|
| 0.9.3 (parc entier et ciel dessiné, meubles qui s'ouvrent, carnet en schéma, personnages et sons corrigés) | 25 décembre 2026 | Windows 64 bits | [MinuitPile_windows_0.9.3.zip](MinuitPile_windows_0.9.3.zip) (147 Mo) |
| 0.9.3 (la même) | 25 décembre 2026 | Linux 64 bits | [MinuitPile_linux_0.9.3.tar.gz](MinuitPile_linux_0.9.3.tar.gz) (138 Mo) |

Le jeu se joue en entier, de 9h00 à minuit et quart, avec ses 9 fins, au clavier et à la souris
ou à la manette. C'est la version de test avant la sortie : il manque encore les
tableaux et les tapis. (Les versions précédentes restent dans l'historique Git.)

**Si le jeu rame** : la qualité de l'image se règle toute seule (selon la carte graphique, puis
elle baisse d'un cran si le jeu rame). Options → « Qualité de l'image » (0 minimale, 1 basse,
2 moyenne, 3 haute) pour la choisir soi-même. Sur un vieux PC : Options → « Mode compatibilité
OpenGL », puis relancer le jeu (sans Vulkan, le jeu y passe tout seul).

## Jouer sous Windows
1. Télécharger l'archive (bouton « Download raw file » sur la page du fichier).
2. La décompresser : `MinuitPile.exe` et `MinuitPile.pck` doivent rester côte à côte.
3. Double-cliquer sur `MinuitPile.exe`.

Le jeu n'est pas signé. Si Windows le bloque :
- **SmartScreen** (« Windows a protégé votre ordinateur ») : « Informations complémentaires »,
  puis « Exécuter quand même ».
- **Contrôle intelligent des applications** de Windows 11 (« Une stratégie de contrôle
  d'application a bloqué ce fichier ») : il bloque tout programme non signé. Lancer alors le jeu
  avec Godot 4.7.2 (gratuit et signé, [godotengine.org](https://godotengine.org)), depuis le
  dossier du jeu :

  ```powershell
  & "C:\chemin\vers\Godot_v4.7.2-stable_win64.exe" --main-pack MinuitPile.pck
  ```

## Jouer sous Linux
Il faut un Linux 64 bits (x86_64) de 2018 ou plus récent (glibc 2.28), avec Vulkan ou OpenGL 3.3.

```sh
tar -xzf MinuitPile_linux_0.9.3.tar.gz
cd MinuitPile && ./MinuitPile.x86_64
```

Cette version n'a pas encore été essayée sur un vrai Linux : ses données ont été jouées avec Godot
sous Windows, et le programme est le modèle d'export officiel de Godot 4.7.2.

Le mode d'emploi complet (touches, crédits) est dans [LISEZMOI.txt](LISEZMOI.txt) (Windows) et
[LISEZMOI_linux.txt](LISEZMOI_linux.txt), aussi présent dans chaque archive.

## Refaire une version
Il faut les modèles d'export de Godot 4.7.2 (Éditeur → Gérer les modèles d'export) du système visé.
Une seule commande, dans Git Bash, depuis le dossier du projet :

```sh
sh tools/release/make_release.sh windows
sh tools/release/make_release.sh linux
```

Elle exporte le jeu dans `builds/`, écrit les licences et fabrique l'archive dans `release/`
(`.zip` pour Windows ; `.tar.gz` pour Linux, qui garde le droit d'exécution). Les réglages sont dans
`export_presets.cfg` (le jeu dans un `.pck` à côté du programme, sans les tests, GUT ni les
documents), le numéro de version dans `project.godot`. Ajouter ensuite une ligne au tableau
ci-dessus. Pour Steam, voir `docs/steam/README.md`.
