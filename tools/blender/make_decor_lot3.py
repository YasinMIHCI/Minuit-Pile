"""Modélise les objets du lot 3 (fumoir, bibliothèque, bureau) d'après leurs images.

Dix modèles : bureau ministre, classeur, meuble à cartes, globe, échelle, cendrier sur pied, trophée
de cerf, râtelier de queues, cave à cigares, chariot à alcools. Mêmes outils et mêmes matières que
le lot 2 ; les bois du cerf et son crâne sont modelés avec clay.py. Chaque modèle brut est écrit dans
sources/models/<id>/<id>.glb ; il passe ensuite par clean_asset.py (docs/pipeline_assets.md).

Lancement (Git Bash) :
  "/c/Program Files/Blender Foundation/Blender 5.0/blender.exe" -b --factory-startup \\
    --python tools/blender/make_decor_lot3.py -- [--only globe_stand,bar_cart] [--preview <dossier>] [--fast]
"""

import math
import os
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import make_props as kit  # noqa: E402
from clay import Clay  # noqa: E402
from decor_kit import (Canvas, bar, define, glass, grid_surface, lathe, linear, metal, painted, plain, rail, run,  # noqa: E402
                       spline, sweep, wood)
from make_decor_lot2 import coupe, rounded  # noqa: E402 (et toutes les matières du lot 2)

PI = math.pi

# --- Matières ------------------------------------------------------------------------------------

metal("chrome_hi", "#c3c8ce", contrast=1.75)
wood("oak_x", "#97602f", "#aa6e38", "x", edges=0.22)
wood("oak_y", "#97602f", "#aa6e38", "y", edges=0.22)
wood("oak_z", "#97602f", "#aa6e38", "z", edges=0.22)
wood("mahogany_x", "#4a1c17", "#6e2f27", "x", edges=0.2)
wood("mahogany_y", "#4a1c17", "#6e2f27", "y", edges=0.2)
wood("cedar_x", "#96593a", "#b87750", "x", edges=0.25)
wood("cedar_y", "#8a5136", "#a96a48", "y", edges=0.1)
wood("carved_y", "#523423", "#724c33", "y", scale=0.6, edges=0.35, cavity=1.2, reach=0.03)
wood("cue_ash", "#c99b5c", "#e0b87c", "y", edges=0.1)
plain("gap", "#1b100d", "matte", edges=0.0)
plain("card_label", "#ece4cf", "matte", variation=0.02, edges=0.0)
plain("ink", "#1d2230", "gloss", variation=0.02, edges=0.0)
plain("navy", "#1d2233", "gloss", variation=0.05, edges=0.2)
plain("navy_deck", "#20253a", "gloss", variation=0.04, edges=0.0)
plain("mirror_deck", "#b9c8c9", "gloss", variation=0.04, edges=0.0)
plain("cognac", "#c06a12", "gloss", variation=0.06, edges=0.0, cavity=0.25)
plain("whisky", "#8c2c0c", "gloss", variation=0.06, edges=0.0, cavity=0.25)
plain("bottle_amber", "#9a5416", "gloss", variation=0.08, edges=0.1, cavity=0.5)
plain("bottle_dark", "#6b2d10", "gloss", variation=0.08, edges=0.1, cavity=0.5)
plain("bottle_green", "#5f8f80", "gloss", variation=0.06, edges=0.2, cavity=0.5)
plain("label_cream", "#e9dcbb", "matte", variation=0.02, edges=0.0)
plain("label_blue", "#c8dce4", "matte", variation=0.02, edges=0.0)
plain("cap_black", "#1c1c22", "satin", variation=0.03, edges=0.2)
plain("cork", "#5a3524", "matte", variation=0.08)
plain("cigar", "#8a5a3a", "matte", variation=0.16, edges=0.1)
plain("cigar_band", "#c8a04a", "satin", edges=0.0)
plain("box_red", "#a5402b", "matte", variation=0.05, edges=0.3)
plain("box_orange", "#b85a30", "matte", variation=0.05, edges=0.3)
plain("box_green", "#2f5a41", "matte", variation=0.05, edges=0.3)
plain("box_brown", "#6a4433", "matte", variation=0.05, edges=0.3)
plain("bead_red", "#8e2430", "gloss", variation=0.04, edges=0.0)
plain("bead_ivory", "#e6dcc2", "gloss", variation=0.03, edges=0.0)
plain("bead_gold", "#b07c35", "gloss", variation=0.06, edges=0.0)
plain("bead_brown", "#8f4f26", "gloss", variation=0.06, edges=0.0)
plain("book_wine", "#7a2a35", "matte", variation=0.06, edges=0.3)
plain("book_blue", "#2f4560", "matte", variation=0.06, edges=0.3)
plain("book_tan", "#a07a3f", "matte", variation=0.06, edges=0.3)
plain("pages", "#e8dcc0", "matte", variation=0.04, edges=0.0)
plain("ribbon", "#8b7350", "matte", variation=0.06)
plain("bronze_old", "#7a6636", "satin", variation=0.1, edges=0.4)
glass("smoke_glass", "#a99f83", 0.34)
glass("smoke_rim", "#d2c9ac", 0.72)
glass("decanter", "#dfe9ec", 0.15)
glass("decanter_cut", "#e6eff2", 0.26)
glass("door_pane", "#c9d2d0", 0.07)


# --- Petites pièces ---------------------------------------------------------------------------------

def feet(w, d, height, reach, material, shoe="brass", shoe_height=0.02, out=0.004):
    """Quatre pieds d'angle en équerre, avec leurs sabots de laiton."""
    for sx in (-1, 1):
        for sz in (-1, 1):
            corner = [(0, 0), (-reach, 0), (-reach, -reach * 0.55), (-reach * 0.55, -reach), (0, -reach)]
            for grow, y0, y1, m in ((0.0, shoe_height, height, material), (out, 0.0, shoe_height, shoe)):
                points = [(sx * (w / 2 + grow + px * (1 + grow)), sz * (d / 2 + grow + pz * (1 + grow))) for px, pz in corner]
                kit.extrude(points, y0, y1, "y", m)


def side_panel(x, y0, y1, d, wood_y, wood_z, style=0.045, face=1):
    """Le côté d'un meuble : un cadre autour d'un panneau en retrait."""
    t = 0.012
    for z in (-d / 2 + style / 2, d / 2 - style / 2):
        kit.box((x + face * t / 2, (y0 + y1) / 2, z), (t, y1 - y0, style), wood_y, bevel=0.0025, segments=1)
    for y in (y0 + style / 2, y1 - style / 2):
        kit.box((x + face * t / 2, y, 0), (t, style, d - 2 * style), wood_z, bevel=0.0025, segments=1)


def bail(x, y, z, width, material="brass", size=1.0):
    """Une poignée droite sur ses deux platines."""
    s = size
    for k in (-1, 1):
        kit.box((x + k * width / 2, y, z + 0.0035), (0.02 * s, 0.028 * s, 0.007), material, bevel=0.0015, segments=1)
        kit.box((x + k * width / 2, y - 0.001, z + 0.014), (0.011 * s, 0.011 * s, 0.02), material)
    kit.box((x, y - 0.002, z + 0.026), (width + 0.012 * s, 0.012 * s, 0.01), material, bevel=0.003, segments=1)


def moulding(w, d, layers, material, bevel=0.003):
    """Des plateaux empilés : [(débord, bas, haut), ...]."""
    for grow, y0, y1 in layers:
        kit.box((0, (y0 + y1) / 2, 0), (w + 2 * grow, y1 - y0, d + 2 * grow), material, bevel=bevel, segments=1)


# --- Classeur ------------------------------------------------------------------------------------------

def filing_cabinet():
    """Classeur de chêne : quatre tiroirs à porte-étiquette, pilastres cannelés."""
    w, d = 0.56, 0.54
    y0, y1 = 0.15, 1.205
    kit.box((0, (y0 + y1) / 2, 0), (w - 0.024, y1 - y0, d - 0.02), "oak_y")
    feet(w + 0.03, d + 0.03, 0.045, 0.1, "oak_x", shoe_height=0.024)
    moulding(w, d, [(0.022, 0.036, 0.122), (0.014, 0.12, 0.137), (0.006, 0.135, 0.152)], "oak_x", 0.005)
    moulding(w, d, [(0.006, y1 - 0.004, 1.222), (0.018, 1.22, 1.24), (0.034, 1.238, 1.276), (0.024, 1.274, 1.3)], "oak_x", 0.006)
    for s in (-1, 1):
        side_panel(s * (w / 2 - 0.012), y0, y1, d - 0.02, "oak_y", "oak_z", 0.055, s)
    kit.box((0, (y0 + y1) / 2, -d / 2 + 0.008), (w - 0.02, y1 - y0, 0.016), "oak_y")
    zf = d / 2 - 0.01
    # Les pilastres : dé en haut et en bas, quatre cannelures.
    post = 0.074
    for s in (-1, 1):
        x = s * (w / 2 - post / 2)
        kit.box((x, (y0 + y1) / 2, zf + 0.002), (post, y1 - y0, 0.018), "oak_y")
        for a, b in ((y0, y0 + 0.09), (y1 - 0.09, y1)):
            kit.box((x, (a + b) / 2, zf + 0.012), (post, b - a, 0.016), "oak_y", bevel=0.003, segments=1)
        for a, b in ((y0 + 0.09, y0 + 0.103), (y0 + 0.103, y0 + 0.114), (y1 - 0.103, y1 - 0.09), (y1 - 0.114, y1 - 0.103)):
            thick = 0.013 if abs(a - y0 - 0.09) < 1e-6 or abs(b - y1 + 0.09) < 1e-6 else 0.009
            kit.box((x, (a + b) / 2, zf + 0.008 + thick / 2), (post - 0.004, b - a, thick), "oak_y")
        for k in range(5):
            kit.box((x + (k - 2) * 0.0148, (y0 + y1) / 2, zf + 0.0135), (0.0088, y1 - y0 - 0.22, 0.006), "oak_y", bevel=0.002, segments=1)
    # Les tiroirs.
    inside = w - 2 * post
    pitch = (y1 - y0 - 0.02) / 4
    kit.box((0, (y0 + y1) / 2, zf + 0.0005), (inside, y1 - y0, 0.004), "gap")
    kit.box((0, y1 - 0.011, zf + 0.007), (inside, 0.022, 0.014), "oak_x")
    for k in range(4):
        cy = y0 + pitch * (k + 0.5)
        kit.box((0, cy + 0.006, zf + 0.007), (inside - 0.008, pitch - 0.028, 0.018), "oak_x", bevel=0.003, segments=1)
        kit.box((0, cy - pitch / 2 + 0.004, zf + 0.004), (inside, 0.013, 0.012), "oak_x")
        z = zf + 0.016
        # Entrée de serrure, porte-étiquette, poignée.
        lathe([(0.0, 0.0), (0.0115, 0.0), (0.0115, 0.004), (0.0, 0.004)], "brass", (0, cy + 0.096, z), 12, rot=(90, 0, 0))
        kit.extrude([(-0.007, 0.0), (0.007, 0.0), (0.009, -0.017), (-0.009, -0.017)], 0, 0.004, "z", "brass", center=(0, cy + 0.092, z))
        kit.cyl((0, cy + 0.096, z + 0.0043), 0.0038, 0.0038, 0.0012, "gap", 8, (90, 0, 0))
        kit.box((0, cy + 0.087, z + 0.0043), (0.0042, 0.014, 0.0012), "gap")
        kit.box((0, cy + 0.043, z + 0.002), (0.102, 0.042, 0.003), "card_label")
        sweep([(-0.055, cy + 0.02, z), (0.055, cy + 0.02, z), (0.055, cy + 0.066, z), (-0.055, cy + 0.066, z)], [(-0.006, 0), (0.006, 0), (0.005, 0.007), (-0.004, 0.006)],
              "brass", (0, 0, 1), closed=True)
        bail(0, cy - 0.028, z, 0.125, size=1.15)


# --- Bureau ministre ------------------------------------------------------------------------------------

DESK_W, DESK_D, DESK_H = 1.8, 0.9, 0.78


def desk_corner(grow, x0):
    """Le contour d'un caisson : de x0 (côté du passage) au bord, avec ses angles arrondis à ressaut."""
    x1, z1 = DESK_W / 2 - 0.03 + grow, DESK_D / 2 - 0.03 + grow
    r, notch = 0.062, 0.014
    arc = [(x1 - notch - r + r * math.sin(a), z1 - notch - r + r * math.cos(a)) for a in np.linspace(0, PI / 2, 6)]
    front = [(x0, z1), (x1 - r - 0.03, z1), (x1 - r - 0.03, z1 - notch), *arc, (x1 - notch, z1 - r - 0.03), (x1, z1 - r - 0.03)]
    return front + [(x, -z) for x, z in reversed(front)]


def desk_full(grow, recess=0.026):
    """Le contour entier du plateau : les deux caissons et le milieu en léger retrait."""
    right = desk_corner(grow, 0.385 - grow)
    half = len(right) // 2
    z1 = right[0][1] - recess
    front_right, back_right = right[:half], right[half:]
    return ([(0.385 - grow, z1), *front_right, *back_right, (0.385 - grow, -z1), (-0.385 + grow, -z1)]
            + [(-x, z) for x, z in reversed(back_right)] + [(-x, z) for x, z in reversed(front_right)] + [(-0.385 + grow, z1)])


def desk_canvas():
    """Le dessus de cuir vert, sa roulette dorée, et le sous-main."""
    c = Canvas(DESK_W, DESK_D, "#22452f", 1150, -DESK_W / 2, -DESK_D / 2)
    rng = np.random.default_rng(3)
    cloud = sum(np.sin(c.x * rng.uniform(3, 17) + rng.uniform(0, 6)) * np.sin(c.y * rng.uniform(3, 17) + rng.uniform(0, 6)) for _ in range(7)) / 7
    c.shade(1 + 0.16 * cloud + 0.035 * rng.standard_normal(c.x.shape).astype(np.float32).clip(-2, 2))
    gold = "#a98f4c"

    def frame(inset):
        x, y, n = DESK_W / 2 - 0.125 - inset, DESK_D / 2 - 0.105 - inset, 0.045
        return [(-x + n, -y), (x - n, -y), (x - n, -y + n * 0.5), (x, -y + n), (x, y - n), (x - n, y - n * 0.5), (x - n, y), (-x + n, y), (-x + n, y - n * 0.5), (-x, y - n), (-x, -y + n), (-x + n, -y + n * 0.5)]
    for inset, width in ((0.0, 0.0022), (0.017, 0.0022)):
        c.line(frame(inset), width, gold, True)
    points = frame(0.0085)
    for (ax, ay), (bx, by) in zip(points, points[1:] + points[:1]):
        length = math.hypot(bx - ax, by - ay)
        n = max(int(length / 0.011), 1)
        for k in range(n):
            t = (k + 0.5) / n
            x, y = ax + (bx - ax) * t, ay + (by - ay) * t
            window = c.window(x - 0.006, y - 0.006, x + 0.006, y + 0.006)
            d = np.abs(c.x[window] - x) + np.abs(c.y[window] - y) - 0.0042
            c.data[window] += (np.array(kit.hex_color(gold), dtype=np.float32) - c.data[window]) * c.edge(d)[..., None]
    return c


def blotter_canvas():
    c = Canvas(0.64, 0.4, "#2c1719", 900, -0.34, -0.33)
    cx, cy = -0.02, -0.13
    glow = np.clip(1 - np.hypot((c.x - cx) / 0.3, (c.y - cy) / 0.18), 0, 1)
    c.cover(glow * 0.7, "#5a1f28")
    c.line([(cx - 0.275, cy - 0.155), (cx + 0.275, cy - 0.155), (cx + 0.275, cy + 0.155), (cx - 0.275, cy + 0.155)], 0.002, "#7a4a3a", True)
    return c


painted("desk_leather", desk_canvas, "y", "satin", edges=0.0, cavity=0.7, weight=1.6)
painted("desk_blotter", blotter_canvas, "y", "satin", edges=0.0, cavity=0.7, weight=1.6)


def drawer(x, y, z, w, h, material, face=1, handle=0.12):
    """Une façade de tiroir et son joint sombre. face=-1 : au dos du meuble."""
    with kit.group((x, y, z), (0, 0 if face > 0 else 180, 0)):
        kit.box((0, 0, 0.0), (w + 0.008, h + 0.008, 0.004), "gap")
        kit.box((0, 0, 0.005), (w, h, 0.014), material, bevel=0.003, segments=1)
        if handle:
            bail(0, 0, 0.012, handle)


def desk_minister():
    """Bureau ministre en noyer : deux caissons, dessus de cuir vert, encrier et sous-main."""
    h = DESK_H
    front = DESK_D / 2 - 0.03
    for s in (-1, 1):
        def flip(points):
            return [(s * x, z) for x, z in points]
        body = flip(desk_corner(0.0, 0.39))
        kit.extrude(body, 0.1, h - 0.05, "y", "walnut_y")
        kit.extrude(flip(desk_corner(0.012, 0.378)), 0.045, 0.1, "y", "walnut_x", bevel=0.003, segments=1)
        kit.extrude(flip(desk_corner(0.015, 0.375)), 0.097, 0.109, "y", "brass", bevel=0.002, segments=1)
        kit.extrude(flip(desk_corner(0.011, 0.379)), 0.572, 0.588, "y", "walnut_x", bevel=0.004, segments=1)
        # Les pieds : quatre patins en équerre.
        for sz in (-1, 1):
            for x0, x1 in ((0.378, 0.49), (0.76, 0.88)):
                for y0, y1, g, m in ((0.018, 0.047, 0.0, "walnut_x"), (0.0, 0.02, 0.005, "brass")):
                    kit.extrude([(s * (x0 - g), sz * (front + 0.012 + g)), (s * (x1 + g), sz * (front + 0.012 + g)), (s * (x1 + g), sz * (front - 0.1)), (s * (x0 - g), sz * (front - 0.1))],
                                y0, y1, "y", m, bevel=0.002, segments=1)
        # Les tiroirs devant, des panneaux semblables derrière (le côté du visiteur).
        cx = s * 0.572
        for face in (1, -1):
            z = face * (front + 0.001)
            drawer(cx, 0.654, z, 0.33, 0.096, "walnut_x", face, 0.12 if face > 0 else 0)
            if face > 0:
                for k in range(3):
                    drawer(cx, 0.188 + 0.1535 * k, z, 0.33, 0.138, "walnut_x", face)
            else:
                drawer(cx, 0.341, z, 0.33, 0.43, "walnut_y", face, 0)
    # Le milieu : un tiroir plus large, en retrait.
    kit.box((0, 0.66, 0), (0.8, 0.138, 2 * (front - 0.026)), "walnut_x")
    drawer(0, 0.659, front - 0.025, 0.7, 0.1, "walnut_x", 1, 0.13)
    drawer(0, 0.659, -front + 0.025, 0.7, 0.1, "walnut_x", -1, 0)
    # Le plateau.
    kit.extrude(desk_full(0.012), h - 0.052, h - 0.036, "y", "walnut_x", bevel=0.004, segments=1)
    kit.extrude(desk_full(0.026), h - 0.038, h, "y", "walnut_x", bevel=0.006, segments=2)
    x, z, n = DESK_W / 2 - 0.11, DESK_D / 2 - 0.09, 0.045
    kit.extrude([(-x + n, -z), (x - n, -z), (x - n, -z + n * 0.5), (x, -z + n), (x, z - n), (x - n, z - n * 0.5), (x - n, z), (-x + n, z), (-x + n, z - n * 0.5), (-x, z - n), (-x, -z + n), (-x + n, -z + n * 0.5)],
                h - 0.004, h + 0.0015, "y", "desk_leather")
    # Le sous-main et ses coins de laiton.
    bx, bz, bw, bd = -0.02, 0.13, 0.6, 0.36
    top = h + 0.0015
    kit.box((bx, top + 0.004, bz), (bw, 0.008, bd), "desk_blotter", bevel=0.002, segments=1)
    for sx in (-1, 1):
        for sz in (-1, 1):
            cx, cz = bx + sx * (bw / 2 + 0.002), bz + sz * (bd / 2 + 0.002)
            kit.extrude([(cx, cz), (cx - sx * 0.075, cz), (cx, cz - sz * 0.075)], top, top + 0.0105, "y", "brass", bevel=0.0012, segments=1)
    # L'encrier : un plateau de laiton, deux flacons de cristal.
    with kit.group((0.27, top, -0.2), (0, -6, 0)):
        for sx in (-1, 1):
            for sz in (-1, 1):
                kit.box((sx * 0.095, 0.005, sz * 0.036), (0.022, 0.01, 0.018), "brass")
        kit.box((0, 0.014, 0), (0.235, 0.01, 0.105), "brass", bevel=0.003, segments=1)
        kit.box((0, 0.021, 0), (0.215, 0.006, 0.088), "brass", bevel=0.002, segments=1)
        for s in (-1, 1):
            with kit.group((s * 0.053, 0.024, 0)):
                kit.box((0, 0.018, 0), (0.05, 0.028, 0.05), "ink", bevel=0.004, segments=1)
                kit.box((0, 0.03, 0), (0.074, 0.056, 0.07), "decanter", bevel=0.006, segments=1)
                lathe([(0.0, 0.057), (0.025, 0.057), (0.026, 0.066), (0.022, 0.07), (0.023, 0.078), (0.0, 0.078)], "brass", sides=14)
                lathe([(0.012, 0.078), (0.03, 0.09), (0.031, 0.1), (0.019, 0.113), (0.0, 0.114)], "decanter_cut", sides=8)
    # Les deux stylos.
    for (x, z), turn, cap in (((0.4, 0.02), -38, "black_lacquer"), ((0.5, -0.045), -34, "gold")):
        with kit.group((x, top + 0.0075, z), (0, turn, 0)):
            lathe([(0.0, -0.075), (0.0055, -0.073), (0.0072, -0.05), (0.0072, 0.0)], cap, rot=(0, 0, 90), sides=10)
            lathe([(0.0078, -0.004), (0.0078, 0.004)], "gold", rot=(0, 0, 90), sides=10)
            lathe([(0.0068, 0.0), (0.006, 0.04), (0.0045, 0.052), (0.0, 0.054)], cap, rot=(0, 0, 90), sides=10)
            kit.box((-0.062, 0.0005, 0), (0.024, 0.0016, 0.006), "gold", rot=(0, 0, 4))
            kit.box((0.028, 0.0085, 0), (0.04, 0.0025, 0.0035), "gold")


# --- Meuble à cartes ---------------------------------------------------------------------------------------

def old_map_canvas(seed, tint):
    """Un parchemin avec des bouts de côtes, des routes et des méridiens."""
    def paint():
        c = Canvas(0.5, 0.75, "#dccba6", 700)
        rng = np.random.default_rng(seed)
        land = sum(np.sin(c.x * rng.uniform(6, 26) + rng.uniform(0, 6)) * np.sin(c.y * rng.uniform(6, 26) + rng.uniform(0, 6)) for _ in range(6))
        fine = sum(np.sin(c.x * rng.uniform(40, 130) + rng.uniform(0, 6)) * np.sin(c.y * rng.uniform(40, 130) + rng.uniform(0, 6)) for _ in range(5))
        level = land + 0.16 * fine - 0.2
        c.cover((level > 0) * 0.75, tint)
        c.cover((level > 0.9) * 0.4, "#c69a72")
        c.cover(np.clip(1 - np.abs(level) / 0.055, 0, 1) * 0.75, "#7d6243")
        for k in range(8):
            c.line([(0.0, 0.05 + 0.1 * k), (0.5, 0.05 + 0.1 * k)], 0.0009, "#a88f66")
            c.line([(0.03 + 0.07 * k, 0.0), (0.03 + 0.07 * k, 0.75)], 0.0009, "#a88f66")
        stain = sum(np.sin(c.x * rng.uniform(4, 15) + rng.uniform(0, 6)) * np.sin(c.y * rng.uniform(4, 15) + rng.uniform(0, 6)) for _ in range(5)) / 5
        c.shade(1 + 0.12 * stain)
        edge = np.minimum(c.y, 0.75 - c.y)
        c.cover(np.clip(1 - edge / 0.03, 0, 1) * 0.35, "#8d6f45")
        return c
    return paint


for _k, _tint in enumerate(("#a9a884", "#93a68c", "#c1a26f", "#8ba694")):
    painted("old_map_%d" % _k, old_map_canvas(11 + _k, _tint), "uv", "matte", edges=0.0, cavity=0.9, weight=1.5)
plain("old_paper", "#d5c5a0", "matte", variation=0.06, edges=0.3)


def rolled_map(x, z, y, length, radius, turn, kind, bow=True, lift=0.0):
    """Une carte roulée, couchée, tenue par un ruban."""
    n = 18
    with kit.group((x, y + radius, z), (0, turn, 0)):
        with kit.group((0, 0, 0), (0, 0, lift)):
            rows, uvs = [], []
            for t in (-0.5, -0.17, 0.0, 0.17, 0.5):
                wave = radius * (1.0 - 0.05 * (abs(t) < 0.1))
                rows.append([(t * length, wave * math.sin(2 * PI * k / n), wave * math.cos(2 * PI * k / n)) for k in range(n)])
                uvs.append([(k / n * 2 * PI * radius * 1.4, (t + 0.5) * length) for k in range(n + 1)])
            grid_surface(rows, "old_map_%d" % kind, uvs, closed=True)
            # Les bouts : les tours de papier, plus ou moins enfoncés.
            r = radius
            for s in (-1, 1):
                e = length / 2
                profile = [(0.0, e - 0.05), (r * 0.42, e - 0.05), (r * 0.42, e + 0.006), (r * 0.49, e + 0.006), (r * 0.49, e - 0.02), (r * 0.64, e - 0.02), (r * 0.64, e - 0.002), (r * 0.71, e - 0.002),
                           (r * 0.71, e - 0.016), (r * 0.9, e - 0.016), (r * 0.9, e), (r, e)]
                lathe(profile[::-1], "old_paper", rot=(0, 0, -90 * s), sides=n)
            # Le bord libre de la feuille.
            kit.box((0, radius * 0.72, radius * 0.72), (length - 0.004, 0.003, 0.007), "ribbon", rot=(38, 0, 0))
            kit.cyl((0.0, 0, 0), radius * 1.03, radius * 1.03, 0.012, "ribbon", n, rot=(0, 0, 90))
            if bow:
                for s in (-1, 1):
                    loop = [(0, radius, 0.0), (0.012 * s, radius + 0.014, 0.014 * s), (0.02 * s, radius + 0.017, 0.034 * s), (0.008 * s, radius + 0.008, 0.032 * s), (0, radius, 0.0)]
                    kit.tube(loop, 0.0028, "ribbon", resolution=3, bevel_resolution=0)
                    kit.tube([(0, radius, 0), (0.02 * s, radius + 0.004, 0.024), (0.028 * s, radius * 0.75, radius * 0.85)], 0.0024, "ribbon", resolution=3, bevel_resolution=0)
                kit.sphere((0, radius + 0.002, 0), 0.006, "ribbon", segments=6, rings=4)


def map_cabinet():
    """Meuble à cartes : douze tiroirs plats, pilastres à gradins, quatre cartes roulées dessus."""
    w, d = 1.46, 0.78
    y0, y1 = 0.17, 0.8
    kit.box((0, (y0 + y1) / 2, 0), (w - 0.024, y1 - y0, d - 0.02), "walnut_y")
    feet(w + 0.05, d + 0.05, 0.06, 0.14, "walnut_x", shoe_height=0.028, out=0.005)
    moulding(w, d, [(0.03, 0.05, 0.135), (0.02, 0.133, 0.152), (0.01, 0.15, 0.172)], "walnut_x", 0.005)
    moulding(w, d, [(0.008, y1 - 0.004, 0.814), (0.02, 0.812, 0.828), (0.036, 0.826, 0.838), (0.046, 0.836, 0.862), (0.034, 0.86, 0.876)], "walnut_x", 0.005)
    for s in (-1, 1):
        side_panel(s * (w / 2 - 0.012), y0, y1, d - 0.02, "walnut_y", "walnut_z", 0.075, s)
    kit.box((0, (y0 + y1) / 2, -d / 2 + 0.008), (w - 0.02, y1 - y0, 0.016), "walnut_y")
    zf = d / 2 - 0.01
    # Les pilastres : trois lames qui s'arrêtent en escalier (de l'intérieur en haut, à l'extérieur en bas).
    post = 0.105
    for s in (-1, 1):
        kit.box((s * (w / 2 - post / 2), (y0 + y1) / 2, zf + 0.002), (post, y1 - y0, 0.02), "walnut_y")
        for k in range(4):
            x = s * (w / 2 - 0.02 - 0.021 * k)
            a, b = y0 + 0.055 * (3 - k) * 0.55, y1 - 0.055 * k
            kit.box((x, (a + b) / 2, zf + 0.012 + 0.0025 * (3 - k)), (0.0185, b - a, 0.008 + 0.005 * (3 - k)), "walnut_y", bevel=0.002, segments=1)
    inside = w - 2 * post
    kit.box((0, (y0 + y1) / 2, zf + 0.003), (inside, y1 - y0, 0.004), "gap")
    count = 12
    pitch = (y1 - y0) / count
    for k in range(count):
        cy = y0 + pitch * (k + 0.5)
        kit.box((0, cy, zf + 0.011), (inside - 0.004, pitch - 0.005, 0.016), "walnut_x", bevel=0.002, segments=1)
        z = zf + 0.019
        for s in (-1, 1):
            x = s * 0.375
            for e in (-1, 1):
                kit.box((x + e * 0.055, cy, z + 0.004), (0.014, 0.019, 0.008), "brass")
                kit.box((x + e * 0.055, cy, z + 0.013), (0.009, 0.009, 0.014), "brass")
            kit.box((x, cy, z + 0.022), (0.124, 0.0105, 0.008), "brass")
        kit.extrude([(-0.048, -0.006), (-0.04, -0.014), (0.04, -0.014), (0.048, -0.006), (0.048, 0.006), (0.04, 0.014), (-0.04, 0.014), (-0.048, 0.006)], 0, 0.004, "z", "brass", center=(0, cy, z))
        kit.box((0, cy, z + 0.004), (0.062, 0.016, 0.0025), "card_label")
        for s in (-1, 1):
            kit.box((0, cy + s * 0.0095, z + 0.005), (0.068, 0.003, 0.005), "brass")
    top = 0.876
    rolled_map(-0.4, -0.13, top, 0.56, 0.047, 16, 0)
    rolled_map(-0.13, -0.02, top, 0.62, 0.04, 14, 1)
    rolled_map(0.41, -0.12, top, 0.6, 0.044, -10, 3)
    rolled_map(0.26, 0.13, top, 0.62, 0.047, -10, 2)


# --- Globe ---------------------------------------------------------------------------------------------------

# Les côtes, à main levée : (longitude, latitude).
LANDS = [
    # Amérique du Nord
    [(-168, 66), (-162, 70), (-156, 71), (-141, 70), (-128, 70), (-115, 68), (-108, 68), (-95, 68), (-94, 72), (-86, 70), (-82, 68), (-87, 64), (-94, 60), (-92, 57), (-82, 55), (-80, 51), (-79, 55), (-77, 57),
     (-78, 62), (-72, 62), (-65, 59), (-61, 56), (-56, 53), (-60, 50), (-66, 50), (-65, 48), (-61, 46), (-66, 44), (-70, 43), (-70, 41), (-74, 40), (-76, 36), (-81, 31), (-80, 26), (-82, 28), (-84, 30), (-90, 29),
     (-97, 28), (-97, 22), (-95, 18), (-91, 19), (-90, 21), (-87, 21), (-88, 16), (-83, 15), (-83, 10), (-80, 9), (-77, 8), (-80, 7), (-85, 10), (-88, 13), (-94, 16), (-101, 17), (-105, 20), (-108, 25), (-112, 30),
     (-114, 31), (-110, 24), (-112, 26), (-116, 31), (-120, 34), (-124, 40), (-124, 47), (-128, 51), (-133, 56), (-140, 60), (-148, 60), (-153, 58), (-160, 55), (-158, 58), (-165, 61), (-162, 64)],
    # Groenland, Islande, archipel arctique, Terre-Neuve
    [(-58, 76), (-68, 77), (-60, 82), (-35, 83), (-20, 80), (-20, 74), (-24, 70), (-38, 66), (-43, 60), (-50, 63), (-54, 69), (-52, 72)],
    [(-24, 65), (-20, 66), (-14, 65), (-16, 63.5), (-22, 63.7)],
    [(-85, 73), (-78, 73), (-68, 70), (-62, 66), (-66, 62), (-73, 65), (-73, 68), (-82, 70)],
    [(-117, 73), (-105, 73), (-105, 69), (-116, 69)], [(-90, 77), (-78, 76), (-65, 82), (-80, 83), (-95, 80)], [(-125, 74), (-116, 76), (-116, 73), (-122, 71)],
    [(-59, 48), (-55, 51), (-53, 47)],
    # Antilles
    [(-85, 22), (-80, 23), (-74, 20), (-78, 20)], [(-74, 19.8), (-69, 19.5), (-69, 18), (-74, 18)], [(-67, 18.4), (-65.6, 18.4), (-66, 17.8)], [(-78, 18.5), (-76.3, 18.2), (-77.5, 17.8)],
    # Amérique du Sud
    [(-77, 8), (-72, 12), (-68, 11), (-62, 10.5), (-57, 6), (-51, 4), (-50, 0), (-44, -2.5), (-37, -4.5), (-35, -8), (-39, -14), (-40, -21), (-48, -26), (-50, -30), (-54, -34), (-58, -34), (-57, -38), (-62, -39), (-65, -43),
     (-66, -47), (-69, -51), (-66, -55), (-72, -54), (-75, -49), (-73, -42), (-73, -36), (-71, -30), (-70, -20), (-76, -14), (-81, -6), (-80, -1), (-77, 4)],
    [(-61, -51.5), (-58, -51.5), (-60, -52.3)],
    # Afrique, Madagascar
    [(-6, 35.5), (3, 37), (10, 37.3), (11, 34), (15, 32), (20, 31), (22, 33), (29, 31), (33, 31), (35, 27), (37, 21), (39, 15), (43, 12), (51, 12), (48, 5), (41, -2), (39, -7), (41, -15), (35, -20), (35, -24), (32, -28), (27, -34),
     (19, -35), (17, -29), (12, -18), (13, -10), (9, -1), (9, 4), (4, 6.3), (-4, 5), (-8, 4.4), (-13, 8.5), (-17, 14.5), (-16, 21), (-13, 28), (-9, 32)],
    [(49, -12), (50, -16), (47, -25), (44, -24), (44, -17)],
    # Europe et Asie
    [(-9, 37), (-9, 43), (-2, 43.5), (-1, 46), (-4.5, 48.4), (2, 51), (5, 53), (8, 54), (8, 57), (11, 57), (10, 54), (14, 54), (19, 54.5), (21, 57), (24, 59), (30, 60), (22, 60), (21, 63), (25, 65.5), (21, 65), (17, 61), (18, 59),
     (16, 56), (13, 55.5), (11, 59), (6, 58), (5, 62), (12, 66), (17, 69), (25, 71), (31, 70), (41, 67), (40, 65), (34, 65), (38, 64), (44, 66), (46, 68), (54, 68.5), (60, 69), (68, 68.5), (68, 73), (73, 71), (80, 73), (90, 75), (104, 77.5),
     (113, 74), (128, 72), (140, 73), (160, 70), (170, 70), (180, 69), (180, 65), (178, 62.5), (170, 60), (163, 58), (162, 55), (157, 51), (156, 57), (163, 62), (155, 59.5), (142, 59), (135, 54.5), (141, 52), (140, 48), (135, 43.5), (130, 42.5),
     (127, 39.5), (129, 36), (126.5, 34.5), (126, 37.5), (122, 40), (118, 39), (120, 37), (122, 37), (119, 35), (122, 31), (120, 27), (116, 23), (110, 21), (106, 20), (109, 13), (105, 9), (101, 13), (100, 9), (104, 1.5), (101, 3), (98, 8), (98, 16),
     (94, 16), (91, 22.5), (87, 21), (80, 15), (80, 11), (77.5, 8), (73, 17), (72, 21), (67, 25), (57, 26), (50, 30), (48, 30), (51, 25), (56, 26), (59, 22), (55, 17), (44, 12.7), (39, 21), (35, 28), (34, 31), (36, 36.5), (30, 36.5), (27, 37), (26, 40),
     (30, 41), (41, 41.5), (37, 45), (39, 47), (33, 46), (30, 46), (28, 43), (29, 41), (24, 40.5), (24, 38), (22, 36.5), (19.5, 41), (14, 45), (12.5, 44), (18.5, 40), (16, 38), (12, 42), (9, 44.3), (3, 43), (0, 40), (-2, 37), (-6, 36)],
    # Îles d'Europe et d'Asie, Océanie
    [(-5, 50), (1, 51), (1.7, 53), (-1.5, 55), (-2, 57.5), (-5, 58.5), (-5, 55), (-3, 54), (-5, 52)], [(-10, 52), (-6, 52), (-6, 55), (-9.5, 54)], [(12.5, 38), (15.6, 38.2), (15, 36.7)], [(8.2, 41), (9.7, 41), (9.5, 39), (8.4, 39)],
    [(141, 45.5), (145, 43.5), (140, 41.5)], [(141, 41.5), (142, 39), (140.5, 35.5), (136, 34), (131, 34), (136, 36), (140, 39)], [(130, 33.5), (132, 33), (131, 31)], [(142, 54), (144, 49), (142, 46)], [(120, 23), (121.7, 25), (120.8, 22)],
    [(120, 18), (122, 18), (124, 13), (120, 14)], [(122, 9), (126, 9), (125, 6)], [(95, 5.5), (104, -2), (106, -6), (102, -4)], [(106, -6), (114, -7), (114, -8.6), (107, -7.6)], [(109, 1.5), (113, 3), (117, 7), (119, 5), (116, -4), (110, -3)],
    [(119, -5), (121, 1), (125, 1.5), (121, -1), (123, -4.5)], [(131, -1), (138, -2), (147, -6), (150, -10.5), (143, -9), (138, -8)], [(80, 9.5), (81.8, 7), (80, 6)],
    [(114, -22), (122, -18), (130, -12), (136, -12), (136, -15.5), (141, -17.5), (142.5, -11), (146, -19), (153, -26), (150, -37), (144, -38.5), (138, -35), (131, -31.5), (124, -33), (116, -35), (115.5, -31)], [(145, -41), (148, -41), (147, -43.5)],
    [(173, -35), (178, -38), (175, -41.5), (174, -39)], [(173, -41), (174, -42), (170, -46), (167, -46)],
    # Antarctique
    [(-180, -78), (-150, -76), (-100, -73), (-62, -65), (-60, -74), (-35, -78), (-10, -71), (40, -69), (90, -66), (140, -66), (170, -72), (180, -78), (180, -90), (-180, -90)],
]
SEAS = [[(47, 45), (52, 46), (54, 41), (53, 37), (49, 37.5), (50, 40)], [(-88, 48), (-84, 46), (-80, 44), (-83, 42), (-87, 42), (-85, 46)]]
# De grands États, comme sur une vieille carte : des traits et des teintes.
BORDERS = [
    [(-123, 49), (-95, 49), (-83, 46), (-79, 43), (-71, 45), (-67, 47)], [(-141, 70), (-141, 60)], [(-117, 32.5), (-106, 32), (-97, 26)], [(-104, 49), (-104, 32)], [(-90, 47), (-91, 30)], [(-120, 60), (-95, 60)],
    [(-70, 1), (-70, -10), (-58, -16), (-54, -26), (-57, -30)], [(-70, -17), (-68, -24), (-71, -38), (-72, -52)], [(-60, 5), (-64, 1), (-70, 1), (-79, -4)], [(-68, -11), (-69, -18), (-62, -22), (-58, -20)], [(-75, -10), (-70, -14)],
    [(-9, 27), (0, 21), (12, 23), (24, 20), (37, 22)], [(25, 31), (25, 20)], [(10, 33), (9, 27), (12, 23)], [(-12, 15), (0, 15), (15, 13), (24, 16), (36, 13)], [(-3, 5), (-3, 11)], [(2, 6), (3, 12)], [(14, 13), (9, 4)], [(24, 16), (28, 4), (42, 4)],
    [(9, 2), (18, 4), (30, 4)], [(30, 4), (29, -8), (33, -10), (40, -11)], [(12, -6), (22, -8), (24, -12), (30, -13)], [(12, -17), (24, -18), (33, -16)], [(20, -18), (20, -28), (30, -24)], [(0, 36), (-2, 32), (-9, 28)],
    [(-7, 42), (-7, 37)], [(-2, 43), (3, 42.5)], [(2.5, 51), (8, 48), (7, 44)], [(8, 47.5), (14, 47), (13.5, 45.5)], [(14, 54), (15, 50), (12, 49), (13, 47)], [(19, 54), (24, 52), (23, 49), (15, 50)], [(23, 49), (28, 46), (22, 44), (20, 41)], [(14, 47), (22, 48)], [(28, 59), (24, 52)],
    [(12, 66), (15, 60), (11, 59)], [(29, 70), (30, 60)], [(60, 69), (58, 55), (52, 50), (47, 46)], [(50, 50), (80, 51), (87, 49), (117, 49), (130, 48), (134, 45)], [(41, 41), (48, 39)], [(36, 36), (45, 37), (48, 30)], [(54, 37), (61, 36), (61, 25)],
    [(61, 36), (74, 37), (70, 28), (67, 25)], [(74, 37), (80, 31), (92, 28), (97, 28)], [(97, 28), (99, 21), (106, 22)], [(98, 18), (100, 13)], [(87, 49), (95, 43), (110, 43), (117, 49)], [(35, 29), (46, 29)], [(43, 17), (55, 19)], [(129, -14), (129, -32)], [(138, -17), (141, -38)], [(141, -3), (141, -9)],
]
TINTS = [((-105, 40), 15, "#a3ad8c"), ((-60, -5), 16, "#a9b08e"), ((-65, -38), 10, "#c79b6d"), ((12, 5), 13, "#a7ae8a"), ((2, 47), 6, "#98ac94"), ((10, 62), 8, "#a0b098"), ((25, -28), 9, "#c39468"), ((78, 22), 11, "#a5ad8a"), ((105, 35), 15, "#c79b6d"),
         ((95, 62), 22, "#c5ac7c"), ((134, -25), 12, "#aab08c"), ((35, 60), 12, "#c99f73"), ((-100, 62), 15, "#c9a87a"), ((-42, 74), 14, "#c9a87a"), ((0, 24), 12, "#cfa877"), ((45, 24), 9, "#aab190")]


def globe_canvas():
    """La carte du monde en projection plate : 1 unité = 360° de longitude."""
    c = Canvas(360, 180, "#dfd1ab", 2048 / 360, -180, -90)
    c.density = 1.0                      # les traits se mesurent en degrés ; un pixel ≈ 0,18°
    soft = 6.0

    def stroke(points, width, color, strength=1.0, closed=False):
        points = list(points) + ([points[0]] if closed else [])
        rgb = np.array(kit.hex_color(color), dtype=np.float32)
        for (ax, ay), (bx, by) in zip(points[:-1], points[1:]):
            window = c.window(min(ax, bx) - 2, min(ay, by) - 2, max(ax, bx) + 2, max(ay, by) + 2)
            x, y = c.x[window], c.y[window]
            # Près des pôles, un degré de longitude est court : le trait garde son épaisseur sur la sphère.
            k = max(math.cos(math.radians((ay + by) / 2)), 0.12)
            dx, dy = (bx - ax) * k, by - ay
            s = np.clip(((x - ax) * k * dx + (y - ay) * dy) / max(dx * dx + dy * dy, 1e-9), 0, 1)
            d = np.hypot((x - ax) * k - s * dx, y - ay - s * dy)
            c.data[window] += (rgb - c.data[window]) * (np.clip(0.5 - (d - width / 2) * soft, 0, 1) * strength)[..., None]

    rng = np.random.default_rng(5)

    def jagged(points, amount=0.9):
        """Découpe chaque côte en petits crans irréguliers."""
        out = []
        for (ax, ay), (bx, by) in zip(points, points[1:] + points[:1]):
            n = max(int(math.hypot(bx - ax, by - ay) / 2.2), 1)
            for k in range(n):
                t = k / n
                push = amount if 0 < k else amount * 0.3
                out.append((ax + (bx - ax) * t + rng.uniform(-push, push), min(max(ay + (by - ay) * t + rng.uniform(-push, push) * 0.8, -90), 90)))
        return out

    sea = sum(np.sin(np.radians(c.x) * int(rng.integers(1, 9)) + rng.uniform(0, 6)) * np.sin(np.radians(c.y) * rng.uniform(1, 9) + rng.uniform(0, 6)) for _ in range(6)) / 6
    c.shade(1 + 0.09 * sea)
    for lon in range(-180, 181, 15):
        stroke([(lon, -88), (lon, 88)], 0.28, "#b39c6f", 0.75)
    for lat in range(-75, 76, 15):
        stroke([(-180, lat), (180, lat)], 0.28, "#b39c6f", 0.75)
    for a, b in (((-160, 20), (-75, -20)), ((-70, 40), (-10, 5)), ((-55, -30), (10, 45)), ((-75, 30), (15, -33)), ((50, -20), (110, 10)), ((60, -40), (150, -10)), ((-150, -40), (-80, 25)), ((-45, 0), (-10, 50))):
        stroke([a, b], 0.2, "#a48b5e", 0.7)
    land = np.zeros(c.x.shape, dtype=np.float32)
    shapes = []
    for points in LANDS:
        shape = jagged(points, 0.9 if len(points) > 12 else 0.4) if points[0] != (-180, -78) else points
        shapes.append(shape)
        x0, y0, x1, y1 = min(p[0] for p in shape), min(p[1] for p in shape), max(p[0] for p in shape), max(p[1] for p in shape)
        window = c.window(x0, y0, x1, y1)
        x, y = c.x[window], c.y[window]
        inside = np.zeros(x.shape, dtype=bool)
        for (ax, ay), (bx, by) in zip(shape, shape[1:] + shape[:1]):
            if ay != by:
                inside ^= ((ay > y) != (by > y)) & (x < (bx - ax) * (y - ay) / (by - ay) + ax)
        land[window] = np.maximum(land[window], inside)
    for shape in shapes:
        stroke(shape, 2.4, "#b79a6a", 0.45, True)      # l'ombre douce le long des côtes
    tone = np.empty_like(c.data)
    tone[:] = np.array(kit.hex_color("#cdb183"), dtype=np.float32)
    ridge = sum(np.sin(c.x * rng.uniform(0.15, 0.6) + rng.uniform(0, 6)) * np.sin(c.y * rng.uniform(0.15, 0.6) + rng.uniform(0, 6)) for _ in range(6)) / 6
    for (lon, lat), size, color in TINTS:
        near = np.exp(-(((c.x - lon) * math.cos(math.radians(lat))) ** 2 + (c.y - lat) ** 2) / (2 * (size * 0.62) ** 2))
        tone += (np.array(kit.hex_color(color), dtype=np.float32) - tone) * np.clip(near * 1.2, 0, 0.8)[..., None]
    tone *= (1 + 0.16 * ridge)[..., None]
    c.data += (tone - c.data) * land[..., None]
    for line in BORDERS:
        stroke([p for a, b in zip(line[:-1], line[1:]) for p in ((a[0], a[1]), ((a[0] + b[0]) / 2 + rng.uniform(-1.2, 1.2), (a[1] + b[1]) / 2 + rng.uniform(-1.2, 1.2)))] + [line[-1]], 0.35, "#7e5f3d", 0.8)
    for sea_shape in SEAS:
        c.poly(sea_shape, "#dccda6")
        stroke(sea_shape, 0.4, "#7a5d3b", 0.9, True)
    for shape in shapes:
        stroke(shape, 0.5, "#6e5234", 0.95, True)
    return c


def horizon_canvas():
    """Le dessus de l'anneau de bois : ses filets et ses divisions dorées."""
    c = Canvas(0.84, 0.84, "#5a3627", 1000, -0.42, -0.42)
    r, a = np.hypot(c.x, c.y), np.arctan2(c.y, c.x)
    c.shade(1 + 0.12 * np.sin(r * 420 + 3 * np.sin(a * 2)) * np.sin(a * 7 + r * 60))
    gold = "#b08d4c"
    for radius, width in ((0.318, 0.0025), (0.345, 0.0022), (0.372, 0.0025)):
        c.cover(c.edge(np.abs(r - radius) - width / 2), gold)
    for count, r0, r1, width in ((36, 0.318, 0.345, 0.0022), (72, 0.345, 0.372, 0.0018)):
        step = 2 * PI / count
        near = np.abs((a + PI) % step - step / 2) * r
        c.cover(c.edge(near - width / 2) * c.edge(r0 - r) * c.edge(r - r1), gold)
    # Quatre éventails Art déco.
    for k in range(4):
        for j in range(-3, 4):
            angle = k * PI / 2 + j * 0.03
            c.line([(0.318 * math.cos(k * PI / 2 + j * 0.018), 0.318 * math.sin(k * PI / 2 + j * 0.018)), (0.374 * math.cos(angle), 0.374 * math.sin(angle))], 0.0032, "#c9a45c")
    return c


def meridian_canvas():
    c = Canvas(0.8, 0.8, "#a98745", 1000, -0.4, 0.33)
    x, y = c.x, c.y - 0.735
    r, a = np.hypot(x, y), np.arctan2(y, x)
    c.shade(1 + 0.1 * np.sin(a * 3 + 1))
    dark = "#5f4719"
    c.cover(c.edge(np.abs(r - 0.3155) - 0.0008), dark)
    for count, r0, width in ((72, 0.3155, 0.0022), (360, 0.3205, 0.0011)):
        step = 2 * PI / count
        near = np.abs((a + PI) % step - step / 2) * r
        c.cover(c.edge(near - width / 2) * c.edge(r0 - 0.012 - r) * c.edge(r - r0), dark)
    return c


painted("globe_map", globe_canvas, "uv", "satin", edges=0.0, cavity=0.55, weight=2.4)
painted("globe_horizon", horizon_canvas, "y", "satin", edges=0.0, cavity=0.7, weight=1.3)
painted("globe_meridian", meridian_canvas, "z", "metal", edges=0.2, cavity=0.7, weight=1.4)


def globe_stand():
    """Globe terrestre dans son méridien de laiton, sur un trépied de noyer."""
    cy, radius = 0.735, 0.283
    # La sphère, un peu penchée ; l'Atlantique devant.
    with kit.group((0, cy, 0), (0, 0, 0)):
        rows, uvs = [], []
        for i in range(23):
            lat = -90 + 180 * i / 22
            row, uv = [], []
            for k in range(45):
                lon = -180 + 360 * k / 44
                a = math.radians(lon + 35)
                c = max(math.cos(math.radians(lat)), 1e-4)
                row.append((radius * c * math.sin(a), radius * math.sin(math.radians(lat)), radius * c * math.cos(a)))
                uv.append((lon, lat))
            rows.append(row)
            uvs.append(uv)
        grid_surface(rows, "globe_map", uvs)
    # Le méridien.
    n = 56
    kit.lathe([(0.302, -0.007), (0.335, -0.007), (0.335, 0.007), (0.302, 0.007)], "globe_meridian", (0, cy, 0), n, (90, 0, 0), closed=True)
    for s in (-1, 1):
        lathe([(0.0, 0.0), (0.03, 0.0), (0.028, 0.008), (0.014, 0.013), (0.0, 0.013)], "brass", (0, cy + s * (radius - 0.002), 0), 14, rot=(0 if s > 0 else 180, 0, 0))
        kit.cyl((0, cy + s * 0.318, 0), 0.0155, 0.0155, 0.046, "brass", 14)
        lathe([(0.0, 0.0), (0.017, 0.0), (0.017, 0.005), (0.009, 0.009), (0.013, 0.018), (0.0095, 0.03), (0.0, 0.036)], "brass", (0, cy + s * 0.338, 0), 12, rot=(0 if s > 0 else 180, 0, 0))
    # L'anneau d'horizon.
    y = 0.662
    lathe([(0.312, y - 0.018), (0.388, y - 0.018), (0.388, y - 0.008)], "walnut_x", sides=n)
    lathe([(0.388, y - 0.008), (0.391, y - 0.008), (0.391, y + 0.002), (0.388, y + 0.002)], "brass", sides=n)
    lathe([(0.388, y + 0.002), (0.392, y + 0.005), (0.392, y + 0.015), (0.386, y + 0.02), (0.38, y + 0.02)], "walnut_x", sides=n)
    lathe([(0.38, y + 0.02), (0.314, y + 0.02)], "globe_horizon", sides=n)
    lathe([(0.314, y + 0.02), (0.312, y + 0.018), (0.312, y - 0.018)], "walnut_x", sides=n)
    # Les gradins de laiton où le méridien traverse l'anneau.
    for s in (-1, 1):
        for k, (x, high) in enumerate(((0.337, 0.085), (0.35, 0.062), (0.362, 0.04), (0.374, 0.022))):
            kit.box((s * x, y + 0.02 + high / 2, 0), (0.0125, high, 0.03 - 0.003 * k), "brass", bevel=0.0015, segments=1)
    # Trois pieds galbés, tenus par une entretoise.
    for turn in (-30, 90, 210):
        with kit.group((0, 0, 0), (0, turn, 0)):
            outer = spline([(0.38, 0.645), (0.38, 0.56), (0.355, 0.5), (0.322, 0.43), (0.305, 0.34), (0.302, 0.24), (0.318, 0.15), (0.352, 0.075), (0.385, 0.045), (0.392, 0.03)], 2)
            inner = spline([(0.315, 0.645), (0.312, 0.56), (0.288, 0.49), (0.252, 0.42), (0.235, 0.34), (0.235, 0.24), (0.25, 0.16), (0.278, 0.09), (0.312, 0.045), (0.32, 0.03)], 2)
            kit.extrude(outer + inner[::-1], -0.024, 0.024, "z", "walnut_y", bevel=0.004, segments=1)
            for side in (-1, 1):
                # Un filet creusé suit le galbe.
                middle = [((a[0] + b[0]) / 2 + 0.018, (a[1] + b[1]) / 2, side * 0.0245) for a, b in zip(outer[1:-3], inner[1:-3])]
                sweep(middle, bar(0.004, 0.003), "gap", (0, 0, 1))
            kit.loft([([(0.316, -0.03), (0.4, -0.03), (0.4, 0.03), (0.316, 0.03)], 0.028), ([(0.316, -0.03), (0.4, -0.03), (0.4, 0.03), (0.316, 0.03)], 0.036)], "brass")
            kit.loft([([(0.33, -0.023), (0.386, -0.023), (0.386, 0.023), (0.33, 0.023)], 0.0), ([(0.32, -0.027), (0.396, -0.027), (0.396, 0.027), (0.32, 0.027)], 0.03)], "brass")
            for k, (high, wide) in enumerate(((0.1, 0.014), (0.082, 0.034), (0.06, 0.054))):
                kit.box((0.386 - 0.003 * k, y - 0.018 - high / 2, 0), (0.014, high, wide), "brass", bevel=0.0015, segments=1)
            kit.box((0.15, 0.255, 0), (0.2, 0.034, 0.03), "walnut_x", bevel=0.004, segments=1)
    hexagon = [(r * math.cos(math.radians(a)), r * math.sin(math.radians(a))) for a, r in ((90 + 60 * k + 180 + d, 0.098) for k in range(0, 6, 2) for d in (-17, 17))]
    kit.extrude(hexagon, 0.228, 0.276, "y", "walnut_x", bevel=0.005, segments=1)
    kit.extrude([(x * 0.86, z * 0.86) for x, z in hexagon], 0.274, 0.288, "y", "walnut_x", bevel=0.004, segments=1)
    lathe([(0.0, 0.288), (0.026, 0.288), (0.026, 0.296), (0.013, 0.302), (0.018, 0.315), (0.0165, 0.33), (0.008, 0.342), (0.009, 0.35), (0.0, 0.358)], "brass", sides=14)


# --- Échelle ---------------------------------------------------------------------------------------------------

def library_ladder():
    """Échelle de bibliothèque penchée : crochets et sabots à roulettes de laiton, trois livres."""
    lean = 11.0
    w, length = 0.52, 2.42
    with kit.group((0, 0.052, 0.24), (-lean, 0, 0)):
        for s in (-1, 1):
            x = s * w / 2
            kit.box((x, 0.05 + length / 2, 0), (0.042, length - 0.1, 0.096), "walnut_y", bevel=0.005, segments=1)
            kit.cyl((x, length, 0), 0.048, 0.048, 0.042, "walnut_y", 16, rot=(0, 0, 90))
            # Le crochet : une lame de laiton vissée, qui se recourbe vers le mur.
            y = length - 0.11
            hook = [(x + s * 0.025, y, 0.0), (x + s * 0.025, y + 0.19, 0.0)]
            hook += [(x + s * 0.025, y + 0.19 + 0.062 * math.sin(a), -0.062 + 0.062 * math.cos(a)) for a in np.linspace(0, PI, 11)[1:]]
            hook += [(x + s * 0.025, y + 0.15, -0.126)]
            sweep(hook, bar(0.009, 0.03), "brass", (1, 0, 0), bevel=0.002)
            for k in (0.02, 0.07):
                kit.cyl((x + s * 0.0415, y + k, 0), 0.007, 0.007, 0.005, "gold", 8, rot=(0, 0, 90))
            # La patte qui guide l'échelle sur la tringle.
            kit.box((x + s * 0.02, length - 0.3, -0.005), (0.008, 0.045, 0.07), "brass", bevel=0.002, segments=1)
            kit.box((x + s * 0.045, length - 0.3, -0.042), (0.056, 0.045, 0.008), "brass", bevel=0.002, segments=1)
            for dx in (0.034, 0.058):
                kit.cyl((x + s * dx, length - 0.3, -0.036), 0.006, 0.006, 0.006, "gold", 8, rot=(90, 0, 0))
            # Le sabot et sa roulette.
            kit.box((x, 0.055, 0), (0.056, 0.085, 0.108), "brass", bevel=0.004, segments=1)
            kit.cyl((x + s * 0.0295, 0.06, 0), 0.007, 0.007, 0.006, "gold", 8, rot=(0, 0, 90))
            kit.cyl((x, 0.0, 0), 0.046, 0.046, 0.028, "walnut_x", 18, rot=(0, 0, 90), bevel=0.004)
            kit.cyl((x, 0.0, 0), 0.014, 0.014, 0.044, "brass", 10, rot=(0, 0, 90))
        kit.box((0, length - 0.075, 0), (w - 0.02, 0.09, 0.03), "walnut_x", bevel=0.004, segments=1)
        # Les marches, à plat, rainurées.
        for k in range(6):
            y = 0.33 + 0.335 * k
            with kit.group((0, y, 0), (lean, 0, 0)):
                kit.box((0, 0, 0.012), (w - 0.03, 0.028, 0.135), "walnut_x", bevel=0.004, segments=1)
                for z in (-0.02, 0.0, 0.02):
                    for s in (-1, 1):
                        kit.box((s * 0.13, 0.0142, z + 0.012), (0.13 - 0.02 * abs(z) / 0.02, 0.0016, 0.004), "gap")
                if k == 2:
                    for j, (bw, bh, bd, color, turn) in enumerate(((0.225, 0.036, 0.15, "book_tan", 8), (0.205, 0.032, 0.14, "book_blue", 2), (0.18, 0.04, 0.125, "book_wine", 14))):
                        y0 = 0.0145 + (0.0, 0.037, 0.07)[j]
                        with kit.group((0.06, y0, 0.015), (0, turn, 0)):
                            kit.box((0.003, bh / 2, 0), (bw - 0.012, bh - 0.007, bd - 0.012), "pages")
                            for yb in (0.002, bh - 0.002):
                                kit.box((0, yb, 0), (bw, 0.004, bd), color, bevel=0.001, segments=1)
                            kit.box((0, bh / 2, bd / 2 - 0.002), (bw, bh, 0.006), color, bevel=0.002, segments=1)
                            for xb in (-0.36, -0.2, 0.2, 0.36):
                                kit.box((bw * xb, bh / 2, bd / 2 + 0.0015), (0.0045, bh + 0.0004, 0.003), "gold_soft")
            for s in (-1, 1):
                for z in (-0.018, 0.018):
                    kit.cyl((s * (w / 2 + 0.0215), y, z), 0.0055, 0.0055, 0.003, "walnut_z", 8, rot=(0, 0, 90))


# --- Cendrier sur pied --------------------------------------------------------------------------------------------

def ashtray_stand():
    """Cendrier Art déco : socle noir, colonne chromée à bagues, coupe de verre fumé à facettes."""
    s = 36
    lathe([(0.0, 0.0), (0.132, 0.0), (0.137, 0.005), (0.137, 0.024), (0.131, 0.03), (0.0, 0.03)], "black_lacquer", sides=s)
    lathe([(0.0, 0.03), (0.122, 0.03), (0.125, 0.034), (0.122, 0.04), (0.0, 0.04)], "chrome_hi", sides=s)
    lathe([(0.0, 0.04), (0.108, 0.04), (0.11, 0.044), (0.11, 0.054), (0.104, 0.06), (0.0, 0.06)], "black_lacquer", sides=s)
    lathe([(0.0, 0.06), (0.057, 0.06), (0.058, 0.07), (0.048, 0.073), (0.048, 0.08), (0.037, 0.083), (0.034, 0.09), (0.034, 0.15), (0.0, 0.15)], "chrome_hi", sides=24)

    def rings(y, count, wide, pitch):
        profile = [(0.022, y)]
        for k in range(count):
            r = wide * (1 - 0.1 * abs(k - (count - 1) / 2))
            profile += [(r - 0.004, y + pitch * k), (r, y + pitch * (k + 0.25)), (r, y + pitch * (k + 0.7)), (r - 0.004, y + pitch * (k + 0.95))]
        lathe(profile + [(0.022, y + pitch * count)], "chrome_hi", sides=24)
    rings(0.146, 5, 0.041, 0.0105)
    lathe([(0.023, 0.19), (0.023, 0.44)], "chrome_hi", sides=24)
    rings(0.434, 5, 0.038, 0.0092)
    lathe([(0.026, 0.478), (0.026, 0.535), (0.032, 0.54), (0.032, 0.549), (0.044, 0.553), (0.044, 0.562), (0.0, 0.562)], "chrome_hi", sides=24)
    # La coupe : dix facettes, un fond épais, un bord large.
    n = 10
    lathe([(0.04, 0.562), (0.105, 0.585), (0.145, 0.63), (0.158, 0.676)], "smoke_glass", sides=n)
    lathe([(0.158, 0.676), (0.14, 0.682), (0.126, 0.676)], "smoke_rim", sides=n)
    lathe([(0.126, 0.676), (0.116, 0.63), (0.085, 0.604), (0.0, 0.6)], "smoke_glass", sides=n, angle_offset=PI / n)
    # Les arêtes du cristal : des losanges sur le tour.
    def rim_point(k, r, y):
        a = 2 * PI * k / n
        return (r * math.cos(a), y, r * math.sin(a))
    for k in range(n):
        for a, c in ((rim_point(k, 0.106, 0.585), rim_point(k + 0.5, 0.139, 0.63)), (rim_point(k + 0.5, 0.139, 0.63), rim_point(k + 1, 0.106, 0.585)),
                     (rim_point(k + 0.5, 0.139, 0.63), rim_point(k, 0.158, 0.676)), (rim_point(k + 0.5, 0.139, 0.63), rim_point(k + 1, 0.158, 0.676)), (rim_point(k, 0.158, 0.677), rim_point(k + 1, 0.158, 0.677))):
            kit.tube([a, c], 0.0014, "smoke_rim", smooth=False, bevel_resolution=0)
    lathe([(0.0, 0.601), (0.034, 0.601), (0.034, 0.607), (0.018, 0.612), (0.011, 0.62), (0.011, 0.652), (0.022, 0.66), (0.022, 0.668), (0.016, 0.672), (0.0, 0.673)], "chrome_hi", sides=16)
    kit.lathe([(0.143, 0.592), (0.15, 0.592), (0.15, 0.61), (0.143, 0.61)], "chrome_hi", sides=40, closed=True)
    for k in range(4):
        with kit.group((0, 0, 0), (0, 45 + 90 * k, 0)):
            kit.box((0.154, 0.633, 0), (0.007, 0.088, 0.02), "chrome_hi", bevel=0.0015, segments=1)
            # Le repose-cigarette : une gouttière.
            section = [(0.0145 * math.cos(a), 0.0145 * math.sin(a)) for a in np.linspace(PI, 2 * PI, 9)] + [(0.0125 * math.cos(a), 0.0125 * math.sin(a)) for a in np.linspace(2 * PI, PI, 9)]
            kit.extrude(section, 0.108, 0.176, "x", "chrome_hi", center=(0, 0.6915, 0))


# --- Trophée de cerf ------------------------------------------------------------------------------------------------

def antler_color(n):
    """Brun dans les sillons, ivoire vers les pointes (l'attribut « tone » vaut 1 à la pointe)."""
    tone = n.node("ShaderNodeAttribute", attribute_name="tone").outputs["Fac"]
    streak = n.noise(1.0, 4.0, n.stretched((120.0, 120.0, 22.0)), 0.6, 0.6)
    bark = n.ramp(streak, [(0.34, linear("#5b442e")), (0.52, linear("#7f6344")), (0.72, linear("#9f845f"))])
    return n.mix(tone, bark, linear("#dccfb0"))


def skull_color(n):
    spots = n.ramp(n.noise(38.0, 4.0), [(0.3, linear("#cdbb93")), (0.6, linear("#ebe1c8"))])
    return n.mix(n.ramp(n.noise(11.0, 2.0), [(0.55, 0.0), (0.75, 0.5)]), spots, linear("#b79f73"))


define("antler", "satin", antler_color, edges=0.2, cavity=1.1, reach=0.03, weight=1.2)
define("skull_bone", "matte", skull_color, edges=0.3, cavity=1.2, reach=0.025, weight=1.4)


def modelled(clay, material, target, tips=None):
    """Une pièce de pâte à modeler, allégée à « target » triangles, ajoutée aux pièces du modèle."""
    obj = clay.mesh("argile")
    count = sum(len(p.vertices) - 2 for p in obj.data.polygons)
    modifier = obj.modifiers.new("Allège", "DECIMATE")
    modifier.ratio = min(target / count, 1.0)
    bpy.context.view_layer.update()
    mesh = bpy.data.meshes.new_from_object(obj.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(obj, do_unlink=True)
    points = np.empty(len(mesh.vertices) * 3, dtype=np.float32)
    mesh.vertices.foreach_get("co", points)
    points = points.reshape(-1, 3)
    points = np.stack((points[:, 0], points[:, 2], -points[:, 1]), 1)     # des axes de Blender à ceux du kit
    mesh.vertices.foreach_set("co", points.ravel())
    if tips is not None:
        tone = np.zeros(len(points), dtype=np.float32)
        for tip, reach in tips:
            d = np.linalg.norm(points - np.array(tip, dtype=np.float32) * 0.01, axis=1) / (reach * 0.01)
            tone = np.maximum(tone, np.clip(1.05 - d, 0, 1))
        mesh.attributes.new("tone", "FLOAT", "POINT").data.foreach_set("value", tone)
    part = bpy.data.objects.new("part", mesh)
    bpy.context.scene.collection.objects.link(part)
    mesh.materials.clear()
    mesh.materials.append(kit.mat(material))
    kit.PARTS.append(part)


def shield(scale_x, scale_y, cy=0.225):
    """L'écu : pointe en haut, épaules creusées, flancs galbés, pointe en bas (0,34 x 0,47 m)."""
    half = [(0.0, 0.47)] + spline([(0.0, 0.47), (0.045, 0.445), (0.105, 0.432)], 3)[1:] + spline([(0.105, 0.432), (0.118, 0.385), (0.168, 0.345)], 4)[1:]
    half += spline([(0.168, 0.345), (0.152, 0.29), (0.157, 0.2), (0.135, 0.125), (0.075, 0.062), (0.022, 0.022), (0.0, 0.0)], 4)[1:]
    points = half + [(-x, y) for x, y in reversed(half[1:-1])]
    return [(x * scale_x * 1.12, cy + (y - cy) * scale_y * (1.07 if scale_y > 0.75 else 1.0)) for x, y in points]


def carved_leaf(x, y, z, angle, length, width):
    """Une feuille de laurier en relief, avec son arête centrale."""
    a = math.radians(angle)
    ux, uy = math.cos(a), math.sin(a)
    middle, sides = [], ([], [])
    for t, k, lift in ((0.0, 0.0, 0.002), (0.3, 0.85, 0.0075), (0.6, 1.0, 0.0085), (1.0, 0.0, 0.003)):
        px, py = x + ux * length * t, y + uy * length * t
        middle.append((px, py, z + lift))
        for s, side in zip((1, -1), sides):
            side.append((px - uy * width * k * s, py + ux * width * k * s, z - 0.001))
    for side, flip in zip(sides, (False, True)):
        rows = [side, middle] if flip else [middle, side]
        grid_surface(rows, "carved_y")


def antlers_trophy():
    """Bois de cerf à douze cors sur un écu de chêne sculpté."""
    # L'écu, en quatre épaisseurs.
    kit.extrude(shield(1.0, 1.0), 0.0, 0.02, "z", "carved_y", bevel=0.007, segments=1)
    kit.extrude(shield(0.9, 0.92), 0.018, 0.03, "z", "carved_y", bevel=0.006, segments=1)
    kit.extrude(shield(0.8, 0.83), 0.026, 0.034, "z", "carved_y", bevel=0.003, segments=1)
    outline = shield(0.76, 0.79)
    sweep([(x, y, 0.034) for x, y in reversed(outline)], [(-0.003, -0.002), (0.003, -0.002), (0.002, 0.004), (-0.002, 0.004)], "carved_y", (0, 0, 1), closed=True)
    kit.extrude(shield(0.4, 0.44, 0.24), 0.03, 0.044, "z", "carved_y", bevel=0.005, segments=1)
    kit.extrude(shield(0.33, 0.37, 0.24), 0.04, 0.052, "z", "carved_y", bevel=0.004, segments=1)
    z = 0.034
    for s in (-1, 1):
        # Les lauriers : en bas de chaque côté, et deux petites branches en haut.
        stem = spline([(0.012, 0.085), (0.05, 0.1), (0.082, 0.135), (0.1, 0.18), (0.102, 0.215)], 3)
        sweep([(s * x, y, z + 0.001) for x, y in stem], bar(0.004, 0.005), "carved_y", (0, 0, 1))
        for k in range(1, len(stem) - 1):
            (x0, y0), (x1, y1) = stem[k - 1], stem[k + 1]
            along = math.degrees(math.atan2(y1 - y0, x1 - x0))
            for side in (-1, 1):
                angle = along + side * 34
                carved_leaf(s * stem[k][0], stem[k][1], z, angle if s > 0 else 180 - angle, 0.032, 0.0062)
        carved_leaf(s * stem[-1][0], stem[-1][1], z, 90, 0.03, 0.006)
        stem = spline([(0.012, 0.352), (0.04, 0.362), (0.066, 0.35), (0.082, 0.322)], 3)
        sweep([(s * x, y, z + 0.001) for x, y in stem], bar(0.0035, 0.005), "carved_y", (0, 0, 1))
        for k in range(1, len(stem), 2):
            (x0, y0), (x1, y1) = stem[k - 1], stem[min(k + 1, len(stem) - 1)]
            along = math.degrees(math.atan2(y1 - y0, x1 - x0))
            for side in (-1, 1):
                angle = along + side * 30
                carved_leaf(s * stem[k][0], stem[k][1], z, angle if s > 0 else 180 - angle, 0.028, 0.0055)
    # Les deux palmettes, en haut et en bas.
    for y, flip in ((0.35, 1), (0.098, -1)):
        for k in range(-2, 3):
            carved_leaf(0, y, z + 0.004, flip * 90 + k * 22, 0.04 if k == 0 else 0.032, 0.0075)
    # La plaque de laiton sous le crâne.
    kit.extrude([(0.0, 0.142), (0.014, 0.16), (0.02, 0.176), (0.012, 0.186), (-0.012, 0.186), (-0.02, 0.176), (-0.014, 0.16)], 0.05, 0.056, "z", "bronze_old", bevel=0.0015, segments=1)
    for s in (-1, 1):
        kit.ring((s * 0.016, 0.17, 0.056), 0.007, 0.0022, "bronze_old", 12, (90, 0, 0), section=5)
    kit.sphere((0, 0.16, 0.057), 0.0045, "gold", segments=8, rings=5)

    # Le crâne : le front, l'arcade des orbites, le haut du museau brisé.
    c = Clay((-9, 14, 4), (9, 34, 17), 0.14)
    c.ball((0, 27.4, 7.2), (3.9, 3.7, 3.9), 0.6)
    c.ball((0, 24.6, 8.4), (3.6, 3.4, 3.1), 1.3)
    c.limb((0, 23.6, 9.4), (0, 18.6, 9.0), 2.9, 2.0, 1.1, flat=0.75, flat_axis=(0, 0, 1))
    for s in (-1, 1):
        c.limb((s * 3.0, 28.4, 8.4), (s * 5.0, 29.8, 9.0), 1.7, 1.7, 0.9)             # les pivots des bois
        c.limb((s * 2.8, 25.8, 9.6), (s * 5.4, 24.6, 7.4), 0.95, 0.42, 0.7)           # l'arcade
        c.limb((s * 5.4, 24.6, 7.4), (s * 4.6, 22.4, 6.6), 0.42, 0.3, 0.4)
        c.ball((s * 4.6, 22.6, 9.4), (1.5, 1.7, 2.4), 0.35, mode="cut")               # l'orbite
        c.ball((s * 1.75, 22.6, 12.0), (0.42, 0.62, 1.5), 0.12, mode="cut")           # le trou au-dessus de l'œil
        c.ball((s * 1.75, 24.4, 12.3), (0.3, 0.38, 1.0), 0.12, mode="cut")
        c.limb((s * 0.75, 18.4, 13.0), (s * 0.95, 14.8, 11.0), 0.3, 0.9, 0.1, mode="cut")
        c.limb((s * 2.1, 19.2, 13.0), (s * 2.5, 15.0, 10.0), 0.3, 0.95, 0.1, mode="cut")
        c.cord([(s * 2.6, 27.6, 11.4), (s * 1.4, 26.2, 12.2), (s * 0.4, 26.6, 12.4)], 0.09, 0.08, mode="cut")
    c.cord([(0, 30.8, 10.4), (0.14, 28, 11.6), (-0.12, 24.5, 12.2), (0.05, 18, 12.0)], 0.12, 0.08, mode="cut")
    c.limb((0, 16.6, 8.0), (0, 20.0, 7.4), 1.6, 1.4, 0.2, mode="cut")
    c.block((0, 20, 2.6), (12, 20, 2.4), 0.1, 0.1, mode="cut")
    modelled(c, "skull_bone", 1250)

    # Les bois : la perche, puis cinq andouillers de chaque côté (unité : le centimètre).
    for s in (-1, 1):
        def side(points):
            return [(s * x, y, z_) for x, y, z_ in points]
        beam = spline([(5.0, 29.8, 9.0), (8.2, 32.2, 10.2), (13.0, 36.5, 12.5), (18.2, 42.5, 14.0), (21.6, 48.8, 14.0), (22.2, 54.0, 13.2), (19.8, 60.5, 12.6), (16.0, 67.6, 12.6)], 4)
        tines = [
            ([(7.6, 31.0, 10.4), (11.0, 28.2, 14.0), (15.5, 26.6, 17.6), (18.8, 27.8, 20.0), (19.8, 30.2, 21.2)], (1.35, 1.2, 0.95, 0.55, 0.22)),
            ([(10.4, 34.0, 11.4), (15.2, 32.6, 14.2), (20.4, 32.6, 16.2), (24.4, 34.8, 17.2), (26.4, 38.0, 17.4)], (1.25, 1.1, 0.9, 0.55, 0.22)),
            ([(18.8, 43.4, 14.0), (22.6, 43.0, 15.6), (27.2, 44.0, 16.8), (30.2, 47.0, 17.0), (31.2, 50.8, 16.6)], (1.35, 1.15, 0.9, 0.55, 0.22)),
            ([(22.0, 53.0, 13.4), (24.8, 56.0, 14.2), (27.4, 60.0, 14.6), (27.8, 65.6, 14.2)], (1.2, 1.0, 0.7, 0.2)),
            ([(20.6, 58.8, 12.6), (21.4, 61.4, 15.2), (21.6, 65.8, 16.4)], (0.95, 0.7, 0.2)),
            ([(19.4, 60.6, 12.6), (16.0, 61.8, 10.4), (12.0, 65.0, 9.0)], (0.95, 0.72, 0.2)),
        ]
        xs = sorted((s * 3.0, s * 34.0))
        c = Clay((xs[0], 23.5, 4.5), (xs[1], 70.5, 23.5), 0.17)
        c.cord(side(beam), (1.95, 1.75, 1.6, 1.6, 1.5, 1.4, 1.0, 0.22), 0.5)
        for points, radii in tines:
            path = spline(points, 4)
            c.cord(side(path), radii, 1.5)
        # La meule : une couronne de perles à la base.
        axis = np.array((3.2, 2.4, 1.2)) / np.linalg.norm((3.2, 2.4, 1.2))
        u = np.cross(axis, (0, 0, 1.0))
        u /= np.linalg.norm(u)
        v = np.cross(axis, u)
        for k in range(13):
            a = 2 * PI * k / 13
            p = np.array((5.7, 30.4, 9.3)) + (u * math.cos(a) + v * math.sin(a)) * 1.95
            c.ball((s * p[0], p[1], p[2]), 0.52, 0.25)
        # Quelques sillons le long de la perche.
        grooves = np.array(beam)
        for k, (dx, dz) in enumerate(((0.9, 1.15), (-0.7, 1.3), (0.1, 1.5), (-1.35, 0.5))):
            line = grooves[3 + k:20] + np.array((dx, 0.0, dz))
            c.cord(side([tuple(p) for p in line]), (0.05, 0.24, 0.05), 0.25, mode="cut")
        tips = [(side([beam[-1]])[0], 10.0)] + [(side([points[-1]])[0], 7.0) for points, _ in tines]
        modelled(c, "antler", 1700, tips)


# --- Râtelier de queues ------------------------------------------------------------------------------------------------

def cue_canvas(light, dark):
    """La queue déroulée : u fait le tour (0 à 1), v suit la longueur (0 à 1,28 m)."""
    def paint():
        c = Canvas(1.0, 1.28, "#d2a566", 560)
        c.data = c.data[:, :max(int(c.data.shape[1] * 0.25), 8)].copy()
        c.x, c.y = c.x[:, :c.data.shape[1]] * 4, c.y[:, :c.data.shape[1]]
        c.edge = lambda distance: np.clip(0.5 - distance * 560, 0, 1)
        rng = np.random.default_rng(2)
        grain = sum(np.sin(2 * PI * c.x * int(rng.integers(3, 14)) + 3 * np.sin(c.y * rng.uniform(1, 5)) + rng.uniform(0, 6)) for _ in range(5)) / 5
        c.cover((c.y < 0.44).astype(np.float32), dark)
        # Les flammes : quatre longues pointes, puis des courtes au talon.
        wave = np.abs((c.x * 4) % 1.0 - 0.5) * 2
        c.cover(((c.y > 0.25) & (c.y < 0.44) & (wave < (c.y - 0.25) / 0.19)).astype(np.float32), light)
        c.cover(((c.y < 0.17) & (wave > c.y / 0.17)).astype(np.float32), light)
        for y0, y1, color in ((0.035, 0.044, "#3a2018"), (0.052, 0.058, "#3a2018"), (0.44, 0.447, "#3a2018"), (0.452, 0.456, "#e8dcc0"), (0.461, 0.468, "#3a2018"), (1.225, 1.262, "#efe8d6"), (1.262, 1.29, "#4a3428")):
            c.cover(((c.y >= y0) & (c.y < y1)).astype(np.float32), color)
        c.shade(1 + 0.07 * grain)
        c.width = 1.0
        return c
    return paint


painted("cue_light", cue_canvas("#c99a58", "#5e3626"), "uv", "satin", edges=0.0, cavity=0.8, weight=1.8)
painted("cue_ivory", cue_canvas("#e8dcc0", "#5e3626"), "uv", "satin", edges=0.0, cavity=0.8, weight=1.8)


def cue_rack():
    """Râtelier mural : six queues, un boulier de marque, corniche et socle à gradins."""
    w, h = 0.8, 1.7
    kit.box((0, 0.86, 0.012), (w - 0.06, 1.46, 0.024), "walnut_y")
    for s in (-1, 1):
        x = s * (w / 2 - 0.04)
        kit.box((x, 0.86, 0.05), (0.034, 1.5, 0.1), "walnut_y", bevel=0.003, segments=1)
        # Les consoles galbées, en haut et en bas.
        top = [(0.09, 1.56), (0.14, 1.56), (0.14, 1.32)] + spline([(0.14, 1.32), (0.138, 1.29), (0.118, 1.262), (0.104, 1.235), (0.09, 1.225)], 3)[1:]
        kit.extrude(top, x - 0.02, x + 0.02, "x", "walnut_y", bevel=0.002, segments=1)
        low = [(0.09, 0.12), (0.142, 0.12)] + spline([(0.142, 0.17), (0.138, 0.205), (0.118, 0.228), (0.104, 0.262), (0.09, 0.27)], 3)
        kit.extrude(low, x - 0.02, x + 0.02, "x", "walnut_y", bevel=0.002, segments=1)
    # Le socle et la corniche à gradins, contre le mur.
    for grow, y0, y1 in ((0.03, 0.0, 0.05), (0.018, 0.05, 0.072), (0.006, 0.072, 0.094), (-0.006, 0.094, 0.115), (-0.02, 0.115, 0.13)):
        kit.box((0, (y0 + y1) / 2, 0.085 + grow / 2), (w + 2 * grow - 0.02, y1 - y0, 0.17 + grow), "walnut_x", bevel=0.003, segments=1)
    for grow, y0, y1 in ((-0.022, 1.54, 1.562), (-0.006, 1.562, 1.585), (0.012, 1.585, 1.61), (0.032, 1.61, 1.64), (0.05, 1.64, h)):
        kit.box((0, (y0 + y1) / 2, 0.076 + grow / 2), (w + 2 * grow - 0.02, y1 - y0, 0.152 + grow), "walnut_x", bevel=0.003, segments=1)
    kit.box((0, 1.325, 0.075), (w - 0.1, 0.022, 0.13), "walnut_x", bevel=0.003, segments=1)
    kit.box((0, 1.305, 0.068), (w - 0.1, 0.02, 0.11), "walnut_x")
    kit.box((0, 1.13, 0.034), (w - 0.1, 0.055, 0.026), "walnut_x", bevel=0.003, segments=1)
    # Les six queues et leurs pinces.
    gap = (w - 0.2) / 5
    for k in range(6):
        x = -(w - 0.2) / 2 + gap * k
        z = 0.082
        n = 10
        rows, uvs = [], []
        for v, r in ((0.0, 0.0165), (0.05, 0.0172), (0.45, 0.0135), (0.9, 0.009), (1.2, 0.0068), (1.225, 0.0068), (1.275, 0.0062)):
            rows.append([(x + r * math.cos(-2 * PI * j / n), 0.105 + v * 0.915, z + r * math.sin(-2 * PI * j / n)) for j in range(n)])
            uvs.append([(j / n, v) for j in range(n + 1)])
        grid_surface(rows, "cue_ivory" if k in (1, 4, 5) else "cue_light", uvs, closed=True)
        kit.cyl((x, 0.105 + 1.276 * 0.915, z), 0.004, 0.0062, 0.005, "cork", n)
        kit.ring((x, 0.131, z), 0.024, 0.003, "gap", 14, section=4)
        for s in (-1, 1):
            kit.box((x + s * 0.0165, 1.13, 0.064), (0.007, 0.024, 0.044), "brass", bevel=0.002, segments=1)
        kit.box((x, 1.13, 0.0495), (0.046, 0.024, 0.006), "brass")
    # Le boulier : trois tringles entre deux montants à gradins.
    for s in (-1, 1):
        for k, (dx, high) in enumerate(((0.0, 0.16), (0.013, 0.115), (0.025, 0.075), (0.036, 0.035))):
            kit.box((s * (0.278 + dx), 1.443, 0.085), (0.0125, high, 0.02 - 0.003 * k), "gold", bevel=0.0015, segments=1)
        kit.box((s * 0.278, 1.443, 0.055), (0.012, 0.03, 0.06), "gold")
    red, ivory, gold, brown = "bead_red", "bead_ivory", "bead_gold", "bead_brown"
    layout = [([red, red, ivory, gold, ivory, gold], [red, red, gold, gold, gold, red]), ([], [ivory, ivory, gold, gold, gold, red, red]), ([red, red, gold, gold, ivory, ivory], [ivory, ivory, gold, gold, red, red])]
    for row, (left, right) in enumerate(layout):
        y = 1.443 + 0.049 * (1 - row)
        kit.cyl((0, y, 0.085), 0.0028, 0.0028, 0.55, "gold", 6, rot=(0, 0, 90))
        beads = [(-0.258 + 0.0245 * k, m) for k, m in enumerate(left)] + [(0.258 - 0.0245 * (len(right) - 1 - k), m) for k, m in enumerate(right)]
        if row == 1:
            beads += [(-0.012, brown), (0.0125, brown)]
        for x, material in beads:
            kit.sphere((x, y, 0.085), 0.0175, material, (0.68, 1, 1), 8, 6)


# --- Cave à cigares -----------------------------------------------------------------------------------------------------------

def hygrometer_canvas():
    c = Canvas(0.06, 0.06, "#ece3cd", 3000, -0.148, 1.02)
    cx, cy = -0.118, 1.05
    for k in range(13):
        a = math.radians(220 - 260 * k / 12)
        r0 = 0.0125 if k % 3 == 0 else 0.0145
        c.line([(cx + r0 * math.cos(a), cy + r0 * math.sin(a)), (cx + 0.0175 * math.cos(a), cy + 0.0175 * math.sin(a))], 0.0009, "#4a3828")
    c.line([(cx - 0.005, cy - 0.005), (cx + 0.0105, cy + 0.0105)], 0.0013, "#2a1d16")
    c.disc(cx, cy, 0.0022, "#2a1d16")
    return c


painted("hygrometer", hygrometer_canvas, "z", "satin", edges=0.0, cavity=0.5, weight=3.0)


def cigar_box(x, y, z, w, h, d, material, seal="label_cream"):
    """Une boîte à cigares : couvercle, bande de garantie, médaillon."""
    kit.box((x, y + h * 0.4, z), (w, h * 0.8, d), material, bevel=0.0015, segments=1)
    kit.box((x, y + h * 0.9, z), (w + 0.003, h * 0.2, d + 0.003), material, bevel=0.0015, segments=1)
    f = z + d / 2
    if seal == "clasp":
        kit.box((x, y + h * 0.72, f + 0.002), (0.028, 0.012, 0.004), "gold", bevel=0.001, segments=1)
        return
    kit.box((x - w * 0.36, y + h * 0.42, f + 0.001), (w * 0.16, h * 0.7, 0.002), seal)
    kit.box((x + w * 0.05, y + h * 0.5, f + 0.001), (0.026, h * 0.62, 0.002), "gold_soft")
    kit.box((x + w * 0.05, y + h * 0.5, f + 0.002), (0.02, h * 0.48, 0.002), "bead_red" if material != "box_red" else "label_cream")


def cigar_tray(x, y, z, w):
    """Une boîte ouverte, penchée vers la vitre, pleine de cigares."""
    with kit.group((x, y + 0.03, z), (16, 0, 0)):
        d, h = 0.2, 0.045
        kit.box((0, 0.003, 0), (w, 0.006, d), "cedar_x")
        for s in (-1, 1):
            kit.box((s * (w / 2 - 0.003), h / 2, 0), (0.006, h, d), "cedar_x")
            kit.box((0, h / 2, s * (d / 2 - 0.003)), (w - 0.01, h * (0.72 if s > 0 else 1.0), 0.006), "cedar_x")
        count = 7
        for k in range(count):
            cx = (k - (count - 1) / 2) * (w - 0.026) / (count - 1)
            kit.cyl((cx, 0.037, -0.004), 0.0095, 0.0095, 0.165, "cigar", 7, rot=(90, 0, 0))
            kit.cyl((cx, 0.037, 0.045), 0.0099, 0.0099, 0.014, "cigar_band", 7, rot=(90, 0, 0))


def humidor_cabinet():
    """Cave à cigares en acajou : porte vitrée, hygromètre, six étages de boîtes."""
    w, d, h = 0.5, 0.36, 1.3
    y0, y1 = 0.145, 1.155
    feet(w + 0.03, d + 0.03, 0.066, 0.1, "mahogany_x", shoe_height=0.018)
    moulding(w, d, [(0.017, 0.06, 0.105), (0.011, 0.103, 0.12), (0.005, 0.118, y0 + 0.002)], "mahogany_x", 0.004)
    moulding(w, d, [(0.007, y1 - 0.002, 1.166), (0.016, 1.176, 1.2)], "mahogany_x", 0.003)
    moulding(w, d, [(0.0135, 1.165, 1.177)], "gold", 0.002)
    moulding(w, d, [(-0.006, 1.199, 1.232), (-0.028, 1.231, 1.266), (-0.052, 1.265, h)], "mahogany_x", 0.004)
    # La caisse : dos, côtés à panneau, dedans en cèdre.
    kit.box((0, (y0 + y1) / 2, -d / 2 + 0.01), (w - 0.01, y1 - y0, 0.02), "mahogany_y")
    kit.box((0, (y0 + y1) / 2, -d / 2 + 0.022), (w - 0.04, y1 - y0 - 0.01, 0.006), "cedar_y")
    for s in (-1, 1):
        kit.box((s * (w / 2 - 0.02), (y0 + y1) / 2, 0), (0.016, y1 - y0, d - 0.02), "mahogany_y")
        kit.box((s * (w / 2 - 0.03), (y0 + y1) / 2, -0.01), (0.005, y1 - y0, d - 0.05), "cedar_y")
        side_panel(s * (w / 2 - 0.012), y0, y1, d - 0.004, "mahogany_y", "mahogany_x", 0.04, s)
    zf = d / 2 - 0.012
    # La porte : cadre d'acajou, filet doré, vitre.
    post, high = 0.058, 0.062
    for s in (-1, 1):
        kit.box((s * (w / 2 - 0.009), (y0 + y1) / 2, zf + 0.004), (0.018, y1 - y0, 0.022), "mahogany_y")
        kit.box((s * (w / 2 - 0.02 - post / 2), (y0 + y1) / 2, zf + 0.007), (post, y1 - y0 - 0.006, 0.024), "mahogany_y", bevel=0.002, segments=1)
        y = y1 - high / 2 - 0.003 if s > 0 else y0 + high / 2 + 0.003
        kit.box((0, y, zf + 0.007), (w - 0.04 - 2 * post, high, 0.024), "mahogany_x")
    gx, ga, gb = w / 2 - 0.02 - post, y0 + high + 0.003, y1 - high - 0.003
    sweep([(-gx, ga, zf + 0.018), (gx, ga, zf + 0.018), (gx, gb, zf + 0.018), (-gx, gb, zf + 0.018)], [(-0.007, -0.012), (0.003, -0.012), (0.003, 0.004), (-0.007, 0.002)], "gold", (0, 0, 1), closed=True)
    kit.box((0, (ga + gb) / 2, zf + 0.01), (2 * gx - 0.004, gb - ga - 0.004, 0.003), "door_pane")
    # La poignée à gauche, trois charnières à gradins à droite.
    x = -(w / 2 - 0.02 - post / 2)
    zp = zf + 0.019
    for width, high_, lift in ((0.022, 0.1, 0.002), (0.014, 0.118, 0.0015), (0.008, 0.13, 0.001)):
        kit.box((x, 0.63, zp + lift), (width, high_, 0.004), "gold", bevel=0.001, segments=1)
    lathe([(0.0055, 0.0), (0.0055, 0.014), (0.0125, 0.02), (0.0135, 0.028), (0.008, 0.033), (0.0, 0.034)], "gold", (x, 0.65, zp + 0.003), 12, rot=(90, 0, 0))
    kit.cyl((x, 0.603, zp + 0.0045), 0.0038, 0.0038, 0.0015, "gap", 8, rot=(90, 0, 0))
    kit.box((x, 0.594, zp + 0.0045), (0.0035, 0.015, 0.0015), "gap")
    for y in (0.27, 0.64, 1.03):
        for reach, high_ in ((0.012, 0.07), (0.022, 0.044), (0.031, 0.02)):
            kit.box((w / 2 - 0.02 - reach / 2, y, zp + 0.002), (reach, high_, 0.004), "gold", bevel=0.001, segments=1)
        kit.cyl((w / 2 - 0.0175, y, zp + 0.003), 0.0045, 0.0045, 0.078, "gold", 8)
    # Les étagères et leur contenu.
    inside = w - 0.07
    front = zf - 0.022
    shelves = [0.31, 0.47, 0.635, 0.79, 0.94]
    for y in shelves:
        kit.box((0, y - 0.011, -0.012), (inside, 0.022, d - 0.075), "cedar_x", bevel=0.002, segments=1)
    kit.box((0, y0 + 0.012, -0.012), (inside, 0.024, d - 0.075), "cedar_x")
    depth, z = 0.2, front - 0.11
    for y in shelves[3:]:
        for s in (-1, 1):
            cigar_tray(s * 0.099, y, z, 0.185)
    stacks = {2: [("cedar_x", "box_brown"), ("cedar_x", "box_red")], 1: [("cedar_x", "box_orange"), ("cedar_x", "box_brown")], 0: [("cedar_x", "box_red"), ("cedar_x", "box_green")]}
    for level, pairs in stacks.items():
        for s, (upper, lower) in zip((-1, 1), pairs):
            cigar_box(s * 0.1, shelves[level], z, 0.18, 0.05, depth, lower)
            cigar_box(s * 0.1 + 0.004, shelves[level] + 0.051, z - 0.004, 0.165, 0.046, depth - 0.012, upper, "clasp" if s < 0 else "label_cream")
    # Les deux tiroirs humidificateurs du bas.
    kit.box((0, y0 + 0.08, z + 0.02), (0.012, 0.115, 0.16), "cedar_y")
    for s in (-1, 1):
        kit.box((s * 0.1, y0 + 0.068, z + 0.02), (0.178, 0.085, 0.16), "cedar_x", bevel=0.002, segments=1)
        f = z + 0.1
        if s < 0:
            kit.box((s * 0.1, y0 + 0.068, f + 0.002), (0.1, 0.036, 0.004), "gold", bevel=0.0015, segments=1)
            for k in (-2, -1, 1, 2):
                kit.box((s * 0.1 + k * 0.017, y0 + 0.068, f + 0.0045), (0.009, 0.022, 0.0015), "gap")
            kit.sphere((s * 0.1, y0 + 0.068, f + 0.007), 0.007, "gold", segments=8, rings=5)
        else:
            for k in range(4):
                kit.box((s * 0.1, y0 + 0.045 + 0.013 * k, f + 0.001), (0.1, 0.005, 0.0015), "gap")
            kit.box((s * 0.1, y0 + 0.1, f + 0.003), (0.03, 0.008, 0.006), "gold")
    lathe([(0.0, 0.0), (0.0215, 0.0)], "hygrometer", (-0.118, 1.05, front + 0.006), 20, rot=(-90, 0, 0))
    lathe([(0.0, 0.0), (0.0215, 0.0)][::-1], "hygrometer", (-0.118, 1.05, front + 0.006), 20, rot=(90, 0, 0))
    kit.ring((-0.118, 1.05, front + 0.005), 0.0235, 0.004, "gold", 20, (90, 0, 0), section=6)


# --- Chariot à alcools -----------------------------------------------------------------------------------------------------------

def siphon_canvas():
    """Le treillis d'argent du siphon, déroulé (u : le tour)."""
    c = Canvas(0.27, 0.19, "#8f989b", 2600)
    pitch = 0.0135
    for lean in (-1, 1):
        d = (c.x * 1.0 + lean * c.y * 0.72) % pitch
        near = np.abs(d - pitch / 2)
        c.cover(np.clip(1 - near / 0.0028, 0, 1), "#e6e8e4")
    c.shade(1 + 0.12 * np.sin(c.x / 0.27 * 2 * PI * 3))
    return c


painted("siphon_mesh", siphon_canvas, "uv", "metal", edges=0.0, cavity=0.7, weight=2.0)


def carafe(x, y, z, turn, drink):
    """Une carafe carrée de cristal taillé, à demi pleine, avec son bouchon à pans."""
    def sq(a, r=0.24):
        return [(px, pz) for px, pz in kit.rounded_rect(2 * a, 2 * a, a * r, 1)]
    with kit.group((x, y, z), (0, turn, 0)):
        kit.loft([(sq(0.039), 0.008), (sq(0.0405), 0.012), (sq(0.0405), 0.085), (sq(0.04), 0.088)], drink)
        kit.loft([(sq(0.041), 0.0), (sq(0.043), 0.006), (sq(0.043), 0.118), (sq(0.036), 0.134), (sq(0.017, 0.5), 0.148), (sq(0.0145, 0.6), 0.152), (sq(0.0145, 0.6), 0.172)], "decanter")
        # Les tailles en losange, sur le bas.
        for s in range(4):
            with kit.group((0, 0, 0), (0, 90 * s, 0)):
                for k in range(4):
                    cx = -0.027 + 0.018 * k
                    kit.loft([([(cx - 0.0006, 0.0425), (cx + 0.0006, 0.0425), (cx + 0.0006, 0.0435), (cx - 0.0006, 0.0435)], 0.008), ([(cx - 0.0075, 0.0425), (cx + 0.0075, 0.0425), (cx + 0.003, 0.0465), (cx - 0.003, 0.0465)], 0.03),
                              ([(cx - 0.0006, 0.0425), (cx + 0.0006, 0.0425), (cx + 0.0006, 0.0435), (cx - 0.0006, 0.0435)], 0.054)], "decanter_cut")
        kit.lathe([(0.0145, 0.17), (0.0205, 0.173), (0.0205, 0.178), (0.0135, 0.18)], "decanter_cut", sides=12)
        kit.loft([(sq(0.0095, 0.5), 0.176), (sq(0.0115, 0.5), 0.184), (sq(0.025, 0.4), 0.192), (sq(0.026, 0.4), 0.208), (sq(0.021, 0.4), 0.215)], "decanter_cut")


def tumbler(x, y, z):
    """Un verre à whisky taillé."""
    with kit.group((x, y, z)):
        lathe([(0.0, 0.0), (0.0275, 0.0), (0.0305, 0.004), (0.0315, 0.038)], "decanter_cut", sides=12)
        lathe([(0.0315, 0.038), (0.033, 0.074)], "decanter", sides=12)
        lathe([(0.033, 0.074), (0.0305, 0.074), (0.0285, 0.012), (0.0, 0.01)], "decanter", sides=12)
        kit.ring((0, 0.074, 0), 0.0317, 0.0013, "decanter_cut", 12, section=3)


def bottle(x, y, z, body, label, cap, height, radius, long_neck=False, turn=0.0):
    with kit.group((x, y, z), (0, turn, 0)):
        r, h = radius, height
        shoulder = 0.52 if long_neck else 0.6
        lathe([(0.0, 0.0), (r * 0.92, 0.0), (r, h * 0.02), (r, h * shoulder), (r * 0.82, h * (shoulder + 0.07)), (r * 0.42, h * (shoulder + (0.2 if long_neck else 0.12))), (r * 0.36, h * 0.86)], body, sides=16)
        lathe([(r * 1.012, h * 0.12), (r * 1.012, h * 0.44)], label, sides=16)
        lathe([(r * 0.44, h * 0.84), (r * 0.46, h * 0.845), (r * 0.46, h * 0.985), (r * 0.4, h), (0.0, h)], cap, sides=12)


def bar_cart():
    """Chariot à alcools en laiton et laque marine : carafes, siphon, verres et bouteilles."""
    w, d, r = 0.72, 0.4, 0.07
    g = "gold_soft"
    # Les plateaux : une ceinture de laque entre deux filets de laiton, puis la galerie.
    for y, deck in ((0.2, "navy_deck"), (0.6, "mirror_deck")):
        kit.extrude(rounded(w - 0.012, d - 0.012, r - 0.006), y - 0.012, y + 0.004, "y", deck)
        rail(rounded(w, d, r, 4), y - 0.006, 0.01, 0.024, "navy")
        rail(rounded(w, d, r, 4), y + 0.01, 0.015, 0.009, g)
        rail(rounded(w, d, r, 4), y - 0.022, 0.015, 0.009, g)
        rail(rounded(w, d, r, 4), y + 0.07, 0.011, 0.015, g)
        for k in (-1, 0, 1):
            for s in (-1, 1):
                kit.box((k * 0.018, y + 0.04, s * d / 2), (0.007, 0.052, 0.007), g)
                kit.box((s * w / 2, y + 0.04, k * 0.018), (0.007, 0.052, 0.007), g)
    # Les montants ; à droite, ils se courbent pour porter la poignée.
    edge = d / 2 + 0.013
    lx = w / 2 - 0.12
    for z in (-edge, edge):
        kit.box((-lx, 0.395, z), (0.026, 0.56, 0.018), g, bevel=0.002, segments=1)
        for x in (-lx, lx):
            kit.box((x, 0.405, z + math.copysign(0.0085, z)), (0.01, 0.27, 0.004), "navy")
    side = [(lx, 0.115)] + spline([(lx, 0.655), (lx + 0.008, 0.7), (lx + 0.042, 0.738), (lx + 0.09, 0.752), (lx + 0.125, 0.758)], 3)
    arc = [(side[-1][0] + 0.07 * math.sin(a), side[-1][1] + 0.008 * math.sin(a), edge - 0.075 * (1 - math.cos(a))) for a in np.linspace(0, PI / 2, 7)[1:]]
    for flip in (-1, 1):
        sweep([(x, y, flip * edge) for x, y in side], bar(0.026, 0.018), g, (0, 0, 1))
        sweep([(side[-1][0], side[-1][1], flip * edge)] + [(x, y, flip * z) for x, y, z in arc] + [(arc[-1][0], arc[-1][1], flip * 0.085)], bar(0.018, 0.02), g, (-0.1, 0.99, 0))
    kit.cyl((arc[-1][0], arc[-1][1], 0), 0.0135, 0.0135, 0.19, "navy", 14, rot=(90, 0, 0))
    for s in (-1, 1):
        kit.cyl((arc[-1][0], arc[-1][1], s * 0.097), 0.0155, 0.0155, 0.01, "gold", 14, rot=(90, 0, 0))
    # Les roues à rayons.
    for x in (-lx, lx):
        for z in (-edge, edge):
            kit.box((x, 0.115, z), (0.036, 0.018, 0.036), g, bevel=0.003, segments=1)
            for s in (-1, 1):
                kit.extrude([(x - 0.016, 0.108), (x + 0.016, 0.108), (x + 0.013, 0.055), (x + 0.004, 0.042), (x - 0.006, 0.046)], z + s * 0.0165 - 0.0018, z + s * 0.0165 + 0.0018, "z", g)
            kit.ring((x, 0.052, z), 0.0435, 0.0085, "rubber", 16, (90, 0, 0), section=5)
            kit.ring((x, 0.052, z), 0.0345, 0.0035, g, 16, (90, 0, 0), section=3)
            kit.cyl((x, 0.052, z), 0.0095, 0.0095, 0.04, g, 10, (90, 0, 0))
            for k in range(4):
                kit.box((x, 0.052, z), (0.068, 0.0055, 0.006), g, rot=(0, 0, 45 * k + 20))
    top, low = 0.604, 0.204
    carafe(-0.24, top, -0.07, 14, "cognac")
    carafe(-0.1, top, -0.1, 14, "whisky")
    for x, z in ((-0.115, 0.055), (-0.02, 0.105), (0.005, -0.015), (0.085, 0.055)):
        tumbler(x, top, z)
    # Le siphon.
    with kit.group((0.13, top, -0.08)):
        lathe([(0.0, 0.0), (0.045, 0.0), (0.045, 0.016), (0.0, 0.016)], "navy", sides=20)
        n = 20
        rows, uvs = [], []
        for y, rr in ((0.014, 0.0435), (0.12, 0.0435), (0.148, 0.041), (0.168, 0.033), (0.182, 0.02)):
            rows.append([(rr * math.cos(-2 * PI * j / n), y, rr * math.sin(-2 * PI * j / n)) for j in range(n)])
            uvs.append([(0.27 * j / n, y) for j in range(n + 1)])
        grid_surface(rows, "siphon_mesh", uvs, closed=True)
        lathe([(0.021, 0.178), (0.024, 0.182), (0.024, 0.19), (0.019, 0.194), (0.021, 0.206), (0.0, 0.207)], "gold", sides=16)
        lathe([(0.013, 0.206), (0.014, 0.23), (0.01, 0.236), (0.011, 0.255), (0.0, 0.256)], "silver", sides=12)
        lathe([(0.0095, 0.255), (0.0095, 0.263), (0.0, 0.264)], "gold", sides=10)
        kit.tube([(-0.008, 0.232, 0.0), (-0.03, 0.232, 0.004), (-0.046, 0.21, 0.008), (-0.049, 0.2, 0.009)], 0.0055, "silver", resolution=3, bevel_resolution=1)
        sweep(spline([(0.006, 0.247, 0), (0.026, 0.25, 0), (0.038, 0.232, 0), (0.046, 0.218, 0)], 3), bar(0.004, 0.012), "silver", (0, 0, 1))
    # Le seau à glace.
    with kit.group((0.235, top, 0.02)):
        lathe([(0.0, 0.0), (0.027, 0.0), (0.0365, 0.062), (0.039, 0.064), (0.039, 0.068), (0.035, 0.068), (0.033, 0.05), (0.0, 0.05)], "silver", sides=18)
        rng = np.random.default_rng(6)
        for k in range(7):
            a, q = 2 * PI * k / 7, 0.018 * (k % 3) / 2
            kit.box((q * math.cos(a), 0.062 + 0.004 * (k % 2), q * math.sin(a)), (0.018, 0.016, 0.018), "ice", rot=tuple(rng.uniform(0, 90, 3)))
        kit.tube([(0.006, 0.05, 0.0), (0.024, 0.098, -0.006)], 0.004, "silver", smooth=False, bevel_resolution=0)
        for s in (-1, 1):
            kit.tube([(s * 0.036, 0.056, 0), (s * 0.048, 0.05, 0), (s * 0.044, 0.036, 0), (s * 0.033, 0.034, 0)], 0.0025, "silver", resolution=3, bevel_resolution=0)
    # En bas : quatre bouteilles dans leurs anneaux, une serviette, quatre coupes.
    for x, z, body, label, cap, high, rad, neck in ((-0.27, -0.07, "bottle_amber", "label_cream", "cap_black", 0.255, 0.037, False), (-0.165, -0.1, "bottle_green", "label_blue", "silver", 0.25, 0.034, True),
                                                    (-0.225, 0.095, "bottle_green", "label_cream", "silver", 0.25, 0.034, True), (-0.075, 0.03, "bottle_dark", "label_cream", "cork", 0.22, 0.037, False)):
        bottle(x, low, z, body, label, cap, high, rad, neck, 20)
        kit.ring((x, low + 0.09, z), rad + 0.008, 0.0035, g, 16, section=4)
        kit.box((x, low + 0.09, z + (rad + 0.02) * (1 if z > 0 else -1)), (0.007, 0.007, 0.024), g)
        kit.box((x, low + 0.045, z - (rad + 0.008) * (1 if z > 0 else -1)), (0.006, 0.09, 0.006), g)
    with kit.group((0.045, low, 0.045), (0, 22, 0)):
        for k in range(4):
            kit.box((0.002 * (k % 2), 0.004 + 0.0075 * k, 0), (0.115 - 0.004 * k, 0.0075, 0.1 - 0.003 * k), "napkin", bevel=0.0025, segments=1)
    for x, z in ((0.13, -0.05), (0.215, -0.085), (0.19, 0.045), (0.275, 0.0)):
        coupe(x, low, z, 0.82, False, 10)


# id : (fonction, direction de la caméra de l'aperçu : la vue de l'image de référence, taille de la texture)
MODELS = {
    "filing_cabinet": (filing_cabinet, (0.62, 0.42, 1.0), 1024),
    "desk_minister": (desk_minister, (-0.42, 0.42, 1.0), 2048),
    "map_cabinet": (map_cabinet, (0.42, 0.34, 1.0), 2048),
    "globe_stand": (globe_stand, (0.0, 0.22, 1.0), 2048),
    "library_ladder": (library_ladder, (-0.35, 0.3, 1.0), 1024),
    "ashtray_stand": (ashtray_stand, (0.0, 0.45, 1.0), 1024),
    "antlers_trophy": (antlers_trophy, (-0.32, 0.05, 1.0), 1024),
    "cue_rack": (cue_rack, (-0.42, 0.12, 1.0), 1024),
    "humidor_cabinet": (humidor_cabinet, (-0.5, 0.18, 1.0), 2048),
    "bar_cart": (bar_cart, (-0.45, 0.42, 1.0), 1024),
}


if __name__ == "__main__":
    run(MODELS)
