# Le décor par IA : Higgsfield → Meshy → le jeu

Version 1.0, 15 décembre 2026. Objectif : un manoir aussi **dense et détaillé** que les jeux
de référence (beaucoup d'objets, d'architecture, de tableaux), mais avec **notre** identité :
un manoir Napoléon III rénové en Art déco en 1930 (`docs/conception.md` §6). On prend à Blue
Prince son niveau de détail, pas son apparence.

Le chemin : **Higgsfield** fait une image 2D à partir d'un prompt → **Meshy** en fait un modèle
3D → Claude le nettoie, le met à la bonne taille et le pose dans le manoir.

**État au 2026-12-24.** Les modèles déposés viennent de Hunyuan3D (Tencent) et non de Meshy : même
chemin. Sont dans le jeu : `light_wall_sconce`, `radiator_cast_iron`, `light_table_lamp`,
`vase_flowers_tall`, `vase_flowers_small`, `plant_fern_stand`, `mirror_deco`, `manor_shell` (la
façade, voir §3.0), et trois objets refaits par script d'après les images de l'utilisateur
(`tools/blender/make_decor_raw.py`) : `console_deco`, `chair_side`, `book_stack`. Où ils sont :
`ManorPlan._decor_props()` ; les radiateurs et les appliques se placent tout seuls
(`ManorBuilder._build_wall_decor`). **À vérifier avant la sortie** : les conditions d'utilisation du
site 3d.hunyuan.tencent.com (la licence des modèles Hunyuan3D ouverts exclut l'Union européenne).

---

## 1. Ce que Meshy sait faire, et ce qu'il ne sait pas faire

| Meshy sait faire | Meshy ne sait pas faire |
|---|---|
| Un **objet** à partir d'une image : un meuble, une statue, un lustre, une plante. C'est là qu'il est le meilleur. | Un **intérieur** : il fabrique l'extérieur d'une forme pleine, comme une sculpture. Une image du manoir ne lui montre pas les pièces, il ne peut pas les inventer. |
| La **coque extérieure** du manoir (façades, toit), à regarder depuis le jardin ou l'allée. | Des pièces où l'on marche, des portes qui s'ouvrent, des murs droits au centimètre près. |
| | Du détail de près : une texture de 2 000 à 4 000 pixels pour un bâtiment de 50 m, c'est flou quand on a le nez dessus. |

**Donc :**
- **L'intérieur reste celui du jeu.** Les murs, les sols, les escaliers, les portes et les fenêtres
  sont fabriqués par `tools/manor/build_manor.gd` d'après le plan (`docs/plan_complet.md`).
  C'est ce qui fait marcher les emplois du temps, les spots, les zones privées et les passages secrets.
- **Ce qui rendra le manoir riche, c'est le décor posé dedans** : une soixantaine d'objets
  (§4), des tableaux et des tapis (§5). C'est là que Meshy sert le plus.
- **La coque extérieure** (§3) est un bonus pour la vue depuis le jardin et l'allée. Son prompt
  donne les mesures exactes du plan, pour que les pièces du jeu tiennent pile dedans.

---

## 2. Le chemin d'un objet, étape par étape

1. **Higgsfield** : coller le prompt de l'objet (§4) dans le modèle de prompt (§4.1). Format
   carré (1:1), la meilleure qualité. Générer 2 ou 3 images, garder la plus nette, celle où
   l'objet est entier et bien de face (trois quarts).
2. **Meshy** : « Image to 3D », déposer l'image.
   - Symétrie : **activée** pour un meuble symétrique (lit, armoire, chaise), sinon automatique.
   - Nombre de triangles visé : **2 000** pour un petit objet (vase, livres, lampe), **10 000** pour
     un meuble (`docs/pipeline_assets.md` §2). Le script de nettoyage réduit de toute façon.
   - Texture : oui. Les options « PBR », métal et rugosité ne servent pas : le jeu garde
     seulement la couleur.
   - Télécharger en **GLB**.
3. **Ranger** : le `.glb` et l'image dans `sources/models/<id>/`, avec l'`id` du tableau
   (exemple : `sources/models/radiator_cast_iron/radiator_cast_iron.glb`). Ce dossier est ignoré
   par Godot.
4. **Dire à Claude** les `id` déposés. Claude lance le nettoyage (`tools/blender/clean_asset.py`,
   à la hauteur du tableau), range le modèle dans `assets/models/props/<id>/<id>.glb`, ajoute la
   ligne de crédit, le pose dans les pièces et reconstruit le manoir.

**Un modèle Meshy peut remplacer un modèle fait par script** : il suffit de lui donner le même
`id` (la liste est dans `assets/models/props/`, par exemple `armchair_deco`, `piano_grand`,
`light_chandelier`). Le générateur du manoir prend le nouveau `.glb` à la même place.

**Licences.** Vérifie les conditions de ton offre Higgsfield et Meshy (usage commercial,
propriété des modèles ; il nous semble que l'offre gratuite de Meshy publie les modèles sous
CC BY 4.0, avec obligation de citer Meshy). Dans `assets/CREDITS.csv`, l'auteur sera
« généré par IA (Higgsfield + Meshy) » : Steam demande de déclarer l'usage d'IA générative.

---

## 3. La coque extérieure du manoir

### 3.0 Ce qui a été fait avec `manor_shell`
Le modèle reçu a son entrée au milieu, des fenêtres peintes et des ailes qui tomberaient sur la
cour : posé tel quel, rien ne serait en face des vraies portes. `tools/blender/make_facade.py` le
découpe donc en 12 morceaux (encadrements, entrée, corniche, bandeau, soubassement, chaînages,
fronton à horloge, toits) dans `assets/models/building/manor_facade/`, et
`tools/manor/facade_builder.gd` les pose autour des vraies ouvertures du plan
(`ManorPlan._facade()`). On voit donc les vraies pièces à travers les fenêtres.

### 3.1 Image 1 : la façade d'entrée, vue du sud-est (format 16:9)
Copier tel quel dans Higgsfield :

```text
Three-quarter aerial view, about 30 degrees from above, of a large French country manor built
in the 1860s (Napoleon III / Second Empire) and modernized in 1930 with Art Deco details, seen
from the south-east corner so that the main entrance facade and the right (east) side are both
fully visible. One isolated building on a plain pure white background, the whole building in
frame with a margin around it, nothing cropped. No trees, no people, no cars, no fog, no
landscape: only a thin flat stone plinth around the base.

Exact massing (1 unit = 1 meter), please respect these proportions:
- Main front range: 44 m long, 12 m deep, two full storeys. Ground floor 4.5 m tall, upper floor
  3.6 m tall, top of the walls 8.5 m above the ground floor. The whole house stands on a 0.6 m
  high stone plinth.
- The front is ASYMMETRIC: the central entrance pavilion is not in the middle. To its left, a
  short wing 10 m long with 2 window bays. To its right, a long wing 22 m long with 4 window
  bays spaced 5.5 m apart.
- Central entrance pavilion: 12 m wide, slightly projecting, taller than the rest because the
  entrance hall inside is double height (walls 9.6 m high). Three bays: one tall window, the
  entrance door, one tall window, on both levels. Double entrance door 1.6 m wide and 2.8 m
  tall, reached by 4 wide stone steps. Above the door, an Art Deco sunburst motif in bronze.
  At the top of the pavilion, a stepped Art Deco attic with a round clock.
- Windows: tall French windows 1.4 m wide and 2.4 m tall, sill 0.9 m above each floor, cream
  painted frames with small panes, a narrow transom on top. Ground floor and upper floor
  windows exactly aligned in vertical bays.
- Right (east) side, 12 m deep: two windows on the ground floor, one on the upper floor. Behind
  it, a lower one-storey service wing (10 m wide, 16 m long, 3.5 m high) with a big brick
  kitchen chimney, a plain service door, a small slate-roofed stair going down to a cellar
  door, and at its far end a narrow two-storey stair tower (4 x 6 m).
- Behind the main range (visible above the roofs): a tall single-volume ballroom (20 x 12 m,
  9 m high) with a hipped roof, and a two-storey west wing (10 x 12 m).
- Roof: slate mansard roof with zinc ridge lines, small round dormer windows, tall stone
  chimneys at both ends of the main range.

Materials and style: pale cream limestone ashlar walls with fine joints, a stone band between
the two floors, a stepped Art Deco cornice with a thin chevron frieze under the roof, slate-blue
roof, cream window frames, bronze and brass details. Stylized 3D game asset concept, clean
simple shapes, crisp straight edges, flat solid colors, even flat daylight with NO cast shadows,
no strong lighting, no reflections, no ink outlines, no text, no watermark. Very little
perspective distortion, almost orthographic.
```

### 3.2 Image 2 : le côté jardin, vue du nord-ouest (format 16:9)
Dans Higgsfield, donner l'image 1 comme **image de référence**, puis :

```text
The SAME manor as in the reference image: same materials, colors, roof, windows and
proportions. Now seen from the north-west corner (the garden side and the left (west) side),
three-quarter aerial view about 30 degrees from above, plain pure white background, whole
building in frame, nothing cropped, no trees, no people.

What this side shows (1 unit = 1 meter):
- From right to left along the garden facade: the two-storey west wing (10 m, two tall windows
  on the ground floor, one on the upper floor); then the tall ballroom (20 m long, 9 m high)
  with, on the ground, two glazed double doors (2 m wide, 3.2 m tall) alternating with two
  tall windows, and four smaller windows high up; then a narrow two-storey block (4 m); then
  the low one-storey service wing with a kitchen window, and the narrow two-storey stair tower.
- Attached to the back of the west wing, on the left: a one-storey glass-and-iron
  conservatory (10 m wide, 12 m long, 4.3 m high) with a curved glass roof, white painted
  iron frames, a glazed door opening onto the terrace.
- Along the conservatory, the west wing and the ballroom: a stone terrace 40 m long and 6 m
  deep, 0.6 m above the garden, with a stone balustrade and a central flight of steps down to
  the garden.
- The west side of the main range (12 m deep): two windows on the ground floor and four on the
  upper floor (one of them a small bathroom window).

Same rendering as the reference: stylized 3D game asset concept, clean shapes, flat solid
colors, flat even daylight, no cast shadows, no reflections, no outlines, no text.
```

### 3.3 Dans Meshy
- Si Meshy propose **« Multi-image to 3D »** : déposer les deux images. Sinon « Image to 3D »
  avec l'image 1 (l'arrière sera deviné, souvent mal : refaire avec l'image 2 seule permet de
  comparer).
- Symétrie : **désactivée** (la façade est asymétrique). Le plus de triangles possible.
- Ranger le `.glb` et les images dans `sources/models/manor_shell/`.

### 3.4 Ce que Claude fera de la coque
- La mettre à l'échelle (façade de 44 m) et l'aligner sur les murs du jeu.
- **Déplacer les fenêtres du plan** pour qu'elles tombent sur les fenêtres de la coque (Meshy
  ne respectera pas les mesures au centimètre ; c'est le plan qui s'adapte, c'est facile).
- Percer la coque aux portes (entrée, serre, service, cuisine, cave).
- Cacher la face extérieure des murs du jeu derrière la coque. De l'intérieur, rien ne change.
- Le perron, la porte d'entrée et les fenêtres restent ceux du jeu (on les voit de près).

---

## 4. Le décor qui manque

**Les six lots sont posés (2026-12-24).** Il reste les tableaux et les tapis (§5). Les lots étaient
rangés **par effet sur l'image**.

### 4.1 Le modèle de prompt d'un objet
Remplacer `[OBJET]` par la colonne « Prompt » du tableau :

```text
[OBJET]. Furniture and decor of a wealthy French manor near Paris in 1937, 1930s French Art
Deco taste (in the spirit of Ruhlmann and Süe et Mare). Single object, centered, the entire
object visible with a margin, three-quarter front view from slightly above, on a plain pure
white background, no floor, no ground shadow, nothing else in the image. Stylized 3D game
asset: clean simple shapes with readable details, flat solid colors (no texture noise, no
photographic wood grain), no baked lighting, no reflections, no outlines, no text, no logo.
```

### 4.2 Lot 1 : ce qui se voit partout

| id | Quoi | Hauteur | Combien | Où | Prompt |
|---|---|---|---|---|---|
| `radiator_cast_iron` | radiateur en fonte | 0,8 m | ~35 | sous les fenêtres des pièces et des chambres | Ornate 1930s cast-iron column radiator, about 1.1 m wide, painted ivory, small brass valve, on short feet |
| `light_wall_sconce` | applique | 0,45 m | ~50 | partout sauf le service | Art Deco wall sconce: stepped brass back plate holding an upward fan-shaped frosted glass shade |
| `light_table_lamp` | lampe de table | 0,6 m | ~25 | salon, fumoir, bibliothèque, chambres | Art Deco table lamp: stepped black lacquer and brass base, cream pleated drum shade |
| `vase_flowers_tall` | grand bouquet | 1,1 m | 10 | hall, salon, salle de bal, salle à manger | Tall ribbed celadon porcelain vase holding a generous bouquet of white lilies, roses and greenery |
| `vase_flowers_small` | petit bouquet | 0,45 m | 20 | tables, consoles, chambres | Small round glass vase with a bunch of autumn flowers (chrysanthemums and dahlias) |
| `plant_fern_stand` | fougère sur sellette | 1,2 m | 12 | hall, salon, couloirs, serre | Lush Boston fern in a ceramic pot standing on a slender dark wood plant stand |
| `console_deco` | console | 0,85 m | 10 | hall, couloirs, salon | Art Deco wall console table, half-moon top in dark Macassar ebony with a brass edge, two curved legs joined by a stretcher |
| `mirror_deco` | miroir mural | 1,1 m | 10 | au-dessus des consoles et des cheminées, chambres | Art Deco wall mirror with a stepped gilded wooden frame and a sunburst crest at the top |
| `chair_side` | chaise d'appoint | 0,95 m | 16 | couloirs, chambres, hall | 1930s side chair, dark wood frame with a fan-shaped back, seat upholstered in burgundy velvet |
| `bookcase_full` | bibliothèque pleine | 2,4 m | 12 | bibliothèque, bureau, salon, fumoir | Open walnut Art Deco bookcase 1.4 m wide, four shelves packed with leather-bound books of varied colors and heights, a few lying flat, a small bronze figurine |
| `book_stack` | pile de livres | 0,25 m | 25 | tables, sol, chambres | Stack of five old leather-bound books of different sizes and colors, slightly misaligned |

### 4.3 Lot 2 : le hall, le salon, la salle de bal, la salle à manger

**Fait le 2026-12-24** : les 18 modèles sont fabriqués par script d'après les images de l'utilisateur
(rangées dans `sources/models/<id>/`) et posés dans le manoir. Meubles et vaisselle :
`tools/blender/make_decor_lot2.py` ; bustes et bronze : `tools/blender/make_sculptures.py`. Les trois
sculptures sont un peu moins fines que ce que ferait Hunyuan3D (visages, drapés) : pour les remplacer,
déposer un nouveau `.glb` dans leur dossier, puis le passer dans `clean_asset.py`. Posés : 38 pilastres,
18 chaises de bal, 7 guéridons (dont 3 sur la galerie), 9 gaines de marbre, 1 seule table à jeu (fumoir).

| id | Quoi | Hauteur | Combien | Où | Prompt |
|---|---|---|---|---|---|
| `bust_ancestor` | buste d'ancêtre | 0,75 m | 4 | hall, bibliothèque | White marble bust of a stern 19th-century French gentleman with side whiskers and a high collar, on a small square base |
| `bust_lady` | buste de dame | 0,7 m | 2 | hall, salon | White marble bust of an elegant 19th-century woman with her hair in a chignon, on a small square base |
| `pedestal_marble` | colonne-piédestal | 1,1 m | 8 | sous les bustes et les bronzes | Fluted green-veined marble pedestal column with a square brass-trimmed top |
| `statue_deco_bronze` | bronze Art déco | 0,8 m | 3 | hall, salon, bureau | 1930s Art Deco bronze sculpture of a slender dancer with a greyhound, on a black marble stepped base |
| `hall_bench` | banquette | 0,55 m | 2 | hall | Long Art Deco hall bench, 1.6 m, dark wood with a button-tufted dark green velvet seat |
| `umbrella_stand` | porte-parapluies | 0,65 m | 1 | hall | Brass and black enamel umbrella stand holding two umbrellas and a walking cane |
| `pilaster_deco` | pilastre | 4,3 m | ~30 | hall, salon, salle de bal | Flat Art Deco wall pilaster 0.5 m wide, cream stucco with vertical flutes and a stepped gilded capital, flat back (it stands against a wall) |
| `display_cabinet` | vitrine | 1,8 m | 2 | salon, salle à manger | Art Deco walnut display cabinet with glass doors, shelves of porcelain plates, cups and a silver tea set |
| `card_table` | table à jeu | 0,75 m | 2 | salon, fumoir | Square card table with a green felt top, scattered playing cards, poker chips and an ashtray |
| `cocktail_table` | guéridon nappé | 0,75 m | 8 | salle de bal | Small round cocktail table covered with a white tablecloth down to the floor, two champagne coupes and an ashtray on it |
| `chair_ballroom` | chaise de bal dorée | 0,95 m | 24 | salle de bal | Gilded ballroom chair with a slender back and a red velvet seat |
| `champagne_buffet` | buffet de champagne | 1,4 m | 1 | salle de bal | Buffet table with a white tablecloth, a pyramid of champagne coupes, a silver ice bucket with two bottles |
| `mirror_tall` | grand miroir doré | 2,8 m | 4 | salle de bal | Tall narrow gilded wall mirror with an Art Deco stepped arch top |
| `bandstand_sunburst` | fond d'estrade | 3,5 m | 1 | salle de bal (estrade) | Flat Art Deco bandstand backdrop panel, a large gold and ivory sunburst fan with stepped edges |
| `sideboard_deco` | enfilade | 0,95 m | 2 | salle à manger | Long Art Deco sideboard in Macassar ebony with ivory inlays, four doors, black plinth, a silver tea set on top |
| `candelabra` | candélabre | 0,6 m | 4 | salle à manger, salon | Five-branch silver candelabra with white candles |
| `table_setting` | couvert complet | 0,25 m | 12 | table de la salle à manger | One formal dinner place setting as a single object: white porcelain plate with a gold rim, folded napkin, silver cutlery, three crystal glasses |
| `serving_trolley` | desserte | 0,9 m | 2 | salle à manger, salon | Two-tier Art Deco serving trolley in chrome and black glass, with a coffee pot and cups |

### 4.4 Lot 3 : le fumoir, la bibliothèque, le bureau

**Fait le 2026-12-24** : les 10 modèles fabriqués par script (`tools/blender/make_decor_lot3.py`) d'après
les images de l'utilisateur, posés dans le manoir. 

| id | Quoi | Hauteur | Combien | Où | Prompt |
|---|---|---|---|---|---|
| `bar_cart` | chariot à alcools | 0,9 m | 1 | fumoir | Brass bar cart with crystal decanters of whisky and cognac, glasses and a soda siphon |
| `humidor_cabinet` | cave à cigares | 1,3 m | 1 | fumoir | Tall mahogany cigar humidor cabinet with a glass door and cigar boxes inside |
| `cue_rack` | râtelier de queues | 1,7 m | 1 | fumoir | Wall-mounted wooden billiard cue rack holding six cues, with a small bead scoreboard |
| `antlers_trophy` | trophée de cerf | 0,7 m | 3 | fumoir, couloir de la famille | Stag antlers mounted on a carved oak shield-shaped wall plaque |
| `ashtray_stand` | cendrier sur pied | 0,7 m | 4 | fumoir, salon, salle de bal | Art Deco standing ashtray: chrome column on a round black base, glass bowl |
| `library_ladder` | échelle de bibliothèque | 2,6 m | 1 | bibliothèque | Wooden library ladder with brass hooks at the top, leaning, with a few books on one step |
| `globe_stand` | globe terrestre | 1,1 m | 2 | bibliothèque, bureau | Antique world globe on a carved wooden floor stand with a brass meridian ring |
| `map_cabinet` | meuble à cartes | 1,0 m | 1 | bibliothèque | Wide low map cabinet with many thin drawers and brass handles, rolled maps on top |
| `desk_minister` | bureau ministre | 0,8 m | 1 | bureau | Large Art Deco executive desk in dark walnut with a green leather writing top and drawers on both sides, a blotter and an inkwell |
| `filing_cabinet` | classeur | 1,3 m | 2 | bureau, loge | 1930s oak filing cabinet with four drawers and brass label holders |

### 4.5 Lot 4 : les chambres et les salles de bains

**Fait le 2026-12-24** : les 11 modèles fabriqués par script (`tools/blender/make_decor_lot4.py`) d'après
les images de l'utilisateur, posés dans le manoir. 

| id | Quoi | Hauteur | Combien | Où | Prompt |
|---|---|---|---|---|---|
| `bed_double` | lit double | 1,2 m | 6 | chambres du maître, de Madame, du député, du diplomate, du banquier, du docteur | Art Deco double bed 1.6 m wide with a tall curved walnut headboard, ivory satin bedspread, two pillows |
| `bed_single` | lit simple | 1,0 m | 3 | Julien, la journaliste, le photographe | Art Deco single bed with a walnut frame and a dark green bedspread |
| `nightstand` | table de chevet | 0,6 m | 14 | chambres | Small Art Deco walnut nightstand with one drawer and rounded corners |
| `wardrobe` | armoire | 2,1 m | 9 | chambres | Two-door Art Deco wardrobe in walnut veneer with a stepped top and a central mirror strip |
| `chest_drawers` | commode | 0,9 m | 8 | chambres | Art Deco chest of drawers with three curved drawers and ivory handles |
| `writing_desk` | petit bureau | 0,78 m | 6 | chambres | Small lady's writing desk with tapered legs, a leather blotter and an inkwell |
| `armchair_bergere` | bergère | 0,95 m | 8 | chambres | 1930s upholstered bergère armchair in pale rose fabric with a curved wooden frame |
| `trunk_travel` | malle de voyage | 0,6 m | 6 | chambres des invités, débarras | 1930s travel trunk in brown canvas with leather straps and brass corners, colorful round travel stickers with no readable text |
| `washbasin` | lavabo | 0,9 m | 2 | salles de bains | 1930s white porcelain pedestal washbasin with chrome taps |
| `toilet_1930` | WC à chasse haute | 2,0 m | 2 | salles de bains | 1930s toilet with a high wall-mounted wooden water tank and a pull chain |
| `towel_rail` | porte-serviettes | 0,9 m | 2 | salles de bains | Chrome standing towel rail with two folded white towels |

### 4.6 Lot 5 : le service, la cave, la chambre noire, la loge

**Fait le 2026-12-24** : les 13 modèles fabriqués par script (`tools/blender/make_decor_lot5.py`) d'après
les images de l'utilisateur, posés dans le manoir. 

| id | Quoi | Hauteur | Combien | Où | Prompt |
|---|---|---|---|---|---|
| `bell_board` | tableau des sonnettes | 0,7 m | 1 | office | 1930s servants' bell board: a glazed wooden wall box with a row of ten small flags behind little windows, blank labels |
| `dresser_kitchen` | vaisselier | 2,0 m | 1 | office | Tall painted wooden kitchen dresser, open shelves of white plates and cups, cupboards below |
| `copper_pans` | batterie de cuivre | 0,8 m | 2 | cuisine | Wall rack with hanging copper pots and pans of different sizes |
| `kitchen_table` | table de cuisine | 0,9 m | 1 | cuisine | Heavy scrubbed wooden kitchen work table with a marble pastry slab, bowls and a rolling pin |
| `sink_stone` | évier en pierre | 0,9 m | 1 | cuisine | Large stone kitchen sink on brick supports with a brass tap |
| `icebox` | glacière | 1,3 m | 1 | office | 1930s wooden icebox with nickel hinges and latches |
| `shelves_pantry` | étagère à provisions | 1,9 m | 3 | office, cuisine, cave | Wooden shelving unit with jars of preserves, tins, sacks of flour and baskets of onions |
| `crate_vegetables` | cagette de légumes | 0,35 m | 4 | cuisine, cave | Wooden crate full of potatoes, carrots and leeks |
| `wine_barrel` | tonneau | 1,0 m | 6 | cave | Oak wine barrel lying on a wooden cradle, with iron hoops |
| `photo_enlarger` | agrandisseur | 1,2 m | 1 | chambre noire | 1930s photographic enlarger: vertical column on a baseboard with a bellows head |
| `light_safelight` | lampe rouge | 0,3 m | 1 | chambre noire | Darkroom safelight lamp: small black metal box with a deep red glass front |
| `equipment_rack` | baie de radio | 1,8 m | 2 | loge | 1930s radio broadcasting equipment rack: black metal cabinet with dials, switches, glowing valves and meters |
| `microphone_1930` | micro sur pied | 1,6 m | 2 | loge, estrade de la salle de bal | 1930s ribbon microphone with a pill-shaped chrome head on a tall chrome floor stand |

### 4.7 Lot 6 : la serre, le jardin, le garage

**Fait le 2026-12-24** : les 14 modèles fabriqués par script (`tools/blender/make_decor_lot6.py`) d'après
les images de l'utilisateur, posés dans le manoir. `tire_stack` n'avait pas
d'image : il est fait d'après sa description. La statue du jardin est modelée par `make_sculptures.py`.

| id | Quoi | Hauteur | Combien | Où | Prompt |
|---|---|---|---|---|---|
| `plant_table` | table de rempotage | 0,9 m | 2 | serre | Wooden potting table with terracotta pots, seedlings, a trowel and a bag of soil |
| `wicker_armchair` | fauteuil en rotin | 0,9 m | 3 | serre, terrasse | White wicker armchair with a striped cushion |
| `wicker_table` | table en rotin | 0,7 m | 1 | serre | Small round white wicker table with a glass top |
| `citrus_planter` | oranger en caisse | 1,9 m | 6 | serre, terrasse | Small orange tree in a square white Versailles planter box |
| `orchid_pot` | orchidées | 0,5 m | 6 | serre | Potted white orchids in a celadon ceramic pot |
| `garden_urn` | vase Médicis | 1,5 m | 6 | terrasse, jardin | Stone Medici urn on a square pedestal, planted with trailing ivy |
| `garden_statue` | statue de jardin | 2,2 m | 3 | jardin | Weathered stone garden statue of a Greek nymph holding an amphora, on a plinth |
| `balustrade` | balustrade (2 m) | 1,0 m | ~30 | terrasse | Straight 2-meter section of stone balustrade: rail, base and seven turned balusters |
| `topiary_cone` | if taillé | 1,8 m | 8 | cour, jardin | Conical clipped yew topiary, dark green, growing from the ground |
| `bistro_set` | table et chaises de jardin | 0,9 m | 2 | terrasse | Green painted wrought-iron garden table with two matching chairs |
| `wheelbarrow` | brouette | 0,7 m | 1 | jardin | Old wooden wheelbarrow with dead leaves and a rake |
| `workbench_garage` | établi | 0,9 m | 1 | garage | Garage workbench with a vice, tools hanging on a pegboard, oil cans and rags |
| `jerrycan` | bidon d'essence | 0,45 m | 4 | garage | 1930s metal fuel can, olive drab |
| `tire_stack` | pile de pneus | 0,8 m | 2 | garage | Stack of three old whitewall car tires |

---

## 5. Les images 2D : tableaux et tapis (Higgsfield seulement)

Pas besoin de Meshy : Claude pose l'image dans un cadre doré (tableaux) ou sur le sol (tapis).
Ranger les images dans `sources/images/<id>.png`.

### 5.1 Les tableaux (format portrait 3:4 ou paysage 4:3)
Modèle :

```text
Oil painting on canvas, [SUJET], 19th-century French academic painting style, rich but
slightly muted colors, visible brush strokes. The canvas fills the whole image edge to edge,
straight-on front view, no frame, no wall, no signature, no text. An original painting, not a
copy of an existing artwork.
```

| id | Format | Sujet |
|---|---|---|
| `painting_ancestor_1` | 3:4 | portrait of a severe French industrialist of the 1860s in a black frock coat, seated, dark green background |
| `painting_ancestor_2` | 3:4 | portrait of an elegant lady of the Second Empire in a pale blue crinoline gown, standing by a column |
| `painting_ancestor_3` | 3:4 | portrait of a young cavalry officer of 1870 in a dark blue uniform, holding his kepi |
| `painting_landscape_1` | 4:3 | an autumn forest near Senlis with a misty clearing and a deer |
| `painting_landscape_2` | 4:3 | a quiet pond with willows in the Oise countryside at sunset |
| `painting_landscape_3` | 4:3 | a country manor seen from its park in spring, with a fountain |
| `painting_hunt_1` | 4:3 | a stag hunt with riders in red coats and hounds in a forest |
| `painting_hunt_2` | 4:3 | hunting hounds resting at the edge of a wood |
| `painting_still_life_1` | 4:3 | still life of game birds, grapes and a silver jug on a dark table |
| `painting_still_life_2` | 4:3 | still life of autumn fruits, a wine glass and a lemon peel |
| `painting_deco_1` | 3:4 | (style 1930s Art Deco painting instead of academic) a stylized woman in a silver evening dress with a greyhound |
| `painting_deco_2` | 4:3 | (style 1930s Art Deco painting instead of academic) a stylized ocean liner at night under a geometric sky |

### 5.2 Les tapis (format selon le tapis)
Modèle :

```text
Top-down orthographic view of a [FORME] 1930s French Art Deco wool rug, [MOTIF ET COULEURS].
The rug fills the whole image edge to edge, perfectly flat, no perspective, flat even lighting,
no shadows, no furniture, no floor visible around it.
```

| id | Format | Forme et motif |
|---|---|---|
| `rug_salon` | 3:2 | rectangular ; ivory field with large green and gold geometric fans and a black border |
| `rug_library` | 3:2 | rectangular ; deep burgundy with a brown and gold stepped-diamond pattern |
| `rug_bedroom` | 4:3 | rectangular ; pale rose and grey with soft concentric circles |
| `rug_runner` | 4:1 | long hallway runner ; dark green with a repeating gold chevron and a red border |

---

## 6. Combien ça coûte en générations
- Lot 1 (11 objets) et lot 2 (18) : c'est ce qui changera le plus l'image.
- En tout : 77 objets, 12 tableaux, 4 tapis et la coque (2 images). Compter 2 ou 3 essais
  Higgsfield par image et parfois 2 essais Meshy.
- On peut s'arrêter à tout moment : chaque objet déposé est posé, ceux qui manquent gardent leur
  version faite par script (ou rien).
