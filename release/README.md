# Minuit Pile : versions jouables

| Version | Date | Système | Fichier |
|---|---|---|---|
| Développement (phase 7 finie, avec les bruitages) | 15 décembre 2026 | Windows 64 bits | [MinuitPile_windows_2026-12-15.zip](MinuitPile_windows_2026-12-15.zip) (87 Mo) |

Le jeu se joue en entier, de 9h00 à minuit et quart, avec ses 9 fins. Il n'est pas fini : c'est
une version de test, avant le premier playtest.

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
sans les tests ni GUT). Ensuite, mettre `MinuitPile.exe`, `MinuitPile.pck`, `LISEZMOI.txt` et
`assets/CREDITS.csv` dans une archive `MinuitPile_windows_<date>.zip` (dossier `MinuitPile/`)
et ajouter une ligne au tableau ci-dessus.
