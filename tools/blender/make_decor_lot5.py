"""Modélise les objets du lot 5 (service, cave, chambre noire, loge) d'après leurs images.

Treize modèles : tableau d'appel, vaisselier, casseroles de cuivre, table de travail, évier de
pierre, glacière, étagère à provisions, cageot de légumes, tonneau, agrandisseur photo, lampe
inactinique, baie de matériel radio, microphone. Mêmes outils que les lots 2 à 4. Chaque modèle brut
est écrit dans sources/models/<id>/<id>.glb ; il passe ensuite par clean_asset.py
(docs/pipeline_assets.md).

Lancement (Git Bash) :
  "/c/Program Files/Blender Foundation/Blender 5.0/blender.exe" -b --factory-startup \\
    --python tools/blender/make_decor_lot5.py -- [--only icebox,wine_barrel] [--preview <dossier>] [--fast]
"""

import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import make_props as kit  # noqa: E402
from decor_kit import (Canvas, bar, glass, grid_surface, lathe, marble, metal, painted, plain, rgb, run,  # noqa: E402
                       spline, sweep, wood)
from make_decor_lot2 import rounded  # noqa: E402 (et toutes les matières du lot 2)
from make_decor_lot3 import moulding, side_panel  # noqa: E402 (et toutes celles du lot 3)
from make_decor_lot4 import chamfered, skin  # noqa: E402 (et toutes celles du lot 4)

PI = math.pi

# --- Matières ------------------------------------------------------------------------------------

for _axis in "xyz":
    wood("bell_" + _axis, "#5a3221", "#754530", _axis, edges=0.28)
    wood("ice_" + _axis, "#77401f", "#96572f", _axis, edges=0.22)
    wood("pantry_" + _axis, "#6b4530", "#875a40", _axis, edges=0.22)
    wood("scrubbed_" + _axis, "#b59778", "#cbb092", _axis, edges=0.18)
    wood("slat_" + _axis, "#bd8a53", "#d2a066", _axis, edges=0.3)
    wood("cradle_" + _axis, "#7e4a2c", "#97603a", _axis, edges=0.28)
wood("head_oak", "#8c5430", "#a8693f", "y", edges=0.1)
plain("sage", "#a9b1a3", "satin", variation=0.02, edges=0.22, cavity=1.0)
plain("dresser_cream", "#e6dac3", "matte", variation=0.02, edges=0.12, cavity=1.0)
plain("china", "#f3f2ee", "gloss", variation=0.01, edges=0.0, cavity=0.95)
metal("nickel", "#b3b4b2", contrast=0.9)
metal("copper", "#cf7f5a", contrast=0.85, edges=0.4)
metal("copper_inside", "#cd8562", contrast=0.4, edges=0.2)
metal("iron_dark", "#606064", contrast=0.6, edges=0.35)
metal("iron_brown", "#5a4a42", contrast=0.55, edges=0.4)
metal("brass_dull", "#a5854a", contrast=0.55, edges=0.4)
plain("bowl_cream", "#e9dfcb", "gloss", variation=0.02, edges=0.0, cavity=0.8)
plain("bowl_pink", "#e2b79d", "gloss", variation=0.02, edges=0.0, cavity=0.8)
plain("bowl_yellow", "#e7c574", "gloss", variation=0.02, edges=0.0, cavity=0.8)
marble("marble_white", "#f0efec", "#e2e2e0", "#b3b1b0", scale=2.2, bold=0.55)
wood("pin_wood", "#b98753", "#cc9c68", "x", edges=0.1)
marble("stone_beige", "#c8beac", "#bbb09d", "#aa9c86", scale=1.6, finish="satin", bold=0.22, edges=0.3)
plain("hollow", "#141314", "matte", variation=0.02, edges=0.0)
plain("tin_green", "#869f84", "satin", variation=0.02, edges=0.25)
plain("tin_cream", "#ddd3b8", "satin", variation=0.02, edges=0.25)
plain("tin_yellow", "#d0ae68", "satin", variation=0.02, edges=0.25)
plain("tin_blue", "#4d5f7a", "satin", variation=0.02, edges=0.25)
plain("lid_cloth", "#d9c9a4", "matte", variation=0.05, edges=0.2)
plain("lid_pink", "#cf9c93", "matte", variation=0.05, edges=0.2)
plain("lid_brown", "#7d5238", "matte", variation=0.05, edges=0.2)
plain("crock_cream", "#ddd2ba", "gloss", variation=0.03, edges=0.1)
plain("crock_brown", "#8d5333", "gloss", variation=0.06, edges=0.1)
plain("sack_white", "#e2d9c7", "matte", variation=0.03, edges=0.2, cavity=1.1)
plain("sack_grey", "#bfae95", "matte", variation=0.04, edges=0.2, cavity=1.1)
plain("onion_red", "#a2503f", "gloss", variation=0.14, edges=0.0)
plain("onion_gold", "#cf8b45", "gloss", variation=0.14, edges=0.0)
plain("onion_brown", "#a9714c", "gloss", variation=0.14, edges=0.0)
plain("carrot", "#e07a26", "satin", variation=0.07, edges=0.0, cavity=0.9)
plain("carrot_leaf", "#5f9440", "matte", variation=0.12, edges=0.2)
plain("black_iron", "#373737", "satin", variation=0.04, edges=0.4)
plain("rack_black", "#313132", "satin", variation=0.04, edges=0.45)
plain("bakelite", "#232427", "gloss", variation=0.03, edges=0.4)
plain("bellows", "#2f3038", "matte", variation=0.05, edges=0.5)
plain("cord_black", "#26262a", "matte", variation=0.08, edges=0.2)
plain("mesh_grey", "#8a867c", "matte", variation=0.18, edges=0.0)
metal("steel", "#a9acae", contrast=0.85)
metal("mic_chrome", "#bcbfc2", contrast=0.8, edges=0.3)
metal("mic_foot", "#b6b9bb", contrast=0.65, edges=0.35)
glass("bell_pane", "#c9d2d4", 0.1)
glass("valve_glass", "#ffcf9a", 0.16)
plain("rivet", "#77777a", "satin", variation=0.03, edges=0.2)


# --- Petites pièces -------------------------------------------------------------------------------------

def frame(x0, y0, x1, y1, z, section, material):
    """Un cadre fermé, de face. section : [(u, v), ...], u vers l'extérieur, v vers l'avant."""
    sweep([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], section, material, (0, 0, 1), closed=True)


def notched(x0, y0, x1, y1, n, m=None):
    """Un rectangle dont les coins rentrent en deux gradins."""
    m = m or n
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    hw, hh = (x1 - x0) / 2, (y1 - y0) / 2
    corner = [(hw, hh - 2 * m), (hw - n, hh - 2 * m), (hw - n, hh - m), (hw - 2 * n, hh - m), (hw - 2 * n, hh)]
    out = []
    for sx, sy, flip in ((1, 1, False), (-1, 1, True), (-1, -1, False), (1, -1, True)):
        points = [(cx + sx * x, cy + sy * y) for x, y in corner]
        out += points[::-1] if flip else points
    return out


def notched_frame(x0, y0, x1, y1, z, n, section, material, m=None):
    sweep([(x, y, z) for x, y in notched(x0, y0, x1, y1, n, m)], section, material, (0, 0, 1), closed=True)


def cut_plinth(w, y0, arch, inner):
    """Un socle à pieds : une planche large de w, évidée au milieu. inner : le bord du pied, [(x, y), ...]
    de l'extérieur vers le milieu ; arch : la hauteur du creux."""
    right = [*inner, (inner[-1][0] - 0.02, arch)]
    return [(w / 2, 0.0), (w / 2, y0), (-w / 2, y0), (-w / 2, 0.0)] + [(-x, y) for x, y in right] + right[::-1]


def flutes(x, y0, y1, z, count, pitch, width, depth, material):
    """Des baguettes verticales côte à côte : un pilastre cannelé."""
    for k in range(count):
        kit.box((x + (k - (count - 1) / 2) * pitch, (y0 + y1) / 2, z + depth / 2), (width, y1 - y0, depth), material)


def handle(x, y, z, length, material, vertical=False, reach=0.026, thick=0.009):
    """Une poignée droite sur deux plots."""
    for s in (-1, 1):
        dx, dy = (0, s * length / 2) if vertical else (s * length / 2, 0)
        kit.box((x + dx, y + dy, z + 0.002), (0.02, 0.02, 0.004), material)
        kit.box((x + dx, y + dy, z + reach / 2), (thick, thick, reach), material)
    size = (thick * 1.15, length + thick * 2, thick) if vertical else (length + thick * 2, thick * 1.15, thick)
    kit.box((x, y, z + reach), size, material)


def screw(x, y, z, r=0.005, material="nickel"):
    kit.cyl((x, y, z), r * 0.7, r, r * 0.5, material, 5, (90, 0, 0))


def knurled(center, r, length, material="nickel", rot=(0, 0, 90), sides=14):
    """Un bouton moleté : des pans alternés."""
    lathe([(0.0, 0.0), (r * 0.9, 0.0), (r, length * 0.15), (r, length * 0.85), (r * 0.9, length), (0.0, length)], material, center, sides, rot=rot)


# --- Tableau d'appel ---------------------------------------------------------------------------------------

BELL_W, BELL_H = 0.7, 0.3


def bell_windows():
    """Le fond sombre des dix fenêtres, et le reflet en biais des vitres."""
    c = Canvas(0.7, 0.3, "#3b3633", 1600, -0.35, 0.0)
    c.shade(1 - 0.25 * np.clip((c.y - 0.1) / 0.09, 0, 1))
    for k in range(10):
        cx = (k - 4.5) * 0.0585
        near = np.abs(c.x - cx) < 0.024
        lean = (c.x - cx) + (c.y - 0.14) * 0.55
        c.cover(near * (np.abs(lean + 0.012) < 0.0065) * 0.30, "#cfd2cf")
        c.cover(near * (np.abs(lean - 0.004) < 0.003) * 0.22, "#cfd2cf")
        c.cover(near * np.clip(1 - np.abs(c.x - cx) / 0.02, 0, 1) * 0.25, "#6b625b")
    return c


painted("bell_glass", bell_windows, "z", "gloss", edges=0.0, cavity=0.7, weight=2.0)


def bell_board():
    """Le tableau des sonnettes : dix fenêtres à fanion, timbre de laiton, porte-étiquettes."""
    w, h, d = BELL_W, BELL_H, 0.1
    zb, zf = -d / 2, d / 2 - 0.012

    def octagon(grow, cut=0.052):
        x, y = w / 2 + grow, h / 2 + grow
        c = cut + grow * 0.4
        return [(px, h / 2 + py) for px, py in ((x, -y + c), (x, y - c), (x - c, y), (-x + c, y), (-x, y - c), (-x, -y + c), (-x + c, -y), (x - c, -y))]
    kit.extrude(octagon(-0.008), zb, zf, "z", "bell_x", bevel=0.003, segments=1)
    kit.extrude(octagon(-0.05), zf - 0.004, zf + 0.001, "z", "bell_x")
    # Le cadre mouluré : trois baguettes, de l'extérieur vers le creux.
    for inset, width, low, high in ((0.012, 0.024, -0.002, 0.012), (0.03, 0.017, -0.002, 0.0175), (0.045, 0.012, -0.002, 0.0095)):
        sweep([(x, y, zf) for x, y in octagon(-inset)], [(width / 2, low), (width / 2, high * 0.75), (width * 0.3, high), (-width * 0.3, high), (-width / 2, high * 0.6), (-width / 2, low)], "bell_x", (0, 0, 1), closed=True)
    # Les pattes de fixation sur les côtés.
    for s in (-1, 1):
        x = s * (w / 2 - 0.006)
        kit.box((x, h * 0.47, -0.015), (0.006, 0.055, 0.02), "brass_dull", bevel=0.0015, segments=1)
        kit.ring((x + s * 0.017, h * 0.47, -0.015), 0.0095, 0.0045, "brass_dull", 12, (90, 0, 0), section=5)
        for e in (-1, 1):
            kit.cyl((x + s * 0.0035, h * 0.47 + e * 0.021, -0.015), 0.003, 0.004, 0.003, "brass_dull", 6, (0, 0, 90))
    # Le timbre et son marteau.
    z = zf + 0.001
    lathe([(0.0, 0.0), (0.02, 0.0), (0.02, 0.004), (0.033, 0.005), (0.0345, 0.008), (0.031, 0.02), (0.022, 0.028), (0.009, 0.032), (0.007, 0.036), (0.0, 0.037)], "brass", (0, 0.222, z), 20, rot=(90, 0, 0))
    kit.box((0.041, 0.236, z + 0.003), (0.008, 0.012, 0.006), "brass_dull", bevel=0.001, segments=1)
    kit.tube([(0.041, 0.238, z + 0.007), (0.046, 0.226, z + 0.01), (0.049, 0.214, z + 0.012)], 0.0016, "brass_dull", smooth=False, bevel_resolution=0)
    kit.ring((0.05, 0.208, z + 0.012), 0.005, 0.0022, "brass_dull", 10, (90, 0, 0), section=4)
    # Les fenêtres.
    pitch, a, b = 0.0585, 0.098, 0.188
    half = pitch * 5
    kit.box((0, (a + b) / 2, z + 0.0005), (2 * half, b - a, 0.002), "bell_glass")
    frame(-half, a, half, b, z, [(0.008, 0), (0.008, 0.011), (-0.0035, 0.011), (-0.0035, 0)], "bell_x")
    for k in range(9):
        kit.box(((k - 4) * pitch, (a + b) / 2, z + 0.005), (0.0075, b - a - 0.004, 0.01), "bell_y")
    for k in range(10):
        x = (k - 4.5) * pitch
        # Le fanion : une moitié rouge, une moitié blanche à deux pointes.
        kit.box((x - 0.0145, 0.142, z + 0.004), (0.0024, 0.046, 0.0024), "brass")
        kit.cyl((x - 0.0145, 0.1195, z + 0.004), 0.0062, 0.0062, 0.004, "brass", 10, (90, 0, 0), bevel=0.0012)
        with kit.group((x - 0.0135, 0.158, z + 0.0045), (0, 0, 4)):
            kit.box((0.0065, 0, 0), (0.0145, 0.018, 0.0016), "bead_red")
            kit.extrude([(0.0135, -0.009), (0.031, -0.009), (0.0245, 0.0), (0.031, 0.009), (0.0135, 0.009)], -0.0008, 0.0008, "z", "ivory")
        # Le porte-étiquette.
        y = 0.071
        kit.box((x, y, z + 0.001), (0.036, 0.018, 0.002), "card_label")
        frame(x - 0.0185, y - 0.0095, x + 0.0185, y + 0.0095, z, [(0.003, 0), (0.003, 0.0045), (-0.0022, 0.0035), (-0.0022, 0)], "brass")
        for s in (-1, 1):
            kit.box((x + s * 0.0245, y, z + 0.0012), (0.008, 0.009, 0.0024), "brass")
    kit.box((0, (a + b) / 2, z + 0.008), (2 * half - 0.004, b - a - 0.002, 0.0008), "bell_pane")


# --- Vaisselier ------------------------------------------------------------------------------------------------

def leaning_plate(x, y, z, r=0.105):
    lathe([(r, 0.0165), (r * 0.97, 0.018), (r * 0.68, 0.011), (r * 0.58, 0.006), (0.0, 0.006)], "china", (x, y + r * 0.97, z), 13, rot=(80, 0, 0))


def plate_stack(x, y, z, count, r=0.1):
    profile = [(0.0, 0.0), (r * 0.6, 0.0)]
    for k in range(count):
        base = 0.0115 * k
        profile += [(r, base + 0.0115), (r * 0.87, base + 0.0125)]
    lathe(profile + [(0.0, 0.0115 * count - 0.004)], "china", (x, y, z), 12)


def bowl_stack(x, y, z, count, r=0.073):
    profile = [(0.0, 0.0), (r * 0.5, 0.0), (r * 0.52, 0.007)]
    for k in range(count):
        base = 0.021 * k
        profile += [(r * 0.86, base + 0.032), (r, base + 0.052), (r * 0.95, base + 0.0535)]
    lathe(profile + [(r * 0.6, 0.021 * count - 0.004), (0.0, 0.021 * count - 0.008)], "china", (x, y, z), 12)


def mug(x, y, z, turn=0.0, r=0.034, h=0.066, jug=False):
    with kit.group((x, y, z), (0, turn, 0)):
        if jug:
            lathe([(0.0, 0.0), (r * 0.85, 0.0), (r * 1.15, h * 0.3), (r * 0.8, h * 0.72), (r * 0.95, h), (r * 0.8, h * 0.98), (0.0, h * 0.7)], "china", sides=8)
            kit.loft([([(r * 0.5, -r * 0.4), (r * 0.8, 0.0), (r * 0.5, r * 0.4)], h * 0.78), ([(r * 0.6, -r * 0.55), (r * 1.45, 0.0), (r * 0.6, r * 0.55)], h * 1.03)], "china")
        else:
            lathe([(0.0, 0.0), (r * 0.72, 0.0), (r * 0.94, h * 0.28), (r, h), (r * 0.9, h), (0.0, h * 0.3)], "china", sides=8)
        s = -1 if jug else 1
        sweep([(s * r * 0.88, h * 0.82, 0), (s * r * 1.5, h * 0.8, 0), (s * r * 1.65, h * 0.5, 0), (s * r * 0.92, h * 0.22, 0)], bar(0.006, 0.008), "china", (0, 0, 1))


def dresser_kitchen():
    """Vaisselier peint en vert sauge : quatre étages de porcelaine, quatre tiroirs, quatre portes à gradins."""
    m = "sage"
    w, d, du = 1.32, 0.46, 0.3
    y0, y1, top = 0.13, 0.86, 1.98
    kit.box((0, (y0 + y1) / 2, 0), (w - 0.024, y1 - y0, d - 0.02), m)
    # Le socle à pieds découpés.
    for z, t in ((d / 2 + 0.008, 0.024), (-d / 2, 0.02)):
        inner = [(w / 2 - 0.1, 0.0), (w / 2 - 0.115, 0.036), (w / 2 - 0.145, 0.044), (w / 2 - 0.16, 0.062)]
        kit.extrude(cut_plinth(w + 0.04, y0, 0.062, inner), z - t / 2, z + t / 2, "z", m, bevel=0.003, segments=1)
    for s in (-1, 1):
        half = [(d / 2 + 0.0, 0.0), (d / 2 + 0.0, y0), (-d / 2, y0), (-d / 2, 0.0), (-d / 2 + 0.09, 0.0), (-d / 2 + 0.115, 0.05), (d / 2 - 0.115, 0.05), (d / 2 - 0.09, 0.0)]
        kit.extrude(half, s * (w / 2 + 0.01) - 0.01, s * (w / 2 + 0.01) + 0.01, "x", m, bevel=0.003, segments=1)
        side_panel(s * (w / 2 - 0.012), y0, y1, d - 0.02, m, m, 0.055, s)
    moulding(w, d, [(0.012, y0 - 0.004, y0 + 0.014), (0.012, 0.652, 0.668), (0.006, 0.644, 0.654), (0.014, y1, y1 + 0.012), (0.034, y1 + 0.011, y1 + 0.042)], m, 0.004)
    zf = d / 2 - 0.012
    kit.box((0, 0.5, zf - 0.001), (w - 0.1, y1 - y0 - 0.02, 0.01), m)
    # Les pilastres du bas : un dé à l'étage des tiroirs, des cannelures à celui des portes.
    post = 0.075
    for s in (-1, 1):
        x = s * (w / 2 - post / 2 - 0.004)
        kit.box((x, (y0 + y1) / 2, zf + 0.004), (post, y1 - y0, 0.022), m)
        kit.box((x, 0.765, zf + 0.018), (0.046, 0.12, 0.01), m, bevel=0.004, segments=1)
        kit.box((x, 0.765, zf + 0.025), (0.026, 0.1, 0.008), m)
        flutes(x, y0 + 0.05, 0.6, zf + 0.014, 3, 0.017, 0.0095, 0.007, m)
    inside = w - 2 * post - 0.012
    # Les tiroirs et les portes, deux par deux.
    step = inside / 4
    for k in range(4):
        x = (k - 1.5) * (step - 0.006) + (0.012 if k > 1 else -0.012)
        wide = step - 0.026
        kit.box((x, 0.765, zf + 0.004), (wide + 0.012, 0.158, 0.004), "gap")
        kit.box((x, 0.765, zf + 0.011), (wide, 0.146, 0.018), m)
        frame(x - wide / 2 + 0.022, 0.717, x + wide / 2 - 0.022, 0.813, zf + 0.02, [(0.007, 0), (0.007, 0.006), (0.0, 0.0085), (-0.006, 0.003), (-0.006, 0)], m)
        handle(x, 0.765, zf + 0.02, 0.105, "nickel")
        kit.box((x, 0.395, zf + 0.004), (wide + 0.012, 0.488, 0.004), "gap")
        kit.box((x, 0.395, zf + 0.011), (wide, 0.476, 0.018), m)
        inner = (x - wide / 2 + 0.042, 0.2, x + wide / 2 - 0.042, 0.59)
        notched_frame(*inner, zf + 0.02, 0.02, [(0.0055, 0), (0.004, 0.0065), (-0.002, 0.0065), (-0.0055, 0)], m, 0.026)
        frame(x - wide / 2 + 0.014, 0.172, x + wide / 2 - 0.014, 0.618, zf + 0.02, bar(0.004, 0.006), m)
        s = 1 if k % 2 == 0 else -1
        handle(x + s * (wide / 2 - 0.017), 0.44, zf + 0.02, 0.105, "nickel", vertical=True)
        for y in (0.23, 0.56):
            kit.cyl((x - s * (wide / 2 + 0.003), y, zf + 0.018), 0.005, 0.005, 0.045, "nickel", 6)
    # Le haut : fond crème, côtés, étagères.
    base = y1 + 0.042
    zb = -d / 2 + 0.01
    zu = zb + du
    kit.box((0, (base + top) / 2, zb + 0.008), (w - 0.09, top - base, 0.016), "dresser_cream")
    for x in (-0.42, -0.14, 0.14, 0.42):
        kit.box((x, (base + top) / 2, zb + 0.018), (0.016, top - base, 0.006), "dresser_cream")
    for s in (-1, 1):
        x = s * (w / 2 - 0.05)
        kit.box((x, (base + top) / 2, zb + du / 2 - 0.006), (0.044, top - base, du - 0.012), m)
        kit.box((x - s * 0.024, (base + top) / 2, zb + du / 2 - 0.01), (0.005, top - base, du - 0.03), "dresser_cream")
        with kit.group((0, 0, zb + du / 2 - 0.006)):
            side_panel(x + s * 0.02, base, top, du - 0.012, m, m, 0.04, s)
        # Le pilastre cannelé et son chapiteau en pointe de diamant.
        kit.box((x, (base + top) / 2, zu - 0.004), (0.078, top - base, 0.024), m)
        flutes(x, base + 0.13, top - 0.17, zu + 0.007, 3, 0.017, 0.0095, 0.007, m)
        kit.box((x, base + 0.04, zu + 0.009), (0.078, 0.08, 0.008), m)
        kit.box((x, top - 0.08, zu + 0.011), (0.052, 0.09, 0.012), m, bevel=0.005, segments=1)
        kit.box((x, top - 0.08, zu + 0.019), (0.026, 0.066, 0.01), m)
        # Le coin à gradins sous la corniche.
        e = s * (w / 2 - 0.089)
        kit.extrude([(e, top), (e - s * 0.13, top), (e - s * 0.13, top - 0.045), (e - s * 0.092, top - 0.045), (e - s * 0.092, top - 0.075), (e - s * 0.052, top - 0.075), (e - s * 0.052, top - 0.105), (e, top - 0.105)][:: s],
                    zu - 0.016, zu + 0.009, "z", m)
    kit.box((0, top - 0.02, zu - 0.005), (w - 0.17, 0.04, 0.022), m)
    kit.box((0, top - 0.01, zb + du / 2), (w - 0.09, 0.02, du - 0.02), "dresser_cream")
    with kit.group((0, 0, zb + du / 2)):
        moulding(w - 0.02, du, [(0.004, top, top + 0.05), (0.014, top + 0.018, top + 0.028), (0.02, top + 0.049, top + 0.064), (0.036, top + 0.063, top + 0.082), (0.054, top + 0.081, top + 0.098), (0.068, top + 0.097, top + 0.122)], m, 0.004)
    levels = [base + 0.002, 1.17, 1.43, 1.69]
    zc = zb + du / 2 - 0.012
    for y in levels[1:]:
        kit.box((0, y - 0.011, zc), (w - 0.14, 0.022, du - 0.04), "dresser_cream")
        for x in (-0.28, 0.28):
            outline = [(zb + 0.016, y - 0.022), (zb + 0.1, y - 0.022), (zb + 0.1, y - 0.036), (zb + 0.06, y - 0.05), (zb + 0.038, y - 0.08), (zb + 0.034, y - 0.105), (zb + 0.016, y - 0.105)]
            kit.extrude(outline, x - 0.014, x + 0.014, "x", "dresser_cream")
    # La porcelaine : au fond les assiettes debout, devant les piles et les tasses.
    back, front = zb + 0.05, zu - 0.075
    for level, y in enumerate(levels):
        for x in (-0.43, -0.145, 0.135, 0.42):
            leaning_plate(x, y, back)
    for level, x, count in ((0, -0.42, 5), (0, 0.13, 4), (0, 0.45, 5), (1, -0.42, 5), (1, 0.09, 4), (3, -0.42, 5), (3, 0.08, 3)):
        plate_stack(x, levels[level], front - 0.02, count, 0.1 if count > 5 else 0.09)
    for level, x, count in ((0, -0.17, 3), (1, -0.17, 3), (3, -0.17, 3)):
        bowl_stack(x, levels[level], front, count)
    mugs = [(0, 0.275, 10), (1, 0.225, -10), (1, 0.325, 15), (2, -0.44, 5), (2, -0.325, -12), (2, -0.21, 10), (2, -0.07, -5), (2, 0.05, 12), (2, 0.17, 0), (2, 0.29, -8), (2, 0.41, 10), (3, 0.24, 8), (3, 0.345, -6), (3, 0.45, 12)]
    for level, x, turn in mugs:
        mug(x, levels[level], front + 0.012, turn)
    for x, turn in ((0.29, 40), (0.41, 20)):
        mug(x, levels[2] + 0.067, front + 0.01, turn, h=0.055)
    mug(0.45, levels[1], front + 0.005, 0, 0.036, 0.1, jug=True)
    mug(0.31, levels[0], front - 0.06, 60, 0.036, 0.1, jug=True)


# --- Casseroles de cuivre ---------------------------------------------------------------------------------------

def hanging_pan(x, y, z, r, depth, material, length, inside=False, pan=False):
    """Une casserole pendue par la queue. (x, y) : l'œil de la queue ; inside : on voit l'intérieur."""
    cy = y - length - r
    if inside:
        lathe([(0.0, 0.0), (r * 0.8, 0.0), (r * 0.99, depth * 0.95), (r * 1.015, depth), (r * 0.985, depth * 1.03), (r * 0.78, 0.006), (0.0, 0.006)], "copper", (x, cy, z - depth / 2), 28, rot=(90, 0, 0))
    elif pan:
        lathe([(0.0, 0.0), (r, 0.0), (r * 1.01, 0.004), (r * 0.82, depth), (r * 0.78, depth + 0.003), (0.0, depth + 0.003)], "copper", (x, cy, z - depth / 2), 28, rot=(90, 0, 0))
    else:
        lathe([(0.0, 0.004), (r * 0.94, 0.004), (r * 1.025, 0.0), (r * 1.025, 0.005), (r, 0.008), (r, depth - 0.008), (r * 0.975, depth), (0.0, depth + 0.001)], "copper", (x, cy, z - depth / 2), 26, rot=(90, 0, 0))
    # La queue : large près de la casserole, un œil allongé au bout.
    zq = z - depth / 2 + (depth * 0.85 if inside else 0.012)
    root = cy + r * (1.0 if not pan else 0.98)
    half = [(0.019, root - 0.004), (0.017, root + 0.01), (0.0085, root + 0.028), (0.0068, root + length * 0.45), (0.0105, y - 0.035), (0.0115, y - 0.012), (0.0085, y + 0.004), (0.0, y + 0.009)]
    points = [(x + px, py) for px, py in half] + [(x - px, py) for px, py in reversed(half[:-1])]
    kit.extrude(points, zq - 0.004, zq + 0.004, "z", material, bevel=0.0015, segments=1)
    kit.box((x, y - 0.013, zq), (0.0075, 0.024, 0.0095), "hollow")
    for s in (-1, 1):
        kit.sphere((x + s * 0.012, root + 0.003, zq + 0.005), 0.0042, material, segments=6, rings=4)


def copper_pans():
    """Six cuivres pendus à une barre de fer, sur deux platines de laiton à gradins."""
    y, z = 0.6, 0.045
    kit.box((0, y, z), (1.08, 0.026, 0.02), "iron_brown", bevel=0.004, segments=1)
    for s in (-1, 1):
        x = s * 0.535
        for width, high, z0, z1 in ((0.05, 0.12, -0.1, -0.092), (0.03, 0.156, -0.1, -0.092), (0.036, 0.095, -0.093, -0.086), (0.022, 0.12, -0.093, -0.086)):
            kit.box((x, y + 0.005, (z0 + z1) / 2), (width, high, z1 - z0), "brass_dull", bevel=0.0015, segments=1)
        for e in (-1, 1):
            screw(x, y + 0.005 + e * 0.066, -0.0905, 0.006, "brass_dull")
        # La console de fer, creusée, qui porte la barre.
        arm = [(-0.087, y + 0.045), (-0.05, y + 0.022), (0.0, y + 0.017), (z + 0.012, y + 0.017), (z + 0.012, y - 0.017), (0.0, y - 0.017), (-0.05, y - 0.024), (-0.087, y - 0.045)]
        kit.extrude(arm, x - 0.012, x + 0.012, "x", "iron_dark", bevel=0.002, segments=1)
        kit.box((x + s * 0.014, y, z), (0.022, 0.042, 0.04), "brass_dull", bevel=0.005, segments=1)
    hooks = [-0.4, -0.285, -0.21, -0.1, -0.012, 0.115, 0.245, 0.33, 0.405]
    for x in hooks:
        # Un crochet en S : la grande boucle passe sur la barre.
        path = [(x, y - 0.004, z - 0.018), (x, y + 0.013, z - 0.015), (x, y + 0.021, z), (x, y + 0.013, z + 0.016), (x, y - 0.02, z + 0.017), (x, y - 0.046, z + 0.006), (x, y - 0.06, z - 0.002), (x, y - 0.068, z + 0.009), (x, y - 0.058, z + 0.021)]
        kit.tube(spline(path, 2), 0.0036, "iron_dark", smooth=False, bevel_resolution=0)
    eye = y - 0.054
    # La marmite, pendue par une anse.
    r, x = 0.118, -0.4
    cy = eye - 0.035 - r
    lathe([(0.0, 0.004), (r * 0.93, 0.004), (r * 1.02, 0.0), (r * 1.02, 0.006), (r, 0.01), (r, 0.14), (r * 0.97, 0.15), (0.0, 0.151)], "copper", (x, cy, z - 0.088), 30, rot=(90, 0, 0))
    for s, m in ((1, "copper"), (-1, "brass_dull")):
        loop = spline([(x - 0.036, cy + s * (r - 0.004), z - 0.03), (x - 0.033, cy + s * (r + 0.022), z - 0.022), (x - 0.02, cy + s * (r + 0.034), z - 0.018), (x + 0.02, cy + s * (r + 0.034), z - 0.018), (x + 0.033, cy + s * (r + 0.022), z - 0.022), (x + 0.036, cy + s * (r - 0.004), z - 0.03)], 2)
        kit.tube(loop, 0.0062, m, smooth=False, bevel_resolution=1)
        for e in (-1, 1):
            kit.sphere((x + e * 0.036, cy + s * (r - 0.002), z - 0.03), 0.0125, m, scale=(1.2, 0.45, 1.0), segments=8, rings=5)
    hanging_pan(-0.21, eye, z + 0.012, 0.115, 0.05, "brass_dull", 0.2, inside=True)
    hanging_pan(-0.012, eye, z, 0.083, 0.1, "brass_dull", 0.165)
    hanging_pan(0.115, eye, z, 0.05, 0.066, "brass_dull", 0.105)
    hanging_pan(0.245, eye, z, 0.092, 0.055, "iron_dark", 0.185, pan=True)
    hanging_pan(0.405, eye, z, 0.062, 0.08, "iron_dark", 0.125)


# --- Table de cuisine ------------------------------------------------------------------------------------------------

def mixing_bowl(x, y, z, r, material):
    lathe([(0.0, 0.0), (r * 0.5, 0.0), (r * 0.54, 0.006), (r * 0.82, r * 0.42), (r * 0.94, r * 0.82), (r * 1.0, r * 0.84), (r * 1.02, r * 0.9), (r * 1.02, r * 1.02), (r * 0.98, r * 1.06), (r * 0.92, r * 1.04), (r * 0.84, r * 0.7), (r * 0.6, r * 0.3), (0.0, r * 0.18)], material, (x, y, z), 24)


def kitchen_table():
    """Table de travail en bois clair : un tiroir à coquille de laiton, un plateau à lattes, le marbre à pâtisserie."""
    w, d, h = 1.44, 0.72, 0.86
    kit.box((0, h - 0.024, 0), (w, 0.048, d), "scrubbed_x", bevel=0.006, segments=1)
    lx, lz = w / 2 - 0.085, d / 2 - 0.075
    apron, low = h - 0.048, h - 0.2
    for sx in (-1, 1):
        for sz in (-1, 1):
            # Le pied : carré en haut et en bas, un peu plus fin au milieu.
            def sq(a):
                c = 0.006
                return [(sx * lx + px, sz * lz + pz) for px, pz in ((-a + c, -a), (a - c, -a), (a, -a + c), (a, a - c), (a - c, a), (-a + c, a), (-a, a - c), (-a, -a + c))]
            kit.loft([(sq(0.046), 0.0), (sq(0.046), 0.235), (sq(0.04), 0.25), (sq(0.04), 0.54), (sq(0.046), 0.555), (sq(0.046), apron)], "scrubbed_y")
    for sz in (-1, 1):
        z = sz * (lz + 0.018)
        kit.box((0, (apron + low) / 2, z), (2 * lx - 0.08, apron - low, 0.03), "scrubbed_x")
        kit.box((0, low + 0.008, z + sz * 0.006), (2 * lx - 0.08, 0.018, 0.034), "scrubbed_x", bevel=0.003, segments=1)
        for sx in (-1, 1):
            e = sx * (lx - 0.044)
            kit.extrude([(e, low), (e - sx * 0.12, low), (e - sx * 0.12, low - 0.012), (e - sx * 0.1, low - 0.016), (e - sx * 0.09, low - 0.036), (e - sx * 0.05, low - 0.042), (e - sx * 0.038, low - 0.066), (e, low - 0.085)][:: sx], z - 0.013, z + 0.013, "z", "scrubbed_x")
    for sx in (-1, 1):
        x = sx * (lx + 0.018)
        kit.box((x, (apron + low) / 2, 0), (0.03, apron - low, 2 * lz - 0.08), "scrubbed_z")
        kit.box((x + sx * 0.006, low + 0.008, 0), (0.034, 0.018, 2 * lz - 0.08), "scrubbed_z", bevel=0.003, segments=1)
        for sz in (-1, 1):
            e = sz * (lz - 0.044)
            kit.extrude([(e, low), (e - sz * 0.11, low), (e - sz * 0.11, low - 0.012), (e - sz * 0.09, low - 0.016), (e - sz * 0.08, low - 0.036), (e - sz * 0.045, low - 0.042), (e - sz * 0.034, low - 0.066), (e, low - 0.085)][:: sz], x - 0.013, x + 0.013, "x", "scrubbed_z")
    # Le tiroir et sa coquille.
    zf, ym = lz + 0.033, (apron + low) / 2 + 0.008
    kit.box((0, ym, zf + 0.0005), (0.56, 0.124, 0.002), "gap")
    kit.box((0, ym, zf + 0.004), (0.55, 0.116, 0.012), "scrubbed_x", bevel=0.002, segments=1)
    n = 9
    rows = []
    for q, out in ((1.0, 0.0), (0.92, 0.015), (0.7, 0.023), (0.35, 0.027), (0.0, 0.028)):
        rows.append([(0.042 * q * math.cos(PI * k / n) if q else 0.0, ym - 0.012 + (0.034 * q * math.sin(PI * k / n)) + 0.0, zf + 0.01 + out) for k in range(n + 1)])
    rows[-1] = [(0.001 * math.cos(PI * k / n), ym - 0.012 + 0.001 * math.sin(PI * k / n), zf + 0.038) for k in range(n + 1)]
    grid_surface(rows, "brass")
    kit.box((0, ym - 0.012, zf + 0.0225), (0.078, 0.003, 0.024), "brass")
    # Le plateau à lattes.
    ys = 0.19
    for sz in (-1, 1):
        kit.box((0, ys, sz * (lz - 0.0)), (2 * lx - 0.08, 0.055, 0.036), "scrubbed_x", bevel=0.003, segments=1)
    for sx in (-1, 1):
        kit.box((sx * lx, ys, 0), (0.036, 0.055, 2 * lz - 0.08), "scrubbed_z", bevel=0.003, segments=1)
    count = 14
    for k in range(count):
        kit.box(((k - (count - 1) / 2) * (2 * lx - 0.07) / count, ys + 0.03, 0), (0.062, 0.014, 2 * lz + 0.01), "scrubbed_z", bevel=0.002, segments=1)
    # Sur la table.
    mixing_bowl(-0.51, h, -0.02, 0.105, "bowl_cream")
    mixing_bowl(-0.27, h, -0.19, 0.096, "bowl_pink")
    mixing_bowl(-0.27, h, 0.09, 0.084, "bowl_yellow")
    kit.box((0.24, h + 0.012, 0.0), (0.56, 0.024, 0.42), "marble_white", bevel=0.004, segments=1)
    with kit.group((0.27, h + 0.024 + 0.03, -0.08), (0, -9, 90)):
        lathe([(0.0, -0.205), (0.009, -0.203), (0.014, -0.18), (0.0135, -0.155), (0.0095, -0.135), (0.0095, -0.128), (0.027, -0.127), (0.03, -0.12), (0.03, 0.12), (0.027, 0.127), (0.0095, 0.128), (0.0095, 0.135), (0.0135, 0.155), (0.014, 0.18), (0.009, 0.203), (0.0, 0.205)], "pin_wood", sides=16)


# --- Évier de pierre ----------------------------------------------------------------------------------------------------

def bricks(c, x0, x1, y0, y1, seed, half_first=False):
    """Un appareil de briques : chaque brique a sa teinte, le mortier reste clair."""
    rng = np.random.default_rng(seed)
    row_h, long = 0.0655, 0.205
    tones = ("#a85641", "#b5634b", "#a0503d", "#bd7055", "#ae5c47", "#97483a")
    row = 0
    y = y0
    while y < y1 - 0.01:
        x = x0 - (long / 2 if (row % 2 == 0) == half_first else 0.0)
        while x < x1 - 0.004:
            a, b = max(x + 0.005, x0 + 0.0015), min(x + long - 0.005, x1 - 0.0015)
            if b - a > 0.012:
                c.rect(a, y + 0.005, b, y + row_h - 0.005, tones[rng.integers(len(tones))], 0.006)
            x += long
        y += row_h
        row += 1


def brick_front():
    c = Canvas(1.4, 0.7, "#b8ab98", 1000, -0.7, 0.0)
    bricks(c, -0.56, -0.36, 0.0, 0.66, 3)
    bricks(c, 0.36, 0.56, 0.0, 0.66, 5)
    rng = np.random.default_rng(2)
    c.shade(1 + 0.05 * rng.standard_normal(c.x.shape).astype(np.float32).clip(-2, 2))
    return c


def brick_side():
    c = Canvas(0.7, 0.7, "#b8ab98", 1000, -0.35, 0.0)
    bricks(c, -0.26, 0.24, 0.0, 0.66, 9, True)
    rng = np.random.default_rng(4)
    c.shade(1 + 0.05 * rng.standard_normal(c.x.shape).astype(np.float32).clip(-2, 2))
    return c


painted("brick_front", brick_front, "z", "matte", edges=0.0, cavity=0.7)
painted("brick_side", brick_side, "x", "matte", edges=0.0, cavity=0.7)


def cross_tap(x, y, z, side, material="brass_dull"):
    """Un croisillon au bout d'un bras horizontal."""
    kit.cyl((x + side * 0.03, y, z), 0.008, 0.01, 0.045, material, 10, (0, 0, 90))
    kit.cyl((x + side * 0.055, y, z), 0.0125, 0.0125, 0.01, material, 10, (0, 0, 90))
    for turn in (20, 110):
        with kit.group((x + side * 0.066, y, z), (turn, 0, 0)):
            lathe([(0.0, -0.033), (0.006, -0.032), (0.0072, -0.026), (0.004, -0.018), (0.004, 0.018), (0.0072, 0.026), (0.006, 0.032), (0.0, 0.033)], material, sides=6)
    kit.sphere((x + side * 0.066, y, z), 0.0085, material, segments=8, rings=5)


def sink_stone():
    """Évier de pierre à égouttoir cannelé, dosseret et col de cygne en laiton, sur deux piles de briques."""
    m = "stone_beige"
    w, d, top = 1.24, 0.6, 0.84
    pile = 0.66
    # Les piles : une peau de briques par direction, et des briques qui dépassent un peu.
    for s in (-1, 1):
        x = s * 0.46
        kit.box((x, pile / 2, -0.01), (0.196, pile, 0.496), "gap")
        for z in (0.239, -0.259):
            face = [(x - 0.1, 0.0, z), (x + 0.1, 0.0, z), (x + 0.1, pile, z), (x - 0.1, pile, z)]
            grid_surface([[face[0], face[1]], [face[3], face[2]]][::1 if z > 0 else -1], "brick_front")
        for e in (-1, 1):
            xx = x + e * 0.1
            row = [[(xx, 0.0, 0.239), (xx, 0.0, -0.259)], [(xx, pile, 0.239), (xx, pile, -0.259)]]
            grid_surface(row if e > 0 else row[::-1], "brick_side")
    # La cuve : le bloc de pierre, creusé.
    zb, zf = -d / 2, d / 2
    bx0, bx1, bz0, bz1 = -0.27, 0.23, -0.135, 0.19     # le bord de la cuve

    def front(grow):
        """Le contour : l'avant avance devant la cuve, les coins sont coupés."""
        z = zf - 0.03 + grow
        x = w / 2 + grow
        return [(-x, zb), (-x, z - 0.05), (-x + 0.05, z), (-0.36, z), (-0.33, z + 0.028), (0.29, z + 0.028), (0.32, z), (x - 0.05, z), (x, z - 0.05), (x, zb)][::-1]
    outer = [(front(0.0), top - 0.048), (front(0.0), top - 0.004), (front(-0.004), top)]
    lower = [(front(-0.03), pile), (front(-0.014), pile + 0.012), (front(-0.014), top - 0.056), (front(0.0), top - 0.048)]
    kit.extrude(front(-0.03), pile - 0.001, pile + 0.001, "y", m)
    skin((lower + outer)[::-1], m)
    # Le dessus : une bande autour du trou, puis les parois et le fond.
    ring = front(-0.004)
    hole = [(bx0, bz0), (bx0, bz0 + 0.2), (bx0, bz1 - 0.03), (bx0 + 0.03, bz1), (bx0 + 0.1, bz1), (bx1 - 0.1, bz1), (bx1 - 0.03, bz1), (bx1, bz1 - 0.03), (bx1, bz0 + 0.2), (bx1, bz0)][::-1]

    def shrink(k):
        cx, cz = (bx0 + bx1) / 2, (bz0 + bz1) / 2
        return [(cx + (x - cx) * k, cz + (z - cz) * k) for x, z in hole]
    skin([(shrink(0.72), top - 0.135), (shrink(0.86), top - 0.122), (shrink(0.95), top - 0.03), (hole, top - 0.004), (shrink(1.015), top), (ring, top)], m, cap_top=True)
    # L'arête qui sépare l'égouttoir et la paillasse, et les cannelures.
    for k in range(8):
        z = -0.118 + 0.04 * k
        kit.box((0.41, top + 0.001, z), (0.33, 0.012, 0.019), m, bevel=0.005, segments=1, rot=(0, 0, 0.9))
    frame_y = top + 0.001
    for points in ([(-0.575, -0.19), (-0.33, -0.19), (-0.33, 0.19), (-0.545, 0.19), (-0.575, 0.16)], [(0.27, -0.19), (0.585, -0.19), (0.585, 0.16), (0.555, 0.215), (0.27, 0.215)]):
        sweep([(x, frame_y, z) for x, z in points], [(-0.005, -0.004), (0.005, -0.004), (0.003, 0.003), (-0.003, 0.003)], m, (0, 1, 0), closed=True)
    # Le dosseret et ses joues chantournées.
    kit.box((0, top + 0.045, zb + 0.02), (w - 0.012, 0.11, 0.04), m, bevel=0.006, segments=1)
    for s in (-1, 1):
        cheek = [(zb, top - 0.01), (zb, top + 0.1), (zb + 0.06, top + 0.1), (zb + 0.072, top + 0.082), (zb + 0.078, top + 0.062), (zb + 0.1, top + 0.038), (zb + 0.13, top + 0.028), (zb + 0.135, top - 0.01)]
        kit.extrude(cheek, s * (w / 2 - 0.024) - 0.018, s * (w / 2 - 0.024) + 0.018, "x", m, bevel=0.004, segments=1)
    # La bonde, le trop-plein, le robinet.
    b = "brass_dull"
    cx, cz = (bx0 + bx1) / 2, 0.03
    lathe([(0.0, 0.0), (0.034, 0.0), (0.036, 0.003), (0.027, 0.005), (0.024, 0.001), (0.0, 0.001)], b, (cx, top - 0.1345, cz), 18)
    for k in range(8):
        a = 2 * PI * k / 8
        kit.cyl((cx + 0.015 * math.cos(a), top - 0.1332, cz + 0.015 * math.sin(a)), 0.004, 0.004, 0.0016, "hollow", 6)
    lathe([(0.0, 0.0), (0.021, 0.0), (0.021, 0.004), (0.015, 0.006), (0.0, 0.003)], b, (cx, top - 0.05, bz0 + 0.004), 14, rot=(78, 0, 0))
    for turn in (0, 60, 120):
        kit.box((cx, top - 0.0495, bz0 + 0.0095), (0.026, 0.0035, 0.002), "hollow", rot=(-12, 0, turn))
    tz = zb + 0.105
    with kit.group((cx, top, tz)):
        lathe([(0.0, 0.0), (0.03, 0.0), (0.03, 0.007), (0.021, 0.014), (0.019, 0.055), (0.025, 0.062), (0.025, 0.098), (0.019, 0.106), (0.013, 0.112), (0.013, 0.12), (0.0, 0.12)], b, sides=16)
        path = [(0, 0.115, 0), (0, 0.27, 0)] + [(0, 0.27 + 0.066 * math.sin(a), 0.066 - 0.066 * math.cos(a)) for a in np.linspace(0, PI * 0.96, 9)[1:]] + [(0, 0.235, 0.135)]
        kit.tube(path, 0.0115, b, smooth=False, bevel_resolution=2)
        kit.cyl((0, 0.225, 0.1355), 0.014, 0.015, 0.026, b, 12, (-4, 0, 0))
        kit.cyl((0, 0.262, 0), 0.0135, 0.0135, 0.01, b, 12)
        for s in (-1, 1):
            cross_tap(0, 0.08, 0.004, s)


# --- Glacière -----------------------------------------------------------------------------------------------------------------

def ice_hinge(x, y, z, side):
    """Une penture nickelée à charnière : la platine du montant, le nœud, la patte en pointe sur la porte."""
    m = "nickel"
    kit.box((x + side * 0.02, y, z + 0.002), (0.02, 0.085, 0.005), m, bevel=0.0015, segments=1)
    kit.box((x + side * 0.02, y, z + 0.006), (0.012, 0.06, 0.006), m, bevel=0.0015, segments=1)
    kit.cyl((x + side * 0.006, y, z + 0.016), 0.0085, 0.0085, 0.052, m, 8)
    s = -side
    points = [(0.0, -0.022), (0.03, -0.022), (0.036, -0.014), (0.05, -0.014), (0.068, -0.008), (0.068, 0.008), (0.05, 0.014), (0.036, 0.014), (0.03, 0.022), (0.0, 0.022)]
    kit.extrude([(x + s * px, y + py) for px, py in points][:: int(s)], z + 0.02, z + 0.026, "z", m, bevel=0.001, segments=1)
    for px, py in ((0.017, 0.013), (0.017, -0.013), (0.056, 0.0)):
        kit.cyl((x + s * px, y + py, z + 0.027), 0.0028, 0.0035, 0.002, m, 6, (90, 0, 0))
    for e in (-1, 1):
        kit.cyl((x + side * 0.021, y + e * 0.034, z + 0.0055), 0.0028, 0.0035, 0.002, m, 6, (90, 0, 0))


def ice_latch(x, y, z, side):
    """La fermeture à levier. side : le côté où pointe le levier."""
    m = "nickel"
    kit.box((x, y, z + 0.022), (0.036, 0.058, 0.008), m, bevel=0.002, segments=1)
    kit.box((x, y, z + 0.032), (0.024, 0.034, 0.016), m, bevel=0.003, segments=1)
    kit.box((x - side * 0.039, y, z + 0.003), (0.022, 0.066, 0.006), m, bevel=0.0015, segments=1)
    kit.box((x - side * 0.032, y, z + 0.018), (0.016, 0.03, 0.028), m, bevel=0.003, segments=1)
    lever = [(x - side * 0.012, y + 0.008, z + 0.043), (x + side * 0.03, y + 0.004, z + 0.046), (x + side * 0.066, y - 0.003, z + 0.043), (x + side * 0.088, y - 0.004, z + 0.037)]
    sweep(lever, [(-0.0085, -0.004), (0.0085, -0.004), (0.006, 0.004), (-0.006, 0.004)], m, (0, 0, 1), scales=[(1.1, 1.1), (0.85, 1.0), (0.8, 1.0), (0.95, 0.9)])
    for e in (-1, 1):
        kit.cyl((x, y + e * 0.022, z + 0.027), 0.003, 0.0038, 0.002, m, 6, (90, 0, 0))


def icebox():
    """Glacière en chêne ciré : trois portes à panneaux à gradins, ferrures nickelées."""
    w, d, h = 0.84, 0.5, 1.3
    y0, y1 = 0.13, 1.24
    kit.box((0, (y0 + y1) / 2, 0), (w - 0.024, y1 - y0, d - 0.012), "ice_y")
    for s in (-1, 1):
        side_panel(s * (w / 2 - 0.012), y0, y1, d - 0.012, "ice_y", "ice_z", 0.05, s)
    # Le dessus à gradins.
    kit.box((0, y1 - 0.005, 0), (w, 0.03, d), "ice_x", bevel=0.004, segments=1)
    kit.box((0, y1 + 0.022, 0), (w - 0.02, 0.026, d - 0.02), "ice_x", bevel=0.01, segments=2)
    kit.box((0, y1 + 0.042, 0), (w - 0.045, 0.018, d - 0.045), "ice_x", bevel=0.004, segments=1)
    # Les pieds : trois marches qui débordent.
    for sx in (-1, 1):
        for sz in (-1, 1):
            for reach, y_low, y_high, out in ((0.175, 0.088, 0.13, 0.016), (0.15, 0.05, 0.09, 0.024), (0.125, 0.022, 0.052, 0.014), (0.1, 0.0, 0.024, 0.006)):
                x1, z1 = w / 2 + out, d / 2 + out
                kit.box((sx * (x1 - reach / 2), (y_low + y_high) / 2, sz * (z1 - 0.035)), (reach, y_high - y_low, 0.07), "ice_x", bevel=0.005, segments=1)
                kit.box((sx * (x1 - 0.035), (y_low + y_high) / 2, sz * (z1 - reach / 2)), (0.07, y_high - y_low, reach * 0.8), "ice_z", bevel=0.005, segments=1)
    zf = d / 2 - 0.006
    # Le bâti de façade.
    for x, wide in ((-w / 2 + 0.024, 0.048), (0.0, 0.05), (w / 2 - 0.024, 0.048)):
        kit.box((x, (y0 + y1) / 2, zf + 0.002), (wide, y1 - y0, 0.014), "ice_y")
    for y, high in ((y1 - 0.045, 0.07), (y0 + 0.04, 0.08), (0.69, 0.04)):
        kit.box((0 if y != 0.69 else -0.2, y, zf + 0.0015), (w - 0.1 if y != 0.69 else 0.35, high, 0.013), "ice_x")
    # Les portes : (x0, y0, x1, y1).
    z = zf + 0.008
    for a0, b0, a1, b1 in ((-0.376, 0.715, -0.022, 1.165), (-0.376, 0.205, -0.022, 0.675), (0.022, 0.205, 0.376, 1.165)):
        cx, cy, hw, hh = (a0 + a1) / 2, (b0 + b1) / 2, (a1 - a0) / 2, (b1 - b0) / 2
        kit.box((cx, cy, z + 0.002), (2 * hw + 0.006, 2 * hh + 0.006, 0.006), "gap")
        kit.box((cx, cy, z + 0.013), (2 * hw, 2 * hh, 0.022), "ice_y", bevel=0.004, segments=1)
        stile = 0.058
        for s in (-1, 1):
            kit.box((cx + s * (hw - stile / 2), cy, z + 0.0245), (stile, 2 * hh - 0.008, 0.006), "ice_y", bevel=0.002, segments=1)
            kit.box((cx, cy + s * (hh - stile / 2), z + 0.0245), (2 * hw - 2 * stile, stile, 0.006), "ice_x", bevel=0.002, segments=1)
        for inset, wide, high in ((0.074, 0.016, 0.0125), (0.091, 0.012, 0.0075)):
            section = [(wide / 2, 0), (wide / 2, high * 0.7), (0.0, high), (-wide / 2, high * 0.5), (-wide / 2, 0)]
            notched_frame(cx - hw + inset, cy - hh + inset, cx + hw - inset, cy + hh - inset, z + 0.024, 0.022, section, "ice_y")
    front = z + 0.002
    for y in (1.055, 0.8, 0.56, 0.275):
        ice_hinge(-0.376, y, front, -1)
    for y in (1.07, 0.305):
        ice_hinge(0.376, y, front, 1)
    ice_latch(-0.055, 0.94, front, -1)
    ice_latch(-0.055, 0.44, front, -1)
    ice_latch(0.055, 0.69, front, 1)
    # La grille d'aération.
    kit.box((0.0, 0.168, zf + 0.012), (0.17, 0.046, 0.006), "nickel", bevel=0.0015, segments=1)
    for k in range(11):
        kit.box(((k - 5) * 0.0125, 0.168, zf + 0.0156), (0.006, 0.028, 0.0012), "hollow")
    for s in (-1, 1):
        screw(s * 0.077, 0.168, zf + 0.016, 0.004)


# --- Étagère à provisions ----------------------------------------------------------------------------------------------------------

def jar_canvas():
    """Une bande de fruits en bocal : des ronds clairs et sombres (elle module la couleur du bocal)."""
    c = Canvas(0.6, 0.2, "#ffffff", 900)
    rng = np.random.default_rng(6)
    for _ in range(420):
        x, y, r = rng.uniform(0, 0.6), rng.uniform(0, 0.2), rng.uniform(0.006, 0.011)
        c.disc(x, y, r, "#8f8f8f")
        c.disc(x - r * 0.15, y + r * 0.2, r * 0.8, "#f2f2f2")
    return c


def fruit(name, value):
    """Une matière de bocal : la couleur, multipliée par des fruits ronds."""
    from decor_kit import define, linear

    def color(n):
        cells = n.node("ShaderNodeTexVoronoi", {"Vector": n.position(), "Scale": 62.0})
        tone = n.ramp(cells.outputs["Distance"], [(0.05, 1.25), (0.45, 0.95), (0.75, 0.5)])
        return n.mix(1.0, linear(value), tone, "MULTIPLY")
    define(name, "gloss", color, edges=0.0, cavity=0.5)


for _name, _value in (("jam_red", "#a02634"), ("jam_plum", "#6d2036"), ("jam_orange", "#dd7a30"), ("jam_green", "#9aa04a"), ("jam_yellow", "#d9ae46")):
    fruit(_name, _value)


def jar(x, y, z, r, h, content, lid, sides=8):
    """Un bocal de conserve coiffé d'un tissu serré par un lien."""
    lathe([(0.0, 0.0), (r * 0.94, 0.0), (r, h * 0.04), (r, h * 0.7), (r * 0.8, h * 0.8)], content, (x, y, z), sides)
    lathe([(r * 0.78, h * 0.8), (r * 1.06, h * 0.775), (r * 0.86, h * 0.87), (r * 0.8, h * 0.985), (0.0, h)], lid, (x, y, z), sides)


def tin(x, y, z, r, h, material, label=True):
    lathe([(0.0, 0.0), (r, 0.0), (r, h * 0.82), (r * 1.05, h * 0.825), (r * 1.05, h * 0.975), (r * 0.98, h), (0.0, h)], material, (x, y, z), 11)
    if label:
        kit.extrude([(x + r * 0.55 * math.cos(2 * PI * k / 10), y + h * 0.42 + h * 0.2 * math.sin(2 * PI * k / 10)) for k in range(10)], z + r * 0.86, z + r * 1.005, "z", "tin_cream" if material != "tin_cream" else "card_label")


def crock(x, y, z, r, h):
    lathe([(0.0, 0.0), (r * 0.75, 0.0), (r, h * 0.3), (r * 0.98, h * 0.55)], "crock_cream", (x, y, z), 10)
    lathe([(r * 0.98, h * 0.55), (r * 0.72, h * 0.8), (r * 0.85, h * 0.88), (r * 0.8, h * 0.96), (0.0, h)], "crock_brown", (x, y, z), 10)


def sack(x, y, z, r, h, material, turn=0.0):
    """Un sac de farine debout, lié en haut."""
    n = 10
    rng = np.random.default_rng(int(abs(x * 1000)) + 3)
    wobble = rng.uniform(-0.05, 0.05, n)
    rings = []
    for k, t, ripple in ((0.5, 1.0, 0.0), (0.62, 0.985, 0.2), (0.26, 0.86, 0.12), (0.24, 0.82, 0.12), (0.62, 0.72, 0.08), (0.92, 0.5, 0.03), (1.0, 0.22, 0.0), (0.9, 0.03, 0.0), (0.7, 0.0, 0.0)):
        points = []
        for j in range(n):
            a = 2 * PI * j / n + turn
            q = r * k * (1 + wobble[j] + ripple * (1 if j % 2 else -1))
            points.append((x + q * math.cos(a), z + q * 0.85 * math.sin(a)))
        rings.append((points, y + h * t))
    skin(rings, material, cap_top=True)


def flat_sack(x, y, z, w, d, h, material):
    """Un sac couché."""
    skin([(rounded(w * 0.7, d * 0.7, 0.04, 2, x, z), y + h), (rounded(w * 0.96, d * 0.96, 0.04, 2, x, z), y + h * 0.72), (rounded(w, d, 0.02, 2, x, z), y + h * 0.42), (rounded(w * 0.94, d * 0.94, 0.04, 2, x, z), y + h * 0.12), (rounded(w * 0.8, d * 0.8, 0.04, 2, x, z), y)], material, cap_top=True)


def wicker_canvas():
    """L'osier tressé, déroulé (u : le tour, v : la hauteur)."""
    c = Canvas(1.2, 0.2, "#6b4326", 1500)
    row = np.floor(c.y / 0.0085)
    shift = np.where(row % 2 == 0, 0.0, 0.5)
    phase = (c.x / 0.024 + shift) % 1.0
    bulge = np.sin(phase * PI) * np.sin((c.y / 0.0085 % 1.0) * PI)
    c.cover(np.clip(bulge * 1.5 - 0.15, 0, 1), "#b98a58")
    return c


painted("wicker", wicker_canvas, "uv", "matte", repeat=True, edges=0.0, cavity=0.7)
plain("wicker_rim", "#a87a4b", "matte", variation=0.14, edges=0.3)


def onion_basket(x, y, z, onion, seed):
    w, d, h = 0.27, 0.21, 0.13
    n = 3
    rows, uvs = [], []
    for grow, yy in ((0.0, y + h), (-0.045, y)):
        points = rounded(w + grow, d + grow, 0.045, n, x, z)
        rows.append([(px, yy, pz) for px, pz in points])
        uvs.append([(0.9 * k / len(points), yy - y) for k in range(len(points) + 1)])
    grid_surface(rows, "wicker", uvs, closed=True)
    sweep([(px, y + h, pz) for px, pz in rounded(w, d, 0.045, n, x, z)], bar(0.016, 0.014), "wicker_rim", (0, -1, 0), closed=True)
    kit.extrude(rounded(w - 0.02, d - 0.02, 0.04, n, x, z), y + h - 0.03, y + h - 0.02, "y", "gap")
    for s in (-1, 1):
        kit.tube([(x + s * w / 2, y + h - 0.005, z - 0.045), (x + s * (w / 2 + 0.006), y + h + 0.045, z - 0.03), (x + s * (w / 2 + 0.006), y + h + 0.045, z + 0.03), (x + s * w / 2, y + h - 0.005, z + 0.045)], 0.007, "wicker_rim", resolution=3, bevel_resolution=0)
    rng = np.random.default_rng(seed)
    spots = [(-0.085, 0.045, 0.0), (-0.03, 0.055, 0.004), (0.03, 0.05, 0.0), (0.085, 0.045, 0.003), (-0.06, -0.015, 0.02), (0.0, 0.0, 0.035), (0.06, -0.015, 0.022), (-0.03, -0.055, 0.02), (0.04, -0.06, 0.02)]
    for px, pz, up in spots:
        r = rng.uniform(0.031, 0.036)
        lathe([(r * 0.7, -r * 0.6), (r, 0.0), (r * 0.72, r * 0.62), (r * 0.2, r * 0.95), (0.0, r * 1.35)], onion, (x + px, y + h + 0.004 + up, z + pz), 7, rot=(rng.uniform(-35, 35), 0, rng.uniform(-35, 35)))


def shelves_pantry():
    """Étagère à provisions : fronton à gradins, pilastres cannelés, bocaux, boîtes, sacs et paniers."""
    w, d = 1.06, 0.38
    y0, y1 = 0.12, 1.74
    m = "pantry_"
    # Le socle découpé.
    inner = [(w / 2 - 0.08, 0.0), (w / 2 - 0.09, 0.032), (w / 2 - 0.112, 0.04), (w / 2 - 0.13, 0.055)]
    for z in (d / 2 + 0.004, -d / 2 + 0.01):
        kit.extrude(cut_plinth(w + 0.032, y0, 0.055, inner), z - 0.011, z + 0.011, "z", m + "x", bevel=0.003, segments=1)
    for s in (-1, 1):
        x = s * (w / 2 + 0.005)
        kit.extrude([(d / 2, 0.0), (d / 2, y0), (-d / 2, y0), (-d / 2, 0.0), (-d / 2 + 0.07, 0.0), (-d / 2 + 0.09, 0.045), (d / 2 - 0.09, 0.045), (d / 2 - 0.07, 0.0)], x - 0.011, x + 0.011, "x", m + "z")
    kit.box((0, y0 + 0.004, 0), (w + 0.03, 0.014, d + 0.03), m + "x", bevel=0.003, segments=1)
    # La caisse.
    kit.box((0, (y0 + y1) / 2, -d / 2 + 0.009), (w - 0.03, y1 - y0, 0.018), m + "y")
    for s in (-1, 1):
        x = s * (w / 2 - 0.03)
        kit.box((x, (y0 + y1) / 2, 0), (0.036, y1 - y0, d - 0.01), m + "y")
        side_panel(x + s * 0.018, y0, 0.83, d - 0.01, m + "y", m + "z", 0.045, s)
        side_panel(x + s * 0.018, 0.83, y1, d - 0.01, m + "y", m + "z", 0.045, s)
        # Le pilastre, trois cannelures, un dé en pointe de diamant.
        px = s * (w / 2 - 0.037)
        kit.box((px, (y0 + y1) / 2, d / 2), (0.074, y1 - y0, 0.022), m + "y")
        flutes(px, y0 + 0.12, y1 - 0.13, d / 2 + 0.01, 3, 0.016, 0.009, 0.007, m + "y")
        kit.box((px, y1 - 0.045, d / 2 + 0.013), (0.062, 0.062, 0.006), m + "x")
        kit.cyl((px, y1 - 0.045, d / 2 + 0.024), 0.003, 0.036, 0.018, m + "x", 4, (90, 0, 45))
        # La console sous le linteau.
        e = s * (w / 2 - 0.074)
        kit.extrude([(e, y1 - 0.09), (e - s * 0.12, y1 - 0.09), (e - s * 0.12, y1 - 0.104), (e - s * 0.1, y1 - 0.108), (e - s * 0.09, y1 - 0.13), (e - s * 0.05, y1 - 0.14), (e - s * 0.035, y1 - 0.165), (e - s * 0.025, y1 - 0.2), (e, y1 - 0.205)][:: s], d / 2 - 0.012, d / 2 + 0.008, "z", m + "x")
    kit.box((0, y1 - 0.045, d / 2 - 0.002), (w - 0.14, 0.09, 0.02), m + "x")
    # Le fronton : la corniche monte de deux gradins au milieu.
    kit.box((0, y1 + 0.02, 0), (w + 0.006, 0.05, d + 0.006), m + "x")
    kit.box((0, y1 + 0.07, 0), (0.55, 0.07, d - 0.03), m + "x")
    for z in (d / 2 + 0.003,):
        path = [(-w / 2 - 0.003, y1 + 0.045, z), (-0.29, y1 + 0.045, z), (-0.29, y1 + 0.095, z), (0.29, y1 + 0.095, z), (0.29, y1 + 0.045, z), (w / 2 + 0.003, y1 + 0.045, z)]
        for low, high, out in ((-0.02, 0.004, 0.014), (0.002, 0.02, 0.026), (0.018, 0.034, 0.042), (0.032, 0.05, 0.056)):
            sweep([(x + (out if x > 0 else -out) * (abs(x) > 0.4 or 0.0) + (out * 0.6 if 0 < x < 0.4 else -out * 0.6 if -0.4 < x < 0 else 0), y + (low + high) / 2, z + out / 2 - 0.01) for x, y, z in path], bar(high - low, out + 0.02), m + "x", (0, 0, 1))
    for s in (-1, 1):
        for low, high, out in ((-0.02, 0.004, 0.014), (0.002, 0.02, 0.026), (0.018, 0.034, 0.042), (0.032, 0.05, 0.056)):
            kit.box((s * (w / 2 + out / 2 - 0.007), y1 + 0.045 + (low + high) / 2, 0.0), (out + 0.02, high - low, d), m + "z")
    kit.box((0, y1 + 0.088, 0), (w + 0.09, 0.012, d + 0.04), m + "x")
    kit.box((0, y1 + 0.138, 0.005), (0.64, 0.012, d + 0.05), m + "x")
    for s in (-1, 1):
        kit.box((s * 0.29, y1 + 0.115, 0), (0.06, 0.05, d - 0.02), m + "z")
    # Les étagères.
    shelves = [y0 + 0.022, 0.5, 0.79, 1.07, 1.35]
    for y in shelves[1:]:
        kit.box((0, y - 0.0125, 0.0), (w - 0.09, 0.025, d - 0.012), m + "x", bevel=0.003, segments=1)
    front, back = 0.095, -0.05
    lids = ("lid_cloth", "lid_pink", "lid_cloth", "lid_pink", "lid_cloth", "lid_cloth")
    top_row = [(-0.405, 0.042, 0.14, "jam_red"), (-0.29, 0.046, 0.125, "jam_plum"), (-0.165, 0.052, 0.165, "jam_orange"), (-0.04, 0.047, 0.135, "jam_orange"), (0.085, 0.049, 0.16, "jam_green"), (0.2, 0.044, 0.12, "jam_green"), (0.305, 0.043, 0.12, "jam_yellow"), (0.41, 0.043, 0.14, "jam_yellow")]
    for k, (x, r, h, content) in enumerate(top_row):
        jar(x, shelves[4], front, r, h, content, lids[k % 6])
    for x, r, h, content, lid in ((-0.24, 0.045, 0.15, "jam_plum", "lid_brown"), (0.0, 0.045, 0.15, "jam_orange", "lid_brown"), (0.25, 0.045, 0.145, "jam_green", "lid_brown"), (0.36, 0.045, 0.145, "jam_red", "lid_brown")):
        jar(x, shelves[4], back, r, h, content, lid, 6)
    for x, z, r, h, material, label in ((-0.415, front, 0.05, 0.165, "tin_green", False), (-0.295, front, 0.05, 0.13, "tin_cream", True), (-0.17, front, 0.045, 0.1, "tin_green", True), (-0.055, front, 0.052, 0.14, "tin_yellow", True), (0.09, front, 0.042, 0.1, "tin_blue", True),
                                        (0.19, front, 0.043, 0.085, "tin_cream", True), (0.3, front, 0.042, 0.1, "tin_yellow", False), (0.41, front, 0.05, 0.135, "tin_blue", True), (-0.24, back, 0.062, 0.175, "tin_cream", False), (0.02, back, 0.06, 0.17, "tin_green", False), (0.17, back, 0.05, 0.13, "tin_yellow", False), (0.31, back, 0.06, 0.17, "tin_cream", False)):
        tin(x, shelves[3], z, r, h, material, label)
    third = [(-0.41, 0.045, 0.14, "jam_red", "lid_pink"), (-0.29, 0.046, 0.14, "jam_orange", "lid_brown"), (-0.165, 0.052, 0.165, "jam_red", "lid_pink"), (-0.04, 0.046, 0.13, "jam_green", "lid_cloth"), (0.075, 0.04, 0.09, "jam_plum", "lid_pink"), (0.41, 0.044, 0.135, "jam_orange", "lid_pink")]
    for x, r, h, content, lid in third:
        jar(x, shelves[2], front, r, h, content, lid)
    for x, content in ((-0.23, "jam_plum"), (0.03, "jam_yellow"), (0.14, "jam_red"), (0.24, "jam_green"), (0.34, "jam_plum")):
        jar(x, shelves[2], back, 0.043, 0.15, content, "lid_brown" if content != "jam_yellow" else "lid_cloth", 6)
    crock(0.19, shelves[2], front, 0.05, 0.1)
    crock(0.305, shelves[2], front, 0.05, 0.1)
    flat_sack(-0.375, shelves[1], 0.06, 0.19, 0.17, 0.062, "sack_white")
    flat_sack(-0.37, shelves[1] + 0.058, 0.055, 0.19, 0.17, 0.07, "sack_white")
    flat_sack(0.02, shelves[1], 0.06, 0.18, 0.17, 0.055, "sack_grey")
    flat_sack(0.018, shelves[1] + 0.052, 0.055, 0.18, 0.17, 0.068, "sack_grey")
    for x, z, r, h, material in ((-0.17, 0.06, 0.08, 0.215, "sack_white"), (0.21, 0.06, 0.078, 0.215, "sack_white"), (0.385, 0.06, 0.078, 0.215, "sack_grey"), (-0.28, -0.08, 0.075, 0.22, "sack_grey"), (0.1, -0.08, 0.075, 0.22, "sack_grey"), (0.3, -0.08, 0.075, 0.22, "sack_grey")):
        sack(x, shelves[1], z, r, h, material, x * 9)
    for x, onion, seed in ((-0.32, "onion_red", 1), (0.0, "onion_gold", 2), (0.32, "onion_brown", 3)):
        onion_basket(x, shelves[0], 0.03, onion, seed)


# --- Cageot de légumes ---------------------------------------------------------------------------------------------------------------

def leek_canvas():
    """Le poireau : blanc au pied, vert tendre, puis vert sombre rayé (v : le long)."""
    c = Canvas(0.14, 0.5, "#eef0dd", 1400)
    c.cover(np.clip((c.y - 0.12) / 0.08, 0, 1), "#bccf7e")
    c.cover(np.clip((c.y - 0.19) / 0.08, 0, 1), "#3f7d55")
    c.cover(np.clip((c.y - 0.3) / 0.12, 0, 1), "#235c48")
    stripe = np.sin(c.x * 560) * np.clip((c.y - 0.04) / 0.1, 0.15, 1)
    c.shade(1 + 0.1 * stripe)
    return c


def potato_color(n):
    from decor_kit import linear
    skin_tone = n.ramp(n.noise(16.0, 4.0), [(0.3, linear("#a47a45")), (0.62, linear("#c79c61"))])
    eyes = n.ramp(n.node("ShaderNodeTexVoronoi", {"Vector": n.position(), "Scale": 34.0}).outputs["Distance"], [(0.06, 0.55), (0.13, 0.0)])
    return n.mix(eyes, skin_tone, linear("#6f4c28"))


painted("leek", leek_canvas, "uv", "satin", edges=0.0, cavity=0.9)


def leek(start, end, r, seed):
    """Un poireau couché : le fût, puis les feuilles en éventail."""
    a, b = np.array(start, float), np.array(end, float)
    axis = (b - a) / np.linalg.norm(b - a)
    side = np.cross(axis, (0, 1, 0))
    side /= np.linalg.norm(side)
    up = np.cross(side, axis)
    n = 10
    rows, uvs = [], []
    for t, k in ((0.0, 0.3), (0.004, 0.85), (0.014, 1.12), (0.04, 1.0), (0.15, 0.94), (0.24, 1.08)):
        rows.append([tuple(a + axis * t + (side * math.cos(2 * PI * j / n) + up * math.sin(2 * PI * j / n)) * r * k) for j in range(n)])
        uvs.append([(0.14 * j / n, t) for j in range(n + 1)])
    grid_surface(rows[::-1], "leek", uvs[::-1], closed=True)
    rng = np.random.default_rng(seed)
    for k in range(5):
        lean, rise, reach = (k - 2) * 0.15 + rng.uniform(-0.03, 0.03), 0.05 + 0.09 * (k % 2) + rng.uniform(0, 0.05), rng.uniform(0.19, 0.25)
        way = axis + side * lean + up * rise
        way /= np.linalg.norm(way)
        flat = np.cross(way, up)
        flat /= np.linalg.norm(flat)
        rise_dir = np.cross(flat, way)
        left, middle, right, uv = [], [], [], []
        for t, wide in ((0.0, 0.8), (0.35, 1.0), (0.7, 0.85), (1.0, 0.6)):
            p = a + axis * 0.2 + way * reach * t + np.array((0, -0.03 * t * t, 0))
            left.append(tuple(p + flat * r * wide + rise_dir * 0.006))
            middle.append(tuple(p - rise_dir * 0.006))
            right.append(tuple(p - flat * r * wide + rise_dir * 0.006))
            uv.append(0.2 + t * 0.26)
        for rows in ([left, middle], [middle, right]):
            coords = [[(0.02 + 0.03 * i, v) for v in uv] for i in (0, 1)]
            grid_surface(rows, "leek", coords)
            grid_surface(rows[::-1], "leek", coords[::-1])


def carrot_leaves(x, y, z, seed, turn):
    """Un plumet : trois tiges garnies de folioles plates."""
    rng = np.random.default_rng(seed)
    for k in range(3):
        lean = (k - 1) * 0.5 + rng.uniform(-0.1, 0.1)
        height = 0.1 + 0.03 * (k == 1)
        tip = (x + math.sin(lean) * height, y + math.cos(lean) * height, z + rng.uniform(-0.015, 0.015))
        kit.tube([(x, y - 0.01, z), tip], 0.0022, "carrot_leaf", smooth=False, bevel_resolution=0)
        for t, s in ((0.45, 1), (0.6, -1), (0.75, 1), (0.85, -1), (1.0, 0)):
            cx, cy, cz = (x + (tip[0] - x) * t, y + (tip[1] - y) * t, z + (tip[2] - z) * t)
            a = PI / 2 - lean - s * 0.85
            size = 0.036 * (1.15 - 0.35 * t)
            ux, uy = math.cos(a), math.sin(a)
            points = []
            for u, v in ((0.0, 0.0), (0.3, 0.4), (0.45, 0.16), (0.75, 0.42), (0.75, 0.14), (1.0, 0.0), (0.75, -0.14), (0.75, -0.42), (0.45, -0.16), (0.3, -0.4)):
                points.append((cx + (ux * u - uy * v) * size, cy + (uy * u + ux * v) * size))
            kit.extrude(points, cz - 0.0006, cz + 0.0006, "z", "carrot_leaf")


def crate_vegetables():
    """Un cageot de lattes : pommes de terre, carottes et poireaux."""
    w, d, h = 0.6, 0.4, 0.27
    t = 0.014
    # Les montants d'angle, dehors, coiffés en pointe.
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * (w / 2 - 0.03), sz * (d / 2 - 0.022)
            kit.box((x, h / 2 + 0.008, z), (0.036, h + 0.016, 0.03), "slat_y")
            kit.cyl((x, h + 0.024, z), 0.006, 0.025, 0.016, "slat_y", 4, (0, 45, 0))
    for k in range(3):
        y = 0.05 + k * 0.09
        for s in (-1, 1):
            kit.box((0, y, s * (d / 2 + t / 2 - 0.007)), (w + 0.012, 0.07, t), "slat_x", bevel=0.0035, segments=1)
            kit.box((s * (w / 2 - 0.007), y, 0), (t, 0.07, d - 0.05), "slat_z", bevel=0.0035, segments=1)
    for s in (-1, 1):
        for z in (-d / 2 + 0.03, d / 2 - 0.03):
            kit.box((s * (w / 2 + 0.006), h / 2, z), (t, h + 0.004, 0.045), "slat_y", bevel=0.003, segments=1)
    for k in range(4):
        kit.box((0, 0.012, (k - 1.5) * 0.092), (w - 0.03, 0.013, 0.074), "slat_x", bevel=0.002, segments=1)
    for x in (-0.2, 0.2):
        kit.box((x, 0.004, 0), (0.06, 0.012, d - 0.02), "slat_z")
    # Un fond sombre, sous les légumes.
    kit.box((0, 0.1, 0), (w - 0.06, 0.15, d - 0.06), "potato_dark")
    rng = np.random.default_rng(21)
    potatoes = [(-0.23, 0.2, -0.12), (-0.15, 0.215, -0.13), (-0.06, 0.22, -0.13), (-0.24, 0.2, -0.03), (-0.16, 0.22, -0.045), (-0.07, 0.225, -0.05), (-0.235, 0.2, 0.06), (-0.155, 0.215, 0.045), (-0.075, 0.205, 0.04), (-0.225, 0.195, 0.14), (-0.145, 0.205, 0.13), (-0.065, 0.19, 0.12),
                (-0.115, 0.27, -0.085), (-0.19, 0.262, -0.08), (-0.115, 0.268, 0.0), (-0.195, 0.26, 0.01), (-0.12, 0.255, 0.085), (0.005, 0.225, -0.09), (-0.01, 0.215, 0.0), (0.0, 0.2, 0.08), (-0.05, 0.25, 0.045), (-0.04, 0.268, -0.04)]
    for x, y, z in potatoes:
        kit.sphere((x, y, z), 0.042, "potato", scale=(rng.uniform(1.05, 1.25), rng.uniform(0.82, 0.95), rng.uniform(0.9, 1.0)), segments=10, rings=7, rot=(rng.uniform(-20, 20), rng.uniform(0, 180), rng.uniform(-25, 25)))
    # Les carottes, couchées contre le fond, les fanes par-dessus le bord.
    for k, (x, y, z, lean) in enumerate(((0.035, 0.185, -0.005, -4), (0.085, 0.2, 0.0, 3), (0.135, 0.19, -0.005, 9), (0.18, 0.175, -0.01, 16), (0.11, 0.165, 0.03, 12), (0.215, 0.165, 0.0, 22))):
        with kit.group((x, y, z), (-52, 0, -lean)):
            lathe([(0.0, 0.0), (0.008, 0.02), (0.018, 0.08), (0.0265, 0.15), (0.027, 0.175), (0.019, 0.19), (0.006, 0.192), (0.0, 0.186)], "carrot", sides=10)
            for yy, rr in ((0.09, 0.0195), (0.125, 0.0238), (0.155, 0.027)):
                kit.ring((0, yy, 0), rr - 0.0006, 0.0009, "carrot_line", 10, section=3)
            if k < 4:
                with kit.group((0, 0.188, 0), (34, 0, 0)):
                    carrot_leaves(0, 0, 0, k + 3, 0)
    leek((-0.005, 0.25, 0.125), (0.33, 0.33, -0.03), 0.026, 1)
    leek((0.045, 0.255, 0.165), (0.38, 0.315, 0.05), 0.026, 5)
    leek((0.03, 0.18, 0.15), (0.32, 0.23, 0.07), 0.024, 8)


# --- Tonneau -----------------------------------------------------------------------------------------------------------------------------

BARREL_R, BARREL_L, BARREL_Y = 0.36, 0.94, 0.5


def barrel_radius(t):
    """t : -1 au dos, 1 à la face."""
    return BARREL_R - 0.062 * t * t


def stave_canvas():
    """Les douelles, déroulées : u autour, v le long."""
    around, count = 2.26, 26
    c = Canvas(around, BARREL_L, "#9d6442", 700)
    rng = np.random.default_rng(7)
    n = np.floor(c.x / around * count).astype(int) % count
    tones = rng.uniform(0.86, 1.13, count)
    c.shade(tones[n].astype(np.float32))
    c.grain("y", 0.05, 1.0, 5)
    edge = np.abs((c.x / around * count) % 1.0 - 0.5)
    c.shade(1 - 0.55 * np.clip((edge - 0.462) / 0.014, 0, 1))
    c.shade(1 + 0.1 * np.clip((0.462 - edge) / 0.02, 0, 1) * np.clip((edge - 0.42) / 0.02, 0, 1))
    return c


def head_canvas():
    """Le fond du tonneau : des planches debout."""
    c = Canvas(0.7, 0.7, "#9d6442", 900, -0.35, BARREL_Y - 0.35)
    rng = np.random.default_rng(12)
    cuts = [-0.35, -0.235, -0.165, -0.085, 0.0, 0.075, 0.155, 0.23, 0.35]
    for a, b in zip(cuts[:-1], cuts[1:]):
        inside = (c.x >= a) & (c.x < b)
        c.shade(np.where(inside, rng.uniform(0.9, 1.1), 1.0).astype(np.float32))
    c.grain("y", 0.07, 1.0, 9)
    for a in cuts[1:-1]:
        c.line([(a, 0), (a, 1.2)], 0.0035, "#5a3018")
    return c


painted("staves", stave_canvas, "uv", "satin", edges=0.0, cavity=0.9)
painted("barrel_head", head_canvas, "z", "satin", edges=0.0, cavity=1.0)
plain("stave_end", "#a26945", "satin", variation=0.12, edges=0.3)


def wine_barrel():
    """Un tonneau couché sur son chantier : six cercles de fer rivetés, bonde, robinet de laiton."""
    n = 36
    levels = np.linspace(-1, 1, 13)
    rows, uvs = [], []
    for t in levels:
        r, z = barrel_radius(t), t * BARREL_L / 2
        rows.append([(r * math.sin(2 * PI * k / n), BARREL_Y + r * math.cos(2 * PI * k / n), z) for k in range(n)])
        uvs.append([(2.26 * k / n, (t + 1) / 2 * BARREL_L) for k in range(n + 1)])
    grid_surface(rows[::-1], "staves", uvs[::-1], closed=True)
    end = barrel_radius(1.0)
    with kit.group((0, BARREL_Y, 0)):
        for s in (-1, 1):
            z, deep = s * BARREL_L / 2, s * (BARREL_L / 2 - 0.045)
            rim = [(end, z), (end - 0.006, z + s * 0.004), (end - 0.03, z + s * 0.004), (end - 0.036, z), (end - 0.036, deep)]
            loops = [[(r * math.sin(2 * PI * k / n), r * math.cos(2 * PI * k / n), zz) for k in range(n)] for r, zz in rim]
            grid_surface(loops if s < 0 else loops[::-1], "stave_end", closed=True)
    # Les bouts des douelles, séparés par des traits.
    for k in range(26):
        a = 2 * PI * (k + 0.5) / 26
        r = end - 0.018
        kit.box((r * math.sin(a), BARREL_Y + r * math.cos(a), BARREL_L / 2 + 0.0035), (0.0025, 0.026, 0.003), "gap", rot=(0, 0, -math.degrees(a)))
    disc = [((end - 0.034) * math.cos(2 * PI * k / n), BARREL_Y + (end - 0.034) * math.sin(2 * PI * k / n)) for k in range(n)]
    for s in (-1, 1):
        z = s * (BARREL_L / 2 - 0.045)
        kit.extrude(disc, z - 0.004, z + 0.004, "z", "barrel_head")
    # Les cercles.
    for t, wide in ((-0.93, 0.05), (-0.68, 0.036), (-0.4, 0.04), (0.4, 0.04), (0.68, 0.036), (0.93, 0.05)):
        z, half = t * BARREL_L / 2, wide / 2
        r0, r1 = barrel_radius((z - half) / (BARREL_L / 2)), barrel_radius((z + half) / (BARREL_L / 2))
        section = [(r0 - 0.002, z - half), (r0 + 0.0065, z - half), (r1 + 0.0065, z + half), (r1 - 0.002, z + half)]
        loops = [[(r * math.sin(2 * PI * k / n), BARREL_Y + r * math.cos(2 * PI * k / n), zz) for k in range(n)] for r, zz in section]
        grid_surface(loops[::-1], "iron_dark", closed=True)
        for k in range(10):
            a = 2 * PI * k / 10 + t
            r = (r0 + r1) / 2 + 0.0065
            kit.sphere((r * math.sin(a), BARREL_Y + r * math.cos(a), z), 0.0098, "rivet", scale=(1, 0.65, 1), segments=6, rings=4, rot=(0, 0, -math.degrees(a)))
    # La bonde.
    lathe([(0.0, -0.02), (0.031, -0.02), (0.0365, 0.052), (0.033, 0.058), (0.0, 0.058)], "slat_y", (0, BARREL_Y + BARREL_R, 0.0), 14)
    # Le robinet.
    b = "brass"
    y, z = BARREL_Y - 0.19, BARREL_L / 2 - 0.041
    with kit.group((0.02, y, z), (0, 0, 0), 1.3):
        lathe([(0.0, 0.0), (0.024, 0.0), (0.024, 0.008), (0.016, 0.014), (0.0125, 0.03), (0.0175, 0.042), (0.0205, 0.056), (0.0175, 0.07), (0.013, 0.08)], b, sides=14, rot=(90, 0, 0))
        path = spline([(0, 0.0, 0.074), (0, 0.001, 0.1), (0, -0.012, 0.124), (0, -0.036, 0.132)], 3)
        kit.tube(path, 0.0125, b, smooth=False, bevel_resolution=2)
        kit.cyl((0, -0.041, 0.1325), 0.015, 0.0145, 0.012, b, 12)
        lathe([(0.016, 0.012), (0.0165, 0.026), (0.0115, 0.03), (0.0085, 0.046), (0.0105, 0.05), (0.0, 0.052)], b, (0, 0, 0.056), 12)
        lathe([(0.0, -0.034), (0.0072, -0.032), (0.008, -0.024), (0.005, -0.014), (0.005, 0.014), (0.008, 0.024), (0.0072, 0.032), (0.0, 0.034)], b, (0, 0.05, 0.056), 8, rot=(0, 0, 90))
        lathe([(0.0, -0.034), (0.007, -0.03), (0.0095, -0.016)], b, (0, 0, 0.056), 10)
    # Le chantier : deux berceaux et deux longerons.
    for s in (-1, 1):
        z = s * 0.3
        r = barrel_radius(z / (BARREL_L / 2)) + 0.004
        inner = [(r * math.sin(a), BARREL_Y - r * math.cos(a)) for a in np.linspace(-0.98, 0.98, 15)]
        x, y = inner[-1]
        right = [(x + 0.055, y + 0.004), (x + 0.058, y - 0.04), (x + 0.066, y - 0.1), (x + 0.086, y - 0.15), (x + 0.115, y - 0.175), (x + 0.115, 0.07), (0.17, 0.07), (0.15, 0.085), (0.0, 0.095)]
        outline = inner + right + [(-px, py) for px, py in reversed(right[:-1])]
        kit.extrude(outline, z - 0.035, z + 0.035, "z", "cradle_x", bevel=0.004, segments=1)
        for e in (-1, 1):
            kit.box((e * (x + 0.045), 0.037, z), (0.17, 0.074, 0.086), "cradle_x", bevel=0.006, segments=1)
            # Le petit contrefort chantourné, devant et derrière.
            foot = [(0.03, 0.0), (0.125, 0.0), (0.125, 0.045), (0.112, 0.052), (0.108, 0.07), (0.088, 0.082), (0.08, 0.105), (0.06, 0.125), (0.03, 0.13)]
            for q in (-1, 1):
                kit.extrude([(z + q * a, bb) for a, bb in foot][:: q], e * (x + 0.035) - 0.03, e * (x + 0.035) + 0.03, "x", "cradle_z", bevel=0.004, segments=1)
    for e in (-1, 1):
        kit.box((e * 0.215, 0.125, 0), (0.045, 0.06, 0.54), "cradle_z", bevel=0.004, segments=1)


# --- Agrandisseur photo -----------------------------------------------------------------------------------------------------------------------

def photo_enlarger():
    """Agrandisseur : colonne à crémaillère, boîte à lumière, passe-vue, soufflet, objectif de laiton."""
    k, m = "black_iron", "steel"
    w, d = 0.42, 0.54
    # Le plateau de noyer à gradins.
    for grow, y0, y1 in ((0.0, 0.012, 0.03), (-0.004, 0.029, 0.042), (-0.02, 0.041, 0.052)):
        kit.box((0, (y0 + y1) / 2, 0), (w + 2 * grow, y1 - y0, d + 2 * grow), "bell_z", bevel=0.004, segments=1)
    for sx in (-1, 1):
        for sz in (-1, 1):
            kit.box((sx * (w / 2 - 0.045), 0.008, sz * (d / 2 - 0.045)), (0.07, 0.016, 0.07), "bell_z", bevel=0.002, segments=1)
    top, cz = 0.052, -d / 2 + 0.085
    # Le pied de la colonne.
    kit.box((0, top + 0.006, cz), (0.13, 0.012, 0.11), k, bevel=0.003, segments=1)
    kit.box((0, top + 0.055, cz), (0.066, 0.1, 0.066), k, bevel=0.004, segments=1)
    for s in (-1, 1):
        kit.extrude([(s * 0.033, top + 0.012), (s * 0.058, top + 0.012), (s * 0.033, top + 0.06)][:: s], cz - 0.008, cz + 0.008, "z", k)
        for e in (-1, 1):
            kit.cyl((s * 0.053, top + 0.0135, cz + e * 0.043), 0.004, 0.0055, 0.004, m, 6)
    knurled((-0.033 - 0.002, top + 0.07, cz + 0.0), 0.015, 0.024, m, rot=(0, 0, 90))
    kit.cyl((0.034, top + 0.07, cz), 0.006, 0.006, 0.012, k, 8, (0, 0, 90))
    # La colonne et sa crémaillère.
    high = 1.12
    y0, y1 = top + 0.09, high - 0.03
    kit.box((0, (y0 + y1) / 2, cz), (0.044, y1 - y0, 0.044), m, bevel=0.003, segments=1)
    for s in (-1, 1):
        kit.box((s * 0.0225, (y0 + y1) / 2, cz), (0.002, y1 - y0, 0.014), k)
    kit.box((0, (y0 + y1) / 2, cz + 0.0225), (0.018, y1 - y0, 0.003), k)
    kit.box((0.0225, (y0 + y1) / 2, cz + 0.004), (0.004, y1 - y0 - 0.08, 0.012), m)
    teeth = 46
    for j in range(teeth):
        kit.box((0, y0 + 0.05 + (y1 - y0 - 0.1) * j / (teeth - 1), cz + 0.025), (0.011, 0.0055, 0.004), m)
    kit.box((0, high - 0.012, cz), (0.056, 0.05, 0.056), k, bevel=0.007, segments=2)
    screw(0, high - 0.012, cz + 0.03, 0.006, m)
    # Le chariot : la noix qui glisse sur la colonne, ses boutons et la manivelle.
    cy = 0.7
    kit.box((0, cy, cz), (0.076, 0.15, 0.08), k, bevel=0.007, segments=1)
    kit.extrude([(cz + 0.03, cy + 0.07), (cz + 0.13, cy + 0.058), (cz + 0.13, cy + 0.02), (cz + 0.085, cy + 0.0), (cz + 0.06, cy - 0.04), (cz + 0.03, cy - 0.07)], -0.022, 0.022, "x", k, bevel=0.004, segments=1)
    knurled((-0.038, cy + 0.045, cz + 0.02), 0.015, 0.02, m, rot=(0, 0, 90))
    knurled((0.058, cy + 0.05, cz), 0.014, 0.02, m, rot=(0, 0, 90))
    with kit.group((0.062, cy - 0.025, cz), (0, 0, 90)):
        kit.ring((0, 0, 0), 0.047, 0.0055, m, 22, section=6)
        kit.cyl((0, 0, 0), 0.012, 0.014, 0.045, m, 12)
        kit.cyl((0, 0.02, 0), 0.02, 0.02, 0.01, k, 12)
        for j in range(4):
            a = PI / 2 * j + 0.5
            kit.box((0.026 * math.cos(a), 0, 0.026 * math.sin(a)), (0.045, 0.006, 0.009), m, rot=(0, -math.degrees(a), 0))
        kit.cyl((0.033, -0.022, 0.033), 0.0045, 0.0045, 0.032, m, 8)
        lathe([(0.0, -0.075), (0.008, -0.072), (0.0095, -0.055), (0.006, -0.035), (0.0, -0.034)], "bakelite", (0.033, 0, 0.033), 10)
    # La tige verticale qui guide la tête.
    head = cz + 0.24
    rod_x, rod_z = 0.055, cz + 0.115
    kit.cyl((rod_x, 0.7, rod_z), 0.0058, 0.0058, 0.5, m, 8)
    # Le corps : passe-vue, puis la boîte à lumière coiffée de son dôme.
    kit.box((0, cy + 0.04, head), (0.17, 0.034, 0.17), k, bevel=0.004, segments=1)
    kit.box((0, cy + 0.004, head), (0.17, 0.032, 0.17), k, bevel=0.004, segments=1)
    kit.box((0, cy + 0.0215, head), (0.156, 0.006, 0.156), "hollow")
    kit.box((0, cy + 0.016, head + 0.06), (0.1, 0.007, 0.17), m, bevel=0.002, segments=1)
    kit.box((0, cy + 0.0165, head + 0.105), (0.066, 0.0075, 0.05), "hollow")
    kit.box((0, cy + 0.019, head + 0.146), (0.036, 0.008, 0.006), k)
    for x in (-0.07, 0.07):
        for z in (-0.07, 0.07):
            kit.cyl((x, cy + 0.0585, head + z), 0.0045, 0.0055, 0.004, m, 6)
    kit.box((0.0855, cy + 0.006, head + 0.02), (0.003, 0.013, 0.07), "hollow")
    knurled((0.082, cy + 0.006, head + 0.03), 0.0075, 0.03, m, rot=(0, 0, -90), sides=10)
    body = cy + 0.057
    lathe([(0.0, 0.0), (0.079, 0.0), (0.079, 0.008), (0.071, 0.012), (0.071, 0.046), (0.074, 0.048), (0.074, 0.054), (0.066, 0.058), (0.066, 0.148), (0.071, 0.15), (0.071, 0.16), (0.066, 0.163), (0.0635, 0.185), (0.053, 0.21), (0.034, 0.226), (0.0, 0.231)], k, (0, body, head), 24)
    for row in (0.022, 0.036):
        for j in range(14):
            a = 2 * PI * j / 14
            kit.box((0.0708 * math.sin(a), body + row, head + 0.0708 * math.cos(a)), (0.019, 0.006, 0.003), "hollow", rot=(0, math.degrees(a), 0))
    # Trois nervures qui passent par-dessus le dôme, à l'avant gauche.
    with kit.group((0, body, head), (0, -32, 0)):
        for x in (-0.014, 0.0, 0.014):
            path = [(x, 0.08 + 0.008 * abs(x) / 0.014, 0.068), (x, 0.15, 0.0705), (x, 0.165, 0.0695), (x, 0.187, 0.0655), (x, 0.212, 0.054), (x, 0.228, 0.036), (x, 0.234, 0.0)]
            sweep(path, bar(0.0055, 0.0055), m, (1, 0, 0))
    # La fourche qui tient la boîte à lumière.
    for s in (-1, 1):
        kit.cyl((s * 0.071, body + 0.115, head), 0.0145, 0.0145, 0.014, m, 12, (0, 0, 90))
    sweep([(0.08, body + 0.115, head + 0.012), (0.08, body + 0.115, rod_z - 0.012)], bar(0.007, 0.02), m, (0, 1, 0))
    kit.box((rod_x + 0.01, body + 0.115, rod_z), (0.032, 0.028, 0.024), k, bevel=0.003, segments=1)
    # Le soufflet : des plis carrés qui se resserrent.
    n, y_top, y_low = 9, cy - 0.012, cy - 0.17
    rings = []
    for j in range(2 * n + 1):
        t = j / (2 * n)
        half = (0.077 - 0.024 * t) * (1.0 if j % 2 == 0 else 0.84)
        rings.append((chamfered(2 * half, 2 * half, half * 0.22, 1, 0, head), y_top - (y_top - y_low) * t))
    skin(rings, "bellows")
    yl = y_low - 0.012
    kit.box((0, yl, head), (0.13, 0.024, 0.13), k, bevel=0.004, segments=1)
    kit.box((rod_x - 0.005, yl, rod_z + 0.012), (0.05, 0.02, 0.05), k, bevel=0.003, segments=1)
    knurled((rod_x + 0.05, yl - 0.012, rod_z), 0.0125, 0.024, m, rot=(0, 0, 90))
    kit.cyl((rod_x, yl - 0.012, rod_z), 0.013, 0.013, 0.02, k, 10)
    lathe([(0.0, -0.045), (0.022, -0.045), (0.0255, -0.043), (0.0255, -0.036), (0.0235, -0.034), (0.0235, -0.028), (0.0255, -0.026), (0.0255, -0.013), (0.022, -0.01), (0.022, 0.0), (0.0, 0.0)], "brass", (0, yl - 0.012, head), 18)
    kit.cyl((0, yl - 0.0575, head), 0.0165, 0.0165, 0.002, "hollow", 14)
    kit.tube([(0.03, yl - 0.012, head + 0.02), (0.05, yl - 0.045, head + 0.03)], 0.003, m, smooth=False, bevel_resolution=0)
    kit.cyl((0.052, yl - 0.05, head + 0.031), 0.0055, 0.0055, 0.016, m, 8, (18, 0, 30))


# --- Lampe inactinique -------------------------------------------------------------------------------------------------------------------------------------

def safelight_canvas():
    """Le verre rouge : plus clair là où brûle la lampe, un double filet à angles rentrants, un reflet."""
    c = Canvas(0.2, 0.26, "#3a0709", 2400, -0.1, 0.0)
    glow = np.clip(1.15 - np.hypot((c.x - 0.012) / 0.07, (c.y - 0.105) / 0.11), 0, 1)
    c.cover(glow ** 1.3 * 0.9, "#8f0f12")
    lean = (c.x + 0.07) * 0.8 + (c.y - 0.2)
    c.cover(np.clip(lean / 0.012, 0, 1) * np.clip(1 - (lean - 0.05) / 0.1, 0, 1) * 0.12, "#e0a0a0")
    pink = "#c26a62"

    def outline(inset, n):
        x0, y0, x1, y1 = -0.068 + inset, 0.018 + inset, 0.068 - inset, 0.206 - inset
        return [(x0 + n, y0), (x1 - n, y0), (x1 - n, y0 + n), (x1, y0 + n), (x1, y1 - n), (x1 - n, y1 - n), (x1 - n, y1), (x0 + n, y1), (x0 + n, y1 - n), (x0, y1 - n), (x0, y0 + n), (x0 + n, y0 + n)]
    c.line(outline(0.0055, 0.0115), 0.0016, pink, True)
    c.line(outline(0.0105, 0.0095), 0.0013, pink, True)
    return c


painted("safe_glass", safelight_canvas, "z", "glow_red", edges=0.0, cavity=0.4, weight=2.2)


def light_safelight():
    """Lampe de labo photo : boîte de tôle noire, chapeau à persiennes, verre rouge à filets Art déco."""
    k = "black_iron"
    w, d, h = 0.196, 0.15, 0.225
    kit.box((0, h / 2, 0), (w, h, d), k, bevel=0.004, segments=2)
    zf = d / 2
    # Le couvercle, le chapeau en tronc de pyramide et ses fentes.
    kit.box((0, h + 0.003, 0), (w + 0.006, 0.008, d + 0.006), k, bevel=0.003, segments=1)
    y0, y1 = h + 0.006, h + 0.066

    def outline(t):
        hw, hd = 0.084 - 0.022 * t, 0.062 - 0.02 * t
        return [(-hw, hd), (hw, hd), (hw, -hd), (-hw, -hd)]
    kit.loft([(outline(0.0), y0), (outline(1.0), y1)], k, bevel=0.003)
    slope_z, slope_x = math.degrees(math.atan2(0.02, 0.06)), math.degrees(math.atan2(0.022, 0.06))
    for j in range(3):
        t = 0.2 + 0.25 * j
        y = y0 + (y1 - y0) * t
        hw, hd = 0.084 - 0.022 * t, 0.062 - 0.02 * t
        for s in (-1, 1):
            kit.box((0, y - 0.0045, s * (hd + 0.002)), (2 * hw - 0.026, 0.005, 0.003), "hollow", rot=(-s * slope_z, 0, 0))
            kit.box((0, y + 0.0015, s * (hd + 0.0015)), (2 * hw - 0.024, 0.0022, 0.0085), k, rot=(s * 28, 0, 0))
            kit.box((s * (hw + 0.002), y - 0.0045, 0), (0.003, 0.005, 2 * hd - 0.026), "hollow", rot=(0, 0, s * slope_x))
            kit.box((s * (hw + 0.0015), y + 0.0015, 0), (0.0085, 0.0022, 2 * hd - 0.024), k, rot=(0, 0, -s * 28))
    # La porte : un cadre de tôle autour du verre.
    kit.box((0, h / 2, zf + 0.0015), (0.176, 0.212, 0.005), k, bevel=0.0015, segments=1)
    kit.box((0, h / 2, zf + 0.005), (0.142, 0.194, 0.004), "safe_glass")
    frame(-0.077, 0.014, 0.077, 0.211, zf + 0.003, [(0.0085, 0), (0.0085, 0.0075), (-0.0045, 0.0075), (-0.0055, 0.0035), (-0.0055, 0)], k)
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * 0.0595, h / 2 + sy * 0.0855
            kit.cyl((x, y, zf + 0.0078), 0.0036, 0.0042, 0.0022, "brass_dull", 10, (90, 0, 0))
            kit.box((x, y, zf + 0.0092), (0.0064, 0.0012, 0.0006), "hollow", rot=(0, 0, 35))
    for y in (0.05, 0.17):
        kit.cyl((-0.0895, y, zf + 0.004), 0.0035, 0.0035, 0.036, k, 8)
    kit.box((0.088, 0.108, zf + 0.005), (0.017, 0.02, 0.006), k, bevel=0.002, segments=1)
    lathe([(0.0, 0.0), (0.0045, 0.0), (0.0045, 0.007), (0.0088, 0.009), (0.0095, 0.012), (0.0095, 0.016), (0.008, 0.018), (0.0, 0.0185)], "brass", (0.084, 0.108, zf + 0.0075), 16, rot=(90, 0, 0))
    # L'interrupteur, à droite.
    x = w / 2
    kit.box((x + 0.0012, 0.118, -0.005), (0.003, 0.19, 0.118), k, bevel=0.001, segments=1)
    kit.cyl((x + 0.004, 0.052, 0.014), 0.0098, 0.0098, 0.005, "nickel", 6, (0, 0, 90))
    kit.cyl((x + 0.0085, 0.052, 0.014), 0.0055, 0.0065, 0.007, "nickel", 10, (0, 0, 90))
    lathe([(0.0032, 0.0), (0.0032, 0.012), (0.0048, 0.024), (0.004, 0.028), (0.0, 0.029)], "nickel", (x + 0.01, 0.052, 0.014), 8, rot=(18, 0, -90))
    # Les pattes de fixation.
    for s in (-1, 1):
        kit.box((s * (w / 2 + 0.013), 0.0025, 0), (0.032, 0.005, d - 0.012), k, bevel=0.0015, segments=1)
        for z in (-0.045, 0.045):
            kit.cyl((s * (w / 2 + 0.018), 0.0052, z), 0.0045, 0.0045, 0.001, "hollow", 8)
    # Le cordon et sa fiche.
    path = spline([(0.06, 0.02, -d / 2), (0.085, 0.016, -d / 2 - 0.022), (0.128, 0.0045, -d / 2 - 0.018), (0.15, 0.0045, -0.03), (0.146, 0.0045, 0.02), (0.138, 0.007, 0.045)], 5)
    kit.tube(path, 0.0036, "cord_black", smooth=False, bevel_resolution=1)
    with kit.group((0.135, 0.009, 0.062), (0, 12, 0)):
        kit.loft([(rounded(0.012, 0.03, 0.003, 1), 0.0 - 0.007), (rounded(0.02, 0.026, 0.004, 1), 0.0), (rounded(0.012, 0.03, 0.003, 1), 0.007)], "bakelite")
        for s in (-1, 1):
            kit.box((s * 0.005, 0, 0.021), (0.0014, 0.0055, 0.014), "brass")


# --- Baie de matériel ----------------------------------------------------------------------------------------------------------------------------------------------------

RACK_W, RACK_Y0, RACK_Y1 = 0.48, 0.17, 1.63
# Les huit panneaux, de haut en bas : (bas, haut).
RACK_PANELS = [(1.435, 1.625), (1.245, 1.43), (1.075, 1.24), (0.9, 1.07), (0.755, 0.895), (0.6, 0.75), (0.39, 0.595), (0.18, 0.385)]


def rack_canvas():
    """Les panneaux noirs : joints, graduations autour des boutons, petites inscriptions."""
    c = Canvas(RACK_W, 1.5, "#37383c", 1300, -RACK_W / 2, 0.15)
    rng = np.random.default_rng(8)
    c.shade(1 + 0.025 * rng.standard_normal(c.x.shape).astype(np.float32).clip(-2, 2))
    for a, b in RACK_PANELS:
        c.line([(-0.24, a - 0.0025), (0.24, a - 0.0025)], 0.004, "#121214")
        c.line([(-0.24, b - 0.001), (0.24, b - 0.001)], 0.0016, "#55575c")
    paint = "#9a9b98"

    def dial(x, y, r, count=11):
        for j in range(count):
            a = math.radians(225 - 270 * j / (count - 1))
            c.line([(x + r * math.cos(a), y + r * math.sin(a)), (x + (r + 0.006) * math.cos(a), y + (r + 0.006) * math.sin(a))], 0.0012, paint)

    def words(x, y, width):
        at = x - width / 2
        while at < x + width / 2:
            step = rng.uniform(0.003, 0.009)
            c.line([(at, y), (min(at + step, x + width / 2), y)], 0.0022, "#7c7d7b")
            at += step + 0.0022
    for x in RACK_DIALS:
        dial(x, 1.15, 0.028, 13)
        words(x, 1.193, 0.036)
    for x, y in RACK_SMALL:
        dial(x, y, 0.0165, 9)
        words(x, y + 0.029, 0.026)
    for x in (-0.165, -0.085, 0.0, 0.085, 0.165):
        words(x, 1.03, 0.045)
        words(x, 0.94, 0.03)
    for x, y in ((-0.085, 0.825), (0.085, 0.825), (0.165, 0.825)):
        dial(x, y, 0.026, 13)
    return c


RACK_DIALS = (-0.165, -0.0825, 0.0, 0.0825, 0.165)
RACK_SMALL = [(-0.035, 1.548), (0.03, 1.548), (-0.056, 1.478), (0.0, 1.478), (0.054, 1.478), (-0.166, 1.287), (0.166, 1.287), (-0.042, 0.437), (0.042, 0.437), (-0.042, 0.235), (0.048, 0.235)]


def meter_canvas():
    """Le cadran d'un vumètre (repère local : un disque de rayon 1 déroulé en uv)."""
    c = Canvas(1.0, 1.0, "#efe6cc", 256, -0.5, -0.5)
    for j in range(15):
        a = math.radians(145 - 110 * j / 14)
        r0 = 0.3 if j % 2 else 0.27
        c.line([(r0 * math.cos(a), -0.12 + r0 * 1.25 * math.sin(a)), (0.36 * math.cos(a), -0.12 + 0.36 * 1.25 * math.sin(a))], 0.012, "#3a3028" if j < 10 else "#b0302a")
    arc = [(0.36 * math.cos(math.radians(a)), -0.12 + 0.36 * 1.25 * math.sin(math.radians(a))) for a in range(145, 34, -5)]
    c.line(arc[:16], 0.012, "#3a3028")
    c.line(arc[15:], 0.022, "#b0302a")
    c.line([(0.02, -0.2), (-0.2, 0.2)], 0.014, "#2a2320")
    c.poly([(-0.5, -0.5), (0.5, -0.5), (0.5, -0.24), (-0.5, -0.24)], "#2b2a2b")
    c.line([(-0.09, -0.16), (0.09, -0.16)], 0.02, "#8a7d68")
    return c


painted("rack_panel", rack_canvas, "z", "satin", edges=0.0, cavity=0.9, weight=1.7)
painted("meter_face", meter_canvas, "uv", "satin", edges=0.0, cavity=0.4, weight=2.6)
plain("valve_fire", "#ffb060", "glow_amber", variation=0.05, edges=0.0, cavity=0.0)
plain("valve_core", "#c9702c", "glow_amber", variation=0.15, edges=0.0, cavity=0.2)


def meter(x, y, z, r):
    n = 14
    circle = [(math.cos(2 * PI * j / n), math.sin(2 * PI * j / n)) for j in range(n)]
    rows = [[(x + r * q * a, y + r * q * b, z + 0.004) for a, b in circle] for q in (1.0, 0.001)]
    uvs = [[(0.5 * q * math.cos(2 * PI * j / n), 0.5 * q * math.sin(2 * PI * j / n)) for j in range(n + 1)] for q in (1.0, 0.001)]
    grid_surface(rows, "meter_face", uvs, closed=True)
    lathe([(r * 0.95, 0.002), (r * 0.98, 0.013), (r * 1.12, 0.015), (r * 1.24, 0.01), (r * 1.26, 0.0)][::-1], "bakelite", (x, y, z), n, rot=(90, 0, 0))
    for sx in (-1, 1) if r > 0.03 else ():
        for sy in (-1, 1):
            screw(x + sx * r * 1.02, y + sy * r * 1.02, z + 0.002, 0.0032)


def knob(x, y, z, r, pointer=0.0, skirt=True):
    if skirt:
        lathe([(0.0, 0.0), (r * 1.35, 0.0), (r * 1.3, 0.004), (r, 0.006), (r * 0.94, 0.02), (r * 0.82, 0.023), (0.0, 0.0235)], "bakelite", (x, y, z), 12, rot=(90, 0, 0))
    else:
        lathe([(0.0, 0.0), (r, 0.0), (r * 0.92, 0.015), (r * 0.8, 0.018), (0.0, 0.0185)], "bakelite", (x, y, z), 8, rot=(90, 0, 0))
    kit.box((x + r * 0.5 * math.sin(pointer), y + r * 0.5 * math.cos(pointer), z + (0.024 if skirt else 0.019)), (0.0018, r * 0.75, 0.001), "card_label", rot=(0, 0, -math.degrees(pointer)))


def bar_knob(x, y, z, turn=0.0):
    """Un bouton en flèche."""
    kit.cyl((x, y, z + 0.004), 0.0135, 0.0145, 0.008, "bakelite", 12, (90, 0, 0))
    kit.extrude([(-0.005, -0.018), (0.005, -0.018), (0.0065, 0.004), (0.0, 0.02), (-0.0065, 0.004)], 0.006, 0.019, "z", "bakelite", center=(x, y, z), rot=(0, 0, turn))


def grille(x, y, w, h, z):
    """Une grille Art déco : un fond noir, des barreaux et des losanges."""
    kit.box((x, y, z + 0.001), (w, h, 0.002), "hollow")
    frame(x - w / 2, y - h / 2, x + w / 2, y + h / 2, z, bar(0.004, 0.006), "rack_black")
    for q in (-0.3, -0.12, 0.12, 0.3):
        kit.box((x + q * w, y, z + 0.0025), (0.003, h, 0.003), "rack_black")
    for q in (-0.25, 0.0, 0.25):
        sweep([(x - w * 0.36, y + q * h, z + 0.003), (x, y + q * h + w * 0.42, z + 0.003), (x + w * 0.36, y + q * h, z + 0.003), (x, y + q * h - w * 0.42, z + 0.003)], bar(0.003, 0.0035), "rack_black", (0, 0, 1), closed=True)


def louvres(x, y, face):
    """Deux colonnes de persiennes sur un côté de la baie."""
    for e in (-1, 1):
        for j in range(4):
            with kit.group((x, y + (j - 1.5) * 0.024, e * 0.045)):
                kit.box((face * 0.002, 0.002, 0), (0.008, 0.007, 0.07), "rack_black", rot=(0, 0, face * -24))
                kit.box((face * 0.0012, -0.0055, 0), (0.002, 0.005, 0.066), "hollow")


def equipment_rack():
    """Baie de radiodiffusion : vumètres, lampes qui rougeoient derrière leur grille, boutons, transformateurs."""
    m = "rack_black"
    w, d = 0.6, 0.5
    cut = 0.032

    def outline(grow):
        return chamfered(w + 2 * grow, d + 2 * grow, cut + grow * 0.4, 1)
    # Le socle et le couronnement à gradins.
    kit.loft([(outline(0.016), 0.0), (outline(0.016), 0.088), (outline(0.012), 0.092)], m)
    kit.loft([(outline(0.004), 0.09), (outline(0.004), 0.13)], m)
    kit.loft([(outline(0.002), 1.665), (outline(0.002), 1.69), (outline(0.017), 1.694), (outline(0.017), 1.745), (outline(0.013), 1.749)], m)
    kit.loft([(outline(-0.004), 1.748), (outline(-0.004), 1.768)], m)
    kit.loft([(outline(-0.026), 1.767), (outline(-0.026), 1.785)], m)
    # Les montants d'angle et les côtés.
    y0, y1 = 0.12, 1.68
    zf = d / 2 - 0.02
    kit.box((0, (y0 + y1) / 2, -d / 2 + 0.012), (w - 0.06, y1 - y0, 0.02), m)
    for s in (-1, 1):
        kit.box((s * (w / 2 - 0.02), (y0 + y1) / 2, -0.005), (0.014, y1 - y0, d - 0.05), m)
        for e in (-1, 1):
            points = [(s * w / 2, e * (d / 2 - cut)), (s * (w / 2 - cut), e * d / 2), (s * (w / 2 - 0.056), e * d / 2), (s * (w / 2 - 0.056), e * (d / 2 - 0.02)), (s * (w / 2 - 0.014), e * (d / 2 - 0.05)), (s * w / 2, e * (d / 2 - 0.05))]
            kit.extrude(points, y0, y1, "y", m)
            for a, b, grow in ((1.59, 1.67, 0.005), (1.565, 1.592, 0.003), (0.13, 0.2, 0.005), (0.198, 0.225, 0.003)):
                kit.extrude([(px + s * grow, pz + e * grow) for px, pz in points[:3]] + [(s * (w / 2 - 0.05), e * (d / 2 - 0.045))], a, b, "y", m)
        for yy in (1.46, 0.95, 0.34):
            louvres(s * (w / 2 - 0.013), yy, s)
        for yy in (0.25, 0.62, 1.2, 1.6):
            for e in (-1, 1):
                kit.cyl((s * (w / 2 - 0.0125), yy, e * 0.18), 0.0035, 0.0045, 0.003, m, 6, (0, 0, 90))
    # Les traverses, au-dessus et au-dessous des panneaux.
    for a, b in ((1.624, 1.68), (0.12, 0.181)):
        kit.box((0, (a + b) / 2, zf), (0.49, b - a, 0.014), m)
    # Les panneaux : tous sauf la baie ouverte des transformateurs.
    for k, (a, b) in enumerate(RACK_PANELS):
        if k == 5:
            continue
        if k == 1:
            # Une fenêtre au milieu, pour les lampes.
            kit.box((0, b - 0.0125, zf), (0.24, 0.025, 0.012), "rack_panel")
            kit.box((0, a + 0.0125, zf), (0.24, 0.025, 0.012), "rack_panel")
            for s in (-1, 1):
                kit.box((s * 0.177, (a + b) / 2, zf), (0.118, b - a, 0.012), "rack_panel")
        else:
            kit.box((0, (a + b) / 2, zf), (0.476, b - a - 0.002, 0.012), "rack_panel")
        for sx in (-1, 1):
            for yy in (a + 0.022, b - 0.022):
                screw(sx * 0.225, yy, zf + 0.007, 0.0055, "steel")
    z = zf + 0.006
    for yy in (1.6, 1.215, 1.045, 0.873, 0.572, 0.362):
        kit.box((0, yy, z + 0.0015), (0.05, 0.015, 0.003), "card_label")
        frame(-0.027, yy - 0.0095, 0.027, yy + 0.0095, z, bar(0.0035, 0.007), "bakelite")
    # Premier panneau : deux vumètres et cinq boutons.
    for s in (-1, 1):
        meter(s * 0.135, 1.533, z, 0.041)
        meter(s * 0.166, 1.36, z, 0.026)
    for x, y in RACK_SMALL[:7]:
        knob(x, y, z, 0.0115, 0.6 * math.sin(x * 60), False)
    # Les lampes et leur grille.
    for x in (-0.068, 0.0, 0.068):
        lathe([(0.0, 0.0), (0.021, 0.0), (0.021, 0.02), (0.0, 0.022)], "bakelite", (x, 1.262, zf - 0.05), 10)
        lathe([(0.012, 0.022), (0.02, 0.034), (0.023, 0.06), (0.021, 0.092), (0.011, 0.11), (0.0, 0.114)], "valve_glass", (x, 1.262, zf - 0.05), 12)
        kit.box((x, 1.325, zf - 0.05), (0.018, 0.05, 0.012), "valve_core")
        kit.box((x, 1.3, zf - 0.05), (0.024, 0.006, 0.018), "valve_fire")
        kit.cyl((x, 1.35, zf - 0.05), 0.003, 0.003, 0.03, "valve_fire", 6)
    kit.box((0, 1.337, zf - 0.09), (0.26, 0.17, 0.004), "hollow")
    frame(-0.112, 1.272, 0.112, 1.405, z, bar(0.0055, 0.007), m)
    for x in (-0.095, -0.078, -0.034, 0.034, 0.078, 0.095):
        kit.box((x, 1.3385, z), (0.0032, 0.132, 0.004), m)
    for y in (1.3, 1.378):
        for s in (-1, 1):
            kit.box((s * 0.073, y, z), (0.076, 0.0032, 0.004), m)
    sweep([(-0.034, 1.378, z), (0.0, 1.402, z), (0.034, 1.378, z)], bar(0.0032, 0.004), m, (0, 0, 1))
    sweep([(-0.034, 1.3, z), (0.0, 1.276, z), (0.034, 1.3, z)], bar(0.0032, 0.004), m, (0, 0, 1))
    # Les cinq gros boutons, les interrupteurs, les prises.
    for j, x in enumerate(RACK_DIALS):
        knob(x, 1.15, z, 0.0185, -1.6 + 0.7 * j)
    for x in (-0.165, 0.0):
        for s in (-1, 1):
            kit.box((x + s * 0.016, 0.995, z + 0.008), (0.009, 0.032, 0.016), "bakelite", bevel=0.002, segments=1)
        kit.box((x, 1.006, z + 0.018), (0.052, 0.01, 0.008), "bakelite", bevel=0.002, segments=1)
    for x, turn in ((-0.085, 0), (0.085, 12), (0.165, -15)):
        bar_knob(x, 0.992, z, turn)
    jacks = [(-0.183, 0.932), (-0.147, 0.932), (-0.085, 0.932), (0.085, 0.932), (0.147, 0.932), (0.183, 0.932), (-0.183, 0.852), (-0.147, 0.852), (-0.183, 0.8), (-0.147, 0.8), (0.0, 0.235)]
    for x, y in jacks:
        kit.ring((x, y, z + 0.002), 0.0058, 0.0025, "steel", 10, (90, 0, 0), section=4)
        kit.cyl((x, y, z + 0.0015), 0.0045, 0.0045, 0.002, "hollow", 8, (90, 0, 0))
    knob(-0.085, 0.825, z, 0.0175, -0.8)
    bar_knob(0.0, 0.825, z, 0)
    knob(0.085, 0.825, z, 0.0175, 0.3)
    knob(0.165, 0.825, z, 0.02, 0.9)
    # La baie ouverte : trois transformateurs.
    kit.box((0, 0.604, zf - 0.1), (0.476, 0.012, 0.2), m)
    kit.box((0, 0.675, zf - 0.2), (0.476, 0.16, 0.006), "hollow")
    for s in (-1, 1):
        for j in range(5):
            kit.box((s * 0.228, 0.625 + 0.024 * j, zf), (0.02, 0.012, 0.008), m)
    for x, wide, high, deep, plates in ((-0.115, 0.075, 0.115, 0.09, 6), (0.035, 0.05, 0.085, 0.06, 0), (0.15, 0.12, 0.07, 0.09, 5)):
        kit.box((x, 0.61 + high / 2, zf - 0.07), (wide, high, deep), "bakelite", bevel=0.004, segments=1)
        if plates:
            kit.box((x, 0.61 + high * 0.55, zf - 0.07), (wide + 0.028, high * 0.72, deep * 0.7), "black_iron", bevel=0.006, segments=1)
            for j in range(plates):
                kit.box((x + (j - (plates - 1) / 2) * wide / plates, 0.61 + high / 2, zf - 0.024), (0.0035, high * 0.94, 0.006), "black_iron")
        else:
            for e in (-1, 1):
                kit.cyl((x + e * 0.015, 0.61 + high + 0.005, zf - 0.07), 0.004, 0.005, 0.012, "steel", 6)
    kit.box((0.15, 0.692, zf - 0.07), (0.07, 0.024, 0.06), "bakelite", bevel=0.004, segments=1)
    # Les deux panneaux du bas : poignées, grilles, boutons.
    for a, b in RACK_PANELS[6:]:
        y = (a + b) / 2
        for s in (-1, 1):
            grille(s * 0.118, y, 0.078, 0.132, z)
            x = s * 0.19
            sweep(spline([(x, y - 0.066, z), (x, y - 0.062, z + 0.024), (x, y - 0.045, z + 0.034), (x, y + 0.045, z + 0.034), (x, y + 0.062, z + 0.024), (x, y + 0.066, z)], 2), [(0.0055 * math.cos(PI * j / 3), 0.0055 * math.sin(PI * j / 3)) for j in range(6)], m, (1, 0, 0))
    for x, y in RACK_SMALL[7:9]:
        knob(x, y, z, 0.0125, 0.5)
    knob(-0.042, 0.235, z, 0.0125, -0.4)
    bar_knob(0.048, 0.235, z, 10)
    kit.box((0, 0.312, z + 0.002), (0.082, 0.03, 0.005), m, bevel=0.0015, segments=1)
    kit.box((0, 0.312, z + 0.0055), (0.05, 0.007, 0.002), "hollow")


# --- Microphone ------------------------------------------------------------------------------------------------------------------------------------------------------------------

def microphone_1930():
    """Microphone de scène : capsule chromée à fentes, fourche, câble enroulé, pied à gradins."""
    m = "mic_chrome"
    # Le pied : dix pans à gradins sur un disque.
    lathe([(0.0, 0.0), (0.168, 0.0), (0.17, 0.004), (0.17, 0.02), (0.166, 0.024), (0.15, 0.025)], "mic_foot", sides=40)
    for r, y0, y1, sides in ((0.15, 0.024, 0.04, 10), (0.124, 0.039, 0.054, 10)):
        kit.cyl((0, (y0 + y1) / 2, 0), r - 0.003, r, y1 - y0, "mic_foot", sides, (0, 18, 0), bevel=0.0015)
    lathe([(0.105, 0.052), (0.105, 0.063), (0.101, 0.066), (0.084, 0.067), (0.084, 0.076), (0.08, 0.079), (0.062, 0.08), (0.054, 0.084), (0.045, 0.094), (0.032, 0.116), (0.0255, 0.134), (0.024, 0.144), (0.0275, 0.147), (0.0275, 0.156), (0.022, 0.159), (0.0, 0.16)], "mic_foot", sides=28)
    # Le mât et ses bagues.
    lathe([(0.0165, 0.155), (0.0165, 0.69), (0.024, 0.692), (0.025, 0.696), (0.025, 0.71), (0.0225, 0.713), (0.025, 0.716), (0.025, 0.73), (0.0225, 0.733), (0.024, 0.737), (0.024, 0.742), (0.013, 0.744), (0.013, 1.03),
           (0.02, 1.032), (0.0215, 1.036), (0.0215, 1.044), (0.0195, 1.047), (0.0225, 1.05), (0.0225, 1.09), (0.0195, 1.094), (0.0195, 1.104), (0.0235, 1.107), (0.0235, 1.146), (0.021, 1.149), (0.0, 1.15)], m, sides=18)
    kit.cyl((0.027, 1.07, 0.0), 0.007, 0.008, 0.014, m, 10, (0, 0, 90))
    knurled((0.052, 1.07, 0.0), 0.0135, 0.018, m, rot=(0, 0, 90), sides=12)
    # La tête, un peu plus grande que nature, comme sur l'image.
    with kit.group((0, 1.146, 0), (0, 0, 0), 1.3):
        with kit.group((0, 0.205, 0.012), (-11, 0, 0)):
            microphone_head(m)
        # La fourche.
        n = 9
        path = [(-0.098, 0.205, 0.0), (-0.098, 0.12, 0.0)] + [(-0.098 * math.cos(a), 0.12 - 0.118 * math.sin(a), 0.0) for a in np.linspace(0, PI, 2 * n + 1)[1:-1]] + [(0.098, 0.12, 0.0), (0.098, 0.205, 0.0)]
        sweep(path, bar(0.0065, 0.026), m, (0, 0, 1))
        for s in (-1, 1):
            kit.cyl((s * 0.098, 0.207, 0), 0.0155, 0.0155, 0.0085, m, 14, (0, 0, 90))
            kit.cyl((s * 0.088, 0.207, 0), 0.007, 0.007, 0.022, m, 8, (0, 0, 90))
            knurled((s * 0.103 + (0.018 if s > 0 else 0.0), 0.207, 0), 0.0165, 0.018, m, rot=(0, 0, 90), sides=14)
    # Le câble, enroulé autour du mât.
    path = [(0.034, 1.25, -0.012), (0.046, 1.215, -0.028), (0.052, 1.12, -0.034), (0.04, 1.02, -0.012), (0.018, 0.96, 0.018), (-0.012, 0.9, 0.024), (-0.03, 0.82, 0.008), (-0.024, 0.74, -0.024), (0.012, 0.67, -0.034), (0.034, 0.6, -0.018), (0.034, 0.52, 0.01), (0.01, 0.44, 0.028), (-0.022, 0.36, 0.022), (-0.034, 0.29, -0.002), (-0.018, 0.23, -0.028), (0.014, 0.185, -0.036), (0.04, 0.145, -0.03), (0.044, 0.112, -0.028)]
    kit.tube(spline(path, 3), 0.0055, "cord_black", smooth=False, bevel_resolution=1)


def microphone_head(m):
    """La capsule : une pilule aplatie. Une toile grise dessous, des barreaux de chrome dessus."""
    rx, rz, half = 0.074, 0.058, 0.118
    n = 28

    def ring_at(t, grow=0.0):
        """Le contour à la hauteur t (-1 à 1)."""
        y = t * half
        straight = 0.052
        over = max(abs(y) - straight, 0.0) / (half - straight)
        k = math.sqrt(max(1 - over ** 2.4, 0.0))
        points = []
        for j in range(n):
            a = 2 * PI * j / n
            c, s = math.cos(a), math.sin(a)
            q = 1.0 / (abs(c) ** 2.6 + abs(s) ** 2.6) ** (1 / 2.6)
            points.append(((rx * k + grow) * c * q, (rz * k + grow) * s * q))
        return points, y

    def band(t0, t1, start, stop, steps=2):
        """Un morceau de coque entre deux hauteurs et deux angles (en pas de n)."""
        rows_out, rows_in = [], []
        for i in range(steps + 1):
            t = t1 + (t0 - t1) * i / steps
            points, y = ring_at(t, 0.0)
            inner, _ = ring_at(t, -0.005)
            pick = [j % n for j in range(start, stop + 1)]
            rows_out.append([(points[j][0], y, points[j][1]) for j in pick])
            rows_in.append([(inner[j][0], y, inner[j][1]) for j in pick])
        grid_surface(rows_out, m)
        # Les tranches, en haut et en bas.
        grid_surface([rows_in[0], rows_out[0]], m)
        grid_surface([rows_out[-1], rows_in[-1]], m)
        for side, flip in ((0, 1), (-1, -1)):
            strip = [[r[side] for r in rows_in], [r[side] for r in rows_out]]
            grid_surface(strip[::flip], m)
    # La toile.
    skin([ring_at(t, -0.0045) for t in (0.93, 0.8, 0.62, 0.3, 0.0, -0.3, -0.62, -0.8, -0.93)], "mesh_grey", cap_top=True, cap_bottom=True)
    # Les flancs pleins (autour de l'axe de la fourche), de haut en bas.
    quarter = n // 4
    for center in (0, n // 2):
        band(-0.6, 0.6, center - 2, center + 2, 4)
    # Les barreaux horizontaux, devant et derrière.
    count = 9
    for front in (quarter, 3 * quarter):
        for k in range(count):
            t = -0.6 + 1.2 * (k + 0.5) / count
            band(t - 0.036, t + 0.036, front - quarter + 2, front + quarter - 2, 1)
    # Les coiffes : un anneau, des côtes, une calotte.
    for s in (-1, 1):
        def cap(a, b, start, stop, steps):
            band(min(s * a, s * b), max(s * a, s * b), start, stop, steps)
        cap(0.56, 0.66, 0, n, 1)
        for j in range(0, n, 2):
            cap(0.65, 0.93, j, j + 1, 4)
        rows = [ring_at(s * t) for t in ((0.92, 0.97, 0.995) if s > 0 else (0.995, 0.97, 0.92))]
        rows = rows[::-1] if s > 0 else rows
        skin(rows, m, cap_top=s > 0, cap_bottom=s < 0)
    # La barrette verticale et son médaillon, devant.
    zf = rz + 0.001
    kit.box((0, 0.0, zf), (0.009, 0.15, 0.006), m, bevel=0.0015, segments=1)
    lathe([(0.0, 0.0), (0.0145, 0.0), (0.0145, 0.004), (0.0125, 0.006), (0.0, 0.006)], m, (0, 0.004, zf + 0.001), 16, rot=(90, 0, 0))
    lathe([(0.0, 0.0), (0.0105, 0.0), (0.0, 0.001)], "ivory", (0, 0.004, zf + 0.0072), 14, rot=(90, 0, 0))
    kit.cyl((0.028, -half - 0.004, -0.02), 0.0075, 0.009, 0.02, m, 10)


# Les matières qui ont besoin d'une fonction définie plus haut.
def _late_materials():
    from decor_kit import define
    define("potato", "matte", potato_color, edges=0.0, cavity=0.95)
    plain("potato_dark", "#66492a", "matte", variation=0.1, edges=0.0)
    plain("carrot_line", "#b85a18", "satin", variation=0.05, edges=0.0)


_late_materials()

# id : (fonction, direction de la caméra de l'aperçu : la vue de l'image de référence, taille de la texture)
MODELS = {
    "bell_board": (bell_board, (-0.42, 0.18, 1.0), 1024),
    "dresser_kitchen": (dresser_kitchen, (-0.5, 0.12, 1.0), 2048),
    "copper_pans": (copper_pans, (-0.45, 0.05, 1.0), 1024),
    "kitchen_table": (kitchen_table, (-0.55, 0.55, 1.0), 1024),
    "sink_stone": (sink_stone, (-0.75, 0.75, 1.0), 1024),
    "icebox": (icebox, (-0.5, 0.22, 1.0), 2048),
    "shelves_pantry": (shelves_pantry, (-0.45, 0.12, 1.0), 2048),
    "crate_vegetables": (crate_vegetables, (-0.65, 0.65, 1.0), 1024),
    "wine_barrel": (wine_barrel, (-0.95, 0.5, 0.95), 1024),
    "photo_enlarger": (photo_enlarger, (0.75, 0.45, 0.8), 1024),
    "light_safelight": (light_safelight, (0.45, 0.35, 1.0), 1024),
    "equipment_rack": (equipment_rack, (0.5, 0.15, 1.0), 2048),
    "microphone_1930": (microphone_1930, (0.35, 0.18, 1.0), 1024),
}


if __name__ == "__main__":
    run(MODELS)
