# Chaîne de fabrication des assets 3D

Ce document explique comment un modèle 3D (meuble, objet, personnage) arrive dans le jeu avec le bon style. Il complète `docs/architecture.md` §13.

```
 IA (Meshy, Tripo…)        sources/models/<nom>/      tools/blender/clean_asset.py      assets/models/…/<nom>.glb       world/props/<nom>.tscn
 ou bibliothèque CC0  ───►  fichier brut (ignoré    ───►  nettoyage automatique     ───►  import automatique avec   ───►  la scène de jeu (collision,
 (Poly Haven, Kenney…)      par Godot)                    dans Blender                    le cel-shading du jeu         interaction, emplacement)
```

Le premier meuble passé par toute la chaîne est le **fauteuil club Art déco** (`assets/models/props/armchair_deco/`), utilisé par `world/props/armchair.tscn` (salon et bureau).

---

## 1. Trouver ou générer un modèle

### Avec une IA spécialisée
Meshy, Tripo, Rodin ou Hunyuan3D génèrent un modèle à partir d'un texte ou d'une image. Toujours demander :
- un style **stylisé, peu de détails, couleurs unies** : le cel-shading et les contours encrés du jeu font le reste ;
- **pas de texture photo**, pas d'éclairage peint dans la texture (pas d'ombres ni de reflets dessinés) ;
- un objet **seul**, posé au sol, vu de face.

Modèle de prompt pour un meuble :
> Low-poly stylized 1930s Art Deco [objet : armchair / sideboard / floor lamp], simple clean shapes, flat solid colors, no texture detail, no baked lighting, single object, front view, game asset.

Modèle de prompt pour un personnage :
> Stylized 1930s [rôle : butler / lady in evening dress / police inspector], full body, T-pose, simple flat colors, no texture detail, low poly, game character, clean topology.

Pour un personnage, choisir l'option **auto-rig** (squelette humanoïde) de l'outil si elle existe.

### Dans une bibliothèque libre
- **Poly Haven** (polyhaven.com) : CC0, réaliste, à simplifier.
- **Kenney** (kenney.nl) et **Quaternius** (quaternius.com, poly.pizza) : CC0, déjà stylisés.
- **Sketchfab** : seulement avec le filtre de licence CC0 ou CC-BY (CC-BY : il faut citer l'auteur).

**Avant tout téléchargement, Claude te demande ton accord** (nom du fichier, source, taille, licence).

### Licences
Chaque fichier de `assets/` doit avoir une ligne dans `assets/CREDITS.csv` (chemin, titre, auteur, source, licence). Un test automatique (`tests/test_assets.gd`) refuse un fichier sans crédit. Steam demande aussi de déclarer l'usage d'IA générative : noter « généré par IA (outil) » dans la colonne auteur.

---

## 2. Budgets et règles de style

| Type | Triangles max | Dossier |
|---|---|---|
| Petit objet | 2 000 | `assets/models/props/` |
| Meuble | 10 000 | `assets/models/props/` |
| Personnage | 20 000 | `assets/models/characters/` |

- 1 unité = 1 mètre. Une porte fait 2,2 m de haut, un fauteuil 0,8 m, une table 0,75 m.
- Couleurs unies. Les textures, s'il y en a, font au plus 1024 × 1024 pixels (le script les réduit).
- Les matériaux brillants (laiton, verre, vernis) gardent un petit reflet net. Le reste est mat.

---

## 3. Nettoyer le modèle dans Blender

On range le fichier brut dans `sources/models/<nom>/` (ce dossier est ignoré par Godot), puis on lance le script de nettoyage. Dans PowerShell, depuis le dossier du projet :

```powershell
& "C:\Program Files\Blender Foundation\Blender 5.0\blender.exe" -b --factory-startup --python tools/blender/clean_asset.py -- sources/models/lampe/lampe_brute.glb assets/models/props/lampe/lampe.glb --height 1.6
```

Options :
- `--height 1.6` : la hauteur voulue, en mètres (sans cette option, la taille d'origine est gardée) ;
- `--kind character` : pour un personnage (garde le squelette et les animations) ;
- `--max-tris 4000` : un budget plus petit que celui du type ;
- `--turn 0` : si le modèle se retrouve de dos dans Godot (par défaut le script le tourne de 180°, parce qu'un modèle glTF regarde normalement vers +Z alors que nos meubles regardent vers -Z).

Le script affiche un rapport : nombre de triangles avant et après, taille en mètres, matériaux, textures.

Ce qu'il fait : garder les maillages (et le squelette d'un personnage), appliquer rotation et échelle, fusionner les points en double, recalculer les normales, réduire les triangles au-dessus du budget, poser l'origine au sol au centre, simplifier les matériaux (couleur de base et sa texture), exporter en `.glb`.

---

Options pour les modèles d'IA (millions de triangles) :
- `--max-tris 8000` : le budget ; la réduction se fait en plusieurs passes.
- `--texture 2048` : garde une grande texture (1024 sinon), pour un grand meuble qu'on voit de près ;
- `--glow 0.72 0.45` : les faces claires (clarté > 0,72) au-dessus de 45 % de la hauteur deviennent
  un abat-jour lumineux (lampes, appliques).
- `--split 0.56` : réduit séparément le bas et le haut (un abat-jour plissé prenait tous les
  triangles du pied).

Après le premier import, mettre les textures extraites en `compress/mode=2` (VRAM compressée), avec
`mipmaps/generate=true` et `process/size_limit=1024` pour un petit objet. Un objet collé au mur ou
minuscule ne fait pas d'ombre : l'ajouter à `NO_SHADOW` dans `tools/import/asset_post_import.gd`
(puis effacer ses fichiers dans `.godot/imported/` pour forcer le réimport).

## 4. L'import dans Godot

On ne règle rien : le script `tools/import/asset_post_import.gd` est appliqué à chaque modèle importé (réglage par défaut de l'importeur, dans `project.godot`). Pour tout ce qui est dans `res://assets/models/` :
- chaque matériau devient le cel-shading du jeu (`ToonMaterial`), avec la même couleur et la même texture ;
- les objets projettent des ombres.

**Textures : toujours compressées pour la carte graphique.** Une texture d'un modèle (pas de
l'interface) doit être importée en « VRAM Compressed » : dans Godot, la sélectionner, onglet
Import, *Compress → Mode : VRAM Compressed*, puis « Réimporter ». Sans ça, elle prend 4 à 6 fois
plus de mémoire vidéo, et les petits PC n'en ont pas beaucoup (les textures des 30 personnages
passaient de 225 à environ 40 Mo). Pour celles des personnages, le test `tests/test_low_end.gd` le vérifie.

**Vérifier** : ouvrir le `.glb` dans Godot (double-clic) : il doit avoir les ombres en aplats. Les contours encrés n'apparaissent qu'en jeu (c'est un effet de la caméra du joueur).

---

## 5. En faire un objet du jeu

Le `.glb` n'est que l'apparence. On le place dans une scène de `world/props/` qui ajoute le reste. Exemple, `world/props/armchair.tscn` :

```
Armchair (StaticBody3D, couche 1 « monde »)
├── CollisionShape3D   une boîte simple, un peu plus haute que le meuble
├── Visual
│   └── Model          le .glb
├── SeatPoint          où se placent les yeux quand on s'assoit
└── Interactable       zone visée (« E : S'asseoir »)
    └── Seat           le comportement
```

Pour changer l'apparence d'un meuble existant, il suffit de remplacer `Visual/Model` : les emplois du temps, les spots et les interactions ne bougent pas.

### Les bruitages (étape 7.14)
Dans `assets/audio/sfx/`, nommés `<jeu>_<n>.ogg` (`step_wood_0.ogg`, `door_close_3.ogg`…), en OGG mono au volume normalisé (ffmpeg). `Sfx.SETS` (`systems/audio/sfx.gd`) donne le nombre de variantes de chaque jeu : en ajouter une, c'est poser le fichier suivant et augmenter le nombre. Chaque fichier a sa ligne dans `assets/CREDITS.csv` (même titre pour toutes les variantes d'un jeu : l'écran des crédits n'en affiche qu'une). Les archives brutes sont dans `sources/downloads/sfx_*` (ignoré par Git).

### Les meubles et objets faits par script (étape 7.12)
Les meubles, luminaires, voitures et objets-indices du manoir sont fabriqués par
`tools/blender/make_props.py` (des formes simples dans le style du jeu, rien de téléchargé) :

```powershell
& "C:\Program Files\Blender Foundation\Blender 5.0\blender.exe" -b --factory-startup --python tools/blender/make_props.py -- --only piano_grand,chair_dining --preview C:\temp\apercus
```

- Sans `--only`, tous les modèles sont refaits. `--preview` enregistre une image de chacun (vue de trois quarts face).
- Chaque modèle va dans `assets/models/props/<id>/<id>.glb`, avec sa ligne dans `assets/CREDITS.csv` (licence « propriété du projet »).
- Le générateur du manoir les pose avec `BlockProps.model(...)` : si le `.glb` manque, le meuble garde ses blocs de la maquette. Après un changement : relancer l'import, puis `tools/manor/build_manor.gd`.
- Les fichiers dont le nom commence par `light_` (luminaires) ne font pas d'ombre : leur lampe est dedans.
- Une place assise pour les personnages : un nœud `NpcSeat` (`world/props/npc_seat.gd`) posé au milieu de l'assise, à sa hauteur.

---

### Les plantes du parc (étape 8.7 quater)
`python tools/garden/make_plants.py [noms]` écrit les 17 plantes de `assets/models/garden/` (sans Blender : le
script fabrique directement le `.glb`). Les couleurs sont dans les sommets ; la transparence de la couleur dit
de combien la plante plie au vent, et `UV.x` si sa couleur suit la teinte donnée par le parc. Ensuite :
relancer l'import, puis `tools/manor/build_manor.gd`.

### Un meuble qui s'ouvre (étape 8.7 quater)
Le modèle reste d'un seul bloc. On décrit ses tiroirs et ses portes dans `world/props/furniture_parts.gd`
(la façade de chaque partie, en mètres) ; à l'import, une version démontée est ajoutée à côté, cachée.
Après un changement : réimporter le modèle, puis relancer `tools/manor/build_manor.gd`.

## 6. Les personnages
Depuis l'étape 7.11, les personnages du manoir sont fabriqués par `tools/blender/make_characters.py` (corps, coiffures et animations de Quaternius, CC0, rangés dans `sources/models/quaternius/`) : un modèle par personnage dans `assets/models/characters/<id>/`, tous sur le même squelette, et une bibliothèque d'animations partagée (`assets/models/characters/shared/character_animations.glb`). `--only master,wife` refait seulement ces personnages, `--preview <dossier>` enregistre des images de face et de profil. Ce qui suit décrit l'ancienne méthode, toujours valable pour un modèle téléchargé à part.

Premier exemple : le majordome (`characters/test_butler/test_butler.tres`) utilise « Man in Suit » de Quaternius (CC0), nettoyé avec :

```powershell
& "C:\Program Files\Blender Foundation\Blender 5.0\blender.exe" -b --factory-startup --python tools/blender/clean_asset.py -- sources/models/man_in_suit/man_in_suit_raw.glb assets/models/characters/man_in_suit/man_in_suit.glb --kind character --height 1.75
```

- **Brancher le modèle** : dans la fiche du personnage (`characters/<id>/<id>.tres`), glisser le `.glb` dans le champ **Model**. Sans modèle, le personnage reste une capsule de couleur.
- **Animations** : `CharacterAnimator` cherche dans le modèle une animation dont le nom contient « walk » (il marche), « idle » (il attend ou parle), ou le nom de son activité (« polish », « read »…) s'il y en a une. Les noms comme `HumanArmature|Man_Walk` marchent tels quels.
- Pour un personnage, le script **n'applique pas** l'échelle au squelette (ça fausserait les animations) : elle reste sur le nœud du squelette, Godot la lit telle quelle.

- **Un seul squelette pour tous** : humanoïde standard (celui de Mixamo, d'AccuRIG ou de Quaternius). Godot le reconnaît avec le profil `SkeletonProfileHumanoid`, ce qui permet de partager les animations entre tous les personnages.
- Dans Godot, onglet Import du `.glb` : « Skeleton3D » → « Retarget » → « Bone Map » → profil `SkeletonProfileHumanoid`. Les os doivent tous être reconnus (en vert).
- Dossier : `assets/models/characters/<id_du_personnage>/`.

---

## 7. Problèmes fréquents

| Problème | Solution |
|---|---|
| Le modèle est de dos | relancer le nettoyage avec `--turn 0` |
| Il est minuscule ou géant | relancer avec `--height` (en mètres) |
| Il est tout gris | le modèle n'avait pas de matériau : en ajouter un dans Blender (couleur de base) |
| Trop de contours noirs sur le modèle | trop de petits détails : baisser `--max-tris`, ou simplifier dans Blender |
| « n'a pas de ligne dans assets/CREDITS.csv » | ajouter la ligne de crédit du fichier |
| Le personnage glisse sans bouger les jambes | son animation de marche ne contient pas « walk » dans son nom : la renommer dans Blender |

---

## 8. Les polices
Polices libres (licence OFL) dans `assets/fonts/<famille>/`, chacune avec son fichier `OFL.txt` (obligatoire : la licence doit accompagner la police). `DecoStyle` (`ui/theme/deco_style.gd`) les charge ; si un fichier manque, une police de Windows la remplace. Pour en changer une, remplacer le fichier et le chemin en haut de `deco_style.gd`, et mettre à jour `assets/CREDITS.csv`.

## Fabriquer un modèle par script, d'après une image

Pour un meuble ou un objet aux formes nettes, `tools/blender/decor_kit.py` donne des matières (bois,
marbre, métal, tissu, verre), des formes (balayages, nappes, pièces tournées) et la cuisson de tout
le détail dans une seule texture. Pour une sculpture, `tools/blender/clay.py` modèle des volumes qui
se fondent ; la version très fine est ensuite peinte sur une version légère.

- `make_decor_lot2.py` à `make_decor_lot6.py` et `make_sculptures.py` écrivent `sources/models/<id>/<id>.glb`. Options :
  `--only a,b`, `--preview <dossier>` (une image de chacun), `--fast` (essai rapide).
- Ensuite `clean_asset.py`, comme pour un modèle d'IA.
- **Traits d'encre** : un objet de `assets/models/props/` qui a une texture reçoit `soft_lines`
  (`asset_post_import.gd`) : l'encre trace sa silhouette et presque pas ses arêtes, sinon un visage ou
  des cannelures deviennent noirs. Si l'on change ce script d'import, effacer
  `.godot/imported/<nom>.glb-*` pour que Godot refasse l'import.
- **Textures** : dans le `.jpg.import`, `compress/mode=2` (VRAM), sinon la mémoire vidéo grimpe.
- **Beaucoup d'exemplaires dans une pièce** : rien à faire, `ManorBuilder._share_copies` dessine d'un seul
  coup tout modèle posé au moins deux fois dans une pièce. Dehors, on n'en regroupe que quelques-uns
  (`REPEATED_OUTDOORS` : la balustrade), sinon tout le jardin serait dessiné dès qu'on en voit un bout.
- **Deux sols ne se superposent jamais** (`ManorPlan._surfaces`) : en OpenGL, la lune les éclairerait deux
  fois et des rayures scintilleraient (test `test_ground_surfaces_never_overlap`).
