"""Modélise les objets du lot 6 (serre, jardin, garage) d'après leurs images.

Treize modèles : table de rempotage, fauteuil et table de rotin, oranger en caisse, orchidées, vase
Médicis, balustrade, if taillé, table et chaises de jardin, brouette, établi, bidon d'essence, pile de
pneus (elle n'a pas d'image : d'après sa description). La statue de jardin est une sculpture :
make_sculptures.py. Mêmes outils que les lots 2 à 5. Chaque modèle brut est écrit dans
sources/models/<id>/<id>.glb ; il passe ensuite par clean_asset.py (docs/pipeline_assets.md).

Lancement (Git Bash) :
  "/c/Program Files/Blender Foundation/Blender 5.0/blender.exe" -b --factory-startup \\
    --python tools/blender/make_decor_lot6.py -- [--only garden_urn,jerrycan] [--preview <dossier>] [--fast]
"""

import math
import os
import sys

import bmesh
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import make_props as kit  # noqa: E402
from decor_kit import (Canvas, bar, define, glass, grid_surface, lathe, linear, marble, metal, painted,  # noqa: E402
                       plain, run, spline, sweep, wood)
from make_decor_lot2 import rounded  # noqa: E402 (et toutes les matières du lot 2)
from make_decor_lot3 import drawer, modelled  # noqa: E402 (et toutes celles du lot 3)
from make_decor_lot4 import pillow, skin  # noqa: E402 (et toutes celles du lot 4)
from make_decor_lot5 import handle, knurled, notched  # noqa: E402 (et toutes celles du lot 5)

PI = math.pi


# --- Matières --------------------------------------------------------------------------------------------

def aged_stone(base, second, dark, moss):
    """Une pierre usée : des nuages, des piqûres, des coulures, un peu de mousse en bas."""
    def color(n):
        cloud = n.ramp(n.noise(5.0, 6.0, None, 0.4), [(0.3, linear(second)), (0.66, linear(base))])
        pits = n.ramp(n.noise(42.0, 3.0), [(0.27, 0.32), (0.36, 0.0)])
        cloud = n.mix(pits, cloud, linear(dark))
        streaks = n.ramp(n.noise(1.0, 4.0, n.stretched((9.0, 9.0, 1.6)), 0.6), [(0.52, 0.0), (0.72, 0.4)])
        cloud = n.mix(streaks, cloud, linear(dark))
        if moss:
            height = n.node("ShaderNodeSeparateXYZ", {0: n.position()}).outputs[2]
            low = n.ramp(height, [(0.0, 0.8), (0.13, 0.12), (0.3, 0.0)])
            spots = n.ramp(n.noise(11.0, 4.0), [(0.42, 0.0), (0.58, 1.0)])
            cloud = n.mix(n.math("MULTIPLY", low, spots), cloud, linear(moss))
        return cloud
    return color


def grooved(base, count, shift, dark, depth=0.75):
    """Une matière dont les cannelures sont ombrées : count creux le long du tour (l'image de turned)."""
    def color(n):
        u = n.node("ShaderNodeSeparateXYZ", {0: n.node("ShaderNodeUVMap", uv_map="src").outputs[0]}).outputs[0]
        phase = n.math("FRACT", n.math("MULTIPLY_ADD", u, float(count), shift))
        return n.mix(n.ramp(phase, [(0.24, 0.0), (0.42, depth * 0.45), (0.5, depth), (0.58, depth * 0.45), (0.76, 0.0)]), base(n), linear(dark))
    return color


for _axis in "xyz":
    wood("potting_" + _axis, "#8a5e40", "#a97a55", _axis, edges=0.28)
    wood("bench_" + _axis, "#6b4632", "#886045", _axis, edges=0.32)
    wood("barrow_" + _axis, "#8a6a4a", "#aa8963", _axis, edges=0.35)
    wood("crate_" + _axis, "#86683f", "#a48554", _axis, edges=0.3)
    wood("white_paint_" + _axis, "#dedcd4", "#efede7", _axis, edges=0.12)
define("urn_stone", "matte", aged_stone("#d6cab7", "#c2b39d", "#9c8c76", None), edges=0.35, cavity=1.5)
_urn_color = aged_stone("#d6cab7", "#c2b39d", "#9c8c76", None)
define("urn_lobes", "matte", grooved(_urn_color, 20, 0.0, "#8a7861"), edges=0.2, cavity=1.3)
define("urn_flutes", "matte", grooved(_urn_color, 20, 0.5, "#8a7861"), edges=0.2, cavity=1.3)
define("celadon_flutes", "gloss", grooved(lambda n: linear("#a6b9ab"), 20, 0.5, "#7d9a8b"), edges=0.2, cavity=1.3)
define("rail_stone", "matte", aged_stone("#d8cebe", "#c8bba8", "#a59681", None), edges=0.35, cavity=1.5)
plain("soil", "#4a3022", "matte", variation=0.22, edges=0.0)
plain("soil_light", "#6b4934", "matte", variation=0.2, edges=0.0)
plain("terracotta", "#bb6b49", "matte", variation=0.09, edges=0.25)
plain("terracotta_dark", "#7c422d", "matte", variation=0.08, edges=0.0)
plain("stem_green", "#4f7a35", "matte", variation=0.12, edges=0.0)
plain("vine", "#6a4c33", "matte", variation=0.12, edges=0.0)
plain("bark", "#7b5b45", "matte", variation=0.16, edges=0.15)
plain("orange_fruit", "#ea8a1e", "satin", variation=0.07, edges=0.0, cavity=0.7)
plain("blossom", "#f3f0e2", "matte", variation=0.03, edges=0.0, cavity=0.5)
plain("blossom_heart", "#e2b04a", "matte", variation=0.05, edges=0.0, cavity=0.3)
plain("bud_green", "#c3c98e", "satin", variation=0.08, edges=0.0, cavity=0.6)
plain("root", "#a9aa92", "matte", variation=0.1, edges=0.0)
plain("bamboo", "#a87c4e", "satin", variation=0.1, edges=0.0)
plain("wire_black", "#33302d", "matte", variation=0.05, edges=0.0)
plain("celadon", "#a6b9ab", "gloss", variation=0.03, edges=0.35, cavity=1.5)
plain("garden_green", "#33614a", "satin", variation=0.05, edges=0.5)
plain("cane_foot", "#c9c4b8", "satin", variation=0.04, edges=0.2)
plain("olive", "#5f6038", "satin", variation=0.05, edges=0.35, cavity=1.2)
plain("olive_dark", "#474828", "satin", variation=0.05, edges=0.0)
metal("old_brass", "#7f6a48", contrast=0.6, edges=0.4)
metal("vice_iron", "#4d4d50", contrast=0.55, edges=0.45)
metal("tool_steel", "#a3a5a6", contrast=0.6, edges=0.35)
metal("oil_tin", "#a3a196", contrast=0.6, edges=0.3)
metal("tyre_iron", "#55524f", contrast=0.5, edges=0.45)
plain("grip_black", "#33343a", "satin", variation=0.04, edges=0.3)
plain("rust_red", "#a7533a", "satin", variation=0.14, edges=0.1)
plain("rag", "#b8ad97", "matte", variation=0.08, edges=0.15, cavity=1.2)
plain("burlap", "#a08562", "matte", variation=0.12, edges=0.2, cavity=1.2)
plain("tire_rubber", "#33322f", "matte", variation=0.09, edges=0.4)
plain("tire_deep", "#191817", "matte", variation=0.05, edges=0.0)
glass("table_glass", "#bcd6cf", 0.3)
plain("glass_edge", "#4f7d6e", "gloss", variation=0.02, edges=0.0)
marble("maple_floor", "#8a4f28", "#6d3d20", "#b5762f", scale=9.0, finish="matte", bold=0.8)


def leaf_canvas(base, tip, rib):
    """Une feuille : u en travers (0 : la nervure), v de la queue à la pointe."""
    def paint():
        c = Canvas(0.1, 0.1, base, 640, -0.05, 0.0)
        c.cover(np.clip(c.y / 0.1 * 1.1 - 0.15, 0, 1) * 0.85, tip)
        c.cover(np.clip(1.0 - np.abs(c.x) / 0.006, 0, 1) * 0.75, rib)
        return c
    return paint


for _name, _base, _tip, _rib in (("ivy_a", "#2f6b33", "#478a3f", "#8fb86a"), ("ivy_b", "#3f7f3a", "#5f9f48", "#a5c878"), ("ivy_c", "#558f42", "#86b757", "#bcd68a"),
                                 ("citrus_a", "#2c5f2f", "#3f7f3b", "#7faa58"), ("citrus_b", "#3a7638", "#5c9a47", "#9cc46c"), ("citrus_c", "#4e8a40", "#78ae52", "#b4d17e"),
                                 ("orchid_leaf", "#2f6a34", "#4f8d44", "#7fb05c"),
                                 ("yew_a", "#1f4a2a", "#2f6a33", "#2f6a33"), ("yew_b", "#2f6431", "#4c8438", "#4c8438"),
                                 ("maple_a", "#b5532a", "#d56c2c", "#8c3d20"), ("maple_b", "#c98a2e", "#dcaa3e", "#9a6424"), ("maple_c", "#9a4a2a", "#b95f35", "#74361f"),
                                 ("seedling", "#4d8a37", "#7fb54a", "#a9cf70")):
    painted(_name, leaf_canvas(_base, _tip, _rib), "uv", "matte", edges=0.0, cavity=0.75)


# --- Outils ------------------------------------------------------------------------------------------------

IVY = [(0.0, 0.02), (0.3, -0.12), (0.52, 0.12), (0.34, 0.3), (0.42, 0.55), (0.2, 0.58), (0.0, 1.0)]
MAPLE = [(0.0, 0.0), (0.2, -0.08), (0.24, 0.1), (0.56, 0.12), (0.4, 0.32), (0.66, 0.62), (0.36, 0.56), (0.26, 0.6), (0.24, 0.8), (0.12, 0.74), (0.0, 1.05)]
CITRUS_LEAF = [(0.0, 0.0), (0.24, 0.32), (0.21, 0.68), (0.0, 1.0)]
PLAIN_LEAF = [(0.0, 0.0), (0.4, 0.3), (0.42, 0.55), (0.0, 1.0)]
SHORT_LEAF = [(0.0, 0.0), (0.45, 0.42), (0.0, 1.0)]


def unit(v):
    v = np.array(v, float)
    return v / max(np.linalg.norm(v), 1e-9)


class Leaves:
    """Beaucoup de feuilles plates dans un seul maillage, une matière par teinte. Chaque feuille est
    pliée le long de sa nervure et se voit des deux côtés."""

    def __init__(self, *materials):
        self.kinds = [(m, bmesh.new()) for m in materials]
        self.layers = [bm.loops.layers.uv.new("src") for _, bm in self.kinds]

    def add(self, kind, half, at, way, up, size, wide=1.0, fold=0.25, droop=0.0, both=True):
        """half : le contour d'une moitié [(écart à la nervure, avancée)], de la queue à la pointe."""
        kind %= len(self.kinds)
        bm, layer = self.kinds[kind][1], self.layers[kind]
        at, way = np.array(at, float), unit(way)
        side = unit(np.cross(way, up))
        top = np.cross(side, way)
        for s in (1, -1):
            points, uvs = [], []
            for a, b in half:
                p = at + way * b * size + side * s * a * size * wide + top * (abs(a) * fold * wide - droop * b * b) * size
                points.append(tuple(p))
                uvs.append((s * a * 0.08, max(b, 0.0) * 0.095))
            for order in ((1, -1) if both else (1,)):
                keep = list(range(len(points)))
                if order < 0 and len(points) > 4:
                    # Le dos, qu'on voit peu, n'a que les grandes lignes de la feuille.
                    keep = [0, len(points) // 3, len(points) * 2 // 3, len(points) - 1]
                if order * s < 0:
                    keep = keep[::-1]
                face = bm.faces.new([bm.verts.new(points[i]) for i in keep])
                for loop, i in zip(face.loops, keep):
                    loop[layer].uv = uvs[i]

    def finish(self):
        for name, bm in self.kinds:
            if len(bm.faces):
                kit._add(bm, name, kit.godot_matrix())
            else:
                bm.free()


def beam(a, b, width, height, material, bevel=0.0):
    """Une poutre droite de a à b."""
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    length = float(np.linalg.norm(d))
    yaw, pitch = math.degrees(math.atan2(-d[2], d[0])), math.degrees(math.atan2(d[1], math.hypot(d[0], d[2])))
    return kit.box(tuple((a + b) / 2), (length, height, width), material, bevel=bevel, segments=1, rot=(0, yaw, pitch))


def pipe(points, radius, material, sides=6, uv=False, closed=False):
    """Un tube le long d'une courbe quelconque ; uv : l'image suit la longueur (u) et le tour (v)."""
    path = [np.array(p, float) for p in points]
    n = len(path)
    radii = [radius] * n if np.ndim(radius) == 0 else list(np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(radius)), radius))
    tangents = []
    for i in range(n):
        before, after = path[(i - 1) % n if closed else max(i - 1, 0)], path[(i + 1) % n if closed else min(i + 1, n - 1)]
        tangents.append(unit(after - before))
    normal = unit(np.cross(tangents[0], (0.123, 1.0, 0.077) if abs(tangents[0][1]) < 0.9 else (1.0, 0.1, 0.0)))
    rows, uvs, along = [], [], 0.0
    for i in range(n):
        normal = unit(normal - tangents[i] * float(normal @ tangents[i]))
        other = np.cross(tangents[i], normal)
        if i:
            along += float(np.linalg.norm(path[i] - path[i - 1]))
        rows.append([tuple(path[i] + (normal * math.cos(2 * PI * k / sides) + other * math.sin(2 * PI * k / sides)) * radii[i]) for k in range(sides)])
        uvs.append([(along, 2 * PI * radii[i] * k / sides) for k in range(sides + 1)])
    if closed:
        rows.append(rows[0])
        uvs.append([(along + float(np.linalg.norm(path[0] - path[-1])), v) for _, v in uvs[0]])
    return grid_surface(rows, material, uvs if uv else None, closed=True)


def turned(profile, material, center=(0, 0, 0), sides=32, wave=None, uv=1.0):
    """Une forme tournée dont le rayon peut onduler : wave(angle, hauteur, rayon). Profil du haut vers le bas,
    l'extérieur dehors. L'image suit le tour (u) et le profil (v)."""
    cx, cy, cz = center
    rows, uvs, along = [], [], 0.0
    for i, (r, y) in enumerate(profile):
        if i:
            along += math.hypot(r - profile[i - 1][0], y - profile[i - 1][1])
        row = []
        for k in range(sides):
            a = 2 * PI * k / sides
            rr = r + (wave(a, y, r) if wave else 0.0)
            row.append((cx + rr * math.cos(a), cy + y, cz + rr * math.sin(a)))
        rows.append(row)
        uvs.append([(uv * k / sides, along) for k in range(sides + 1)])
    return grid_surface(rows, material, uvs, closed=True)


def hexa(corners, thickness, material):
    """Une planche : quatre coins (vus de dehors) et une épaisseur vers l'intérieur."""
    p = [np.array(c, float) for c in corners]
    inward = -unit(np.cross(p[1] - p[0], p[3] - p[0])) * thickness
    bm = bmesh.new()
    front, back = [bm.verts.new(tuple(q)) for q in p], [bm.verts.new(tuple(q + inward)) for q in p]
    bm.faces.new(front)
    bm.faces.new(back[::-1])
    for k in range(4):
        m = (k + 1) % 4
        bm.faces.new((front[k], back[k], back[m], front[m]))
    return kit._add(bm, material, kit.godot_matrix(), recalc=True)


def square_block(layers, material, bevel=0.0):
    """Des dalles carrées empilées : [(demi-côté, bas, haut), ...]."""
    for half, y0, y1 in layers:
        kit.box((0, (y0 + y1) / 2, 0), (half * 2, y1 - y0, half * 2), material, bevel=bevel, segments=1)


def four_faces():
    """Répète un décor sur les quatre faces d'un bloc carré."""
    for k in range(4):
        with kit.group((0, 0, 0), (0, 90 * k, 0)):
            yield k


def flower_pot(x, y, z, r, material="terracotta", saucer=False, full=True):
    """Un pot de terre cuite, r : le rayon du bord."""
    if saucer:
        lathe([(0.0, 0.0), (r * 0.85, 0.0), (r * 1.0, r * 0.2), (r * 0.93, r * 0.2), (0.0, r * 0.08)], material, (x, y, z), 18)
        y += r * 0.09
    lathe([(0.0, 0.0), (r * 0.62, 0.0), (r * 0.86, r * 1.18), (r, r * 1.2), (r * 1.03, r * 1.62), (r * 0.9, r * 1.62), (r * 0.8, r * 1.2)], material, (x, y, z), 18)
    lathe([(r * 0.8, r * 1.2), (0.0, r * 1.2)], "terracotta_dark" if not full else "soil", (x, y, z), 18)


# --- Bidon d'essence --------------------------------------------------------------------------------------------

def jerrycan():
    """Un bidon rectangulaire vert olive : croix emboutie, poignée plate, bouchon de laiton à levier."""
    w, d, h = 0.32, 0.155, 0.385
    m = "olive"

    def around(grow, y):
        return rounded(w + 2 * grow, d + 2 * grow, 0.04 + grow, 5), y
    skin([around(-0.01, h - 0.006), around(-0.0045, h - 0.005), around(-0.003, h + 0.004), around(0.0025, h + 0.0045), around(0.0045, h - 0.001), around(0.0035, h - 0.009),
          around(0.0, h - 0.013), around(0.0, 0.016), around(0.004, 0.011), around(0.005, 0.004), around(0.002, 0.0)], m, cap_top=True, cap_bottom=True)
    # L'embouti : quatre bras qui se rejoignent autour d'un carré.
    tip, half = (0.098, 0.13), 0.0135
    way = unit((tip[0] - 0.02, tip[1] - 0.03, 0))
    right = (way[1], -way[0])
    turn = math.atan2(way[1], way[0])
    quarter = [(0.044, 0.024)] + [(tip[0] + half * math.cos(turn - PI / 2 + PI * k / 5), tip[1] + half * math.sin(turn - PI / 2 + PI * k / 5)) for k in range(6)] + [(0.021, 0.05)]
    del right
    cross = quarter + [(-x, y) for x, y in quarter[::-1]] + [(-x, -y) for x, y in quarter] + [(x, -y) for x, y in quarter[::-1]]
    for turn in (0, 180):
        with kit.group((0, 0.195, 0), (0, turn, 0)):
            z = d / 2
            grown = [(x * 1.02 + math.copysign(0.0035, x), y * 1.01 + math.copysign(0.0035, y)) for x, y in cross]
            kit.extrude(grown, z - 0.003, z + 0.0008, "z", "olive_dark")
            kit.extrude(cross, z - 0.003, z + 0.0052, "z", m, bevel=0.0022, segments=1)
            kit.box((0, 0, z + 0.0035), (0.058, 0.064, 0.0045), "olive_dark", bevel=0.001, segments=1)
            kit.box((0, 0, z + 0.0045), (0.05, 0.056, 0.007), m, bevel=0.0025, segments=1)
    # Le goulot, le bouchon moleté et son levier.
    x0 = -0.105
    lathe([(0.0, 0.0), (0.04, 0.0), (0.0385, 0.008), (0.034, 0.012), (0.034, 0.03), (0.0, 0.03)], m, (x0, h - 0.004, 0), 20)
    for y in (0.012, 0.0195):
        kit.ring((x0, h + y, 0), 0.0345, 0.0032, "old_brass", 20, section=5)
    knurled((x0, h + 0.026, 0), 0.0385, 0.022, "old_brass", (0, 0, 0), 26)
    for k in range(26):
        a = 2 * PI * k / 26
        kit.box((x0 + 0.0385 * math.cos(a), h + 0.037, 0.0385 * math.sin(a)), (0.0035, 0.015, 0.0035), "old_brass", rot=(0, -math.degrees(a), 0))
    lathe([(0.013, 0.0), (0.013, 0.006), (0.0085, 0.0095), (0.0, 0.0095)], "old_brass", (x0, h + 0.05, 0), 12)
    kit.box((x0, h + 0.0597, 0), (0.016, 0.001, 0.0028), "gap", rot=(0, 30, 0))
    sweep(spline([(x0 + 0.008, h + 0.052, 0.0), (x0 + 0.03, h + 0.056, 0), (x0 + 0.05, h + 0.07, 0), (x0 + 0.068, h + 0.066, 0), (x0 + 0.08, h + 0.056, 0)], 4), bar(0.0035, 0.014), "old_brass", (0, 0, 1))
    kit.cyl((x0 + 0.083, h + 0.056, 0), 0.0065, 0.0065, 0.03, "old_brass", 8, (90, 0, 0))
    kit.box((x0 + 0.083, h + 0.04, 0), (0.014, 0.03, 0.02), m, bevel=0.002, segments=1)
    # La poignée, un fer plat aux bords roulés.
    path = spline([(-0.034, h - 0.002, 0), (-0.024, h + 0.024, 0), (-0.012, h + 0.043, 0), (0.016, h + 0.05, 0), (0.094, h + 0.052, 0), (0.12, h + 0.045, 0), (0.127, h + 0.024, 0), (0.132, h - 0.002, 0)], 3)
    sweep(path, [(-0.0022, -0.016), (0.0022, -0.013), (0.0022, 0.013), (-0.0022, 0.016)], m, (0, 0, 1))
    for s in (-1, 1):
        sweep(path[4:-4], [(-0.005, s * 0.0145 - 0.003), (0.003, s * 0.0145 - 0.003), (0.003, s * 0.0145 + 0.003), (-0.005, s * 0.0145 + 0.003)], m, (0, 0, 1))
    for x, k in ((-0.043, -1), (0.139, 1)):
        kit.box((x, h - 0.0015, 0), (0.028, 0.004, 0.04), m, bevel=0.001, segments=1)
        for s in (-1, 1):
            kit.cyl((x + k * 0.004, h + 0.0015, s * 0.012), 0.003, 0.004, 0.003, m, 6)


# --- Balustrade --------------------------------------------------------------------------------------------------

def balustrade():
    """Deux mètres de balustrade : les bouts sont droits, on les pose à la suite."""
    m = "rail_stone"
    long, h = 2.0, 1.0
    base = [(-0.14, 0.0), (0.14, 0.0), (0.14, 0.08), (0.128, 0.08), (0.128, 0.098), (0.114, 0.108), (0.104, 0.108), (0.104, 0.13), (-0.104, 0.13), (-0.104, 0.108), (-0.114, 0.108), (-0.128, 0.098), (-0.128, 0.08), (-0.14, 0.08)]
    half = [(0.095, h - 0.155), (0.095, h - 0.132), (0.106, h - 0.132), (0.12, h - 0.112), (0.12, h - 0.095), (0.132, h - 0.095), (0.132, h - 0.078), (0.145, h - 0.078), (0.145, h - 0.032), (0.128, h - 0.012), (0.115, h - 0.012), (0.115, h)]
    top = half + [(-x, y) for x, y in half[::-1]]
    for profile in (base, top):
        kit.extrude(profile, -long / 2, long / 2, "x", m)
    y0, y1 = 0.13, h - 0.155
    for k in range(7):
        x = (k - 3) * long / 7
        kit.box((x, y0 + 0.028, 0), (0.17, 0.056, 0.17), m, bevel=0.004, segments=1)
        kit.box((x, y1 - 0.024, 0), (0.17, 0.048, 0.17), m, bevel=0.004, segments=1)
        a, b = y0 + 0.056, y1 - 0.048
        s = (b - a) / 0.61
        profile = [(0.07, 0.0), (0.078, 0.014), (0.07, 0.03), (0.053, 0.036), (0.047, 0.052), (0.058, 0.066), (0.08, 0.105), (0.09, 0.15), (0.084, 0.2), (0.064, 0.262), (0.048, 0.34), (0.04, 0.43), (0.04, 0.47),
                   (0.054, 0.482), (0.054, 0.5), (0.043, 0.512), (0.044, 0.545), (0.062, 0.575), (0.066, 0.61)]
        lathe([(r, y * s) for r, y in profile], m, (x, a, 0), 12)


# --- If taillé -----------------------------------------------------------------------------------------------------

def yew_canvas():
    """Le feuillage d'un if : des milliers de petites touches, plus claires en haut et vers la gauche."""
    c = Canvas(2.4, 1.9, "#1b4024", 560)
    rng = np.random.default_rng(4)
    patches = np.zeros_like(c.x)
    for _ in range(9):
        fx, fy = int(rng.integers(1, 4)), rng.uniform(5.0, 10.0)
        patches += np.sin(2 * PI * c.x / 2.4 * fx + rng.uniform(0, 6.28)) * np.sin(c.y * fy * 2 + rng.uniform(0, 6.28))
    patches /= 5.0
    tones = ["#1d4a2a", "#285a2b", "#386c2d", "#4e7f33", "#668f3a", "#7d9f45"]
    for _ in range(12000):
        x, y = rng.uniform(0, 2.4), rng.uniform(0, 1.9)
        i, j = min(int(y * 560), c.x.shape[0] - 1), min(int(x * 560), c.x.shape[1] - 1)
        light = 0.4 + 0.42 * patches[i, j] - 0.2 * (y / 1.9 - 0.4) + rng.uniform(-0.13, 0.13)
        tone = tones[int(np.clip(light * 6, 0, 5))]
        a, size = rng.uniform(-2.7, -0.4), rng.uniform(0.01, 0.019)
        dx, dy = math.cos(a) * size, -math.sin(a) * size
        for turn in (-0.6, 0.0, 0.6):
            ex, ey = dx * math.cos(turn) - dy * math.sin(turn), dx * math.sin(turn) + dy * math.cos(turn)
            c.line([(x, y), (x + ex, y + ey)], 0.005, tone)
    return c


painted("yew", yew_canvas, "uv", "matte", repeat=True, edges=0.0, cavity=0.4)


def topiary_cone():
    """Un if taillé en cône, sorti de terre."""
    rng = np.random.default_rng(8)
    n, h = 26, 1.8
    profile = [(0.004, h), (0.035, h - 0.035), (0.075, h - 0.13), (0.13, h - 0.32), (0.19, h - 0.55), (0.25, h - 0.78), (0.305, h - 1.0), (0.355, h - 1.2), (0.4, h - 1.38), (0.425, h - 1.5), (0.4, h - 1.58), (0.3, h - 1.63), (0.12, h - 1.64)]
    rows, uvs, along = [], [], 0.0
    for i, (r, y) in enumerate(profile):
        if i:
            along += math.hypot(r - profile[i - 1][0], y - profile[i - 1][1])
        row = []
        for k in range(n):
            a = 2 * PI * k / n
            bump = rng.uniform(-0.016, 0.016) * min(1.0, r / 0.1)
            row.append(((r + bump) * math.cos(a), y + rng.uniform(-0.01, 0.01) * (i > 0), (r + bump) * math.sin(a)))
        rows.append(row)
        uvs.append([(2.4 * k / n, along) for k in range(n + 1)])
    grid_surface(rows, "yew", uvs, closed=True)
    # Des brins qui dépassent, pour une silhouette de feuillage.
    leaves = Leaves("yew_a", "yew_b")
    levels = np.array([(y, r) for r, y in profile[::-1]])
    for k in range(420):
        y = h - 1.6 + 1.58 * (1 - rng.uniform(0, 1) ** 0.62)
        r = float(np.interp(y, levels[2:, 0], levels[2:, 1])) - 0.006
        a = rng.uniform(0, 2 * PI)
        out = np.array((math.cos(a), 0.0, math.sin(a)))
        way = out * 0.28 + np.array((0, rng.uniform(0.2, 0.9), 0)) + np.cross(out, (0, 1, 0)) * rng.uniform(-1.0, 1.0)
        leaves.add(int(rng.random() < 0.35 + 0.25 * (y > 1.0)), SHORT_LEAF, out * r + np.array((0, y, 0)), way, out, rng.uniform(0.028, 0.042), 1.0, 0.1, both=False)
        leaves.add(0, SHORT_LEAF, out * r + np.array((0, y, 0)), way, -out, rng.uniform(0.028, 0.042), 1.0, 0.1, both=False)
    for k in range(26):
        a = 2 * PI * (k + rng.uniform(-0.3, 0.3)) / 26
        out = np.array((math.cos(a), 0.0, math.sin(a)))
        leaves.add(k, PLAIN_LEAF, out * 0.3 + np.array((0, h - 1.6, 0)), out + np.array((0, -0.9, 0)), (0, 1, 0), rng.uniform(0.05, 0.08), 0.6, 0.1)
    leaves.finish()
    for k in range(7):
        a = 2 * PI * k / 7 + 0.3
        pipe([(0.05 * math.cos(a), 0.0, 0.05 * math.sin(a)), (0.09 * math.cos(a), 0.12, 0.09 * math.sin(a)), (0.2 * math.cos(a), 0.22, 0.2 * math.sin(a))], [0.016, 0.009], "bark", 4)
    turned([(0.01, 0.05), (0.1, 0.047), (0.17, 0.036), (0.23, 0.024), (0.275, 0.011), (0.3, 0.0)], "soil", sides=30, wave=lambda a, y, r: r * (0.05 * math.sin(3 * a + 1) + 0.035 * math.sin(8 * a + 60 * y)))


# --- Pile de pneus ---------------------------------------------------------------------------------------------------

def tread_canvas():
    """La bande de roulement et ses flancs : u le tour, v du haut vers le bas du profil."""
    c = Canvas(0.24, 0.226, "#45433e", 1500)
    zig = 0.007 * (np.abs(((c.x / 0.015) % 2.0) - 1.0) - 0.5)
    for row in range(5):
        c.cover(c.edge(np.abs(c.y - 0.113 - (row - 2) * 0.021 - zig) - 0.0032), "#121110")
    lug = ((c.x / 0.03 + 0.25) % 1.0 - 0.5) * 0.03
    for y0, y1 in ((0.03, 0.054), (0.172, 0.196)):
        c.cover(c.edge(np.abs(lug) - 0.0045) * c.edge(np.abs(c.y - (y0 + y1) / 2) - (y1 - y0) / 2), "#121110")
    for y in (0.018, 0.208):
        c.cover(c.edge(np.abs(c.y - y) - 0.0015), "#24221f")
    return c


def whitewall_canvas():
    c = Canvas(0.6, 0.12, "#3a3833", 700)
    c.cover(c.edge(np.abs(c.y - 0.055) - 0.031), "#d8d0bd")
    wear = np.sin(c.x * 2 * PI / 0.6 * 4) + np.sin(c.x * 2 * PI / 0.6 * 9 + c.y * 60) + np.sin(c.x * 2 * PI / 0.6 * 17 + 2)
    c.cover(c.edge(np.abs(c.y - 0.055) - 0.031) * np.clip(wear * 0.2, 0, 0.45), "#a89c86")
    return c


painted("tread", tread_canvas, "uv", "matte", repeat=True, edges=0.2, cavity=1.0)
painted("whitewall", whitewall_canvas, "uv", "matte", repeat=True, edges=0.1, cavity=0.9)


def tire(y, x, z, turn, tilt):
    r, w = 0.35, 0.205
    with kit.group((x, y, z), (tilt, turn, 0)):
        # Du bord intérieur du haut au bord intérieur du bas.
        arc = [(0.205, w - 0.022), (0.22, w - 0.008), (0.232, w - 0.003)]
        turned(arc, "tire_rubber", sides=36)
        turned([(0.232, w - 0.003), (0.262, w + 0.001), (0.29, w - 0.002), (0.302, w - 0.008)], "whitewall", sides=36, uv=1.8)
        turned([(0.302, w - 0.008), (0.326, w - 0.024), (0.343, w - 0.05), (r, w * 0.5), (0.343, 0.05), (0.326, 0.024), (0.302, 0.008)], "tread", sides=36, uv=2.16)
        turned([(0.302, 0.008), (0.262, 0.0), (0.22, 0.008), (0.205, 0.022)], "tire_rubber", sides=36)
        turned([(0.205, 0.022), (0.235, 0.05), (0.24, w * 0.5), (0.235, w - 0.05), (0.205, w - 0.022)], "tire_deep", sides=36)


def tire_stack():
    """Trois vieux pneus à flanc blanc, empilés un peu de travers."""
    tire(0.0, 0.0, 0.0, 0, 0)
    tire(0.2, 0.028, -0.014, 40, 0.4)
    tire(0.402, -0.022, 0.018, 95, -0.6)


# --- Vase Médicis et lierre --------------------------------------------------------------------------------------------

def square_profile(profile, material):
    """Un socle carré mouluré : [(demi-côté, hauteur), ...] de bas en haut."""
    kit.loft([([(s, s), (-s, s), (-s, -s), (s, -s)], y) for s, y in profile], material)


def ivy_vine(leaves, path, first, size, seed, up=None):
    """Une tige de lierre : ses feuilles alternent et rapetissent vers le bout."""
    rng = np.random.default_rng(seed)
    points = [np.array(p) for p in spline(path, 3)]
    pipe(points[::2] + points[-1:] * (len(points) % 2 == 0), [0.0032, 0.0014], "vine", 3)
    lengths = np.cumsum([0.0] + [float(np.linalg.norm(b - a)) for a, b in zip(points[:-1], points[1:])])
    s, side = first, 1
    while s < lengths[-1]:
        i = int(np.searchsorted(lengths, s)) - 1
        i = min(max(i, 0), len(points) - 2)
        at = points[i] + (points[i + 1] - points[i]) * (s - lengths[i]) / max(lengths[i + 1] - lengths[i], 1e-6)
        along = unit(points[i + 1] - points[i])
        out = unit((at[0], 0.25, at[2])) if up is None else unit(up)
        across = unit(np.cross(along, out))
        t = s / lengths[-1]
        leaf = size * (1.0 - 0.52 * t) * rng.uniform(0.88, 1.12)
        way = across * side * 1.1 + along * 0.6 + out * 0.15
        leaves.add(int(rng.choice([0, 1, 2], p=[0.5 * (1 - t), 0.5, 0.5 * t])), IVY, at + across * side * 0.014 + out * 0.006, way, out + across * rng.uniform(-0.25, 0.25), leaf, 1.05, 0.12, 0.12)
        s += leaf * rng.uniform(0.58, 0.68)
        side = -side
    end = points[-1]
    leaves.add(2, IVY, end, points[-1] - points[-2], unit((end[0], 0.3, end[2])) if up is None else up, size * 0.45, 1.0, 0.12)


def mask_clay():
    """Le petit masque barbu au pied des anses (unité : le centimètre)."""
    from clay import Clay
    c = Clay((-4, -5.5, -2.5), (4, 4.5, 4), 0.16)
    c.ball((0, 0.6, 0), (2.3, 2.7, 1.9), 0.3)
    c.ball((0, -1.6, 0.4), (1.6, 1.6, 1.6), 0.8)
    for s in (-1, 1):
        c.ball((s * 0.95, 0.75, 1.85), (0.62, 0.42, 0.6), 0.3, mode="cut")
        c.ball((s * 0.95, 0.7, 1.35), (0.42, 0.32, 0.36), 0.1)
        c.cord([(s * 0.3, 1.25, 2.0), (s * 1.0, 1.6, 1.85), (s * 1.8, 1.2, 1.2)], [0.25, 0.32, 0.18], 0.3)
        c.ball((s * 1.25, -0.5, 1.4), (0.62, 0.5, 0.5), 0.5)
        for k in range(3):
            c.cord(spline([(s * (0.3 + 0.55 * k), 2.9, 0.9), (s * (0.9 + 0.6 * k), 3.2 - 0.5 * k, 0.8), (s * (1.5 + 0.55 * k), 2.2 - 0.9 * k, 0.5), (s * (1.9 + 0.35 * k), 1.0 - 1.1 * k, 0.4)], 3), [0.35, 0.55, 0.5, 0.3], 0.2)
            c.cord(spline([(s * (0.35 + 0.5 * k), -1.3 + 0.3 * k, 1.7 - 0.3 * k), (s * (0.5 + 0.55 * k), -2.8 + 0.4 * k, 1.5 - 0.3 * k), (s * (0.25 + 0.4 * k), -4.3 + 0.6 * k, 1.0 - 0.2 * k)], 3), [0.4, 0.48, 0.16], 0.2)
    c.cord([(0, 1.3, 1.9), (0, 0.2, 2.35), (0, -0.1, 2.5)], [0.28, 0.34, 0.42], 0.3)
    c.cord([(-0.75, -1.15, 1.75), (0, -0.95, 2.05), (0.75, -1.15, 1.75)], 0.16, 0.15, mode="cut")
    return c


def garden_urn():
    """Un vase Médicis sur son piédestal, d'où tombe un lierre."""
    m = "urn_stone"
    square_profile([(0.205, 0.0), (0.205, 0.075), (0.196, 0.08), (0.19, 0.098), (0.176, 0.104), (0.17, 0.12), (0.165, 0.125), (0.165, 0.545), (0.172, 0.55), (0.176, 0.562), (0.19, 0.568), (0.194, 0.58), (0.208, 0.585), (0.208, 0.622), (0.204, 0.626)], m)
    ridge = [(-0.008, -0.002), (-0.004, 0.0075), (0.004, 0.0075), (0.008, -0.002)]
    for _ in four_faces():
        outer = notched(-0.12, 0.165, 0.12, 0.51, 0.018)
        sweep([(x, y, 0.165) for x, y in outer], ridge, m, (0, 0, 1), closed=True)
        kit.extrude(notched(-0.1, 0.185, 0.1, 0.49, 0.016), 0.16, 0.17, "z", m)
    square_profile([(0.147, 0.626), (0.147, 0.662), (0.143, 0.666)], m)

    # Le pied cannelé.
    y0 = 0.666
    turned([(0.118, y0 + 0.034), (0.13, y0 + 0.032), (0.138, y0 + 0.02), (0.138, y0 + 0.006), (0.134, y0)], m, sides=32)

    def flute(a, y, r):
        k = min(1.0, max(0.0, (y - y0 - 0.034) / 0.02)) * min(1.0, max(0.0, (y0 + 0.116 - y) / 0.015))
        return -0.011 * k * (0.5 + 0.5 * math.cos(20 * a)) * r / 0.09
    turned([(0.053, y0 + 0.118), (0.055, y0 + 0.1), (0.066, y0 + 0.072), (0.088, y0 + 0.05), (0.119, y0 + 0.034)], "urn_flutes", sides=60, wave=flute)
    turned([(0.062, y0 + 0.158), (0.063, y0 + 0.146), (0.052, y0 + 0.142), (0.052, y0 + 0.136), (0.067, y0 + 0.132), (0.068, y0 + 0.122), (0.053, y0 + 0.118)], m, sides=20)
    # Le bas godronné.
    b = y0 + 0.156

    def gadroon(a, y, r):
        t = min(1.0, max(0.0, (b + 0.122 - y) / 0.02))
        return 0.021 * t * (abs(math.cos(10 * a)) ** 0.8 - 0.62) * r / 0.17
    turned([(0.158, b + 0.124), (0.171, b + 0.118), (0.178, b + 0.1), (0.174, b + 0.07), (0.155, b + 0.038), (0.118, b + 0.013), (0.062, b)], "urn_lobes", sides=60, wave=gadroon)
    # Le corps évasé et son bandeau.
    top = b + 0.372
    turned([(0.245, top - 0.042), (0.222, top - 0.062), (0.198, top - 0.1), (0.18, top - 0.15), (0.17, top - 0.2), (0.165, top - 0.232), (0.171, top - 0.236), (0.171, top - 0.248), (0.156, top - 0.25)], m, sides=36)

    def eggs(a, y, r):
        t = math.exp(-((y - top + 0.024) / 0.011) ** 2)
        return 0.017 * t * (0.35 - 1.0 * (0.5 + 0.5 * math.cos(20 * a)))
    turned([(0.24, top - 0.004), (0.252, top + 0.004), (0.268, top + 0.003), (0.278, top - 0.005)], m, sides=36)
    turned([(0.278, top - 0.005), (0.276, top - 0.013), (0.273, top - 0.024), (0.26, top - 0.036), (0.245, top - 0.042)], "urn_flutes", sides=60, wave=eggs)
    turned([(0.01, top - 0.02), (0.15, top - 0.022), (0.242, top - 0.03), (0.24, top - 0.004)], "soil", sides=16)
    # Les anses et leurs masques.
    mask = mask_clay()
    for s in (-1, 1):
        base = b + 0.07
        path = [(s * 0.176, base + 0.01, 0.03), (s * 0.198, base + 0.05, 0.032), (s * 0.214, base + 0.1, 0.03), (s * 0.213, base + 0.138, 0.018), (s * 0.205, base + 0.15, 0.0),
                (s * 0.213, base + 0.138, -0.018), (s * 0.214, base + 0.1, -0.03), (s * 0.198, base + 0.05, -0.032), (s * 0.176, base + 0.01, -0.03)]
        pipe(spline(path, 2), 0.0135, m, 6)
        with kit.group((s * 0.182, base - 0.004, 0.0), (18, s * 90, 0), 1.25):
            modelled(mask, m, 260)
    # Le lierre : un dôme serré, des tiges qui retombent, quelques pousses dressées.
    rng = np.random.default_rng(12)
    leaves = Leaves("ivy_a", "ivy_b", "ivy_c")
    turned([(0.01, top + 0.085), (0.1, top + 0.075), (0.18, top + 0.045), (0.232, top + 0.0)], "yew_a", sides=16)
    n = 105
    for k in range(n):
        t = (k + 0.5) / n
        el, az = math.asin(1 - t * 1.0), k * 2.39996 + rng.uniform(-0.2, 0.2)
        out = np.array((math.cos(az) * math.cos(el), math.sin(el), math.sin(az) * math.cos(el)))
        at = np.array((out[0] * 0.235, top + 0.012 + out[1] * 0.108, out[2] * 0.235)) * (1, 1, 1)
        swirl = np.cross(out, (0, 1, 0)) * rng.uniform(-1.0, 1.0)
        way = np.array((out[0], -0.35, out[2])) * 0.8 + swirl + np.array((rng.uniform(-0.3, 0.3), 0, rng.uniform(-0.3, 0.3)))
        size = rng.uniform(0.066, 0.086)
        leaves.add(int(rng.choice([0, 1, 2], p=[0.35, 0.4, 0.25])), IVY, at - unit(way) * size * 0.4, way, out + swirl * 0.25 + np.array((0, 0.4, 0)), size, 1.05, 0.12, 0.1, both=False)
    hang = [(-0.5, 0.5), (0.12, 0.2), (0.5, 0.56), (1.2, 0.3), (1.85, 0.42), (2.55, 0.5), (3.05, 0.26), (3.7, 0.44), (4.45, 0.3), (5.1, 0.4)]
    for k, (az, drop) in enumerate(hang):
        c, s = math.cos(az), math.sin(az)
        turn = rng.uniform(-0.9, 0.9)
        reach = 0.3 + rng.uniform(-0.015, 0.045)
        path = []
        for r, y in ((0.2, 0.07), (0.27, 0.075), (reach, 0.02), (reach + 0.03, -drop * 0.35), (reach + 0.012, -drop * 0.7), (reach + 0.035, -drop)):
            bend = turn * max(0.0, -y) * 0.6
            path.append((c * r - s * bend, top + y, s * r + c * bend))
        ivy_vine(leaves, path, 0.05, 0.084, 30 + k)
    for k, (az, reach, rise) in enumerate(((0.3, 0.2, 0.19), (1.5, 0.17, 0.2), (2.5, 0.27, 0.12), (3.4, 0.23, 0.17), (4.4, 0.15, 0.22), (5.6, 0.29, 0.13))):
        c, s = math.cos(az), math.sin(az)
        ivy_vine(leaves, [(c * reach * 0.4, top + 0.08, s * reach * 0.4), (c * reach * 0.8, top + rise * 0.8, s * reach * 0.8), (c * (reach + 0.04), top + rise, s * (reach + 0.04))], 0.05, 0.044, 60 + k, (c * 0.3, 1, s * 0.3))
    leaves.finish()


# --- Orchidées -----------------------------------------------------------------------------------------------------------

def petal_canvas():
    c = Canvas(0.1, 0.1, "#fbf9f5", 640, -0.05, 0.0)
    c.cover(np.clip(1 - c.y / 0.045, 0, 1) * 0.5, "#e6d3dc")
    return c


painted("petal", petal_canvas, "uv", "matte", edges=0.0, cavity=0.45)
plain("lip_gold", "#e3b04c", "satin", variation=0.1, edges=0.0, cavity=0.5)
plain("lip_red", "#bf6f35", "satin", variation=0.08, edges=0.0, cavity=0.5)
PETAL = [(0.0, 0.0), (0.3, 0.06), (0.56, 0.3), (0.62, 0.6), (0.44, 0.9), (0.18, 1.02), (0.0, 1.0)]
SEPAL = [(0.0, 0.0), (0.2, 0.18), (0.3, 0.52), (0.2, 0.86), (0.0, 1.0)]


def orchid_flower(petals, at, facing, size, roll=0.0):
    at, f = np.array(at, float), unit(facing)
    right = unit(np.cross((0, 1, 0), f))
    up = np.cross(f, right)
    c, s = math.cos(roll), math.sin(roll)
    right, up = right * c + up * s, up * c - right * s
    for a, back in ((90, -0.05), (215, -0.08), (325, -0.08)):
        t = math.radians(a)
        way = right * math.cos(t) + up * math.sin(t) + f * back
        petals.add(0, SEPAL, at - f * size * 0.04, way, f, size * 0.62, 1.15, 0.0, 0.0)
    for sx in (-1, 1):
        way = right * sx + up * 0.16 + f * 0.1
        petals.add(0, PETAL, at + f * size * 0.03, way, f, size * 0.64, 1.05, 0.0, 0.0)
    with kit.group(tuple(at)):
        for offset, r, material in ((f * 0.1 - up * 0.13, 0.085, "lip_gold"), (f * 0.12 - up * 0.01, 0.055, "blossom")):
            kit.sphere(tuple(offset * size), r * size, material, segments=5, rings=4)
        for sx in (-1, 1):
            kit.sphere(tuple((f * 0.13 - up * 0.12 + right * sx * 0.1) * size), 0.05 * size, "lip_red", segments=4, rings=3)


def strap_leaf(path, width, material, steps=3):
    """Une feuille large et charnue qui s'arque, vue des deux côtés."""
    points = [np.array(p) for p in spline(path, steps)]
    n = len(points)
    rows, uvs = [], []
    for i, p in enumerate(points):
        t = i / (n - 1)
        along = unit(points[min(i + 1, n - 1)] - points[max(i - 1, 0)])
        side = unit(np.cross(along, (0, 1, 0)))
        up = np.cross(side, along)
        w = width * (math.sin(PI * (0.12 + 0.82 * t)) ** 0.6 if t < 1 else 0.05)
        rows.append([tuple(p + side * w * u + up * abs(u) * w * 0.3) for u in (-1.0, 0.0, 1.0)])
        uvs.append([(u * 0.045, 0.002 + 0.095 * t) for u in (-1.0, 0.0, 1.0)])
    grid_surface(rows, material, uvs)
    grid_surface(rows[::-1], material, uvs[::-1])


def orchid_pot():
    """Quatre hampes d'orchidées blanches dans un cache-pot céladon."""
    m, r, h = "celadon", 0.088, 0.165
    flute = lambda a, y, rr: -0.0042 * (0.5 + 0.5 * math.cos(20 * a))  # noqa: E731
    turned([(r - 0.012, h - 0.03), (r - 0.011, h - 0.006), (r - 0.006, h), (r + 0.001, h), (r + 0.004, h - 0.005), (r + 0.002, h - 0.011), (r - 0.002, h - 0.013)], m, sides=36)
    turned([(r - 0.002, h - 0.013), (r - 0.0015, h - 0.016)], m, sides=36)
    turned([(r - 0.001, h - 0.016), (r - 0.001, h - 0.034)], "celadon_flutes", sides=60, wave=flute)
    turned([(r - 0.001, h - 0.034), (r + 0.002, h - 0.037), (r + 0.002, h - 0.04), (r - 0.002, h - 0.043), (r - 0.003, h - 0.075), (r - 0.007, h - 0.1), (r - 0.017, h - 0.125), (r - 0.0155, h - 0.128), (r - 0.0175, h - 0.131)], m, sides=36)
    turned([(r - 0.02, h - 0.131), (r - 0.031, h - 0.147)], "celadon_flutes", sides=60, wave=flute)
    turned([(r - 0.031, h - 0.147), (r - 0.027, h - 0.15), (r - 0.026, h - 0.158), (r - 0.028, h - 0.165), (0.01, h - 0.165)], m, sides=36)
    turned([(0.001, h - 0.008), (0.04, h - 0.01), (r - 0.012, h - 0.018)], "soil", sides=18, wave=lambda a, y, rr: 0.05 * rr * math.sin(5 * a))
    # Les feuilles, en deux touffes.
    y = h - 0.012
    for x, z, angles in ((-0.032, 0.012, (-172, -140, 160, 118, -20, 75)), (0.034, 0.008, (-8, 24, 150, 62, -40, 100))):
        for k, a in enumerate(angles):
            t = math.radians(a)
            c, s = math.cos(t), math.sin(t)
            reach, rise = (0.108, 0.036) if k % 3 == 0 else ((0.088, 0.088) if k % 3 == 1 else (0.066, 0.045))
            strap_leaf([(x, y, z), (x + c * reach * 0.35, y + rise * 0.8 + 0.018, z + s * reach * 0.35), (x + c * reach * 0.75, y + rise + 0.014, z + s * reach * 0.75), (x + c * reach * 1.12, y + rise * 0.7 - 0.006, z + s * reach * 1.12)], 0.0205, "orchid_leaf")
    # Les hampes, leurs tuteurs et leurs fleurs.
    petals = Leaves("petal")
    stems = [((-0.012, -0.022), (-0.018, 0.335), [(-0.03, 0.375, -0.018), (-0.062, 0.42, -0.01), (-0.105, 0.437, 0.0), (-0.15, 0.428, 0.008), (-0.182, 0.402, 0.012)], 0.41),
             ((0.014, -0.028), (0.022, 0.35), [(0.028, 0.39, -0.022), (0.05, 0.435, -0.012), (0.088, 0.456, 0.0), (0.135, 0.448, 0.008), (0.172, 0.425, 0.012)], 0.41),
             ((-0.045, 0.026), (-0.052, 0.27), [(-0.06, 0.305, 0.032), (-0.084, 0.335, 0.042), (-0.117, 0.335, 0.05), (-0.152, 0.305, 0.054), (-0.176, 0.262, 0.055)], 0.32),
             ((0.044, 0.028), (0.048, 0.27), [(0.056, 0.31, 0.034), (0.078, 0.342, 0.044), (0.112, 0.346, 0.052), (0.15, 0.32, 0.056), (0.178, 0.276, 0.056)], 0.32)]
    rng = np.random.default_rng(6)
    for k, ((x, z), (tx, ty), arch, stake) in enumerate(stems):
        base = [(x, y, z), ((x + tx) / 2 + 0.004, (y + ty) / 2, z), (tx, ty, z)]
        path = spline(base + arch, 4)
        pipe(path, [0.0026, 0.0024, 0.0012], "stem_green", 5)
        sx = x + (0.009 if k in (0, 2) else -0.009)
        pipe([(sx, y - 0.01, z - 0.004), (tx - 0.002, stake, z - 0.004)], 0.0021, "bamboo", 5)
        kit.cyl((tx - 0.002, stake, z - 0.004), 0.0021, 0.0021, 0.0004, "bamboo", 5)
        for q in (0.3, 0.55, 0.8):
            kit.cyl((sx + (tx - 0.002 - sx) * q, y + (stake - y) * q, z - 0.004), 0.0027, 0.0027, 0.0016, "bamboo", 5)
        for q in (0.0, 0.006):
            kit.ring((tx, ty - 0.03 + q, z - 0.002), 0.0042, 0.0011, "wire_black", 7, section=3)
        # Les fleurs sur l'arceau, tournées vers l'avant et l'extérieur, un rang de chaque côté.
        line = spline(arch, 5)
        s = 1 if k in (1, 3) else -1
        for j, t in enumerate((0.0, 0.13, 0.26, 0.39, 0.52, 0.64, 0.76)):
            p = np.array(line[int(t * (len(line) - 1))])
            side = 1 if j % 2 == 0 else -1
            offset = np.array((s * 0.004, 0.014 * side + 0.002, 0.012 if side > 0 else -0.01))
            size = 0.059 * (1.0 - 0.18 * t) * (1.0 if side > 0 else 0.86)
            facing = (s * rng.uniform(0.0, 0.5) + s * 0.45 * t, rng.uniform(-0.12, 0.12) - 0.05, 1.0 if side > 0 else rng.uniform(-0.5, 0.35))
            orchid_flower(petals, p + offset, facing, size, rng.uniform(-0.2, 0.2) - s * 0.25 * t)
        for j, t in enumerate((0.84, 0.91, 0.96, 1.0)):
            p = np.array(line[int(t * (len(line) - 1))])
            rr = 0.0078 - 0.0014 * j
            kit.sphere((p[0], p[1] + (0.007 if j % 2 else -0.008), p[2] + 0.002), rr, "bud_green", (0.85, 1.15, 0.85), 6, 5)
    petals.finish()
    # Les racines aériennes, par-dessus le bord.
    for a, long in ((198, 0.035), (150, 0.02), (118, 0.045), (68, 0.03), (24, 0.04)):
        t = math.radians(a)
        c, s = math.cos(t), math.sin(t)
        pipe(spline([(c * 0.04, y + 0.006, s * 0.04), (c * 0.066, y + 0.016, s * 0.066), (c * (r + 0.004), h + 0.006, s * (r + 0.004)), (c * (r + 0.013), h - long * 0.5, s * (r + 0.013)), (c * (r + 0.009) - s * 0.008, h - long, s * (r + 0.009) + c * 0.008)], 3), [0.0032, 0.003, 0.0018], "root", 5)


# --- Oranger en caisse --------------------------------------------------------------------------------------------------------

def citrus_planter():
    """Un petit oranger dans une caisse blanche à la Versailles."""
    w, h, p = 0.6, 0.55, 0.08
    in_ = w / 2 - p / 2
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * in_, sz * in_
            kit.box((x, (h + 0.03) / 2, z), (p, h + 0.03, p), "white_paint_y", bevel=0.004, segments=1)
            lathe([(0.026, 0.0), (0.03, 0.006), (0.016, 0.014), (0.016, 0.02), (0.0, 0.02)], "white_paint_y", (x, h + 0.03, z), 10)
            kit.sphere((x, h + 0.074, z), 0.034, "white_paint_y", segments=8, rings=6)
    for face in four_faces():
        z = in_
        kit.box((0, h - 0.025, z), (w - 2 * p, 0.055, 0.055), "white_paint_x", bevel=0.003, segments=1)
        kit.box((0, 0.105, z), (w - 2 * p, 0.05, 0.05), "white_paint_x", bevel=0.003, segments=1)
        kit.box((0, 0.31, z - 0.006), (w - 2 * p, 0.37, 0.024), "white_paint_y")
        x1, y0, y1 = w / 2 - p, 0.13, h - 0.053
        ridge = [(-0.006, -0.002), (-0.004, 0.006), (0.004, 0.006), (0.006, -0.002)]
        sweep([(x, y, z + 0.006) for x, y in notched(-x1 + 0.03, y0 + 0.03, x1 - 0.03, y1 - 0.03, 0.02)], ridge, "white_paint_y", (0, 0, 1), closed=True)
        kit.extrude(notched(-x1 + 0.05, y0 + 0.05, x1 - 0.05, y1 - 0.05, 0.018), z, z + 0.0105, "z", "white_paint_y", bevel=0.003, segments=1)
        for sx in (-1, 1):
            for yy in (y0 + 0.022, y1 - 0.022):
                kit.box((sx * (x1 - 0.02), yy, z + 0.0075), (0.032, 0.032, 0.005), "vice_iron")
            # Un anneau par montant.
            kit.box((sx * in_, h - 0.06, in_ + p / 2 + 0.003), (0.024, 0.034, 0.006), "vice_iron")
            kit.ring((sx * in_, h - 0.083, in_ + p / 2 + 0.012), 0.018, 0.0042, "vice_iron", 9, (80, 0, 0), section=3)
    kit.box((0, h - 0.075, 0), (w - 2 * p + 0.03, 0.03, w - 2 * p + 0.03), "soil")
    rng = np.random.default_rng(17)
    n = 9
    rows = []
    for i in range(n):
        rows.append([((k / (n - 1) - 0.5) * (w - p - 0.03), h - 0.055 + 0.045 * math.exp(-((k - 4) ** 2 + (i - 4) ** 2) / 9.0) + rng.uniform(-0.006, 0.006), (i / (n - 1) - 0.5) * (w - p - 0.03)) for k in range(n)])
    grid_surface(rows[::-1], "soil")
    # Le tronc et les branches.
    y = h - 0.03
    fork = np.array((0.015, 0.93, 0.0))
    pipe(spline([(0.0, y, 0.0), (0.012, y + 0.06, 0.004), (0.0, 0.76, 0.0), tuple(fork)], 3), [0.052, 0.03, 0.026, 0.028], "bark", 8)
    for a in range(5):
        t = 2 * PI * a / 5 + 0.4
        pipe([(0.02 * math.cos(t), y + 0.05, 0.02 * math.sin(t)), (0.06 * math.cos(t), y + 0.012, 0.06 * math.sin(t)), (0.1 * math.cos(t), y - 0.012, 0.1 * math.sin(t))], [0.02, 0.012, 0.006], "bark", 4)
    middle = np.array((0.0, 1.36, 0.0))
    radii = np.array((0.42, 0.4, 0.42))
    count = 75
    tips = []
    for k in range(count):
        v = 1 - 2 * (k + 0.5) / count
        if v < -0.86:
            continue
        a = k * 2.39996
        q = math.sqrt(1 - v * v)
        out = np.array((math.cos(a) * q, v, math.sin(a) * q))
        tips.append((middle + out * radii * rng.uniform(0.86, 1.12), out))
    limbs = []
    for k in range(6):
        a = 2 * PI * k / 6 + 0.3
        end = middle + np.array((math.cos(a) * 0.23, 0.05 if k % 2 else -0.12, math.sin(a) * 0.23))
        elbow = fork + (end - fork) * 0.5 + np.array((math.cos(a) * 0.03, -0.03, math.sin(a) * 0.03))
        pipe(spline([tuple(fork - (0, 0.03, 0)), tuple(elbow), tuple(end)], 2), [0.021, 0.014, 0.008], "bark", 5)
        limbs.append(end)
    pipe([tuple(fork), tuple(middle + (0.0, 0.0, 0.0)), tuple(middle + (0.02, 0.2, 0.0))], [0.022, 0.013, 0.007], "bark", 5)
    limbs += [middle, middle + (0.02, 0.2, 0.0)]
    for at, out in tips[::2]:
        near = min(limbs, key=lambda q: np.linalg.norm(q - at))
        pipe([tuple(near), tuple(at)], [0.005, 0.0025], "bark", 3)
    leaves = Leaves("citrus_a", "citrus_b", "citrus_c")
    flowers = Leaves("blossom")
    for k, (at, out) in enumerate(tips):
        a1 = unit(np.cross(out, (0.2, 1, 0.1)))
        a2 = np.cross(out, a1)
        turn = rng.uniform(0, 6)
        for j in range(7):
            a = turn + 2 * PI * j / 7 * 1.03
            high = 0.9 if j % 2 else 0.12
            way = a1 * math.cos(a) + a2 * math.sin(a) + out * high
            leaves.add(int(rng.choice([0, 1, 2], p=[0.45, 0.35, 0.2] if out[1] < 0.3 else [0.25, 0.4, 0.35])), CITRUS_LEAF, at + out * 0.012 * (j % 2), way, out, rng.uniform(0.108, 0.142), 1.15, 0.1, 0.14, both=out[1] < 0.25 and j % 2 == 0)
        if k % 3 == 1:
            for j in range(5):
                a = turn + 2 * PI * j / 5
                flowers.add(0, SHORT_LEAF, at + out * 0.035, a1 * math.cos(a) + a2 * math.sin(a) + out * 0.5, out, 0.03, 0.7, 0.05, both=False)
            kit.sphere(tuple(at + out * 0.04), 0.006, "blossom_heart", segments=5, rings=3)
    # Le cœur de l'arbre : de grandes feuilles sombres qui bouchent les trous.
    for k in range(66):
        v = 1 - 2 * (k + 0.5) / 66
        a, q = k * 2.39996, math.sqrt(1 - v * v)
        out = np.array((math.cos(a) * q, v, math.sin(a) * q))
        leaves.add(0, CITRUS_LEAF, middle + out * radii * rng.uniform(0.55, 0.78), np.cross(out, (math.cos(k), 0.4, math.sin(k))) + out * 0.3, out, 0.16, 1.6, 0.1)
    for k in range(22):
        v = 0.86 - 1.6 * (k + 0.5) / 22
        a, q = k * 2.39996 + 1.0, math.sqrt(1 - v * v)
        out = np.array((math.cos(a) * q, v, math.sin(a) * q))
        kit.sphere(tuple(middle + out * radii * 1.14 - (0, 0.03, 0)), 0.04, "orange_fruit", segments=8, rings=6)
    leaves.finish()
    flowers.finish()


# --- Rotin -----------------------------------------------------------------------------------------------------------------

def cane_canvas():
    """Le rotin blanc : des brins couchés qui passent devant et derrière des montants."""
    c = Canvas(0.224, 0.216, "#a59d8d", 1500)
    row_h, step = 0.0072, 0.032
    row = np.floor(c.y / row_h)
    phase = (c.x / step + np.where(row % 2 == 0, 0.0, 0.5)) % 1.0
    across = (c.y / row_h) % 1.0
    bulge = np.sin(phase * PI) ** 0.55 * np.sin(across * PI) ** 0.6
    c.cover(np.clip(bulge * 1.7 - 0.25, 0, 1), "#e4dfd3")
    c.cover(np.clip(bulge * 3.0 - 2.2, 0, 1) * 0.7, "#f6f3ea")
    return c


painted("cane", cane_canvas, "uv", "matte", repeat=True, edges=0.0, cavity=0.9)


def wrap_canvas():
    """Un brin enroulé serré autour d'un pied : des traits en travers."""
    c = Canvas(0.052, 0.052, "#dcd7cb", 2400)
    c.cover(np.clip(np.sin(c.x / 0.0065 * PI % PI) * 1.4 - 0.3, 0, 1) * 0.8, "#efebe1")
    c.cover(np.clip(1 - np.sin(c.x / 0.0065 * PI % PI) * 4.0, 0, 1) * 0.75, "#a39b8c")
    return c


painted("wrapped_cane", wrap_canvas, "uv", "satin", repeat=True, edges=0.0, cavity=1.1)


def stripe_canvas():
    c = Canvas(0.76, 0.76, "#ddd2bb", 700, -0.38, -0.38)
    wave = (c.x / 0.094 + 0.25) % 1.0
    c.cover(c.edge((np.abs(wave - 0.5) - 0.25) * 0.094), "#3a4f75")
    weave = 1 + 0.03 * np.sin(c.x * 2 * PI / 0.0045) * np.sin(c.y * 2 * PI / 0.0045)
    c.shade(weave)
    return c


painted("stripe", stripe_canvas, "y", "matte", edges=0.0, cavity=1.0)
plain("stripe_piping", "#33476b", "matte", variation=0.05, edges=0.2)


def cane_leg(points, radius):
    """Un pied gainé de brins enroulés, son embout au sol."""
    pipe(spline(points, 4), radius, "wrapped_cane", 8, uv=True)
    end = points[-1]
    kit.cyl((end[0], 0.004, end[2]), 0.013, 0.015, 0.008, "cane_foot", 8)


def wicker_armchair():
    """Un fauteuil de rotin blanc : dossier rond, accoudoirs roulés, coussins rayés."""
    # Le tour, vu de dessus : du bout de l'accoudoir gauche au bout du droit ; (x, z, hauteur du bord).
    left = [(-0.335, 0.27, 0.565), (-0.345, 0.15, 0.578), (-0.346, 0.03, 0.578), (-0.341, -0.07, 0.592), (-0.326, -0.16, 0.655), (-0.285, -0.24, 0.768), (-0.21, -0.3, 0.846), (-0.108, -0.335, 0.886)]
    ring_ = left + [(0.0, -0.345, 0.9)] + [(-x, z, y) for x, z, y in left[::-1]]
    fine = spline(ring_, 3)

    def lean(z, y):
        """Le dossier s'incline vers l'arrière en montant."""
        return z - 0.075 * max(0.0, (y - 0.42) / 0.47) * min(1.0, max(0.0, (0.05 - z) / 0.25))

    def shell(inset, y_low, levels, back=False):
        rows, uvs = [], []
        along, before = 0.0, None
        columns = []
        for i, (x, z, top) in enumerate(fine):
            before_i, after_i = fine[max(i - 1, 0)], fine[min(i + 1, len(fine) - 1)]
            dx, dz = after_i[0] - before_i[0], after_i[1] - before_i[1]
            length = math.hypot(dx, dz)
            nx, nz = dz / length, -dx / length            # vers l'intérieur
            if before is not None:
                along += math.hypot(x - before[0], z - before[1])
            before = (x, z)
            low = y_low(along) if callable(y_low) else y_low
            columns.append((x - nx * inset, z - nz * inset, top, low, along))
        for t in levels:
            row, uv = [], []
            for x, z, top, low, s in columns:
                y = low + (top - low) * t
                narrow = 1.0 - 0.06 * (1 - t)
                row.append((x * narrow, y, lean(z * narrow, y)))
                uv.append((s, y))
            rows.append(row)
            uvs.append(uv)
        if back:
            rows, uvs = rows[::-1], uvs[::-1]
        grid_surface(rows, "cane", uvs)
    total = sum(math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(fine[:-1], fine[1:]))

    def apron(s):
        """Le bas s'arque entre les pieds."""
        t = s / total
        for a, b, rise in ((0.0, 0.33, 0.06), (0.33, 0.67, 0.05), (0.67, 1.0, 0.06)):
            if a <= t <= b:
                return 0.14 + rise * math.sin(PI * (t - a) / (b - a))
        return 0.14
    shell(0.022, apron, (0.0, 0.25, 0.5, 0.75, 1.0))
    shell(-0.03, 0.27, (0.0, 0.3, 0.6, 0.85, 1.0), back=True)
    # Le bord roulé : il monte du pied avant, suit l'accoudoir et fait le tour du dossier.
    front = [(-0.318, 0.12, 0.292), (-0.322, 0.25, 0.3), (-0.328, 0.4, 0.312), (-0.333, 0.5, 0.312), (-0.335, 0.553, 0.29)]
    crest = [(x, y, lean(z, y)) for x, z, y in ring_[1:-1]]
    path = front + crest + [(-x, y, z) for x, y, z in front[::-1]]
    dense = [np.array(p) for p in spline(path, 3)]
    n = len(dense)
    rows, uvs, along = [], [], 0.0
    sides = 9
    for i, q in enumerate(dense):
        t = unit(dense[min(i + 1, n - 1)] - dense[max(i - 1, 0)])
        # Le bord est large vers l'extérieur et le dessus, plat par-dessous.
        out = unit(np.array((q[0], 0.0, min(q[2], 0.0) * 1.1)))
        if i < 12 or i > n - 13:
            out = np.array((-1.0 if i < n / 2 else 1.0, 0.0, 0.0))
        wide = unit(out - t * float(out @ t))
        high = np.cross(t, wide)
        if i:
            along += float(np.linalg.norm(q - dense[i - 1]))
        row, uv, around = [], [], 0.0
        for k in range(sides):
            a = 2 * PI * k / sides
            row.append(tuple(q + wide * 0.056 * math.cos(a) + high * 0.036 * math.sin(a)))
            uv.append((along, 0.26 * k / sides))
        rows.append(row)
        uvs.append(uv + [(along, 0.26)])
    grid_surface(rows, "cane", uvs, closed=True)
    # La ceinture sous le coussin et son arc.
    columns, rows, uvs = 14, [], []
    for t in (0.0, 0.5, 1.0):
        row, uv = [], []
        for k in range(columns + 1):
            x = 0.3 - 0.6 * k / columns
            low = 0.135 + 0.055 * math.cos(PI * x / 0.62)
            y = 0.315 + (low - 0.315) * t
            row.append((x, y, 0.302 + 0.01 * math.cos(PI * x / 0.62)))
            uv.append((x, y))
        rows.append(row)
        uvs.append(uv)
    grid_surface(rows, "cane", uvs)
    grid_surface([[(x, y, z - 0.02) for x, y, z in row] for row in rows][::-1], "cane", uvs[::-1])
    for y_of in (lambda x: 0.318, lambda x: 0.135 + 0.055 * math.cos(PI * x / 0.62)):
        for d in (0.0, 0.011):
            pipe([(x, y_of(x) + d, 0.306 + 0.01 * math.cos(PI * x / 0.62)) for x in np.linspace(-0.29, 0.29, 9)], 0.0075, "wrapped_cane", 5, uv=True)
    low = [(x * 0.94, 0.14, z * 0.94) for x, z, _ in fine]
    for i, q in enumerate(low):
        low[i] = (q[0] * 1.02, apron(total * i / (len(low) - 1)), q[2] * 1.02)
    pipe(low[1:-1], 0.0085, "wrapped_cane", 5, uv=True)
    kit.box((0, 0.29, -0.01), (0.58, 0.03, 0.56), "cane_foot")
    # Les pieds.
    for s in (-1, 1):
        cane_leg([(s * 0.318, 0.17, 0.292), (s * 0.316, 0.08, 0.294), (s * 0.314, 0.0, 0.296)], [0.028, 0.022, 0.019])
        cane_leg([(s * 0.262, 0.36, -0.29), (s * 0.268, 0.17, -0.325), (s * 0.28, 0.0, -0.39)], [0.02, 0.019, 0.018])
    # Les coussins.
    layers = []
    for grow, y in ((-0.1, 0.455), (-0.03, 0.45), (-0.006, 0.437), (0.0, 0.43), (0.004, 0.38), (0.0, 0.328), (-0.02, 0.312)):
        layers.append((rounded(0.555 + 2 * grow, 0.53 + 2 * grow, 0.05, 3, 0, 0.018), y))
    skin(layers, "stripe", cap_top=True)
    for y in (0.431, 0.327):
        pipe([(x, y, z) for x, z in rounded(0.558, 0.533, 0.05, 3, 0, 0.018)], 0.0048, "stripe_piping", 5, closed=True)
    with kit.group((0.02, 0.575, -0.19), (-20, 0, 2)):
        pillow(0.45, 0.255, 0.12, "stripe", 10, 7)
        edge = []
        for k in range(40):
            a = 2 * PI * k / 40
            u, v = math.copysign(abs(math.cos(a)) ** 0.42, math.cos(a)), math.copysign(abs(math.sin(a)) ** 0.42, math.sin(a))
            edge.append((0.225 * u * (1 - 0.05 * (1 - v * v)), 0.1275 * v * (1 - 0.07 * (1 - u * u)), 0.0))
        pipe(edge, 0.0042, "stripe_piping", 5, closed=True)


def wicker_table():
    """Une table ronde de rotin blanc : gros bord tressé, plateau de verre, jupe en arcs."""
    h, r = 0.7, 0.36
    # Le bord : une tresse épaisse, les brins courent autour.
    section, around = [], 10
    for k in range(around + 1):
        a = 2 * PI * k / around + PI / 2
        section.append((0.31 + 0.05 * math.cos(a), h - 0.036 + 0.034 * math.sin(a)))
    turned([(rr, y) for rr, y in section[::-1]], "cane", sides=40, uv=1.96)
    # La jupe, plus haute au droit des pieds, dedans et dehors.
    n = 48
    levels = (0.0, 0.5, 1.0)

    def low(a):
        return h - 0.215 + 0.06 * (1 - abs(math.cos(2 * (a - PI / 4))) ** 1.5)
    for inset, flip in ((0.0, False), (0.012, True)):
        rows, uvs = [], []
        for t in levels:
            row, uv = [], []
            for k in range(n + 1):
                a = 2 * PI * k / n
                y = (h - 0.05) + (low(a) - h + 0.05) * t
                rr = 0.297 - inset - 0.008 * t
                row.append((rr * math.cos(a), y, rr * math.sin(a)))
                uv.append((1.792 * k / n, y))
            rows.append(row)
            uvs.append(uv)
        grid_surface(rows[::-1] if flip else rows, "cane", uvs[::-1] if flip else uvs)
    for d in (0.0, -0.011):
        pipe([(0.289 * math.cos(a), low(a) + d, 0.289 * math.sin(a)) for a in np.linspace(0, 2 * PI, 41)[:-1]], 0.0072, "wrapped_cane", 5, uv=True, closed=True)
    # Le verre et son chant.
    lathe([(0.0, h - 0.012), (0.272, h - 0.012)], "table_glass", sides=36)
    turned([(0.272, h - 0.006), (0.275, h - 0.008), (0.275, h - 0.014), (0.272, h - 0.016)], "glass_edge", sides=36)
    # Les pieds, leurs jambettes et l'anneau.
    ring_y = 0.275
    for k in range(4):
        a = PI / 4 + PI / 2 * k
        c, s = math.cos(a), math.sin(a)

        def at(rr, y, side=0.0):
            return (c * rr - s * side, y, s * rr + c * side)
        cane_leg([at(0.276, h - 0.05), at(0.262, 0.45), at(0.262, 0.28), at(0.305, 0.0)], [0.0175, 0.0175, 0.018, 0.0185])
        for side in (-1, 1):
            pipe(spline([at(0.262, 0.4, side * 0.02), at(0.262, 0.455, side * 0.026), at(0.268, 0.5, side * 0.06), at(0.262, 0.53, side * 0.11)], 2), 0.0078, "wrapped_cane", 5, uv=True)
            pipe(spline([at(0.292, 0.06, side * 0.022), at(0.278, 0.15, side * 0.024), at(0.258, 0.225, side * 0.05), at(0.238, 0.262, side * 0.1)], 2), 0.0078, "wrapped_cane", 5, uv=True)
        for y in (0.4, 0.09):
            for d in (-0.012, 0.0, 0.012):
                rr = 0.253 if y > 0.2 else 0.288
                kit.ring(at(rr, y + d), 0.0255, 0.006, "wrapped_cane", 8, section=4)
    pipe([(0.25 * math.cos(a), ring_y, 0.25 * math.sin(a)) for a in np.linspace(0, 2 * PI, 33)[:-1]], 0.019, "wrapped_cane", 7, uv=True, closed=True)


# --- Table de rempotage ---------------------------------------------------------------------------------------------------------

def open_sack(x, y, z, r, h, material, filling, seed=2):
    """Un sac ouvert, le bord roulé, plein de terre."""
    n = 22
    rng = np.random.default_rng(seed)
    p1, p2 = rng.uniform(0, 6.28, 2)
    rings = []
    # Du creux du sac au bord roulé, puis le ventre jusqu'au sol.
    for k, t, ripple in ((0.62, 0.8, 0.02), (0.72, 0.95, 0.05), (0.79, 1.0, 0.06), (0.88, 0.985, 0.07), (0.9, 0.9, 0.07), (0.82, 0.83, 0.045), (0.83, 0.77, 0.03), (0.94, 0.6, 0.055), (1.02, 0.38, 0.06), (1.07, 0.17, 0.045), (1.03, 0.04, 0.02), (0.9, 0.0, 0.0)):
        points = []
        for j in range(n):
            a = 2 * PI * j / n
            q = r * k * (1 + ripple * (math.sin(4 * a + p1) + 0.8 * math.sin(7 * a + p2 + 3 * t)))
            sag = 0.05 * h * max(0.0, (t - 0.7) / 0.3) * (math.sin(3 * a + p1) + 0.7 * math.sin(5 * a + p2))
            points.append((x + q * math.cos(a), y + h * t + sag, z + q * 0.86 * math.sin(a)))
        rings.append(points)
    grid_surface(rings, material, closed=True)
    turned([(0.004, h * 1.08), (r * 0.25, h * 1.05), (r * 0.5, h * 0.96), (r * 0.72, h * 0.85)], filling, (x, y, z), 14, wave=lambda a, yy, rr: rr * 0.1 * math.sin(5 * a + yy * 80))


def crumbs(x, y, z, spread, count, material, seed):
    rng = np.random.default_rng(seed)
    for _ in range(count):
        a, q = rng.uniform(0, 2 * PI), spread * rng.uniform(0.75, 1.3)
        r = rng.uniform(0.004, 0.009)
        kit.sphere((x + q * 1.35 * math.cos(a), y + r * 0.5, z + q * math.sin(a)), r, material, (1.2, 0.8, 1.0), 5, 3)


def trowel(x, y, z, turn):
    with kit.group((x, y, z), (0, turn, 0)):
        rows, back = [], []
        for t, wide in ((0.0, 0.3), (0.12, 0.8), (0.35, 1.0), (0.65, 0.85), (0.88, 0.45), (1.0, 0.03)):
            row = []
            for u in (-1.0, -0.5, 0.0, 0.5, 1.0):
                row.append((-0.02 - 0.15 * t, 0.006 + 0.012 * abs(u) ** 2 * wide + 0.006 * (1 - t), 0.034 * u * wide))
            rows.append(row)
        grid_surface(rows, "tool_steel")
        grid_surface(rows[::-1], "tool_steel")
        pipe([(-0.03, 0.012, 0), (0.0, 0.026, 0), (0.035, 0.024, 0)], [0.007, 0.006, 0.0055], "tool_steel", 6)
        lathe([(0.0, 0.0), (0.0095, 0.0), (0.0105, 0.012), (0.0095, 0.03), (0.0135, 0.07), (0.012, 0.1), (0.006, 0.112), (0.0, 0.113)], "potting_x", (0.03, 0.024, 0), 9, rot=(0, 0, -88))


def seedling_tray(x, y, z, turn):
    w, d, h = 0.34, 0.16, 0.062
    with kit.group((x, y, z), (0, turn, 0)):
        for s in (-1, 1):
            kit.box((0, h / 2, s * d / 2), (w + 0.012, h, 0.011), "crate_x")
            kit.box((s * w / 2, h / 2, 0), (0.011, h, d - 0.011), "crate_z")
        kit.box((0, h * 0.36, 0), (w - 0.01, h * 0.7, d - 0.01), "soil")
        for k in range(1, 4):
            kit.box((-w / 2 + w * k / 4, h * 0.8, 0), (0.006, 0.02, d - 0.012), "crate_z")
        kit.box((0, h * 0.8, 0), (w - 0.012, 0.02, 0.006), "crate_x")
        leaves = Leaves("seedling")
        rng = np.random.default_rng(3)
        for i in range(4):
            for j in range(2):
                px, pz = -w / 2 + w * (i + 0.5) / 4 + rng.uniform(-0.006, 0.006), (j - 0.5) * d / 2
                top = h + 0.055 + rng.uniform(-0.006, 0.012)
                pipe([(px, h * 0.7, pz), (px + 0.003, top, pz)], 0.0022, "stem_green", 4)
                for k in range(7):
                    a = k * 2.4 + i
                    level = top - 0.022 * (k // 3)
                    leaves.add(0, PLAIN_LEAF, (px + 0.003, level, pz), (math.cos(a), 0.55 - 0.15 * (k // 3), math.sin(a)), (0, 1, 0), 0.034 + 0.006 * (k // 3), 0.95, 0.2, 0.15)
        leaves.finish()


def watering_can(x, y, z, turn):
    with kit.group((x, y, z), (0, turn, 0)):
        lathe([(0.0, 0.0), (0.058, 0.0), (0.06, 0.005), (0.054, 0.012), (0.052, 0.085), (0.056, 0.09), (0.05, 0.094), (0.036, 0.104), (0.034, 0.118), (0.031, 0.118), (0.031, 0.104), (0.0, 0.1)], "copper", sides=18)
        pipe(spline([(-0.045, 0.03, 0), (-0.08, 0.045, 0), (-0.108, 0.085, 0), (-0.128, 0.108, 0)], 3), [0.013, 0.0085, 0.0075], "copper", 8)
        lathe([(0.0, 0.0), (0.008, 0.0), (0.027, 0.03), (0.027, 0.034), (0.0, 0.04)], "copper", (-0.126, 0.106, 0), 14, rot=(0, 0, 52))
        pipe(spline([(0.052, 0.022, 0), (0.09, 0.04, 0), (0.094, 0.085, 0), (0.05, 0.097, 0)], 4), 0.0058, "copper", 6)
        pipe(spline([(-0.034, 0.11, 0), (-0.028, 0.15, 0), (0.0, 0.166, 0), (0.028, 0.15, 0), (0.034, 0.11, 0)], 3), 0.0052, "copper", 6)


def pad(x, y0, y1, z, wide, turn, material):
    """Un placage de menuisier, aux bouts coupés en biais."""
    c = wide * 0.35
    with kit.group((0, 0, 0), (0, 0, 0)), kit.group((x, 0, z), (0, turn, 0)):
        kit.extrude([(-wide / 2, y0 + c), (-wide / 2 + c, y0), (wide / 2 - c, y0), (wide / 2, y0 + c), (wide / 2, y1 - c), (wide / 2 - c, y1), (-wide / 2 + c, y1), (-wide / 2, y1 - c)], 0.0, 0.011, "z", material)


def stair_bracket(x, y, z, sx, axis, material, size=1.0, thick=0.03):
    """Une équerre en escalier sous une ceinture."""
    s = size
    steps = [(0, 0), (0.16, 0), (0.16, -0.028), (0.122, -0.028), (0.122, -0.056), (0.084, -0.056), (0.084, -0.09), (0.046, -0.09), (0.046, -0.13), (0, -0.13)]
    if axis == "z":
        kit.extrude([(x + sx * a * s, y + b * s) for a, b in steps], z - thick / 2, z + thick / 2, "z", material)
    else:
        kit.extrude([(z + sx * a * s, y + b * s) for a, b in steps], x - thick / 2, x + thick / 2, "x", material)


def plant_table():
    """La table de rempotage : pots, semis, truelle, sac de terre, arrosoir de cuivre."""
    w, d, h = 1.3, 0.6, 0.82
    lx, lz, leg = w / 2 - 0.075, d / 2 - 0.055, 0.078
    for k in range(4):
        kit.box((0, h - 0.021, (k - 1.5) * d / 4), (w, 0.042, d / 4 - 0.0015), "potting_x", bevel=0.005, segments=1)
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * lx, sz * lz
            kit.box((x, (h - 0.042 + 0.07) / 2, z), (leg, h - 0.042 - 0.07, leg), "potting_y", bevel=0.005, segments=1)
            kit.cyl((x, 0.036, z), 0.0545, 0.043, 0.072, "potting_y", 4, (0, 45, 0))
            for turn, px, pz in ((0 if sz > 0 else 180, 0, sz * leg / 2), (90 * sx, sx * leg / 2, 0)):
                pad(x + px, 0.5, h - 0.05, z + pz, 0.05, turn, "potting_y")
                pad(x + px, 0.075, 0.24, z + pz, 0.05, turn, "potting_y")
            stair_bracket(x - sx * leg / 2, h - 0.18, z, -sx, "z", "potting_x")
            stair_bracket(x, h - 0.18, z - sz * leg / 2, -sz, "x", "potting_z")
    ay, ah = h - 0.042 - 0.07, 0.14
    kit.box((0, ay, lz - 0.004), (2 * lx - leg, ah, 0.03), "potting_x")
    kit.box((0, ay, -lz), (2 * lx - leg, ah, 0.03), "potting_x")
    for s in (-1, 1):
        kit.box((s * lx, ay, 0), (0.03, ah, 2 * lz - leg), "potting_z")
        drawer(s * 0.262, ay + 0.004, lz + 0.012, 0.47, 0.105, "potting_x", handle=0.1)
    # La tablette à claire-voie.
    sy = 0.205
    for s in (-1, 1):
        kit.box((0, sy, s * lz), (2 * lx - leg, 0.05, 0.05), "potting_x", bevel=0.003, segments=1)
        kit.box((s * lx, sy, 0), (0.05, 0.05, 2 * lz - leg), "potting_z", bevel=0.003, segments=1)
    for k in range(12):
        kit.box(((k - 5.5) * 0.092, sy + 0.014, 0), (0.058, 0.018, 2 * lz - 0.05), "potting_z")
    # Le dosseret et les joues en gradins.
    kit.box((0, h + 0.075, -d / 2 + 0.014), (w - 0.02, 0.15, 0.026), "potting_x", bevel=0.004, segments=1)
    cheek = [(-d / 2 + 0.028, h), (0.17, h), (0.19, h + 0.012), (0.19, h + 0.05), (0.17, h + 0.062), (0.13, h + 0.062), (0.115, h + 0.075), (0.1, h + 0.115), (0.075, h + 0.13), (-0.03, h + 0.15), (-d / 2 + 0.028, h + 0.15)]
    for s in (-1, 1):
        x = s * (w / 2 - 0.024)
        kit.extrude(cheek, x - 0.014, x + 0.014, "x", "potting_z", bevel=0.003, segments=1)
    # Sur le plateau.
    flower_pot(-0.5, h, -0.1, 0.088)
    flower_pot(-0.31, h, -0.19, 0.07)
    for k in range(3):
        flower_pot(-0.31 + 0.004 * k, h + 0.04 * (k + 1), -0.19 + 0.003 * k, 0.07)
    flower_pot(-0.35, h, 0.0, 0.056)
    flower_pot(-0.2, h, -0.06, 0.046)
    seedling_tray(0.045, h, -0.13, 0)
    trowel(-0.1, h, 0.12, 25)
    open_sack(0.42, h, -0.12, 0.155, 0.235, "burlap", "soil")
    turned([(0.004, 0.05), (0.025, 0.044), (0.05, 0.027), (0.08, 0.01), (0.105, 0.0)], "soil", (0.23, h, 0.08), 22, wave=lambda a, y, r: r * (0.12 * math.sin(3 * a + 1) + 0.09 * math.sin(7 * a + 90 * y)))
    crumbs(0.23, h, 0.08, 0.1, 13, "soil", 5)
    # Sous la table.
    base = sy + 0.023
    flower_pot(-0.02, base, 0.0, 0.078, saucer=True)
    flower_pot(0.19, base, -0.05, 0.095)
    watering_can(0.35, base, 0.03, 0)


# --- Table et chaises de jardin -------------------------------------------------------------------------------------------------------

def flat_ring(radius, width, y0, y1, material, sides):
    lathe([(radius - width / 2, y0), (radius + width / 2, y0), (radius + width / 2, y1), (radius - width / 2, y1)], material, sides=sides, closed=True)


def spokes(r0, r1, y, count, width0, width1, height, material, shift=0.0):
    """Des lames rayonnantes, plus larges vers l'extérieur ; sans dessous, il ne se voit pas."""
    bm = bmesh.new()
    for k in range(count):
        a = 2 * PI * (k + shift) / count
        c, s = math.cos(a), math.sin(a)
        top, low = [], []
        for r, half in ((r0, width0 / 2), (r1, width1 / 2)):
            for side in (-1, 1):
                p = (c * r - s * side * half, s * r + c * side * half)
                top.append(bm.verts.new((p[0], y, p[1])))
                low.append(bm.verts.new((p[0], y - height, p[1])))
        bm.faces.new((top[0], top[1], top[3], top[2]))
        bm.faces.new((low[0], low[2], low[3], low[1]))
        bm.faces.new((top[0], top[2], low[2], low[0]))
        bm.faces.new((top[1], low[1], low[3], top[3]))
    kit._add(bm, material, kit.godot_matrix(), recalc=False)


def spiral(center, r0, turns, start, flip=1, steps=8):
    """Une volute plate : [(x, y), ...] du dehors vers le centre."""
    out = []
    for k in range(steps):
        t = k / (steps - 1)
        a = start + flip * 2 * PI * turns * t
        r = r0 * (1 - 0.72 * t)
        out.append((center[0] + r * math.cos(a), center[1] + r * math.sin(a)))
    return out


def garden_chair():
    """Une chaise de fer forgé ; elle regarde vers +z."""
    m = "garden_green"
    seat, r = 0.45, 0.2
    flat_ring(r - 0.009, 0.022, seat - 0.02, seat, m, 24)
    flat_ring(0.125, 0.012, seat - 0.01, seat - 0.001, m, 16)
    flat_ring(0.045, 0.012, seat - 0.01, seat - 0.001, m, 12)
    spokes(0.045, 0.124, seat - 0.002, 14, 0.008, 0.015, 0.008, m)
    spokes(0.125, r - 0.012, seat - 0.002, 24, 0.009, 0.013, 0.008, m)
    for sx in (-1, 1):
        for sz in (-1, 1):
            foot = (sx * (0.185 if sz > 0 else 0.175), 0.0, sz * (0.18 if sz > 0 else 0.2))
            path = spline([(sx * 0.06, seat - 0.012, sz * 0.165), (sx * 0.115, seat - 0.045, sz * 0.148), (sx * 0.137, seat - 0.14, sz * 0.142), (sx * 0.143, 0.17, sz * 0.146), foot], 3)
            pipe(path, 0.0085, m, 5)
            kit.cyl((foot[0], 0.008, foot[2]), 0.012, 0.015, 0.016, m, 7)
            pipe([(sx * 0.142, seat - 0.16, sz * 0.142), (sx * 0.142, seat - 0.185, sz * 0.143)], 0.012, m, 6)
    pipe([(0.2 * math.cos(a), 0.14, 0.2 * math.sin(a)) for a in np.linspace(0, 2 * PI, 19)[:-1]], 0.0055, m, 4, closed=True)

    def back(x, y):
        """Le plan du dossier, un peu incliné et creusé."""
        t = (y - seat) / 0.45
        return (x, y, -0.17 - 0.085 * t + 0.45 * x * x)
    outline = [(-0.115, seat - 0.01), (-0.125, seat + 0.03), (-0.152, 0.62), (-0.172, 0.76), (-0.178, 0.815), (-0.165, 0.85), (-0.125, 0.862), (-0.08, 0.872), (-0.035, 0.893), (0.0, 0.9)]
    outline += [(-x, y) for x, y in outline[-2::-1]]
    pipe([back(x, y) for x, y in spline(outline, 2)], 0.0095, m, 5)
    pipe([back(x, y) for x, y in spline([(-0.146, 0.605), (-0.07, 0.625), (0.0, 0.632), (0.07, 0.625), (0.146, 0.605)], 2)], 0.0058, m, 4)
    pipe([back(x, y) for x, y in spline([(-0.115, 0.728), (-0.06, 0.757), (0.0, 0.768), (0.06, 0.757), (0.115, 0.728)], 3)], 0.0058, m, 4)
    pipe([back(x, y) for x, y in ((-0.12, seat + 0.025), (0.0, seat + 0.03), (0.12, seat + 0.025))], 0.0065, m, 4)
    for x0, x1, top in ((0.0, 0.0, 0.767), (0.022, 0.05, 0.759), (0.045, 0.1, 0.74)):
        for s in ((1,) if x0 == 0 else (-1, 1)):
            pipe([back(s * x, y) for x, y in spline([(x0, seat + 0.028), (x0 + (x1 - x0) * 0.3, 0.58), (x0 + (x1 - x0) * 0.7, 0.68), (x1, top)], 2)], 0.0055, m, 4)
    for s in (-1, 1):
        for center, r0, start, flip in (((0.052, 0.83), 0.034, -0.4, 1), ((0.128, 0.81), 0.034, 3.4, 1), ((0.122, 0.695), 0.028, 1.2, -1)):
            pipe([back(s * x, y) for x, y in spiral(center, r0, 1.05, start, flip)], 0.0048, m, 4)


def bistro_set():
    """Une table ronde de fer forgé et ses deux chaises, à gauche et à droite, un peu en arrière."""
    m = "garden_green"
    h, r = 0.74, 0.4
    lathe([(r - 0.03, h - 0.004), (r - 0.012, h), (r - 0.003, h - 0.003), (r, h - 0.01), (r - 0.002, h - 0.028), (r - 0.012, h - 0.03), (r - 0.03, h - 0.016)][::-1], m, sides=40, closed=True)
    for radius, width, sides in ((0.29, 0.016, 32), (0.13, 0.014, 20), (0.045, 0.014, 12)):
        flat_ring(radius, width, h - 0.014, h - 0.002, m, sides)
    spokes(0.045, 0.13, h - 0.003, 20, 0.007, 0.013, 0.01, m)
    spokes(0.13, 0.288, h - 0.003, 36, 0.009, 0.013, 0.01, m)
    spokes(0.29, r - 0.02, h - 0.003, 54, 0.016, 0.0195, 0.01, m)
    flat_ring(0.33, 0.007, h - 0.013, h - 0.002, m, 36)
    for k in range(5):
        with kit.group((0, 0, 0), (0, 72 * k + 20, 0)):
            path = spline([(0.285, h - 0.02, 0), (0.215, h - 0.08, 0), (0.15, h - 0.21, 0), (0.122, h - 0.36, 0), (0.142, 0.24, 0), (0.235, 0.1, 0), (0.29, 0.03, 0), (0.3, 0.0, 0)], 3)
            pipe(path, 0.0105, m, 5)
            kit.cyl((0.3, 0.009, 0), 0.014, 0.018, 0.018, m, 8)
            for (cx, cy), r0, start, flip in (((0.196, 0.505), 0.036, 2.6, -1), ((0.19, 0.285), 0.032, 3.6, 1)):
                pipe([(x, y, 0.0) for x, y in spiral((cx, cy), r0, 1.05, start, flip)], 0.0058, m, 4)
            pipe(spline([(0.226, 0.488, 0), (0.24, 0.42, 0), (0.236, 0.34, 0), (0.216, 0.3, 0)], 3), 0.0058, m, 4)
    for y, radius in ((0.52, 0.128), (0.265, 0.128)):
        lathe([(radius - 0.005, y - 0.012), (radius + 0.004, y - 0.012), (radius + 0.004, y + 0.012), (radius - 0.005, y + 0.012)], m, sides=24, closed=True)
    for s in (-1, 1):
        with kit.group((s * 0.6, 0, -0.24), (0, -s * 66, 0)):
            garden_chair()


# --- Brouette ------------------------------------------------------------------------------------------------------------------------------

def wheelbarrow():
    """Une vieille brouette de bois, la roue vers +z, pleine de feuilles mortes, un râteau posé dessus."""
    # Les brancards : de l'essieu aux poignées.
    def shaft(z):
        """Demi-écart et hauteur du brancard."""
        t = (0.62 - z) / 1.45
        return 0.13 + 0.15 * t, 0.235 + 0.27 * t
    for s in (-1, 1):
        a, b, c, e = 0.66, -0.52, -0.6, -0.84
        beam((s * shaft(a)[0], shaft(a)[1], a), (s * shaft(b)[0], shaft(b)[1], b), 0.036, 0.062, "barrow_z", 0.005)
        beam((s * shaft(b)[0], shaft(b)[1] + 0.003, b + 0.004), (s * shaft(c)[0], shaft(c)[1] + 0.008, c), 0.032, 0.044, "barrow_z", 0.005)
        pipe([(s * shaft(z)[0], shaft(z)[1] + 0.008, z) for z in (c + 0.01, -0.66, -0.76, e + 0.012, e)], [0.02, 0.016, 0.0185, 0.0185, 0.004], "barrow_z", 8)
        kit.cyl((s * (shaft(0.6)[0] + 0.02), shaft(0.6)[1], 0.6), 0.012, 0.014, 0.012, "vice_iron", 8, (0, 0, 90))
        # Le pied et sa jambe de force.
        x, y = shaft(-0.3)
        beam((s * (x + 0.026), y + 0.05, -0.3), (s * (x + 0.05), 0.0, -0.33), 0.05, 0.036, "barrow_y", 0.004)
        beam((s * (x + 0.004), y - 0.01, -0.5), (s * (x + 0.034), 0.13, -0.33), 0.02, 0.024, "barrow_y")
        for yy in (y + 0.01, 0.17):
            kit.cyl((s * (x + 0.045 + (y - yy) * 0.06), yy, -0.305 - (y - yy) * 0.06), 0.007, 0.008, 0.008, "vice_iron", 6, (0, 0, -90 * s))
    beam((-0.27, 0.14, -0.33), (0.27, 0.14, -0.33), 0.022, 0.034, "barrow_x")
    beam((-0.24, 0.27, -0.2), (0.24, 0.27, -0.2), 0.04, 0.03, "barrow_x")
    # La roue à douze rais, cerclée de fer.
    wy, wz, wr = 0.24, 0.6, 0.24
    with kit.group((0, wy, wz), (0, 0, 90)):
        lathe([(wr - 0.048, -0.02), (wr - 0.008, -0.022), (wr - 0.008, 0.022), (wr - 0.048, 0.02)], "barrow_z", sides=28, closed=True)
        lathe([(wr - 0.009, -0.024), (wr, -0.024), (wr, 0.024), (wr - 0.009, 0.024)], "tyre_iron", sides=28, closed=True)
        for k in range(12):
            a = 2 * PI * k / 12
            beam((0.03 * math.cos(a), 0, 0.03 * math.sin(a)), ((wr - 0.044) * math.cos(a), 0, (wr - 0.044) * math.sin(a)), 0.018, 0.016, "barrow_z")
        lathe([(0.0, -0.05), (0.024, -0.05), (0.026, -0.03), (0.036, -0.026), (0.036, 0.026), (0.026, 0.03), (0.024, 0.05), (0.0, 0.05)], "vice_iron", sides=14)
        kit.cyl((0, 0, 0), 0.0105, 0.0105, 0.27, "vice_iron", 8)
    # Le bac évasé : un fond, quatre côtés de planches, des tasseaux.
    low, high = (0.17, 0.375, -0.3, 0.2), (0.3, 0.685, -0.44, 0.42)        # demi-largeur, hauteur, z arrière, z avant

    def edge(t):
        return tuple(low[i] + (high[i] - low[i]) * t for i in range(4))

    def height(z, t):
        """Le bac suit la pente des brancards."""
        return edge(t)[1] - 0.12 * (z / 0.9) * (1 - 0.3 * t)
    planks = 4
    for k in range(planks):
        t0, t1 = k / planks + 0.018, (k + 1) / planks - 0.018
        w0, _, b0, f0 = edge(t0)
        w1, _, b1, f1 = edge(t1)
        for s in (-1, 1):
            q = [(s * w0, height(f0, t0), f0), (s * w0, height(b0, t0), b0), (s * w1, height(b1, t1), b1), (s * w1, height(f1, t1), f1)]
            hexa(q if s > 0 else [q[1], q[0], q[3], q[2]], 0.018, "barrow_z")
        for z0, z1, flip in ((f0, f1, False), (b0, b1, True)):
            q = [(-w0, height(z0, t0), z0), (w0, height(z0, t0), z0), (w1, height(z1, t1), z1), (-w1, height(z1, t1), z1)]
            hexa([q[1], q[0], q[3], q[2]] if flip else q, 0.018, "barrow_x")
    w0, _, b0, f0 = edge(0.0)
    hexa([(-w0, height(b0, 0), b0), (-w0, height(f0, 0), f0), (w0, height(f0, 0), f0), (w0, height(b0, 0), b0)][::-1], -0.018, "barrow_z")
    # Les tasseaux et leurs rivets.
    for s in (-1, 1):
        for u in (0.2, 0.82):
            rows = []
            for t in (-0.12, 1.05):
                w, _, b, f = edge(t)
                z = b + (f - b) * u
                rows.append(np.array((s * (w + 0.012), height(z, t), z)))
            beam(rows[0], rows[1], 0.04, 0.022, "barrow_y", 0.003)
            for q in (0.16, 0.88):
                p = rows[0] + (rows[1] - rows[0]) * q
                kit.sphere((p[0] + s * 0.011, p[1], p[2]), 0.0075, "vice_iron", (0.6, 1, 1), 6, 4)
        for z_edge, face in ((3, 1), (2, -1)):
            rows = []
            for t in (-0.04, 1.03):
                e = edge(t)
                z = e[z_edge] + face * 0.012
                rows.append(np.array((s * e[0] * 0.62, height(z, t), z)))
            beam(rows[0], rows[1], 0.036, 0.02, "barrow_y", 0.003)
        for k in range(4):
            for z_edge, face in ((3, -1), (2, 1)):
                e = edge((k + 0.5) / 4)
                z = e[z_edge] + face * 0.02
                kit.sphere((s * (e[0] + 0.001), height(z, (k + 0.5) / 4), z), 0.0055, "vice_iron", (0.6, 1, 1), 5, 3)
    # La lisse du haut.
    w, _, b, f = edge(1.0)
    rim = [(-w, f), (w, f), (w, b), (-w, b)]
    for (x0, z0), (x1, z1) in zip(rim, rim[1:] + rim[:1]):
        beam((x0, height(z0, 1.0) + 0.004, z0), (x1, height(z1, 1.0) + 0.004, z1), 0.028, 0.022, "barrow_x" if z0 == z1 else "barrow_z", 0.004)
    # Les feuilles mortes.
    rng = np.random.default_rng(9)
    w, _, b, f = edge(0.86)
    cols, lines = 8, 10
    rows = []

    def heap(x, z):
        u, v = x / w, (z - (b + f) / 2) / ((f - b) / 2)
        return height(z, 0.8) + 0.075 * max(0.0, (1 - u * u) * (1 - v * v)) ** 0.7
    for i in range(lines + 1):
        z = b + 0.014 + (f - b - 0.028) * i / lines
        rows.append([(x, heap(x, z), z) for x in np.linspace(-w + 0.016, w - 0.016, cols + 1)])
    grid_surface(rows[::-1], "maple_floor")
    leaves = Leaves("maple_a", "maple_b", "maple_c")
    n = 118
    for k in range(n):
        u, v = (k * 0.7548777) % 1.0, (k * 0.5698403) % 1.0
        x, z = (u * 2 - 1) * (w - 0.05), b + 0.05 + (f - b - 0.1) * v
        lift = 0.006 + 0.018 * rng.random()
        a = rng.uniform(0, 2 * PI)
        tilt = np.array((rng.uniform(-0.45, 0.45) + 0.5 * x / w, 1.0, rng.uniform(-0.45, 0.45)))
        size = rng.uniform(0.07, 0.095)
        way = np.array((math.cos(a), 0, math.sin(a)))
        way = way - unit(tilt) * float(way @ unit(tilt))
        leaves.add(int(rng.choice([0, 1, 2], p=[0.45, 0.33, 0.22])), MAPLE, np.array((x, heap(x, z) + lift, z)) - way * size * 0.45, way, tilt, size, 1.0, 0.1, 0.15, both=False)
    leaves.finish()
    # Le râteau, les dents dans les feuilles, le manche vers l'arrière.
    head, grip = np.array((-0.04, heap(0, 0.06) + 0.07, 0.07)), np.array((0.13, heap(0, 0.06) + 0.4, -0.9))
    way = unit(head - grip)
    pipe([tuple(grip), tuple(grip - way * -0.02), tuple(head - way * 0.05)], [0.006, 0.0135, 0.0125], "potting_z", 8)
    pipe([tuple(head - way * 0.13), tuple(head - way * 0.03), tuple(head + way * 0.01)], [0.0165, 0.0165, 0.008], "tyre_iron", 8)
    side = unit(np.cross(way, (0, 1, 0)))
    up = np.cross(side, way)
    ends = []
    for k in range(13):
        u = (k - 6) / 6
        spread = side * u * 0.155 + way * (0.24 - 0.035 * u * u)
        tip = head + spread - up * 0.012
        middle = head + spread * 0.55 + up * 0.004
        ends.append(middle)
        pipe([tuple(head), tuple(middle), tuple(tip), tuple(tip + way * 0.018 - up * 0.05)], 0.0032, "tyre_iron", 4)
    pipe([tuple(p) for p in ends[::2]], 0.0042, "tyre_iron", 4)


# --- Établi ---------------------------------------------------------------------------------------------------------------------------------------

def peg_canvas():
    """Le panneau perforé."""
    c = Canvas(1.4, 0.56, "#8b5f42", 760, -0.7, 0.98)
    c.grain("x", 0.05, 1.0, 3)
    px, py = (c.x / 0.036) % 1.0 - 0.5, (c.y / 0.036) % 1.0 - 0.5
    c.cover(c.edge(np.hypot(px, py) * 0.036 - 0.0046), "#4a2d1c")
    return c


painted("pegboard", peg_canvas, "z", "matte", edges=0.0, cavity=0.9)


def rag_canvas():
    c = Canvas(0.6, 0.6, "#c2b89f", 500, -0.3, -0.3)
    for x, y, r in ((0.05, 0.1, 0.05), (-0.12, -0.05, 0.035), (0.14, -0.1, 0.04), (-0.05, 0.2, 0.03)):
        d = np.hypot(c.x - x, (c.y - y) * 1.4) + 0.012 * np.sin(c.x * 90) * np.sin(c.y * 70)
        c.cover(np.clip(1 - d / r, 0, 1) * 0.5, "#8a7a60")
    c.shade(1 + 0.03 * np.sin(c.x * 2 * PI / 0.006) * np.sin(c.y * 2 * PI / 0.006))
    return c


painted("rag_dirty", rag_canvas, "y", "matte", edges=0.0, cavity=1.3)


def wrench(size, material="tool_steel", wide=1.0):
    """Une clé à fourche et à œil, à plat dans le plan (x, y), le trou en haut à l'origine."""
    s = size
    r = 0.115 * s * wide
    points = []
    # La tête du haut (l'œil), puis le manche, puis la fourche.
    for k in range(7):
        a = -0.35 * PI + 1.7 * PI * k / 6 - 0.0
        points.append((r * math.cos(a), r * math.sin(a)))
    neck = 0.05 * s * wide
    left = [(-neck, -r * 1.0), (-neck, -s * 0.8)]
    jaw = r * 1.18
    fork = [(-jaw, -s * 0.9), (-jaw * 0.92, -s * 1.03), (-jaw * 0.42, -s * 1.07), (-jaw * 0.4, -s * 0.94), (jaw * 0.4, -s * 0.94), (jaw * 0.42, -s * 1.07), (jaw * 0.92, -s * 1.03), (jaw, -s * 0.9)]
    right = [(neck, -s * 0.8), (neck, -r * 1.0)]
    outline = points[:-1] + left + fork + right
    kit.extrude(outline, 0.0, 0.008, "z", material, bevel=0.0012, segments=1)
    kit.cyl((0, 0, 0.0083), r * 0.5, r * 0.5, 0.001, "gap", 8, (90, 0, 0))


def pegged_tools(z):
    """La scie, le marteau, la pince, les clés et le tournevis, pendus au panneau."""
    with kit.group((-0.5, 1.4, z + 0.006), (0, 0, 8)):
        blade = [(-0.03, 0.0), (0.06, -0.01), (0.05, -0.34), (0.012, -0.34)]
        kit.extrude(blade, 0.0, 0.003, "z", "tool_steel")
        grip = [(-0.075, 0.05), (-0.06, 0.075), (0.02, 0.085), (0.062, 0.07), (0.066, -0.005), (0.03, -0.035), (-0.035, -0.03), (-0.045, 0.0)]
        kit.extrude(grip, -0.003, 0.014, "z", "potting_x", bevel=0.004, segments=1)
        kit.extrude([(-0.04, 0.025), (-0.03, 0.048), (0.025, 0.053), (0.03, 0.03)], 0.012, 0.0148, "z", "gap")
        for x, y in ((0.045, 0.0), (0.02, -0.018)):
            kit.cyl((x, y, 0.0145), 0.005, 0.005, 0.002, "old_brass", 8, (90, 0, 0))
    with kit.group((-0.335, 1.435, z + 0.022)):
        kit.box((0.0, 0.0, 0), (0.05, 0.03, 0.028), "tool_steel", bevel=0.004, segments=1)
        kit.sphere((-0.052, 0.0, 0), 0.02, "tool_steel", segments=9, rings=6)
        pipe([(-0.04, 0, 0), (-0.02, 0, 0)], 0.011, "tool_steel", 7)
        pipe([(0.02, 0, 0), (0.036, 0, 0), (0.037, 0, 0), (0.062, 0, 0)], [0.012, 0.012, 0.019, 0.019], "tool_steel", 9)
        kit.cyl((0.062, 0, 0), 0.019, 0.019, 0.001, "tool_steel", 9, (0, 0, 90))
        pipe([(0, 0.02, 0), (0, -0.05, 0), (0, -0.14, 0), (0, -0.21, 0), (0, -0.3, 0), (0, -0.312, 0)], [0.0095, 0.0095, 0.0095, 0.0135, 0.0125, 0.005], "potting_y", 7)
    with kit.group((-0.19, 1.36, z + 0.012)):
        for s in (-1, 1):
            kit.extrude([(s * 0.002, 0.075), (s * 0.014, 0.05), (s * 0.02, 0.012), (s * 0.012, -0.012), (0.0, -0.018), (0.0, 0.07)], -0.005 + 0.002 * s, 0.008 + 0.002 * s, "z", "tool_steel", bevel=0.001, segments=1)
            pipe(spline([(s * 0.006, -0.005, 0), (s * 0.03, -0.06, 0), (s * 0.036, -0.12, 0), (s * 0.02, -0.185, 0), (s * 0.018, -0.19, 0)], 2), [0.007, 0.0085, 0.0085, 0.0095, 0.004], "grip_black", 6)
        kit.cyl((0, 0.0, 0.011), 0.009, 0.009, 0.004, "vice_iron", 8, (90, 0, 0))
    for k, (x, size) in enumerate(((-0.05, 0.2), (0.025, 0.215), (0.1, 0.225), (0.185, 0.245), (0.295, 0.285))):
        with kit.group((x, 1.43, z + 0.004)):
            wrench(size, wide=0.92 if k < 4 else 1.05)
        pipe([(x, 1.433, z - 0.004), (x, 1.433, z + 0.02), (x, 1.442, z + 0.022)], 0.0032, "vice_iron", 5)
    with kit.group((0.42, 1.43, z + 0.014)):
        lathe([(0.0, 0.0), (0.012, 0.004), (0.0155, 0.02), (0.0155, 0.075), (0.01, 0.095), (0.008, 0.1), (0.0, 0.1)], "grip_black", (0, -0.1, 0), 9)
        kit.cyl((0, -0.165, 0), 0.0045, 0.0045, 0.13, "tool_steel", 6)
        kit.box((0, -0.238, 0), (0.011, 0.018, 0.003), "tool_steel")
    # La clé à molette, couchée.
    with kit.group((0.02, 1.075, z + 0.006), (0, 0, -8)):
        kit.extrude([(-0.055, -0.008), (-0.03, -0.024), (0.02, -0.012), (0.2, -0.01), (0.215, -0.02), (0.24, -0.012), (0.245, 0.006), (0.232, 0.02), (0.21, 0.018), (0.2, 0.012), (0.02, 0.016), (0.0, 0.034), (-0.03, 0.044), (-0.06, 0.036), (-0.036, 0.02), (-0.032, 0.006)], 0.0, 0.01, "z", "tool_steel", bevel=0.0015, segments=1)
        kit.cyl((0.004, -0.006, 0.011), 0.008, 0.008, 0.014, "vice_iron", 8, (0, 0, 90))
        kit.cyl((0.226, 0.0, 0.0105), 0.009, 0.009, 0.001, "gap", 8, (90, 0, 0))


def vice(x, y, z, turn, size=1.0):
    """Un gros étau : le mors mobile et sa vis vers +z."""
    m = "vice_iron"
    with kit.group((x, y, z), (0, turn, 0), size):
        lathe([(0.0, 0.0), (0.085, 0.0), (0.085, 0.014), (0.07, 0.02), (0.066, 0.034), (0.05, 0.042), (0.0, 0.042)], m, sides=20)
        for s in (-1, 1):
            kit.box((s * 0.092, 0.009, 0), (0.05, 0.018, 0.045), m, bevel=0.004, segments=1)
            kit.cyl((s * 0.1, 0.022, 0), 0.01, 0.011, 0.01, "tool_steel", 6)
        kit.extrude([(-0.1, 0.04), (0.065, 0.04), (0.065, 0.125), (-0.02, 0.125), (-0.05, 0.115), (-0.115, 0.115), (-0.115, 0.075)], -0.045, 0.045, "x", m, bevel=0.006, segments=1)
        kit.box((0, 0.121, -0.085), (0.07, 0.014, 0.075), m, bevel=0.003, segments=1)
        kit.box((0, 0.13, 0.045), (0.155, 0.05, 0.036), m, bevel=0.005, segments=1)
        kit.box((0, 0.141, 0.0655), (0.15, 0.026, 0.008), "tool_steel", bevel=0.001, segments=1)
        # Le mors mobile et sa glissière.
        kit.box((0, 0.079, 0.11), (0.056, 0.05, 0.2), m, bevel=0.004, segments=1)
        kit.extrude([(0.105, 0.055), (0.165, 0.055), (0.17, 0.1), (0.15, 0.15), (0.105, 0.155)], -0.05, 0.05, "x", m, bevel=0.006, segments=1)
        kit.box((0, 0.13, 0.115), (0.155, 0.05, 0.032), m, bevel=0.005, segments=1)
        kit.box((0, 0.141, 0.0965), (0.15, 0.026, 0.008), "tool_steel", bevel=0.001, segments=1)
        for k in range(9):
            for zz in (0.0655, 0.0965):
                kit.box((-0.064 + 0.016 * k, 0.1545, zz), (0.003, 0.0015, 0.008), "gap")
        # La vis et sa barre.
        kit.cyl((0, 0.079, 0.2), 0.024, 0.027, 0.03, m, 14, (90, 0, 0))
        kit.cyl((0, 0.079, 0.225), 0.02, 0.02, 0.04, "tool_steel", 12, (90, 0, 0))
        kit.cyl((0.004, 0.02, 0.225), 0.0065, 0.0065, 0.2, "tool_steel", 7)
        for yy in (-0.082, 0.122):
            kit.sphere((0.004, yy, 0.225), 0.0125, "tool_steel", segments=8, rings=6)


def oil_can(x, y, z, turn, cone=False, size=1.0):
    with kit.group((x, y, z), (0, turn, 0), size):
        if cone:
            lathe([(0.0, 0.0), (0.062, 0.0), (0.064, 0.004), (0.062, 0.01), (0.02, 0.125), (0.018, 0.15), (0.0, 0.15)], "oil_tin", sides=18)
            lathe([(0.0628, 0.009), (0.045, 0.062), (0.0415, 0.07)], "rust_red", sides=18)
            pipe(spline([(0, 0.145, 0), (0.0, 0.2, 0), (-0.012, 0.255, 0), (-0.006, 0.29, 0)], 3), [0.009, 0.006, 0.0036], "oil_tin", 7)
            pipe(spline([(-0.03, 0.1, 0), (-0.055, 0.15, 0), (-0.048, 0.17, 0)], 3), 0.0045, "oil_tin", 5)
        else:
            lathe([(0.0, 0.0), (0.05, 0.0), (0.052, 0.005), (0.049, 0.01), (0.049, 0.112), (0.052, 0.116), (0.048, 0.122), (0.025, 0.14), (0.0, 0.142)], "oil_tin", sides=18)
            lathe([(0.017, 0.0), (0.019, 0.004), (0.019, 0.016), (0.008, 0.024), (0.0, 0.024)], "old_brass", (0, 0.138, 0), 12)
            pipe(spline([(0, 0.155, 0), (-0.01, 0.185, 0), (-0.05, 0.215, 0), (-0.075, 0.23, 0)], 3), [0.006, 0.005, 0.0032], "oil_tin", 7)
            pipe(spline([(0.048, 0.1, 0), (0.08, 0.105, 0), (0.084, 0.06, 0), (0.05, 0.03, 0)], 3), 0.0055, "oil_tin", 5)


def folded_rags(x, y, z, turn, count):
    rng = np.random.default_rng(int(abs(x) * 100) + 1)
    with kit.group((x, y, z), (0, turn, 0)):
        for k in range(count):
            w, d = 0.2 - 0.008 * k, 0.15 - 0.006 * k
            y0 = 0.03 * k
            ox = rng.uniform(-0.006, 0.006)
            skin([(rounded(w * 0.9, d * 0.88, 0.02, 2, ox, 0), y0 + 0.031), (rounded(w, d * 0.97, 0.02, 2, ox, 0), y0 + 0.025), (rounded(w * 1.01, d, 0.02, 2, ox, 0), y0 + 0.017), (rounded(w * 0.985, d * 0.975, 0.02, 2, ox, 0), y0 + 0.0145),
                  (rounded(w * 1.01, d, 0.02, 2, ox, 0), y0 + 0.011), (rounded(w * 0.96, d * 0.95, 0.02, 2, ox, 0), y0)], "rag", cap_top=True)


def hanging_rag(x, y, z):
    """Un chiffon jeté sur le bord du plateau, en plis."""
    rows, columns = [], 11
    profile = [(-0.17, 0.004), (-0.12, 0.016), (-0.06, 0.012), (-0.01, 0.008), (0.012, 0.0), (0.02, -0.04), (0.022, -0.09), (0.024, -0.14)]
    for i, (dz, dy) in enumerate(profile):
        t = i / (len(profile) - 1)
        row = []
        for k in range(columns):
            u = k / (columns - 1) * 2 - 1
            fold = 0.010 * math.sin(u * 7 + 1.5 * t) + 0.006 * math.sin(u * 13 + 4 * t)
            wide = 0.11 - 0.035 * t + 0.02 * math.sin(3 * t)
            drop = 0.035 * (u * 0.6 + 0.4 * u * u) * max(0.0, t - 0.5) * 2
            if dy > 0.002:
                row.append((x + u * wide - 0.05 * (1 - t), y + dy + abs(fold) * 0.9, z + dz + 0.02 * u))
            else:
                row.append((x + u * wide - 0.05 * (1 - t), y + dy - drop, z + dz + fold * 0.9 + 0.006))
        rows.append(row)
    grid_surface(rows[::-1], "rag_dirty")
    grid_surface([[(px, py - 0.004, pz - 0.004) for px, py, pz in row] for row in rows], "rag_dirty")


def small_tray(x, y, z, w, d, h, turn):
    with kit.group((x, y, z), (0, turn, 0)):
        for s in (-1, 1):
            kit.box((0, h / 2, s * (d / 2 - 0.006)), (w, h, 0.012), "crate_x", bevel=0.002, segments=1)
            kit.box((s * (w / 2 - 0.006), h / 2, 0), (0.012, h, d - 0.024), "crate_z")
        kit.box((0, 0.006, 0), (w - 0.02, 0.01, d - 0.02), "crate_x")


def workbench_garage():
    """L'établi du garage : étau, panneau d'outils, burettes, chiffons."""
    w, d, h = 1.6, 0.68, 0.9
    lx, lz, leg = w / 2 - 0.085, d / 2 - 0.075, 0.095
    for k in range(4):
        kit.box((0, h - 0.028, (k - 1.5) * d / 4), (w, 0.056, d / 4 - 0.002), "bench_x", bevel=0.006, segments=1)
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * lx, sz * lz
            kit.box((x, (h - 0.056) / 2, z), (leg, h - 0.056, leg), "bench_y", bevel=0.007, segments=1)
            # Les équerres arrondies.
            curve = [(0, 0), (0.115, 0)] + [(0.115 - 0.09 * math.sin(a), -0.115 + 0.1 * math.cos(a)) for a in np.linspace(0.1, PI / 2, 5)] + [(0.0, -0.14)]
            kit.extrude([(x - sx * (leg / 2 + a), h - 0.24 + b) for a, b in curve], z - 0.017, z + 0.017, "z", "bench_x")
            kit.extrude([(z - sz * (leg / 2 + a), h - 0.24 + b) for a, b in curve], x - 0.017, x + 0.017, "x", "bench_z")
    ay, ah = h - 0.056 - 0.095, 0.19
    kit.box((0, ay, lz + 0.008), (2 * lx - leg, ah, 0.03), "bench_x")
    kit.box((0, ay, -lz), (2 * lx - leg, ah, 0.03), "bench_x")
    for s in (-1, 1):
        kit.box((s * lx, ay, 0), (0.03, ah, 2 * lz - leg), "bench_z")
        kit.box((s * 0.33, ay + 0.002, lz + 0.024), (0.628, 0.158, 0.004), "gap")
        kit.box((s * 0.33, ay + 0.002, lz + 0.031), (0.616, 0.146, 0.018), "bench_x", bevel=0.004, segments=1)
        # Une poignée de fer noir.
        z = lz + 0.04
        pipe(spline([(s * 0.33 - 0.07, ay + 0.012, z), (s * 0.33 - 0.066, ay - 0.004, z + 0.022), (s * 0.33, ay - 0.012, z + 0.03), (s * 0.33 + 0.066, ay - 0.004, z + 0.022), (s * 0.33 + 0.07, ay + 0.012, z)], 2), [0.0075, 0.0085, 0.0085, 0.0075], "vice_iron", 6)
        for t in (-1, 1):
            kit.box((s * 0.33 + t * 0.072, ay + 0.012, z + 0.001), (0.03, 0.036, 0.005), "vice_iron", bevel=0.001, segments=1)
    # La tablette du bas.
    sy = 0.24
    for k in range(4):
        kit.box((0, sy, (k - 1.5) * (d - 0.07) / 4), (w - 0.1, 0.03, (d - 0.07) / 4 - 0.003), "bench_x", bevel=0.004, segments=1)
    for s in (-1, 1):
        kit.box((0, sy - 0.035, s * lz), (2 * lx - leg, 0.05, 0.04), "bench_x")
    # Le panneau et son cadre au fronton en gradins.
    z = -d / 2 + 0.03
    x0, x1, y0, y1 = -0.72, 0.72, h, 1.55
    kit.box((0, (y0 + y1) / 2, z), (x1 - x0 - 0.04, y1 - y0 - 0.04, 0.014), "pegboard")
    for s in (-1, 1):
        kit.box((s * (x1 - 0.032), (y0 + y1) / 2, z + 0.002), (0.064, y1 - y0, 0.036), "bench_y", bevel=0.005, segments=1)
        kit.extrude([(z + 0.018, h), (z + 0.15, h), (z + 0.15, h + 0.03), (z + 0.045, h + 0.2), (z + 0.018, h + 0.2)], s * (x1 - 0.03) - 0.014, s * (x1 - 0.03) + 0.014, "x", "bench_z")
    kit.box((0, y1 - 0.032, z + 0.002), (x1 - x0, 0.064, 0.037), "bench_x", bevel=0.005, segments=1)
    kit.box((0, y0 + 0.028, z + 0.002), (x1 - x0 - 0.12, 0.056, 0.034), "bench_x", bevel=0.005, segments=1)
    crown = [(-0.5, y1), (0.5, y1), (0.47, y1 + 0.026), (0.34, y1 + 0.026), (0.31, y1 + 0.055), (-0.31, y1 + 0.055), (-0.34, y1 + 0.026), (-0.47, y1 + 0.026)]
    kit.extrude(crown, z - 0.014, z + 0.018, "z", "bench_x", bevel=0.004, segments=1)
    pegged_tools(z + 0.007)
    # Sur le plateau.
    vice(-0.6, h, 0.16, -28, 1.25)
    oil_can(-0.36, h, -0.12, 10, cone=True, size=1.1)
    oil_can(-0.2, h, -0.07, 0, size=1.1)
    small_tray(0.55, h, -0.13, 0.3, 0.14, 0.055, 0)
    with kit.group((0.5, h + 0.05, -0.13), (-90, 0, 70)):
        wrench(0.15)
    pipe([(0.53, h + 0.045, -0.12), (0.62, h + 0.06, -0.14)], [0.009, 0.011], "potting_x", 6)
    for x, zz, size, turn in ((0.6, 0.08, 0.17, 50), (0.69, 0.02, 0.13, 62)):
        with kit.group((x, h + 0.001, zz), (-90, turn, 0)):
            wrench(size)
    hanging_rag(0.4, h + 0.001, d / 2)
    # Sur la tablette.
    base = sy + 0.015
    cx, cz, cw, cd, ch = -0.42, -0.02, 0.4, 0.3, 0.235
    for k in range(3):
        y = base + 0.04 + 0.078 * k
        for s in (-1, 1):
            kit.box((cx, y, cz + s * cd / 2), (cw, 0.072, 0.014), "crate_x", bevel=0.002, segments=1)
            kit.box((cx + s * (cw / 2 - 0.007), y, cz), (0.014, 0.072, cd - 0.014), "crate_z", bevel=0.002, segments=1)
    for s in (-1, 1):
        kit.box((cx + s * (cw / 2 - 0.022), base + ch / 2, cz + cd / 2 + 0.01), (0.04, ch, 0.008), "crate_y")
    kit.box((cx, base + 0.05, cz), (cw - 0.03, 0.06, cd - 0.03), "gap")
    kit.extrude([(cx + 0.045 * math.cos(a) + math.copysign(0.02, math.cos(a)), base + 0.196 + 0.014 * math.sin(a)) for a in np.linspace(0.05, 2 * PI + 0.05, 13)[:-1]], cz + cd / 2 + 0.006, cz + cd / 2 + 0.0078, "z", "gap")
    oil_can(-0.13, base, 0.13, 0, size=0.95)
    folded_rags(0.13, base, 0.06, 6, 3)
    folded_rags(0.34, base, 0.17, -8, 4)
    small_tray(0.52, base, -0.08, 0.26, 0.17, 0.11, 0)


# id : (fonction, direction de la caméra de l'aperçu : la vue de l'image de référence, taille de la texture)
MODELS = {
    "plant_table": (plant_table, (-0.6, 0.42, 1.0), 2048),
    "wicker_armchair": (wicker_armchair, (0.62, 0.42, 1.0), 2048),
    "wicker_table": (wicker_table, (0.3, 0.5, 1.0), 2048),
    "citrus_planter": (citrus_planter, (-0.98, 0.5, 1.0), 2048),
    "orchid_pot": (orchid_pot, (0.0, 0.16, 1.0), 1024),
    "garden_urn": (garden_urn, (-0.98, 0.4, 1.0), 2048),
    "balustrade": (balustrade, (0.5, 0.35, 1.0), 1024),
    "topiary_cone": (topiary_cone, (0.3, 0.25, 1.0), 1024),
    "bistro_set": (bistro_set, (-0.15, 0.42, 1.0), 1024),
    "wheelbarrow": (wheelbarrow, (1.0, 0.75, 0.85), 2048),
    "workbench_garage": (workbench_garage, (0.55, 0.5, 1.0), 2048),
    "jerrycan": (jerrycan, (0.45, 0.25, 1.0), 1024),
    "tire_stack": (tire_stack, (0.5, 0.45, 1.0), 1024),
}


if __name__ == "__main__":
    run(MODELS)
