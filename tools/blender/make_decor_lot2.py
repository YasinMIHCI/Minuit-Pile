"""Modélise les objets du lot 2 (hall, salon, salle de bal, salle à manger) d'après leurs images.

Quinze modèles : meubles, vaisselle, architecture. Les deux bustes et le bronze sont sculptés par
tools/blender/make_sculptures.py. Chaque modèle brut est écrit dans sources/models/<id>/<id>.glb ;
il passe ensuite par clean_asset.py (docs/pipeline_assets.md).

Lancement (Git Bash) :
  "/c/Program Files/Blender Foundation/Blender 5.0/blender.exe" -b --factory-startup \\
    --python tools/blender/make_decor_lot2.py -- [--only candelabra,hall_bench] [--preview <dossier>] [--fast]
"""

import math
import os
import sys

import bmesh
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import make_props as kit  # noqa: E402
from decor_kit import (Canvas, bar, cloth, define, glass, grid_surface, lathe, marble, metal, outline_at,  # noqa: E402, F401
                       painted, perimeter, plain, rail, run, spline, sweep, wood, wrap)

PI = math.pi

# --- Matières ------------------------------------------------------------------------------------

metal("silver", "#bcbec0", contrast=1.25)
metal("silver_dull", "#a4a4a1", contrast=1.15)
metal("chrome", "#bfc3c8", contrast=1.35)
metal("gold", "#c59d4f", contrast=0.6, cavity=0.75)
metal("gold_soft", "#c0a061", contrast=0.45, cavity=0.75)
metal("gold_pale", "#cbb688", contrast=0.35)
metal("brass", "#ba9049", contrast=0.6)
plain("black_glass", "#17181b", "gloss", variation=0.03, edges=0.15)
plain("black_lacquer", "#1c1c1f", "gloss", variation=0.05, edges=0.25)
plain("black_plinth", "#201f20", "satin", variation=0.05, edges=0.25)
plain("rubber", "#222224", "matte", edges=0.2)
plain("porcelain", "#f0ede6", "gloss", variation=0.015, edges=0.0, cavity=0.7)
plain("tea", "#4a2413", "gloss", variation=0.02, edges=0.0, cavity=0.3)
plain("wax", "#f1ece0", "matte", variation=0.02, edges=0.15, cavity=0.7)
plain("wick", "#2a2624", "matte")
plain("ivory", "#e9dfc8", "satin", variation=0.02, edges=0.2)
plain("champagne", "#ecd28c", "gloss", variation=0.03, edges=0.0, cavity=0.2)
plain("stucco", "#e9e2d2", "matte", variation=0.02, edges=0.3, cavity=0.85)
plain("velvet_red", "#a01f2c", "matte", variation=0.12, edges=0.25)
plain("velvet_green", "#1f4d39", "matte", variation=0.12, edges=0.3, cavity=1.35, reach=0.045)
plain("cloth_top", "#f3f1ea", "matte", variation=0.012, edges=0.0, cavity=0.55)
plain("napkin", "#f1ede4", "matte", variation=0.015, edges=0.2, cavity=1.0)
plain("paper", "#f0ebdf", "matte", variation=0.01, edges=0.0)
plain("filter", "#c98d4d", "matte", variation=0.04)
plain("ash", "#6b6662", "matte")
plain("bottle", "#1d2a1c", "gloss", variation=0.05, edges=0.0)
plain("foil", "#c9a24e", "satin", variation=0.14, edges=0.3)
plain("ice", "#d5e2e8", "gloss", variation=0.08, edges=0.5)
plain("felt", "#1f6b43", "matte", variation=0.07, edges=0.0, cavity=0.9)
wood("walnut_x", "#38201a", "#54332a", "x", edges=0.18)
wood("walnut_y", "#38201a", "#54332a", "y", edges=0.18)
wood("walnut_z", "#38201a", "#54332a", "z", edges=0.18)
wood("walnut_red_x", "#55321f", "#7d4c34", "x", edges=0.2)
wood("walnut_red_y", "#55321f", "#7d4c34", "y", edges=0.2)
wood("macassar_x", "#2a1a16", "#3f2923", "x")
wood("cane_dark", "#241513", "#3b2320", "y")
wood("cane_handle", "#5b2f1d", "#8a4e31", "y")
wood("ashtray_wood", "#4c3322", "#77543a", "x")
plain("umbrella_navy", "#262a3a", "matte", variation=0.1)
plain("umbrella_wine", "#5b1c2a", "matte", variation=0.1)
plain("umbrella_green", "#1f3a2e", "matte", variation=0.05)
marble("horn", "#6b5a3f", "#2b241c", "#a48b5f", scale=8.0, bold=0.5)
marble("marble_green", "#3d7259", "#2a5743", "#d5ddcf", scale=1.0, bold=0.95)
glass("crystal", "#cfe3ea", 0.34)
glass("crystal_rim", "#b4ccd6", 0.55)
glass("pane", "#b9c9cc", 0.12)
glass("amber", "#c79a45", 0.55)


# --- Petites pièces partagées -----------------------------------------------------------------------

DETAIL = [1.0]                           # la vaisselle derrière une vitre a moins de facettes


def around(sides):
    return max(int(sides * DETAIL[0]), 6)


def cup(x, y, z, turn=0.0, body="porcelain", saucer="porcelain", tea=True, size=1.0, rim=None):
    """Une tasse sur sa soucoupe, l'anse vers +x (avant rotation)."""
    with kit.group((x, y, z), (0, turn, 0), size):
        if saucer:
            lathe([(0.0, 0.004), (0.03, 0.003), (0.062, 0.012), (0.063, 0.015), (0.03, 0.007), (0.0, 0.007)], saucer, sides=around(18))
            if rim:
                kit.ring((0, 0.0148, 0), 0.0605, 0.0014, rim, around(18), section=3)
        cup_only(0.006 if saucer else 0.0, body, tea, rim)


def cup_only(y, body, tea=True, rim=None):
    lathe([(0.0, y), (0.019, y), (0.021, y + 0.006), (0.034, y + 0.022), (0.04, y + 0.05), (0.038, y + 0.05), (0.034, y + 0.036), (0.0, y + 0.034)],
          body, sides=around(16))
    if tea:
        lathe([(0.0, y + 0.0425), (0.0372, y + 0.0425)], "tea", sides=around(16))
    if rim:
        kit.ring((0, y + 0.05, 0), 0.039, 0.0013, rim, around(16), section=3)
    handle = [(0.036, y + 0.043, 0), (0.055, y + 0.046, 0), (0.06, y + 0.032, 0), (0.048, y + 0.018, 0), (0.034, y + 0.02, 0)]
    kit.tube(handle, 0.0032, body, resolution=2, bevel_resolution=0)


def coupe(x, y, z, scale=1.0, drink=True, sides=12):
    """Une coupe à champagne en verre."""
    with kit.group((x, y, z), (0, 0, 0), scale):
        lathe([(0.032, 0.0), (0.031, 0.003), (0.0045, 0.012), (0.0035, 0.075), (0.006, 0.084)], "crystal_rim", sides=6)
        lathe([(0.006, 0.084), (0.03, 0.092), (0.045, 0.11), (0.048, 0.132)], "crystal", sides=sides)
        kit.ring((0, 0.132, 0), 0.0478, 0.0013, "crystal_rim", sides, section=3)
        if drink:
            lathe([(0.008, 0.0865), (0.029, 0.0935), (0.0445, 0.117), (0.0, 0.118)], "champagne", sides=sides)


def goblet(x, z, height, bowl, sides=8, wide=False):
    """Un verre à pied taillé à huit pans."""
    with kit.group((x, 0, z), (0, 22.5, 0)):
        r, h = bowl, height
        lathe([(0.0, 0.0), (r * 0.86, 0.0), (r * 0.86, 0.004), (r * 0.3, 0.014), (0.007, 0.02), (0.0055, h * 0.28), (0.0085, h * 0.4), (0.0, h * 0.4)],
              "crystal_rim", sides=sides)
        if wide:
            profile = [(0.008, h * 0.4), (r * 0.62, h * 0.55), (r * 0.95, h * 0.78), (r, h)]
        else:
            profile = [(0.008, h * 0.4), (r * 0.66, h * 0.5), (r * 0.88, h * 0.68), (r, h)]
        lathe(profile, "crystal", sides=sides)
        kit.ring((0, h, 0), r, 0.0016, "crystal_rim", sides, section=4)


def cigarette(start, end, radius=0.004):
    """Une cigarette allumée : filtre, papier, cendre."""
    a, b = np.array(start, float), np.array(end, float)
    for t0, t1, material in ((0.0, 0.16, "ash"), (0.16, 0.68, "paper"), (0.68, 1.0, "filter")):
        kit.tube([tuple(a + (b - a) * t0), tuple(a + (b - a) * t1)], radius, material, smooth=False, bevel_resolution=1)


def pot(x, y, z, height, radius, material, sides=20, turn=0.0, faceted=False, lid=True, spout="long", handle=1.0):
    """Une théière, une cafetière, un sucrier ou un crémier : le bec vers -x, l'anse vers +x."""
    with kit.group((x, y, z), (0, turn, 0)):
        h, r = height, radius
        if not faceted:
            sides = around(sides)
        if faceted:
            profile = [(0.0, 0.0), (r * 0.98, 0.0), (r * 0.98, h * 0.03), (r * 0.86, h * 0.06), (r * 1.0, h * 0.14), (r * 0.97, h * 0.3),
                       (r * 0.72, h * 0.78), (r * 0.78, h * 0.8), (r * 0.78, h * 0.83), (r * 0.4, h * 0.92), (r * 0.12, h * 0.93), (0.0, h * 0.93)]
        else:
            profile = [(0.0, 0.0), (r * 0.62, 0.0), (r * 0.62, h * 0.03), (r * 0.42, h * 0.08), (r * 0.8, h * 0.2), (r, h * 0.36), (r * 0.96, h * 0.5),
                       (r * 0.6, h * 0.7), (r * 0.62, h * 0.74), (r * 0.42, h * 0.85), (r * 0.14, h * 0.88), (0.0, h * 0.88)]
        if not lid:
            profile = profile[:7] + [(r * 0.8, h * 0.95), (r * 0.72, h * 0.93), (0.0, h * 0.8)]
        lathe(profile, material, sides=sides, angle_offset=PI / sides)
        if lid:
            top = h * (0.93 if faceted else 0.88)
            kit.sphere((0, top + r * 0.12, 0), r * 0.15, material, segments=8, rings=5)
        if spout == "long":
            path = spline([(-r * 0.85, h * 0.26, 0), (-r * 1.35, h * 0.4, 0), (-r * 1.6, h * 0.64, 0), (-r * 2.0, h * 0.78, 0)], 3)
            n = len(path) - 1
            section = [(math.cos(2 * PI * k / 8), math.sin(2 * PI * k / 8)) for k in range(8)]
            sweep(path, section, material, scales=[(r * (0.34 - 0.24 * (i / n) ** 0.7),) * 2 for i in range(n + 1)])
        elif spout == "lip":
            kit.loft([([(-r * 0.7, -r * 0.25), (-r * 0.8, -r * 0.3), (-r * 0.8, r * 0.3), (-r * 0.7, r * 0.25)], h * 0.72),
                      ([(-r * 0.6, -r * 0.3), (-r * 1.25, -r * 0.06), (-r * 1.25, r * 0.06), (-r * 0.6, r * 0.3)], h * 0.96)], material)
        for side in ((1,) if spout else (1, -1)):
            if faceted:
                path = [(side * r * 0.74, h * 0.72, 0), (side * r * 1.5, h * 0.76, 0), (side * r * 1.42, h * 0.5, 0), (side * r * 1.25, h * 0.34, 0), (side * r * 0.9, h * 0.24, 0)]
            else:
                path = spline([(side * r * 0.7, h * 0.62, 0), (side * r * 1.3, h * 0.72, 0), (side * r * 1.5 * handle, h * 0.5, 0), (side * r * 1.2, h * 0.28, 0), (side * r * 0.9, h * 0.27, 0)], 3)
            sweep(path, bar(r * 0.13, r * 0.17), material, bevel=0.0)


def rounded(width, depth, radius, steps=4, x=0.0, z=0.0):
    return [(px + x, pz + z) for px, pz in kit.rounded_rect(width, depth, radius, steps)]


# --- Desserte ------------------------------------------------------------------------------------------

def serving_trolley():
    """Desserte à deux plateaux : tube chromé, verre noir, le service à café."""
    w, d, r = 0.74, 0.42, 0.085
    for y in (0.21, 0.66):
        kit.extrude(rounded(w - 0.03, d - 0.03, r - 0.012), y - 0.012, y + 0.002, "y", "black_glass", bevel=0.0)
        rail(rounded(w, d, r, 5), y - 0.006, 0.014, 0.03, "chrome")
        rail(rounded(w, d, r, 5), y + 0.052, 0.012, 0.013, "chrome")
        for px, pz in ((-w / 2, 0.0), (w / 2, 0.0), (0.0, d / 2), (0.0, -d / 2)):
            kit.box((px, y + 0.028, pz), (0.011, 0.045, 0.011), "chrome")
    # Les montants ; à gauche, ils se courbent pour faire la poignée.
    edge = d / 2 + 0.013
    for z in (-edge, edge):
        kit.box((w / 2 - 0.1, 0.415, z), (0.024, 0.6, 0.02), "chrome", bevel=0.002)
    leg_x = -w / 2 + 0.13
    side = [(leg_x, 0.115), (leg_x, 0.64), (leg_x - 0.014, 0.705), (leg_x - 0.055, 0.752), (leg_x - 0.115, 0.768), (leg_x - 0.2, 0.808)]
    side = side[:1] + spline(side[1:], 4)
    corner = []
    for k in range(1, 7):
        a = PI / 2 * k / 6
        corner.append((side[-1][0] - 0.075 * math.sin(a), side[-1][1] + 0.032 * math.sin(a), edge - 0.09 * (1 - math.cos(a))))
    for flip in (1, -1):
        sweep([(x, y, flip * edge) for x, y in side], bar(0.024, 0.02), "chrome", (0, 0, 1))
        path = [(side[-1][0], side[-1][1], flip * edge)] + [(x, y, flip * z) for x, y, z in corner]
        path.append((side[-1][0] - 0.075, side[-1][1] + 0.032, 0.0))
        sweep(path, bar(0.022, 0.023), "chrome", (0.39, 0.92, 0))
    # Les roulettes : chape, pneu, six rayons.
    for x in (leg_x, w / 2 - 0.1):
        for z in (-edge, edge):
            kit.box((x, 0.108, z), (0.034, 0.016, 0.034), "chrome", bevel=0.003)
            for s in (-1, 1):
                kit.extrude([(x - 0.012, 0.1), (x + 0.018, 0.1), (x + 0.008, 0.035), (x - 0.008, 0.035)], z + s * 0.013 - 0.002, z + s * 0.013 + 0.002, "z", "chrome")
            kit.ring((x, 0.042, z), 0.034, 0.0085, "rubber", 18, (90, 0, 0), section=6)
            kit.ring((x, 0.042, z), 0.0255, 0.003, "chrome", 18, (90, 0, 0), section=4)
            kit.cyl((x, 0.042, z), 0.008, 0.008, 0.02, "chrome", 8, (90, 0, 0))
            for k in range(3):
                kit.box((x, 0.042, z), (0.05, 0.005, 0.005), "chrome", rot=(0, 0, 60 * k))
    # Le service.
    top, low = 0.663, 0.213
    pot(0.12, top, -0.08, 0.255, 0.068, "silver", 8, 0, faceted=True)
    pot(0.27, top, 0.0, 0.085, 0.045, "silver", 8, 20, faceted=True, spout=None)
    cup(-0.09, top, -0.08, -20, "silver", "silver")
    cup(0.05, top, 0.075, -15, "silver", "silver")
    cup(-0.12, top, 0.085, -25, "silver", "silver")
    pot(0.02, low, -0.02, 0.12, 0.045, "silver", 8, 0, faceted=True, lid=False, spout="lip")
    for k in range(3):
        lathe([(0.0, low + 0.008 * k), (0.03, low + 0.008 * k), (0.066, low + 0.01 + 0.008 * k), (0.067, low + 0.013 + 0.008 * k), (0.0, low + 0.009 + 0.008 * k)],
              "silver", (0.19, 0, 0.02), 18)
    for k in range(2):
        with kit.group((0.19, low + 0.026 + 0.034 * k, 0.02), (0, -30 + 25 * k, 0)):
            cup_only(0.0, "silver", False)


# --- Couvert ---------------------------------------------------------------------------------------------

def plate_canvas():
    """L'assiette : porcelaine blanche, bord doré, deux filets avec des crans Art déco."""
    c = Canvas(0.3, 0.3, "#f3f1ec", 1800, -0.15, -0.15)
    r, a = np.hypot(c.x, c.y), np.arctan2(c.y, c.x)
    c.cover(c.edge(0.1395 - r), "#c79b45")
    c.cover(c.edge(0.1452 - r), "#d6ad58")
    # Quatre crans : le filet rentre vers le centre en deux marches.
    step = np.zeros_like(r)
    for k in range(4):
        near = np.abs((a - PI / 4 - k * PI / 2 + PI) % (2 * PI) - PI)
        step += np.where(near < 0.30, 0.0042, 0.0) + np.where(near < 0.19, 0.0042, 0.0)
    for radius, width in ((0.1345, 0.0022), (0.1295, 0.0015)):
        c.cover(c.edge(np.abs(r - radius + step) - width / 2), "#c79b45")
    c.shade(1 - 0.05 * np.clip(1 - np.abs(r - 0.094) / 0.006, 0, 1))
    return c


painted("plate_paint", plate_canvas, "y", "gloss", edges=0.0, cavity=0.7, weight=1.5)


def cutlery(kind, x, z, length, material="silver"):
    """Fourchette, couteau ou cuillère : le manche vers le convive (+z), le bout vers -z."""
    with kit.group((x, 0.004, z)):
        def blade(outline, thick=0.0035, y=0.0):
            kit.extrude(outline, y, y + thick, "y", material, bevel=0.0009)

        def handle(top, width=0.0105):
            # Un manche évasé qui finit en pointe à pans.
            e = length / 2
            blade([(-0.0028, top), (0.0028, top), (0.0036, top + 0.02), (width * 0.62, e - 0.02), (width, e - 0.012), (width * 0.55, e),
                   (-width * 0.55, e), (-width, e - 0.012), (-width * 0.62, e - 0.02), (-0.0036, top + 0.02)], 0.0045)

        s = -length / 2
        if kind == "fork":
            handle(s + 0.062)
            blade([(-0.0028, s + 0.066), (-0.0125, s + 0.05), (-0.0135, s + 0.036), (0.0135, s + 0.036), (0.0125, s + 0.05), (0.0028, s + 0.066)], 0.003, 0.002)
            for k in range(4):
                tx = -0.0115 + 0.00767 * k
                blade([(tx - 0.002, s + 0.037), (tx - 0.0014, s), (tx + 0.0014, s), (tx + 0.002, s + 0.037)], 0.0028, 0.003)
        elif kind == "spoon":
            handle(s + 0.062)
            rows = []
            for i in range(6):
                t = i / 5
                rows.append([(0.0195 * math.sin(PI * t * 0.5) * math.cos(a) , 0.010 * t ** 2 - 0.001, s + 0.033 + 0.034 * math.sin(PI * t * 0.5) * math.sin(a))
                             for a in [2 * PI * k / 16 for k in range(16)]])
            grid_surface(rows, material, closed=True)
            grid_surface([[(x_ * 1.03, y_ - 0.0012, z_) for x_, y_, z_ in row] for row in reversed(rows)], material, closed=True)
        else:
            e = length / 2
            blade([(-0.0045, s + 0.118), (0.0055, s + 0.118), (0.0095, e - 0.01), (0.006, e), (-0.006, e), (-0.0085, e - 0.01)], 0.008)
            blade([(-0.004, s + 0.122), (0.006, s + 0.122), (0.0085, s + 0.09), (0.0098, s + 0.045), (0.008, s + 0.012), (0.002, s), (-0.003, s + 0.02), (-0.0045, s + 0.07)], 0.0024, 0.002)


def table_setting():
    """Un couvert complet : assiette de présentation, serviette pliée, argenterie, trois verres."""
    lathe([(0.0, 0.002), (0.085, 0.002), (0.1, 0.008), (0.146, 0.019), (0.1478, 0.021), (0.146, 0.0225), (0.101, 0.0125), (0.092, 0.008), (0.0, 0.008)],
          "plate_paint", sides=40)
    # La serviette, pliée en trois, un coin rabattu.
    with kit.group((-0.006, 0.0085, 0.006), (0, 4, 0)):
        for k, (w, d, y) in enumerate(((0.104, 0.142, 0.0), (0.101, 0.14, 0.0065))):
            kit.box((0, y + 0.0032, 0), (w, 0.0066, d), "napkin", bevel=0.003, segments=2)
        kit.extrude([(-0.05, -0.066), (-0.012, -0.066), (0.045, -0.008), (0.045, 0.03), (0.0, 0.066), (-0.04, 0.066), (-0.05, 0.05)], 0.0132, 0.0168, "y", "napkin", bevel=0.0015)
        kit.extrude([(-0.02, -0.068), (0.012, -0.066), (0.066, -0.004), (0.052, 0.008), (-0.03, 0.06), (-0.042, 0.05)], 0.0168, 0.02, "y", "napkin", bevel=0.0015)
    cutlery("fork", -0.215, 0.028, 0.155)
    cutlery("fork", -0.177, 0.022, 0.178)
    cutlery("knife", 0.176, 0.02, 0.2)
    cutlery("spoon", 0.214, 0.026, 0.172)
    goblet(0.085, -0.185, 0.2, 0.038)
    goblet(0.155, -0.155, 0.17, 0.034)
    goblet(0.215, -0.112, 0.135, 0.041, wide=True)


# --- Candélabre --------------------------------------------------------------------------------------------

def octagon(radius):
    return [(radius * math.cos(PI / 8 + k * PI / 4), radius * math.sin(PI / 8 + k * PI / 4)) for k in range(8)]


def candelabra():
    """Candélabre d'argent à cinq branches, socle octogonal à gradins."""
    m = "silver_dull"

    def oct_loft(profile, bevel=0.0):
        kit.loft([(octagon(r / math.cos(PI / 8)), y) for r, y in profile], m, bevel=bevel)

    oct_loft([(0.092, 0.0), (0.092, 0.012), (0.086, 0.017), (0.086, 0.028), (0.078, 0.032), (0.078, 0.042), (0.066, 0.045), (0.064, 0.052),
              (0.044, 0.066), (0.03, 0.082), (0.024, 0.094)])
    oct_loft([(0.026, 0.094), (0.026, 0.099), (0.02, 0.103), (0.017, 0.112), (0.024, 0.12), (0.024, 0.126)])
    oct_loft([(0.019, 0.126), (0.033, 0.224), (0.033, 0.228)])
    # Les cannelures à pans du fût.
    for k in range(8):
        a = k * PI / 4
        with kit.group((0, 0, 0), (0, math.degrees(-a) + 90, 0)):
            kit.loft([([(-0.004, 0.0185), (0.004, 0.0185), (0.004, 0.0215), (-0.004, 0.0215)], 0.134),
                      ([(-0.0085, 0.031), (0.0085, 0.031), (0.0085, 0.0345), (-0.0085, 0.0345)], 0.214)], m)
    oct_loft([(0.037, 0.226), (0.037, 0.24), (0.031, 0.243), (0.023, 0.252), (0.02, 0.262), (0.034, 0.272), (0.034, 0.282), (0.021, 0.284), (0.016, 0.33),
              (0.012, 0.334), (0.017, 0.339), (0.017, 0.344)])

    def candle(x, y, z):
        """Coupelle octogonale, bobèche tournée, bougie et mèche."""
        with kit.group((x, y, z)):
            kit.loft([(octagon(r), h) for r, h in ((0.016, 0.0), (0.036, 0.005), (0.037, 0.01), (0.031, 0.01), (0.029, 0.0075), (0.012, 0.0075))], m)
            lathe([(0.012, 0.007), (0.016, 0.011), (0.011, 0.017), (0.017, 0.023), (0.0185, 0.032), (0.017, 0.043), (0.0225, 0.046), (0.0225, 0.05), (0.0155, 0.05), (0.0155, 0.044)], m, sides=16)
            lathe([(0.0, 0.044), (0.0115, 0.044), (0.0112, 0.158), (0.0102, 0.166), (0.004, 0.172), (0.0, 0.173)], "wax", sides=12)
            kit.tube([(0, 0.171, 0), (0.0004, 0.178, 0), (0.0018, 0.183, 0)], 0.0011, "wick", bevel_resolution=0, resolution=2)

    candle(0, 0.344, 0)
    # Les quatre bras : un gradin, puis une crosse qui remonte.
    for turn in (32, 148, 212, 328):
        with kit.group((0, 0, 0), (0, turn, 0)):
            path = [(0.012, 0.29), (0.034, 0.306), (0.052, 0.309), (0.057, 0.294), (0.067, 0.292)]
            path += spline([(0.067, 0.292), (0.074, 0.262), (0.094, 0.246), (0.114, 0.258), (0.118, 0.283)], 4)[1:]
            sweep([(x, y, 0) for x, y in path], [(-0.0075, -0.007), (0.0075, -0.007), (0.0075, -0.0035), (0.0055, -0.0035), (0.0055, 0.0035), (0.0075, 0.0035),
                                                 (0.0075, 0.007), (-0.0075, 0.007)], m)
            kit.box((0.118, 0.285, 0), (0.019, 0.006, 0.019), m)
            candle(0.118, 0.287, 0)


# --- Enfilade ------------------------------------------------------------------------------------------------

SB_W, SB_D, SB_R, SB_LOW, SB_HIGH = 2.16, 0.46, 0.1, 0.1, 0.885


def sideboard_outline():
    # On part du milieu du dos et on tourne : dos, côté gauche, façade, côté droit.
    points = [(px, pz) for px, pz in kit.rounded_rect(SB_W, SB_D, SB_R, 6)]
    back = [(SB_W / 2, -SB_D / 2), (-SB_W / 2, -SB_D / 2)]
    front = [p for p in points if p[1] > 0]
    return [back[1], *sorted([p for p in front if p[0] < 0], key=lambda p: math.atan2(p[1], p[0]), reverse=True),
            *sorted([p for p in front if p[0] >= 0], key=lambda p: math.atan2(p[1], p[0]), reverse=True), back[0]]


def sideboard_canvas():
    outline = sideboard_outline()
    total = perimeter(outline)
    c = Canvas(total, SB_HIGH - SB_LOW, "#33221d", 900, 0.0, SB_LOW)
    front = total - SB_W                 # le dos est à la fin du tour
    middle = front / 2
    ivory = "#d8ccb0"
    x0, x1 = middle - (SB_W / 2 - SB_R) - 0.004, middle + (SB_W / 2 - SB_R) + 0.004
    low, high = SB_LOW, SB_HIGH
    # Les bandes de placage plus rouge, au milieu de chaque porte.
    door = (x1 - x0 - 0.05) / 4
    wave = 0.012 * np.sin((c.y - low) * 8.0)
    for k in range(4):
        cx = x0 + 0.025 + door * (k + 0.5)
        c.cover(c.edge(np.abs(c.x - cx) - 0.062 - wave * (1 if k % 2 else -1)) * c.edge(low + 0.07 - c.y) * c.edge(c.y - high + 0.07), "#4b2620")
    c.grain("y", 0.1, 1.0, 5)
    # Le grand cadre et les filets des côtés.
    c.line([(x0 + 0.018, low + 0.028), (x1 - 0.018, low + 0.028), (x1 - 0.018, high - 0.03), (x0 + 0.018, high - 0.03)], 0.0095, ivory, True)
    for y in (low + 0.028, low + 0.05, high - 0.03, high - 0.052):
        c.line([(0.0, y), (x0 - 0.012, y)], 0.0075, ivory)
        c.line([(x1 + 0.012, y), (front, y)], 0.0075, ivory)
    for side in (-1, 1):
        edge = middle + side * (SB_W / 2 - SB_R + 0.016)
        for k in range(4):
            x = edge + side * 0.022 * k
            c.line([(x, high - 0.052), (x, high - 0.21 + 0.04 * k)], 0.0075, ivory)
            c.line([(x, low + 0.05), (x, low + 0.21 - 0.04 * k)], 0.0075, ivory)
    # Les joints des portes et, sur chaque paire, un double cadre avec des grecques aux angles.
    dark = "#120b09"
    a, b = x0 + 0.045, x1 - 0.045
    y0, y1 = low + 0.055, high - 0.057
    for k in range(5):
        x = a + (b - a) * k / 4
        c.line([(x, y0), (x, y1)], 0.005, dark)
    c.line([(a, y0), (b, y0)], 0.004, dark)
    c.line([(a, y1), (b, y1)], 0.004, dark)
    for pair in range(2):
        p0, p1 = a + (b - a) / 2 * pair + 0.028, a + (b - a) / 2 * (pair + 1) - 0.028
        q0, q1 = y0 + 0.026, y1 - 0.026
        for inset in (0.0, 0.02):
            c.line([(p0 + inset + 0.07, q1 - inset), (p1 - inset - 0.07, q1 - inset)], 0.0068, ivory)
            c.line([(p0 + inset + 0.07, q0 + inset), (p1 - inset - 0.07, q0 + inset)], 0.0068, ivory)
            c.line([(p0 + inset, q0 + inset + 0.07), (p0 + inset, q1 - inset - 0.07)], 0.0068, ivory)
            c.line([(p1 - inset, q0 + inset + 0.07), (p1 - inset, q1 - inset - 0.07)], 0.0068, ivory)
        for cx, sx in ((p0, 1), (p1, -1)):
            for cy, sy in ((q0, 1), (q1, -1)):
                def corner(points):
                    c.line([(cx + sx * px, cy + sy * py) for px, py in points], 0.0068, ivory)
                corner([(0, 0.07), (0, 0), (0.07, 0)])
                corner([(0, 0.05), (0.05, 0.05), (0.05, 0)])
                corner([(0.02, 0.09), (0.02, 0.07), (0.035, 0.07), (0.035, 0.035), (0.07, 0.035), (0.07, 0.02), (0.09, 0.02)])
                corner([(0.05, 0.11), (0.05, 0.09), (0.065, 0.09)])
                corner([(0.11, 0.05), (0.09, 0.05), (0.09, 0.065)])
        for x in (p0 + (p1 - p0) / 2 - 0.004, p0 + (p1 - p0) / 2 + 0.004):
            c.line([(x, q0 - 0.006), (x, q1 + 0.006)], 0.004, dark)
    return c


painted("sideboard_paint", sideboard_canvas, "uv", "gloss", edges=0.25, weight=1.35)


def tea_set(x, y, z, size=1.0):
    """Le service à thé d'argent sur son plateau."""
    with kit.group((x, y, z), (0, 0, 0), size):
        kit.extrude(rounded(0.46, 0.26, 0.035), 0.004, 0.009, "y", "silver")
        rail(rounded(0.465, 0.265, 0.037), 0.012, 0.007, 0.012, "silver")
        for s in (-1, 1):
            sweep([(s * 0.232, 0.014, -0.05), (s * 0.262, 0.022, -0.045), (s * 0.262, 0.022, 0.045), (s * 0.232, 0.014, 0.05)], bar(0.008, 0.007), "silver", (0, -1, 0))
        pot(0.0, 0.009, -0.035, 0.225, 0.066, "silver", 18)
        pot(-0.15, 0.009, 0.0, 0.115, 0.048, "silver", 16, 10, spout=None)
        pot(0.15, 0.009, -0.02, 0.13, 0.04, "silver", 16, 0, lid=False, spout="lip")
        cup(-0.055, 0.009, 0.07, -20, "silver", "silver", size=0.85)
        cup(0.085, 0.009, 0.075, -20, "silver", "silver", size=0.85)


def sideboard_deco():
    """Enfilade en ébène de Macassar : filets d'ivoire, quatre portes, socle noir, service à thé."""
    outline = sideboard_outline()
    wrap(outline, SB_LOW, SB_HIGH, "sideboard_paint")
    plinth = [(x * (SB_W - 0.09) / SB_W, z * (SB_D - 0.08) / SB_D) for x, z in outline]
    kit.extrude(plinth, 0.0, SB_LOW + 0.004, "y", "black_plinth")
    kit.extrude([(x * (SB_W + 0.03) / SB_W, z * (SB_D + 0.03) / SB_D) for x, z in outline], SB_LOW - 0.004, SB_LOW + 0.012, "y", "macassar_x")
    kit.extrude(outline, SB_HIGH - 0.004, SB_HIGH + 0.012, "y", "macassar_x")
    kit.extrude([(x * (SB_W - 0.03) / SB_W, z * (SB_D - 0.03) / SB_D) for x, z in outline], SB_HIGH + 0.01, 0.92, "y", "macassar_x", bevel=0.004)
    # Les poignées : une rosace d'argent et une goutte d'ivoire.
    a = -(SB_W / 2 - SB_R) + 0.041
    door = -2 * a / 4
    z = SB_D / 2
    for k, side in enumerate((1, 1, -1, -1)):
        x = a + door * (k + 0.5) + side * (door / 2 - (0.05 if k in (0, 3) else 0.062))
        kit.cyl((x, 0.52, z + 0.006), 0.017, 0.02, 0.012, "silver", 14, (90, 0, 0))
        kit.sphere((x, 0.52, z + 0.018), 0.012, "ivory", segments=10, rings=6)
        with kit.group((x, 0.508, z + 0.017)):
            lathe([(0.0, -0.062), (0.0085, -0.06), (0.0095, -0.052), (0.006, -0.012), (0.0075, -0.008), (0.004, 0.0), (0.0, 0.002)], "ivory", sides=10)
    tea_set(0.0, 0.92, 0.02)


# --- Fond d'estrade ---------------------------------------------------------------------------------------------

def bandstand_sunburst():
    """Le grand soleil doré derrière l'orchestre : des rayons à gradins sur un socle."""
    cy = 0.17

    def ray(angle, half0, half1, r0, r1, z, material, notch=0.0):
        a = math.radians(angle)
        ux, uy, vx, vy = math.cos(a), math.sin(a), -math.sin(a), math.cos(a)
        points = [(r0, -half0), (r1 - notch, -half1), (r1 - notch, -half1 * 0.68), (r1, -half1 * 0.68), (r1, half1 * 0.68), (r1 - notch, half1 * 0.68), (r1 - notch, half1), (r0, half0)] \
            if notch else [(r0, -half0), (r1, -half1), (r1, half1), (r0, half0)]
        kit.extrude([(ux * p + vx * q, max(cy + uy * p + vy * q, cy - 0.02)) for p, q in points], -0.1, z, "z", material, bevel=0.008 if z > 0 else 0.0, segments=1)

    kit.box((0, 0.045, 0.03), (5.75, 0.09, 0.36), "gold_soft", bevel=0.008)
    kit.box((0, 0.13, 0.0), (5.6, 0.09, 0.26), "gold_pale", bevel=0.008)
    # Le fond : l'ivoire entre les rayons, bordé d'or.
    count = 9
    spread = [8 + 164 * k / (count - 1) for k in range(count)]
    for k in range(count - 1):
        middle = (spread[k] + spread[k + 1]) / 2
        ray(middle, 0.05, 0.26, 0.55, 2.84, -0.012, "gold_soft")
        ray(middle, 0.036, 0.235, 0.55, 2.805, 0.0, "ivory")
    for angle in spread:
        reach = 3.28 if abs(angle - 90) < 1 else 2.98 + 0.2 * math.sin(math.radians(angle))
        reach = min(reach, 2.86 / max(abs(math.cos(math.radians(angle))), 0.01))
        for s in (-1, 1):
            ray(angle + s * 5.6, 0.042, 0.135, 0.55, reach - 0.24, 0.04, "gold_pale")
            ray(angle + s * 3.1, 0.042, 0.115, 0.55, reach - 0.11, 0.028, "gold_soft")
        ray(angle, 0.058, 0.235, 0.6, reach, 0.075, "gold_soft")
        ray(angle, 0.046, 0.21, 0.63, reach - 0.035, 0.092, "gold")
    # Le cœur : pétales, puis demi-disques.
    def half_disc(radius, z, material):
        kit.extrude([(radius * math.cos(PI * k / 28), cy + radius * math.sin(PI * k / 28)) for k in range(29)], -0.1, z, "z", material, bevel=0.006, segments=1)

    half_disc(0.8, 0.105, "gold_soft")
    for k in range(17):
        angle = 5.3 + 169.4 * k / 16
        main = k % 4 == 0
        ray(angle, 0.052 if main else 0.044, 0.105 if main else 0.066, 0.48, 0.93 if main else 0.775, 0.15 if main else 0.12, "gold_soft" if main else "gold_pale")
        if main:
            ray(angle, 0.043, 0.088, 0.48, 0.905, 0.162, "ivory")
    half_disc(0.5, 0.18, "gold")
    half_disc(0.455, 0.195, "ivory")
    half_disc(0.36, 0.21, "gold_soft")
    half_disc(0.31, 0.225, "gold")


# --- Grand miroir ----------------------------------------------------------------------------------------------

def stepped_arch(half, spring, top, steps, sx, sy, arc=10):
    """Contour antihoraire : bas droit, côtés, gradins, puis un petit arc en haut."""
    right = [(half, spring)]
    x, y = half, spring
    for _ in range(steps):
        x -= sx
        right.append((x, y))
        y += sy
        right.append((x, y))
    rise = top - y
    arch = [(x * math.cos(PI * k / arc), y + rise * math.sin(PI * k / arc)) for k in range(1, arc)]
    return right + arch + [(-px, py) for px, py in reversed(right)]


def mirror_canvas():
    c = Canvas(1.0, 2.8, "#aebcc3", 700, -0.5, 0.0)
    t = c.y / 2.8
    c.cover(0.45 * t, "#c5d0d6")
    # Des reflets en biais, comme dans une gravure.
    d = (c.y - c.x * 1.05)
    for low, high, strength in ((0.35, 0.62, 0.5), (0.98, 1.5, 0.35), (1.72, 1.86, 0.6), (2.02, 2.3, 0.5)):
        c.cover(c.edge(np.abs(d - (low + high) / 2) - (high - low) / 2) * strength, "#dfe7ea")
    return c


painted("mirror_paint", mirror_canvas, "z", "gloss", edges=0.0, cavity=0.5, weight=0.7)


def mirror_tall():
    """Miroir doré haut et étroit, arc à gradins, moulure à quatre filets."""
    inner = [(-0.36, 0.17), (0.36, 0.17)] + stepped_arch(0.36, 2.22, 2.66, 3, 0.055, 0.1)
    kit.extrude(inner, 0.0, 0.022, "z", "mirror_paint")
    profile = [(-0.004, 0.0), (-0.004, 0.03), (0.012, 0.034), (0.016, 0.044), (0.03, 0.044), (0.034, 0.052), (0.05, 0.052), (0.054, 0.06), (0.074, 0.06),
               (0.078, 0.068), (0.098, 0.068), (0.104, 0.05), (0.104, 0.0)]
    sweep([(x, y, 0.0) for x, y in inner], profile, "gold", (0, 0, 1), closed=True)
    kit.box((0, 0.045, 0.04), (0.8, 0.03, 0.08), "gold", bevel=0.005)
    kit.box((0, 0.015, 0.045), (0.86, 0.03, 0.09), "gold", bevel=0.005)


# --- Nappes et champagne -----------------------------------------------------------------------------------------

def cloth_canvas(outline, height, folds, seed, border):
    """La nappe déroulée : l'ombre des plis et le galon du bas."""
    total = perimeter(outline)
    c = Canvas(total, height, "#f3f1ea", 460)
    rng = np.random.default_rng(seed)
    phases, depths = rng.uniform(-0.5, 0.5, folds), rng.uniform(0.65, 1.2, folds)
    k = c.x / total * folds
    i = k.astype(int) % folds
    t = k - k.astype(int)
    a = depths[i] * (1 - t) + depths[(i + 1) % folds] * t
    shift = phases[i] * (1 - t) + phases[(i + 1) % folds] * t
    wave = a * np.cos(2 * PI * (k + shift * 0.5))
    border(c)
    drop = 1 - c.y / height
    c.shade(1 - (0.16 * np.clip(0.4 - wave, 0, 1.4) / 1.4) * np.clip(drop * 1.6, 0, 1) - 0.05 * drop)
    return c


BUFFET = rounded(1.86, 0.82, 0.03, 2)
ROUND = [(0.33 * math.cos(2 * PI * k / 48), 0.33 * math.sin(2 * PI * k / 48)) for k in range(48)]


def braid(c):
    gold = "#c9b78c"
    for y in (0.095, 0.15):
        c.line([(0, y), (c.width, y)], 0.006, gold)
    for y in (0.104, 0.141):
        c.line([(0, y), (c.width, y)], 0.0022, gold)
    period = 0.042
    p = (c.x % period) / period
    for phase in (0.0, 0.5):
        d = np.abs(c.y - (0.1225 + 0.0135 * np.sin(2 * PI * (p + phase))))
        c.cover(np.clip(0.5 - (d - 0.0028) * c.density * 0.8, 0, 1), "#cdbd96")


def simple_lines(c):
    c.line([(0, 0.062), (c.width, 0.062)], 0.007, "#cdb98c")
    c.line([(0, 0.082), (c.width, 0.082)], 0.0035, "#cdb98c")


painted("linen_buffet", lambda: cloth_canvas(BUFFET, 0.86, 26, 3, braid), "uv", "matte", edges=0.0, cavity=0.75)
painted("linen_round", lambda: cloth_canvas(ROUND, 0.75, 12, 7, simple_lines), "uv", "matte", edges=0.0, cavity=0.75)
plain("linen_buffet_top", "#f3f1ea", "matte", variation=0.01, edges=0.0, cavity=0.6)
plain("linen_round_top", "#f3f1ea", "matte", variation=0.01, edges=0.0, cavity=0.6)


def champagne_buffet():
    """Le buffet : grande nappe à galon, pyramide de vingt coupes, seau d'argent et deux bouteilles."""
    height = 0.86
    total = perimeter(BUFFET)
    corners = []
    along = 0.0
    for k, p in enumerate(BUFFET):
        q = BUFFET[(k + 1) % len(BUFFET)]
        length = math.hypot(q[0] - p[0], q[1] - p[1])
        if length > 0.3:
            corners.append((along - 0.02) % total)
        along += length
    cloth(BUFFET, height, "linen_buffet", 26, 0.014, 0.05, corners, 0.11, count=150, hem=0.02, seed=3)
    # La pyramide : 10, 6, 3 puis 1 coupe.
    gap = 0.121
    for level, side in enumerate((4, 3, 2, 1)):
        for row in range(side):
            for k in range(side - row):
                x = (k + row / 2 - (side - 1) / 2) * gap
                z = ((side - 1) / 3 - row) * gap * 0.866
                coupe(-0.38 + x, height + 0.1335 * 1.22 * level, z, 1.22, True, 9)
    with kit.group((0.46, height, -0.02), (0, 0, 0), 1.18):
        lathe([(0.0, 0.0), (0.085, 0.0), (0.085, 0.01), (0.07, 0.018), (0.045, 0.028), (0.05, 0.038), (0.085, 0.06), (0.105, 0.1), (0.112, 0.21), (0.124, 0.232),
               (0.124, 0.238), (0.106, 0.232), (0.102, 0.2), (0.0, 0.2)], "silver", sides=28)
        for s in (-1, 1):
            kit.extrude([(s * 0.106, 0.222), (s * 0.165, 0.222), (s * 0.165, 0.2), (s * 0.148, 0.2), (s * 0.148, 0.18), (s * 0.13, 0.18), (s * 0.13, 0.155), (s * 0.106, 0.155)],
                        -0.011, 0.011, "z", "silver", bevel=0.002)
        rng = np.random.default_rng(4)
        for k in range(18):
            a, r = rng.uniform(0, 2 * PI), 0.088 * math.sqrt(rng.uniform(0, 1))
            kit.box((r * math.cos(a), 0.213 + rng.uniform(0, 0.022), r * math.sin(a)), (0.03, 0.026, 0.028), "ice", rot=tuple(rng.uniform(0, 90, 3)), bevel=0.004, segments=1)
        for lean, x in ((24, -0.03), (-24, 0.03)):
            with kit.group((x, 0.1, 0.0), (0, 0, lean)):
                lathe([(0.0, 0.0), (0.04, 0.0), (0.041, 0.14), (0.034, 0.175), (0.017, 0.215)], "bottle", sides=14)
                lathe([(0.0195, 0.2), (0.0175, 0.225), (0.0162, 0.262), (0.0185, 0.264), (0.0185, 0.272), (0.0165, 0.276), (0.0185, 0.3), (0.013, 0.31), (0.0, 0.312)], "foil", sides=14)


def ashtray(x, y, z, turn=0.0, material="ashtray_wood"):
    with kit.group((x, y, z), (0, turn, 0)):
        def cut(w):
            c = w * 0.22
            return [(-w + c, -w), (w - c, -w), (w, -w + c), (w, w - c), (w - c, w), (-w + c, w), (-w, w - c), (-w, -w + c)]
        kit.loft([(cut(0.05), 0.0), (cut(0.055), 0.004), (cut(0.055), 0.026), (cut(0.052), 0.03), (cut(0.036), 0.03), (cut(0.031), 0.013), (cut(0.005), 0.011)], material)
        cigarette((0.0, 0.0225, 0.004), (0.07, 0.041, 0.022))


def cocktail_table():
    """Guéridon nappé jusqu'au sol, deux coupes et un cendrier."""
    cloth(ROUND, 0.75, "linen_round", 12, 0.032, 0.062, count=96, hem=0.012, seed=7)
    coupe(-0.1, 0.75, 0.09, 1.05, sides=14)
    coupe(-0.01, 0.75, -0.06, 1.05, sides=14)
    ashtray(0.13, 0.75, 0.06, -18)


# --- Chaise de bal -----------------------------------------------------------------------------------------------------

def chair_ballroom():
    """Chaise de bal dorée : dossier ajouré en gerbe, assise de velours rouge cloutée."""
    g = "gold_soft"
    seat_y = 0.44
    fw, bw, depth = 0.225, 0.185, 0.2

    def seat_outline(grow, bulge=0.022):
        front = [((fw + grow) * t, depth + grow + bulge * (1 - t * t)) for t in np.linspace(-1, 1, 9)]
        return front + [(bw + grow, -depth - grow), (-bw - grow, -depth - grow)]

    # La ceinture, moulurée.
    kit.extrude(seat_outline(0.0), 0.385, seat_y, "y", g, bevel=0.003)
    kit.extrude(seat_outline(0.006), 0.432, 0.442, "y", g, bevel=0.003)
    kit.extrude(seat_outline(0.004), 0.385, 0.392, "y", g)
    # Le coussin bombé.
    rows = []
    for t in (0.0, 0.25, 0.55, 0.85, 1.12, 1.35, PI / 2):
        k, y = math.cos(t) ** 0.55 if t < PI / 2 else 0.0, seat_y + 0.08 * math.sin(t) ** 0.75
        rows.append([(x * k, y, z * k) for x, z in seat_outline(-0.004)])
    obj = grid_surface(rows, "velvet_red", closed=True)
    outline = seat_outline(0.0)
    total = perimeter(outline)
    for k in range(76):
        (x, z), (nx, nz) = outline_at(outline, total * k / 76)
        if z > -depth + 0.01:
            kit.sphere((x - nx * 0.001, seat_y + 0.007, z - nz * 0.001), 0.0042, "gold", segments=5, rings=3)
    # Les pieds avant : dé, bague, fût cannelé, toupie.
    for s in (-1, 1):
        x, z = s * (fw - 0.02), depth - 0.018
        kit.box((x, 0.405, z), (0.05, 0.068, 0.05), g, bevel=0.003)
        kit.box((x, 0.408, z + 0.0255), (0.03, 0.042, 0.003), "gold")
        lathe([(0.0, 0.372), (0.02, 0.372), (0.025, 0.364), (0.02, 0.356), (0.0165, 0.35), (0.025, 0.34), (0.0235, 0.328), (0.0145, 0.055), (0.02, 0.045), (0.017, 0.032), (0.012, 0.0), (0.0, 0.0)],
              g, (x, 0, z), 12)
        for k in range(6):
            a = 2 * PI * k / 6
            kit.loft([([(x + math.cos(a) * r + math.cos(a + q) * w, z + math.sin(a) * r + math.sin(a + q) * w) for q in (0.8, 2.36, 3.93, 5.5)], y)
                      for r, w, y in ((0.0142, 0.0032, 0.07), (0.0222, 0.005, 0.315))], "gold")
    # Les montants arrière : un seul mouvement, du pied sabre au dossier.
    curve = spline([(-0.265, 0.0), (-0.222, 0.2), (-depth + 0.005, 0.4), (-depth - 0.005, 0.52), (-0.235, 0.74), (-0.262, 0.9)], 4)

    def back_z(y):
        return float(np.interp(y, [p[1] for p in curve], [p[0] for p in curve]))

    for s in (-1, 1):
        path = [(s * (bw - 0.012 + 0.022 * max(p[1] - 0.45, 0) / 0.45), p[1], p[0]) for p in curve]
        sweep(path, bar(0.026, 0.028), g, (1, 0, 0), bevel=0.003)
        inner = [(s * (bw - 0.016 + 0.022 * max(p[1] - 0.45, 0) / 0.45), p[1], p[0] + 0.015) for p in curve if p[1] > 0.52]
        sweep(inner, bar(0.005, 0.008), "gold", (1, 0, 0))
    # La traverse du haut, en accolade.
    top = [(-0.195, 0.885), (-0.165, 0.888), (-0.142, 0.906), (-0.1, 0.922), (0.0, 0.932), (0.1, 0.922), (0.142, 0.906), (0.165, 0.888), (0.195, 0.885)]
    zt = back_z(0.9)
    sweep([(x, y, zt) for x, y in top], bar(0.032, 0.03), g, (0, 0, 1), bevel=0.003)
    sweep([(x, y - 0.002, zt + 0.0165) for x, y in top], bar(0.01, 0.005), "gold", (0, 0, 1))
    kit.box((0, 0.548, back_z(0.548)), (2 * bw - 0.02, 0.026, 0.026), g, bevel=0.003)
    kit.box((0, 0.562, back_z(0.548) + 0.004), (2 * bw - 0.02, 0.007, 0.03), "gold", bevel=0.002)
    # Le dossier en gerbe : sept lames qui se resserrent au milieu.
    for k in range(-3, 4):
        points = []
        for y, spread, wide in ((0.562, 0.0165, 0.011), (0.63, 0.013, 0.0095), (0.69, 0.0115, 0.009), (0.76, 0.0165, 0.0105), (0.84, 0.025, 0.013), (0.915, 0.031, 0.016)):
            points.append((k * spread, y, wide))
        path = spline([(x, y) for x, y, _ in points], 2)
        widths = np.interp([p[1] for p in path], [p[1] for p in points], [p[2] for p in points])
        high = 0.922 - 0.0022 * k * k
        path = [(x, min(y, high)) for x, y in path]
        tilt = [(x, y, back_z(y)) for x, y in path]
        sweep(tilt, bar(1.0, 1.0), g, (0, 0, 1), scales=[(w, 0.012) for w in widths])
    for y, w in ((0.585, 0.125), (0.69, 0.088), (0.9, 0.2)):
        kit.box((0, y, back_z(y)), (w, 0.017, 0.016), g, bevel=0.003)
    kit.extrude([(-0.012, 0.78), (0.012, 0.78), (0.019, 0.9), (0.0, 0.915), (-0.019, 0.9)], back_z(0.85) + 0.002, back_z(0.85) + 0.012, "z", "gold", bevel=0.002)


# --- Table à jeu -----------------------------------------------------------------------------------------------------

CARD_W, CARD_H = 0.063, 0.089
SUIT_RED, SUIT_BLACK = "#b3282d", "#1f1f27"


def pip(c, suit, x, y, s):
    """Un trèfle, un carreau, un cœur ou un pique, de demi-hauteur s."""
    if suit == "D":
        c.poly([(x, y - s), (x + s * 0.72, y), (x, y + s), (x - s * 0.72, y)], SUIT_RED)
        return
    color = SUIT_RED if suit == "H" else SUIT_BLACK
    flip = -1 if suit == "H" else 1
    if suit in "HS":
        for k in (-1, 1):
            c.disc(x + k * s * 0.42, y - flip * s * 0.18, s * 0.48, color)
        c.poly([(x - s * 0.86, y - flip * s * 0.02), (x, y + flip * s), (x + s * 0.86, y - flip * s * 0.02)], color)
    else:
        for px, py in ((0, 0.45), (-0.46, -0.2), (0.46, -0.2)):
            c.disc(x + px * s, y + py * s, s * 0.45, color)
    if suit in "SC":
        c.poly([(x - s * 0.3, y - s), (x, y), (x + s * 0.3, y - s)], color)


# (x, z, angle, carte) sur le tapis ; None : de dos.
CARDS = [(-0.27, -0.2, 12, "9S"), (-0.2, -0.235, 16, None), (0.16, -0.27, -14, "8D"), (0.235, -0.225, -18, None), (-0.03, -0.05, 24, "7D"), (0.0, -0.03, 38, None),
         (0.115, 0.045, -22, "2S"), (-0.23, 0.16, -8, "10C"), (-0.145, 0.19, -14, "3D"), (0.24, 0.2, 14, "5D"), (0.275, 0.165, 24, "KH"), (0.315, 0.125, 34, None)]


def card_canvas():
    """Le tapis vu de dessus, avec les cartes (les jetons sont de vrais volumes)."""
    size = 0.84
    c = Canvas(size, size, "#1f6b43", 1500, -size / 2, -size / 2)
    rng = np.random.default_rng(8)
    c.shade(1 + 0.05 * rng.standard_normal(c.x.shape).astype(np.float32).clip(-1.5, 1.5) * 0.6)
    c.line([(-0.36, -0.36), (0.36, -0.36), (0.36, 0.36), (-0.36, 0.36)], 0.004, "#2f8557", True)
    layout = {1: [(0, 0)], 2: [(0, 1), (0, -1)], 3: [(0, 1), (0, 0), (0, -1)], 5: [(-1, 1), (1, 1), (0, 0), (-1, -1), (1, -1)],
              7: [(-1, 1), (1, 1), (-1, 0), (1, 0), (-1, -1), (1, -1), (0, 0.5)], 8: [(-1, 1), (1, 1), (-1, 0), (1, 0), (-1, -1), (1, -1), (0, 0.5), (0, -0.5)],
              9: [(-1, 1), (1, 1), (-1, 0.33), (1, 0.33), (-1, -0.33), (1, -0.33), (-1, -1), (1, -1), (0, 0)],
              10: [(-1, 1), (1, 1), (-1, 0.33), (1, 0.33), (-1, -0.33), (1, -0.33), (-1, -1), (1, -1), (0, 0.67), (0, -0.67)]}
    for x, z, angle, face in CARDS:
        a = math.radians(angle)
        card = Canvas(CARD_W, CARD_H, "#f3eee2", 1500, -CARD_W / 2, -CARD_H / 2)
        if face is None:
            card.rect(-0.0275, -0.0405, 0.0275, 0.0405, "#c4575a", 0.003)
            for k in range(-14, 15):
                for lean in (-1, 1):
                    card.line([(k * 0.0066 - 0.05, -0.05 * lean), (k * 0.0066 + 0.05, 0.05 * lean)], 0.0012, "#efc9c2")
            frame = np.maximum(np.abs(card.x) - 0.0275, np.abs(card.y) - 0.0405)
            card.cover(card.edge(-frame), "#f3eee2")
        else:
            value, suit = face[:-1], face[-1]
            if value == "K":
                card.rect(-0.02, -0.033, 0.02, 0.033, "#e2c25c", 0.002)
                card.poly([(-0.018, -0.03), (0.018, 0.03), (0.018, -0.03)], SUIT_RED)
                card.poly([(-0.018, -0.03), (-0.018, 0.03), (0.018, 0.03)], "#2b4a86")
                card.disc(0.0, 0.013, 0.008, "#efd8bd")
                card.disc(0.0, -0.013, 0.008, "#efd8bd")
                card.line([(-0.018, -0.028), (0.018, 0.028)], 0.003, "#e2c25c")
            else:
                for px, py in layout[int(value)]:
                    pip(card, suit, px * 0.0145, py * 0.028, 0.0068)
            for k in (-1, 1):
                pip(card, suit, k * -0.0255, k * 0.036, 0.0036)
        # On pose la carte tournée sur le tapis (coin arrondi, liseré d'ombre).
        px, py = c.x - x, c.y + z
        lx, ly = px * math.cos(a) + py * math.sin(a), -px * math.sin(a) + py * math.cos(a)
        qx, qy = np.abs(lx) - CARD_W / 2 + 0.004, np.abs(ly) - CARD_H / 2 + 0.004
        d = np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - 0.004
        c.shade(1 - 0.35 * np.clip(1 - d / 0.004, 0, 1) * (d > 0))
        col = np.clip(((lx + CARD_W / 2) * card.density).astype(int), 0, card.data.shape[1] - 1)
        row = np.clip(((ly + CARD_H / 2) * card.density).astype(int), 0, card.data.shape[0] - 1)
        mask = c.edge(d)[..., None]
        c.data = c.data * (1 - mask) + card.data[row, col] * mask
    return c


def chip_canvas(color):
    """La tranche et le dessus d'un jeton, déroulés : u le tour, v du bord au centre."""
    c = Canvas(1.0, 1.0, color, 128)
    blocks = np.floor(c.x * 12) % 2 == 0
    c.cover((blocks & (c.y < 0.55)).astype(np.float32), "#efe9da")
    c.cover(((c.y > 0.62) & (c.y < 0.68)).astype(np.float32), "#efe9da")
    return c


painted("felt_cards", card_canvas, "y", "matte", edges=0.0, cavity=0.7, weight=2.6)
for _name, _color in (("chip_red", "#b3282d"), ("chip_blue", "#2f4f8f"), ("chip_white", "#e6dcc4")):
    painted(_name, lambda color=_color: chip_canvas(color), "uv", "satin", edges=0.0, cavity=0.8, weight=2.0)


def chips(x, z, color, count, y):
    rng = np.random.default_rng(int(abs(x * 1000) + abs(z * 77) + count))
    for k in range(count):
        dx, dz = rng.uniform(-0.0012, 0.0012, 2)
        turn = rng.uniform(0, 6.28)
        n, r, h = 12, 0.0195, 0.0036
        rows, uvs = [], []
        for radius, height, v in ((r, 0.0, 0.0), (r, h, 0.3), (r * 0.6, h, 0.62), (0.001, h, 1.0)):
            rows.append([(x + dx + radius * math.cos(turn - 2 * PI * j / n), y + k * (h + 0.0002) + height, z + dz + radius * math.sin(turn - 2 * PI * j / n)) for j in range(n)])
            uvs.append([(j / n, v) for j in range(n + 1)])
        if k == count - 1:
            grid_surface(rows, "chip_" + color, uvs, closed=True)
        else:
            grid_surface(rows[:2], "chip_" + color, uvs[:2], closed=True)


def card_table():
    """Table à jeu : tapis vert, cartes, jetons et cendrier ; pieds fuselés à sabots de laiton."""
    size, top = 0.92, 0.76
    half = size / 2
    kit.box((0, top - 0.02, 0), (0.85, 0.014, 0.85), "felt_cards")
    felt = top - 0.013
    # L'encadrement de noyer, le bord du tapis et le filet de laiton.
    outline = [(-half + 0.028, -half + 0.028), (half - 0.028, -half + 0.028), (half - 0.028, half - 0.028), (-half + 0.028, half - 0.028)]
    sweep([(x, top - 0.02, z) for x, z in outline], [(-0.03, -0.018), (0.028, -0.018), (0.028, 0.012), (0.022, 0.018), (-0.026, 0.018), (-0.03, 0.014)], "walnut_x", (0, 1, 0), closed=True)
    inner = [(x * 0.915, z * 0.915) for x, z in outline]
    sweep([(x, top - 0.012, z) for x, z in inner], [(-0.012, -0.005), (0.012, -0.005), (0.012, 0.008), (-0.012, 0.003)], "felt", (0, 1, 0), closed=True)
    rail([(x * 1.063, z * 1.063) for x, z in outline], top - 0.034, 0.008, 0.008, "brass")
    apron = half - 0.07
    for s in (-1, 1):
        kit.box((0, top - 0.09, s * apron), (2 * apron, 0.1, 0.022), "walnut_x")
        kit.box((s * apron, top - 0.09, 0), (0.022, 0.1, 2 * apron), "walnut_z")
        kit.box((0, top - 0.136, s * apron), (2 * apron, 0.01, 0.028), "walnut_x")
        kit.box((s * apron, top - 0.136, 0), (0.028, 0.01, 2 * apron), "walnut_z")
        for t in (-1, 1):
            x, z = s * (half - 0.066), t * (half - 0.066)

            def sq(w):
                return [(x - w, z - w), (x + w, z - w), (x + w, z + w), (x - w, z + w)]
            kit.loft([(sq(0.034), top - 0.155), (sq(0.034), top - 0.036)], "walnut_y")
            kit.loft([(sq(0.034), top - 0.175), (sq(0.027), top - 0.165), (sq(0.034), top - 0.153)], "walnut_y")
            kit.loft([(sq(0.018), 0.05), (sq(0.034), top - 0.19), (sq(0.034), top - 0.178), (sq(0.027), top - 0.172)], "walnut_y")
            kit.loft([(sq(0.0175), 0.0), (sq(0.0205), 0.05), (sq(0.0225), 0.052), (sq(0.0225), 0.06), (sq(0.018), 0.06)], "brass")
    for x, z, color, count in ((-0.05, -0.32, "red", 4), (0.0, -0.345, "white", 8), (0.05, -0.33, "blue", 4), (0.01, -0.29, "red", 1),
                               (-0.31, -0.04, "red", 5), (-0.33, 0.01, "red", 1), (-0.27, 0.0, "blue", 1), (-0.285, 0.035, "white", 1),
                               (0.03, 0.25, "red", 6), (0.085, 0.24, "blue", 4), (-0.02, 0.265, "red", 1), (0.075, 0.29, "white", 1), (0.035, 0.31, "blue", 1)):
        chips(x, z, color, count, felt)
    with kit.group((0.29, top - 0.012, -0.12)):
        lathe([(0.0, 0.0), (0.05, 0.0), (0.056, 0.012), (0.056, 0.032), (0.046, 0.032), (0.04, 0.012), (0.0, 0.01)], "amber", sides=12)
        cigarette((0.0, 0.026, 0.005), (0.066, 0.044, -0.012))


# --- Vitrine --------------------------------------------------------------------------------------------------------------

def dish(x, y, z, radius, lean=None, under=False):
    """Une assiette à filet doré, à plat ou dressée contre le fond."""
    with kit.group((x, y + (radius if lean is not None else 0), z), (90 - lean, 0, 0) if lean is not None else (0, 0, 0)):
        r = radius
        if not under:
            lathe([(r * 0.93, 0.0145), (r * 0.68, 0.009), (r * 0.62, 0.007), (0.0, 0.007)], "porcelain", sides=14)
            lathe([(r * 0.99, 0.0158), (r * 0.93, 0.0145)], "gold", sides=14)
        lathe([(r * 0.6, 0.0), (r * 0.7, 0.006), (r, 0.013), (r * 0.99, 0.0158)], "porcelain", sides=14)


def display_cabinet():
    """Vitrine en noyer : deux portes vitrées à croisillons dorés, porcelaines et service à thé."""
    w, d, h = 1.06, 0.4, 1.8
    y0, y1 = 0.22, 1.62
    body = rounded(w, d, 0.035, 3)
    # Pieds, soubassement, corniche.
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * (w / 2 - 0.05), sz * (d / 2 - 0.05)

            def sq(a):
                return [(x - a, z - a), (x + a, z - a), (x + a, z + a), (x - a, z + a)]
            kit.loft([(sq(0.026), 0.03), (sq(0.04), 0.14)], "walnut_red_y")
            kit.loft([(sq(0.025), 0.0), (sq(0.029), 0.032), (sq(0.029), 0.04)], "brass")
    kit.extrude(rounded(w + 0.03, d + 0.03, 0.04, 3), 0.125, 0.19, "y", "walnut_red_x", bevel=0.008)
    kit.extrude(rounded(w + 0.01, d + 0.01, 0.038, 3), 0.185, y0, "y", "walnut_red_x", bevel=0.006)
    kit.extrude(rounded(w + 0.03, d + 0.03, 0.04, 3), y1, y1 + 0.02, "y", "walnut_red_x", bevel=0.004)
    layers = [(-0.01, y1 + 0.02), (0.012, y1 + 0.04), (0.02, y1 + 0.07), (0.012, y1 + 0.1), (-0.02, y1 + 0.13), (-0.06, y1 + 0.135)]
    kit.loft([(rounded(w + g, d + g, 0.04, 3), y) for g, y in layers], "walnut_red_x")
    kit.extrude(rounded(w - 0.07, d - 0.06, 0.03, 3), y1 + 0.13, h, "y", "walnut_red_x", bevel=0.004)
    # Le fond, les montants arrondis, les étagères.
    kit.box((0, (y0 + y1) / 2, -d / 2 + 0.012), (w - 0.03, y1 - y0, 0.02), "walnut_red_y")
    for sx in (-1, 1):
        kit.extrude([(sx * (w / 2) + px, d / 2 - 0.035 + pz) for px, pz in (((0.0, -0.045), (0.0, 0.0), (-sx * 0.01, 0.022), (-sx * 0.035, 0.035), (-sx * 0.075, 0.035), (-sx * 0.075, 0.01), (-sx * 0.03, -0.045)))],
                    y0, y1, "y", "walnut_red_y")
        kit.box((sx * (w / 2 - 0.016), (y0 + y1) / 2, -d / 2 + 0.03), (0.032, y1 - y0, 0.06), "walnut_red_y")
        kit.box((sx * (w / 2 - 0.012), y1 - 0.025, 0), (0.024, 0.05, d - 0.09), "walnut_red_x")
        kit.box((sx * (w / 2 - 0.012), y0 + 0.025, 0), (0.024, 0.05, d - 0.09), "walnut_red_x")
        kit.box((sx * (w / 2 - 0.012), (y0 + y1) / 2, 0), (0.004, y1 - y0 - 0.1, d - 0.12), "pane")
    shelves = [0.62, 0.95, 1.28]
    for y in shelves:
        kit.box((0, y, -0.012), (w - 0.05, 0.022, d - 0.08), "walnut_red_x", bevel=0.002, segments=1)
    # Les portes : cadre de noyer, filets de laiton, vitre, poignées à gradins.
    zf = d / 2 - 0.012
    span = w / 2 - 0.077
    for s in (-1, 1):
        cx = s * (span / 2 + 0.001)
        for dx in (-span / 2 + 0.022, span / 2 - 0.022):
            kit.box((cx + dx, (y0 + y1) / 2, zf), (0.044, y1 - y0 - 0.01, 0.026), "walnut_red_y", bevel=0.002, segments=1)
        for y in (y0 + 0.027, y1 - 0.027):
            kit.box((cx, y, zf), (span - 0.08, 0.044, 0.026), "walnut_red_x", bevel=0.002, segments=1)
        gx0, gx1, gy0, gy1 = cx - span / 2 + 0.05, cx + span / 2 - 0.05, y0 + 0.055, y1 - 0.055
        kit.box((cx, (y0 + y1) / 2, zf), (span - 0.09, y1 - y0 - 0.1, 0.004), "pane")
        for x in (gx0, gx1, gx0 + 0.085, gx1 - 0.085):
            kit.box((x, (gy0 + gy1) / 2, zf + 0.007), (0.009, gy1 - gy0, 0.01), "gold")
        for y in (gy0, gy1, gy0 + 0.085, gy1 - 0.085):
            kit.box((cx, y, zf + 0.007), (gx1 - gx0, 0.009, 0.01), "gold")
        hx = s * 0.024
        for width, height, z in ((0.02, 0.2, 0.0), (0.03, 0.17, 0.003), (0.014, 0.14, 0.018)):
            kit.box((hx, 0.93, zf + 0.015 + z), (width, height, 0.008), "gold", bevel=0.002, segments=1)
        for y in (0.88, 0.98):
            kit.box((hx, y, zf + 0.024), (0.012, 0.014, 0.02), "gold")
        for k, (reach, dy) in enumerate(((0.085, 0.06), (0.062, 0.035), (0.085, 0.0), (0.062, -0.035), (0.085, -0.06))):
            kit.box((hx + s * reach / 2, 0.93 + dy, zf + 0.0135), (reach, 0.005, 0.006), "gold")
        kit.box((hx + s * 0.086, 0.93, zf + 0.0135), (0.005, 0.125, 0.006), "gold")
        for y in (0.42, 0.93, 1.45):
            kit.cyl((s * (w / 2 - 0.072), y, d / 2 + 0.001), 0.006, 0.006, 0.07, "gold", 8)
    DETAIL[0] = 0.5
    # Les deux étagères du haut : assiettes dressées, piles, tasses.
    for level in (1, 2):
        y = shelves[level] + 0.011
        for x in (-0.34, -0.11, 0.12, 0.35):
            dish(x, y, -d / 2 + 0.06, 0.098, 12)
        for x, count, r in ((-0.36, 5, 0.085), (-0.12, 4, 0.078)):
            for k in range(count):
                dish(x, y + 0.0105 * k, 0.05, r, under=k < count - 1)
        cup(0.13, y, 0.05, 20, rim="gold")
        cup(0.33, y, 0.06, 20, rim="gold")
    y = shelves[0] + 0.011
    for x, z in ((-0.4, 0.06), (-0.27, -0.04), (0.4, 0.07)):
        cup(x, y, z, 30, rim="gold")
    tea_set(0.08, y, -0.02, 0.85)
    DETAIL[0] = 1.0


# --- Pilastre ---------------------------------------------------------------------------------------------------------------

def pilaster_deco():
    """Pilastre plat de 4,3 m : stuc crème, sept cannelures, base à gradins, chapiteau doré."""
    def block(y0, y1, w, d, material, bevel=0.004):
        kit.box((0, (y0 + y1) / 2, d / 2), (w, y1 - y0, d), material, bevel=bevel, segments=1)

    block(0.0, 0.2, 0.5, 0.11, "stucco")
    block(0.0, 0.2, 0.36, 0.125, "stucco")
    block(0.2, 0.225, 0.485, 0.107, "gold_soft", 0.003)
    block(0.2, 0.225, 0.352, 0.121, "gold_soft", 0.003)
    for k in range(3):
        block(0.225 + 0.028 * k, 0.253 + 0.028 * k, 0.468 - 0.02 * k, 0.1 - 0.006 * k, "stucco", 0.008)
    block(0.3, 3.8, 0.4, 0.07, "stucco", 0.006)
    # Le panneau central et ses cannelures aux bouts arrondis.
    width, face, count, r = 0.31, 0.084, 7, 0.0125
    pitch = width / (count + 0.35)
    low, high = 0.42, 3.68
    levels = [(0.3, 0.0), (low, 0.0), (low + r * 0.3, 0.7), (low + r, 1.0), (high - r, 1.0), (high - r * 0.3, 0.7), (high, 0.0), (3.8, 0.0)]
    rows = []
    for y, opening in levels:
        row = [(-width / 2, y, 0.06), (-width / 2, y, face)]
        for k in range(count):
            c = (k - (count - 1) / 2) * pitch
            for t in (-1.0, -0.62, 0.0, 0.62, 1.0):
                row.append((c + r * t * max(opening, 0.05), y, face - 0.011 * math.sqrt(1 - t * t) * opening))
        row += [(width / 2, y, face), (width / 2, y, 0.06)]
        rows.append(row)
    grid_surface(rows, "stucco")
    # Le chapiteau à gradins.
    for y0, y1, w, d in ((3.76, 3.79, 0.43, 0.1), (3.79, 3.92, 0.405, 0.088), (3.92, 3.95, 0.43, 0.108), (3.95, 4.06, 0.415, 0.1), (4.06, 4.12, 0.45, 0.12),
                         (4.12, 4.17, 0.48, 0.14), (4.17, 4.3, 0.51, 0.16)):
        block(y0, y1, w, d, "gold_soft", 0.005)
        if y0 >= 3.79:
            block(y0, y1, w - 0.13, d + 0.014, "gold_soft", 0.005)


# --- Banquette ---------------------------------------------------------------------------------------------------------------

def hall_bench():
    """Banquette de hall : noyer, velours vert capitonné, accoudoirs en rouleau, sabots de laiton."""
    length, depth, seat = 1.6, 0.44, 0.36
    inside = 0.68
    # La ceinture et ses filets.
    for z in (-depth / 2 + 0.014, depth / 2 - 0.014):
        kit.box((0, seat - 0.035, z), (2 * inside + 0.12, 0.07, 0.028), "walnut_x", bevel=0.003, segments=1)
        kit.box((0, seat - 0.066, z), (2 * inside + 0.12, 0.009, 0.034), "walnut_x")
        kit.box((0, seat - 0.004, z), (2 * inside + 0.12, 0.008, 0.033), "walnut_x")
    for x in (-inside - 0.045, inside + 0.045):
        kit.box((x, seat - 0.035, 0), (0.028, 0.07, depth - 0.03), "walnut_z")
    # Le coussin capitonné : des boutons en quinconce et des plis en losange.
    nx, nz = 80, 22
    width, deep, high = 2 * inside + 0.05, depth - 0.02, 0.085
    pitch_x, pitch_z = 0.152, 0.118
    buttons = [((i + (0.5 if j % 2 else 0.0)) * pitch_x, j * pitch_z) for j in range(-1, 2) for i in range(-5, 6)
               if abs((i + (0.5 if j % 2 else 0.0)) * pitch_x) < width / 2 - 0.05]
    rows = []
    for j in range(nz + 1):
        row = []
        for i in range(nx + 1):
            x, z = (i / nx - 0.5) * width, (j / nz - 0.5) * deep
            edge = min(width / 2 - abs(x), deep / 2 - abs(z))
            y = high * min(1.0, (max(edge, 0.0) / 0.03)) ** 0.4
            a, b = x / pitch_x + z / (2 * pitch_z), x / pitch_x - z / (2 * pitch_z)
            crease = min(abs(a - round(a)), abs(b - round(b)))
            near = min(math.hypot(x - bx, z - bz) for bx, bz in buttons)
            inner = min(max((edge - 0.012) / 0.03, 0.0), 1.0)
            y += inner * (0.024 * min(crease / 0.3, 1.0) ** 0.6 - 0.014 - 0.022 * math.exp(-(near / 0.022) ** 2))
            row.append((x, seat + max(y, 0.0), -z))
        rows.append(row)
    grid_surface(rows, "velvet_green")
    kit.box((0, seat + 0.012, 0), (width - 0.004, 0.03, deep - 0.004), "velvet_green", bevel=0.008)
    rail(rounded(width, deep, 0.02, 2), seat + 0.062, 0.009, 0.009, "velvet_green")
    for bx, bz in buttons:
        kit.sphere((bx, seat + high - 0.018, bz), 0.0095, "velvet_green", (1, 0.6, 1), 8, 5)
    # Les accoudoirs : un montant qui s'évase et finit en rouleau.
    for s in (-1, 1):
        curve = spline([(inside + 0.032, seat - 0.02), (inside + 0.036, seat + 0.07), (inside + 0.055, seat + 0.15), (inside + 0.09, seat + 0.2)], 4)
        for z in (-depth / 2 + 0.012, depth / 2 - 0.012):
            sweep([(s * x, y, z) for x, y in curve], bar(0.036, 0.026), "walnut_y", (0, 0, 1), bevel=0.002)
            kit.cyl((s * (inside + 0.098), seat + 0.198, z), 0.032, 0.032, 0.028, "walnut_x", 18, (90, 0, 0), bevel=0.003)
            kit.cyl((s * (inside + 0.098), seat + 0.198, z + math.copysign(0.015, z)), 0.013, 0.013, 0.004, "brass", 12, (90, 0, 0))
            sweep([(s * x, y, z + math.copysign(0.0135, z)) for x, y in curve], bar(0.004, 0.003), "brass", (0, 0, 1))
        panel = [[(s * (x - 0.012), y, z) for z in (depth / 2 - 0.024, -depth / 2 + 0.024)] for x, y in curve]
        outer = [[(s * (x + 0.012), y, z) for z in (depth / 2 - 0.024, -depth / 2 + 0.024)] for x, y in curve]
        grid_surface(panel if s < 0 else [list(reversed(r)) for r in panel], "velvet_green")
        grid_surface(outer if s > 0 else [list(reversed(r)) for r in outer], "walnut_z")
        kit.cyl((s * (inside + 0.078), seat + 0.202, 0), 0.042, 0.042, depth - 0.052, "velvet_green", 20, (90, 0, 0), bevel=0.006)
    # Six pieds sabre.
    for x, lean in ((-inside - 0.03, -1), (0.0, 0), (inside + 0.03, 1)):
        for t in (-1, 1):
            z = t * (depth / 2 - 0.016)
            path = spline([(x, seat - 0.02, z), (x, 0.24, z), (x + lean * 0.006, 0.12, z + t * 0.012), (x + lean * 0.022, 0.05, z + t * 0.03)], 3)
            n = len(path) - 1
            sweep([(p[0], p[1], p[2]) for p in path], bar(1.0, 1.0), "walnut_y", (1, 0, 0), scales=[(0.046 - 0.016 * i / n, 0.046 - 0.014 * i / n) for i in range(n + 1)], bevel=0.0)
            fx, fz = x + lean * 0.022, z + t * 0.03
            kit.loft([([(fx + lean * 0.012 + a * q, fz + t * 0.012 + b * q) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], 0.0) if y == 0 else
                      ([(fx + a * q, fz + b * q) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], y) for q, y in ((0.0145, 0.0), (0.0175, 0.05), (0.02, 0.052), (0.02, 0.06))], "brass")


# --- Porte-parapluies -----------------------------------------------------------------------------------------------------------

def stand_panel():
    """Les panneaux d'émail noir et leurs grecques dorées (les deux faces ont le même dessin)."""
    c = Canvas(0.36, 0.09, "#19191c", 1600, -0.18, 0.44)
    gold = "#c39a50"
    for s in (-1, 1):
        for y in (0.458, 0.472, 0.486, 0.5, 0.514):
            c.line([(s * 0.092, y), (s * 0.15, y)], 0.0046, gold)
        c.line([(s * 0.09, 0.448), (s * 0.09, 0.524)], 0.0055, gold)
    return c


def stand_side():
    c = Canvas(0.26, 0.13, "#19191c", 1600, -0.13, 0.40)
    gold = "#c39a50"
    c.line([(-0.032, 0.52), (-0.032, 0.452), (0.0, 0.42), (0.032, 0.452), (0.032, 0.52)], 0.006, gold)
    for s in (-1, 1):
        c.line([(s * 0.1, 0.505), (s * 0.052, 0.505), (s * 0.052, 0.46), (s * 0.1, 0.46), (s * 0.1, 0.483), (s * 0.072, 0.483)], 0.0055, gold)
        c.line([(s * 0.013, 0.52), (s * 0.013, 0.452)], 0.005, gold)
    return c


painted("stand_front", stand_panel, "z", "gloss", edges=0.0, weight=1.6)
painted("stand_side", stand_side, "x", "gloss", edges=0.0, weight=1.6)


def umbrella(points, cloth_material, band, handle, hook, radius=0.034):
    """Un parapluie fermé qui suit l'axe points = (bas, haut de la toile), avec une poignée courbée."""
    a, b = (np.array(p, float) for p in points)
    axis = b - a
    length = np.linalg.norm(axis)
    axis /= length
    lean = (math.degrees(math.asin(axis[2])), 0, -math.degrees(math.asin(axis[0])))
    with kit.group(tuple(a), lean):
        lathe([(0.0, -0.075), (0.0055, -0.074), (0.006, -0.055)], "brass", sides=8)
        lathe([(0.006, -0.056), (0.0065, 0.0)], handle, sides=8)
        lathe([(0.007, -0.006), (0.0095, 0.0), (0.0085, 0.012)], "brass", sides=8)
        # La toile roulée : huit plis qui tournent, plus larges vers le haut.
        rows = []
        n = 32
        for t in np.linspace(0, 1, 15):
            wide = np.interp(t, [0, 0.12, 0.55, 0.72, 0.86, 1.0], [0.009, 0.015, 0.028, 0.026, radius * 1.5, 0.013])
            deep = np.interp(t, [0, 0.6, 0.72, 0.88, 1.0], [0.12, 0.17, 0.1, 0.3, 0.15])
            row = []
            for k in range(n):
                angle = 2 * PI * k / n
                saw = ((angle * 8 / (2 * PI)) % 1.0)
                r = wide * (1 - deep + deep * 1.5 * saw)
                row.append((r * math.cos(-angle + 1.7 * t), length * t, r * math.sin(-angle + 1.7 * t)))
            rows.append(row)
        grid_surface(rows, cloth_material, closed=True)
        lathe([(0.0262, length * 0.695), (0.0268, length * 0.7), (0.0268, length * 0.75), (0.0262, length * 0.755)], band, sides=16)
        for k in range(8):
            angle = 2 * PI * k / 8
            kit.tube([(0.02 * math.cos(angle), length * 0.93, 0.02 * math.sin(angle)), (0.0165 * math.cos(angle), length * 1.035, 0.0165 * math.sin(angle))], 0.0016, "brass", smooth=False, bevel_resolution=0)
        lathe([(0.0055, length * 0.97), (0.006, length + 0.04)], "brass", sides=8)
        lathe([(0.011, length + 0.035), (0.0125, length + 0.04), (0.0125, length + 0.055), (0.011, length + 0.06)], "brass", sides=12)
        top = length + 0.055
        path = [(0, top, 0), (0, top + 0.09, 0)] + [(hook * (0.042 - 0.042 * math.cos(PI * k / 11)), top + 0.09 + 0.045 * math.sin(PI * k / 11), 0) for k in range(1, 12)]
        path.append((hook * 0.088, top + 0.07, 0))
        section = [(0.0095 * math.cos(2 * PI * k / 10), 0.0095 * math.sin(2 * PI * k / 10)) for k in range(10)]
        sweep(path, section, handle)


def umbrella_stand():
    """Porte-parapluies en laiton et émail noir : deux parapluies et une canne à pommeau doré."""
    w, d = 0.34, 0.235
    kit.box((0, 0.02, 0), (w + 0.09, 0.022, d + 0.09), "brass", bevel=0.003)
    for sx in (-1, 1):
        for sz in (-1, 1):
            kit.box((sx * (w / 2 + 0.0), 0.008, sz * (d / 2 + 0.0)), (0.1, 0.017, 0.1), "brass", bevel=0.003)
    for k in range(3):
        kit.box((0, 0.04 + 0.018 * k, 0), (w + 0.08 - 0.022 * k, 0.02, d + 0.08 - 0.022 * k), "black_lacquer", bevel=0.003)
    for k in range(5):
        hh = (0.034, 0.042, 0.05, 0.042, 0.034)[k]
        kit.box((-0.052 + 0.026 * k, 0.03 + hh / 2, d / 2 + 0.036), (0.024, hh, 0.014), "brass", bevel=0.002)
    base = 0.084
    rail([(-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2)], base + 0.006, 0.018, 0.014, "brass")
    kit.box((0, base - 0.002, 0), (w - 0.02, 0.006, d - 0.02), "black_lacquer")
    top = 0.6
    for sx in (-1, 1):
        for sz in (-1, 1):
            kit.box((sx * w / 2, (base + top) / 2, sz * d / 2), (0.019, top - base, 0.019), "brass", bevel=0.002)
    for y in (0.6, 0.53, 0.442):
        rail([(-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2)], y, 0.016, 0.014, "brass")
    for s in (-1, 1):
        kit.box((0, 0.486, s * d / 2), (w - 0.012, 0.08, 0.008), "stand_front")
        kit.box((s * w / 2, 0.486, 0), (0.008, 0.08, d - 0.012), "stand_side")
        kit.extrude([(-0.03, 0.44), (0.0, 0.41), (0.03, 0.44)], s * w / 2 - 0.004, s * w / 2 + 0.004, "x", "stand_side")
        for k in range(4):
            z = -0.066 + 0.044 * k
            kit.box((s * w / 2, 0.265, z), (0.009, 0.352, 0.011), "brass")
    for sx in (-1, 1):
        for sz in (-1, 1):
            kit.ring((sx * 0.082, top, sz * 0.056), 0.049, 0.0065, "brass", 22, section=4)
    kit.box((0, top, 0), (0.014, 0.013, d), "brass")
    kit.box((0, top, 0), (w, 0.013, 0.014), "brass")
    umbrella(((-0.03, 0.162, 0.056), (-0.088, 0.66, 0.058)), "umbrella_navy", "umbrella_navy", "cane_handle", -1)
    umbrella(((0.045, 0.162, -0.03), (0.004, 0.68, -0.07)), "umbrella_wine", "umbrella_green", "horn", 1)
    # La canne.
    kit.tube([(0.055, 0.1, 0.03), (0.13, 0.735, 0.056)], 0.0088, "cane_dark", smooth=False, bevel_resolution=2)
    kit.tube([(0.0535, 0.088, 0.0295), (0.0565, 0.112, 0.0305)], 0.0108, "rubber", smooth=False, bevel_resolution=2)
    kit.tube([(0.1275, 0.714, 0.055), (0.1315, 0.75, 0.0565)], 0.0115, "brass", smooth=False, bevel_resolution=2)
    path = spline([(0.092, 0.772, 0.057), (0.108, 0.755, 0.057), (0.134, 0.752, 0.057), (0.168, 0.754, 0.057), (0.192, 0.732, 0.057)], 4)
    n = len(path) - 1
    section = [(math.cos(2 * PI * k / 10), math.sin(2 * PI * k / 10)) for k in range(10)]
    sweep(path, section, "gold", scales=[(0.0065 + 0.007 * math.sin(PI * min(i / n * 1.25 + 0.05, 1)),) * 2 for i in range(n + 1)])


# --- Piédestal ---------------------------------------------------------------------------------------------------------------------

def pedestal_marble():
    """Colonne-piédestal en marbre vert veiné : fût cannelé, bagues et plateau bordé de laiton."""
    def sq(y0, y1, w, material, bevel=0.004):
        kit.box((0, (y0 + y1) / 2, 0), (w, y1 - y0, w), material, bevel=bevel, segments=2)

    sq(0.0, 0.085, 0.36, "marble_green")
    sq(0.085, 0.113, 0.325, "marble_green")
    sq(0.113, 0.15, 0.285, "marble_green")
    lathe([(0.0, 0.148), (0.122, 0.148), (0.134, 0.156), (0.136, 0.17), (0.128, 0.184), (0.112, 0.19), (0.114, 0.2), (0.106, 0.208), (0.0, 0.208)], "gold", sides=40)
    # Seize cannelures aux bouts arrondis.
    count, per = 16, 6
    radius = 0.104
    rows = []
    for y, opening in ((0.2, 0.0), (0.24, 0.0), (0.246, 0.7), (0.262, 1.0), (0.858, 1.0), (0.874, 0.7), (0.88, 0.0), (0.92, 0.0)):
        row = []
        for k in range(count):
            for t in (-0.98, -0.7, -0.25, 0.25, 0.7, 0.98):
                a = 2 * PI * (k + 0.5 + t * 0.4) / count
                r = radius - 0.0135 * math.sqrt(1 - t * t) * opening
                row.append((r * math.cos(-a), y, r * math.sin(-a)))
        rows.append(row)
    grid_surface(rows, "marble_green", closed=True)
    kit.ring((0, 0.918, 0), 0.107, 0.0095, "gold", 40, section=8)
    lathe([(0.0, 0.92), (0.1, 0.92), (0.102, 0.945), (0.125, 0.972), (0.128, 0.98), (0.0, 0.98)], "marble_green", sides=40)
    sq(0.978, 1.024, 0.3, "marble_green")
    sq(1.024, 1.04, 0.335, "gold")
    sq(1.04, 1.094, 0.365, "gold", 0.007)
    kit.box((0, 1.094, 0), (0.325, 0.012, 0.325), "marble_green", bevel=0.001, segments=1)


# id : (fonction, direction de la caméra de l'aperçu : la vue de l'image de référence, taille de la texture)
MODELS = {
    "serving_trolley": (serving_trolley, (-0.5, 0.62, 1.0), 1024),
    "table_setting": (table_setting, (0.0, 1.0, 1.0), 1024),
    "candelabra": (candelabra, (0.0, 0.3, 1.0), 1024),
    "sideboard_deco": (sideboard_deco, (-0.42, 0.38, 1.0), 2048),
    "bandstand_sunburst": (bandstand_sunburst, (-0.45, 0.2, 1.0), 1024),
    "mirror_tall": (mirror_tall, (-0.55, 0.1, 1.0), 1024),
    "champagne_buffet": (champagne_buffet, (-0.4, 0.42, 1.0), 1024),
    "chair_ballroom": (chair_ballroom, (0.5, 0.36, 1.0), 1024),
    "cocktail_table": (cocktail_table, (0.0, 0.5, 1.0), 1024),
    "card_table": (card_table, (-0.8, 0.75, 0.75), 2048),
    "display_cabinet": (display_cabinet, (0.4, 0.3, 1.0), 2048),
    "pilaster_deco": (pilaster_deco, (0.45, 0.02, 1.0), 1024),
    "hall_bench": (hall_bench, (-0.42, 0.42, 1.0), 1024),
    "umbrella_stand": (umbrella_stand, (0.45, 0.45, 1.0), 1024),
    "pedestal_marble": (pedestal_marble, (0.8, 0.62, 0.8), 1024),
}


if __name__ == "__main__":
    run(MODELS)
