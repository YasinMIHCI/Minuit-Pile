# Les images de la page Steam

Steam demande beaucoup d'images, à des tailles précises. Celles marquées **fait** existent déjà
dans `docs/steam/images/` ; les autres sont à faire dessiner (Higgsfield, ou un graphiste),
avec les prompts ci-dessous. **Règle de Steam : sur les capsules, seulement le nom du jeu et
l'image** (pas de « Bientôt », pas de note, pas de prix).

Le style commun : affiche Art déco des années 30, polar illustré, contours noirs encrés, aplats
de couleur, or (#D4A64A), bordeaux (#8B1A1A), crème (#F3EAD2) et nuit bleu-noir (#08090F). Le
titre en lettres Art déco hautes et fines (la police du jeu est Limelight, licence OFL : on peut
l'utiliser pour le logo).

| Image | Taille (pixels) | Où elle sert | État |
|---|---|---|---|
| Capsule d'en-tête | 920 × 430 | haut de la page, listes | à faire |
| Petite capsule | 462 × 174 | recherches, listes | à faire |
| Capsule principale | 1232 × 706 | page d'accueil de Steam | à faire |
| Capsule verticale | 748 × 896 | soldes, page d'accueil | à faire |
| Fond de page (facultatif) | 1438 × 810 | derrière la page | à faire |
| Captures d'écran (5 au moins) | 1920 × 1080 | page du jeu | **fait** (8, provisoires) |
| Bibliothèque : capsule | 600 × 900 | bibliothèque du joueur | à faire |
| Bibliothèque : héros | 3840 × 1240 | haut de la fiche dans la bibliothèque | à faire |
| Bibliothèque : logo | 1280 × 720 (PNG transparent) | posé sur le héros | à faire |
| Icône de l'application | 256 × 256 (et 32 × 32) | bibliothèque, raccourcis | **fait** (`icon_256.png`) |
| Icône de la communauté | 184 × 184 | communauté Steam | **fait** (réduire `icon_256.png`) |
| Icônes des succès | 64 × 64, couleur + grise | succès (15) | à faire |

## Les captures d'écran
Fabriquées par le jeu lui-même : `sh tools/steam/make_screenshots.sh` (depuis Git Bash, dans le
dossier du projet). Une fenêtre s'ouvre huit fois, sans interface, et les images arrivent dans
`docs/steam/images/captures/`. **À refaire quand le décor dense (étape 7.20) sera posé** : les
pièces paraissent encore vides. Pour changer un angle : modifier la ligne `shot …` (pièce, heure,
direction du regard).

Conseils de Steam : montrer le jeu tel qu'on le joue (pas de dessin), la première capture est la
plus vue (mettre la plus belle : la salle de bal pleine, ou le hall), éviter les menus.

## Prompts pour les capsules (Higgsfield, format paysage ou portrait selon l'image)

**Capsule d'en-tête / principale (paysage)** :
> 1930s Art Deco poster illustration, noir comic style with bold black ink outlines and flat
> colors. A grand French manor at night seen from the gravel drive, warm golden light in tall
> windows, a vintage 1930s taxi at the iron gates. In the foreground, a gloved hand holds an
> open gold pocket watch whose hands point exactly to midnight. Sunburst rays behind the watch.
> Palette: midnight blue-black, gold, cream, deep burgundy. Leave clean space at the top for a
> title. No text, no letters, no watermark.

**Capsule verticale / capsule de bibliothèque (portrait)** :
> Vertical 1930s Art Deco poster, noir comic style, bold ink outlines, flat colors. A detective
> in a 1930s overcoat and fedora seen from behind, standing in a marble manor hall with a
> checkerboard floor and a grand staircase; a tall grandfather clock shows midnight; a single
> gunshot flash lights a balcony above. Gold, cream, burgundy, blue-black night. Empty space in
> the upper third for a title. No text, no letters, no watermark.

**Héros de bibliothèque (très large, 3840 × 1240)** :
> Ultra-wide 1930s Art Deco illustration, noir comic style, ink outlines, flat colors. A 1930s
> ballroom party at midnight: jazz band on a stage, couples in evening dress, champagne, a
> photographer with a flash camera, and a large clock above the stage at 12:00. Gold and cream
> light, deep blue-black shadows. Calm area in the center-left (the logo goes there). No text.

**Logo** : à faire à part, sur fond transparent : « Minuit Pile » (et « Midnight Sharp » pour la
version anglaise de la page) dans la police Limelight, en or avec un filet noir, une petite
montre à gousset à la place du point du « i ». Le logo est ensuite posé sur les capsules.

Les images générées doivent être citées dans la déclaration sur l'IA (`page_steam.md`).
