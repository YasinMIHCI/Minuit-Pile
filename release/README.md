# Minuit Pile : versions jouables

| Version | Date | Système | Fichier |
|---|---|---|---|
| 0.9.1 (jouable sur les petits PC : 4 niveaux de qualité, qualité automatique, mode compatibilité OpenGL) | 17 décembre 2026 | Windows 64 bits | [MinuitPile_windows_0.9.1.zip](MinuitPile_windows_0.9.1.zip) (79 Mo) |

Le jeu se joue en entier, de 9h00 à minuit et quart, avec ses 9 fins, au clavier et à la souris
ou à la manette. C'est la version de test avant la sortie : le décor du manoir sera encore
enrichi. (Les versions précédentes restent dans l'historique Git.)

**Si le jeu rame** : la qualité de l'image se règle toute seule (selon la carte graphique, puis
elle baisse d'un cran si le jeu rame). Options → « Qualité de l'image » (0 minimale, 1 basse,
2 moyenne, 3 haute) pour la choisir soi-même. Sur un vieux PC : Options → « Mode compatibilité
OpenGL », puis relancer le jeu (sans Vulkan, le jeu y passe tout seul).

## Jouer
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

Le mode d'emploi complet (touches, crédits) est dans [LISEZMOI.txt](LISEZMOI.txt), aussi
présent dans l'archive.

## Refaire une version
Il faut les modèles d'export de Godot 4.7.2 (Éditeur → Gérer les modèles d'export).
Depuis le dossier du projet :

```powershell
& "C:\Users\yasmi\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --export-release "Windows" builds/windows/MinuitPile.exe
```

Le réglage « Windows » est dans `export_presets.cfg` (le jeu dans un `.pck` à côté du `.exe`,
sans les tests, GUT ni les documents). Puis écrire les licences :

```powershell
& "C:\Users\yasmi\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tools/release/write_licenses.gd -- "$PWD/builds/windows/LICENCES.txt"
```

Ensuite, mettre `MinuitPile.exe`, `MinuitPile.pck`, `LICENCES.txt`, `LISEZMOI.txt` et
`assets/CREDITS.csv` dans une archive `MinuitPile_windows_<version>.zip` (dossier `MinuitPile/`)
et ajouter une ligne au tableau ci-dessus. Pour Steam, voir `docs/steam/README.md`.
