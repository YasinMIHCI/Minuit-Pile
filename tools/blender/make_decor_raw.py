"""Modélise des objets de décor d'après des images de référence (étape 8.7).

Chaque modèle brut est écrit dans sources/models/<id>/<id>.glb, comme un modèle venu d'une IA :
devant vers +Z (convention glTF), en mètres, origine au sol. Il passe ensuite par
tools/blender/clean_asset.py comme les autres (docs/pipeline_assets.md).

Les briques (box, cyl, loft, group…) viennent de make_props.py.

Lancement (Git Bash) :
  "/c/Program Files/Blender Foundation/Blender 5.0/blender.exe" -b --factory-startup \\
    --python tools/blender/make_decor_raw.py -- [--only chair_side,book_stack] [--preview <dossier>]
"""

import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import make_props as kit  # noqa: E402

RAW_DIR = os.path.join(kit.ROOT, "sources", "models")

kit.PALETTE.update({
    "macassar": ("#3d2219", 0.35, 0.0),
    "macassar_top": ("#472a1f", 0.3, 0.0),
    "walnut_red": ("#50301f", 0.45, 0.0),
    "walnut_red_dark": ("#42261a", 0.45, 0.0),
    "brass_old": ("#b8923f", 0.35, 0.9),
    "velvet_burgundy": ("#7d1c2c", 0.9, 0.0),
    "velvet_piping": ("#66131f", 0.9, 0.0),
})


# --- Outils --------------------------------------------------------------------------------

def smooth_curve(keys, t):
    """Valeur en t d'une courbe lisse qui passe par des points [(t, valeur), ...] (Hermite)."""
    if t <= keys[0][0]:
        return keys[0][1]
    if t >= keys[-1][0]:
        return keys[-1][1]

    def slope(i):
        a, b = keys[max(i - 1, 0)], keys[min(i + 1, len(keys) - 1)]
        return (b[1] - a[1]) / (b[0] - a[0])

    for i in range(len(keys) - 1):
        (t0, v0), (t1, v1) = keys[i], keys[i + 1]
        if t <= t1:
            h = t1 - t0
            s = (t - t0) / h
            return ((2 * s ** 3 - 3 * s ** 2 + 1) * v0 + (s ** 3 - 2 * s ** 2 + s) * h * slope(i)
                    + (-2 * s ** 3 + 3 * s ** 2) * v1 + (s ** 3 - s ** 2) * h * slope(i + 1))
    return keys[-1][1]


def square(cx, cz, width, depth, yaw=0.0):
    """Un carré tourné autour de la verticale, dans le plan (x, z)."""
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    corners = ((-1, -1), (1, -1), (1, 1), (-1, 1))
    return [(cx + c * a * width / 2 + s * b * depth / 2, cz - s * a * width / 2 + c * b * depth / 2)
            for a, b in corners]


def slab(front, back, material, bevel=0.0):
    """Un volume fermé entre deux grilles de points de même taille (devant et derrière)."""
    bm = bmesh.new()
    rows, cols = len(front), len(front[0])
    f = [[bm.verts.new(p) for p in row] for row in front]
    b = [[bm.verts.new(p) for p in row] for row in back]
    for i in range(rows - 1):
        for j in range(cols - 1):
            bm.faces.new((f[i][j], f[i][j + 1], f[i + 1][j + 1], f[i + 1][j]))
            bm.faces.new((b[i][j], b[i + 1][j], b[i + 1][j + 1], b[i][j + 1]))
    for i in range(rows - 1):
        bm.faces.new((f[i][0], f[i + 1][0], b[i + 1][0], b[i][0]))
        bm.faces.new((f[i][-1], b[i][-1], b[i + 1][-1], f[i + 1][-1]))
    for j in range(cols - 1):
        bm.faces.new((f[0][j], b[0][j], b[0][j + 1], f[0][j + 1]))
        bm.faces.new((f[-1][j], f[-1][j + 1], b[-1][j + 1], b[-1][j]))
    return kit._add(bm, material, kit.godot_matrix(), bevel, recalc=True)


def piping(outline, y, radius, material, section=6):
    """Un passepoil : un boudin fermé qui suit un contour horizontal."""
    bm = bmesh.new()
    n = len(outline)
    rings = []
    for i in range(n):
        p = Vector((outline[i][0], outline[i][1]))
        tangent = Vector(outline[(i + 1) % n]) - Vector(outline[i - 1])
        normal = Vector((tangent.y, -tangent.x)).normalized()
        ring = []
        for k in range(section):
            a = 2 * math.pi * k / section
            q = p + normal * radius * math.cos(a)
            ring.append(bm.verts.new((q.x, y + radius * math.sin(a), q.y)))
        rings.append(ring)
    for i in range(n):
        a, b = rings[i], rings[(i + 1) % n]
        for k in range(section):
            m = (k + 1) % section
            bm.faces.new((a[k], b[k], b[m], a[m]))
    return kit._add(bm, material, kit.godot_matrix(), recalc=True)


# --- Console demi-lune -----------------------------------------------------------------------

def console_deco():
    """Console murale demi-lune : plateau d'ébène, filets de laiton, deux pieds galbés."""
    half, depth = 0.6, 0.42

    def half_moon(inset):
        a, b = half - inset, depth - inset
        return [(a * math.cos(math.pi * k / 40), b * math.sin(math.pi * k / 40)) for k in range(41)]

    def disc(inset, y0, y1, material, bevel=0.0):
        kit.extrude(half_moon(inset), y0, y1, "y", material, bevel=bevel)

    disc(0.012, 0.832, 0.85, "macassar_top", 0.004)
    disc(0.0, 0.815, 0.834, "brass_old", 0.003)
    disc(0.012, 0.798, 0.816, "brass_old", 0.003)
    disc(0.034, 0.69, 0.8, "macassar")
    disc(0.024, 0.68, 0.692, "brass_old", 0.002)

    # Le galbe : le pied rentre vers le centre à mi-hauteur, puis ressort un peu au sol.
    shift = [(0.0, 0.105), (0.09, 0.128), (0.23, 0.15), (0.355, 0.132), (0.49, 0.08), (0.62, 0.025), (0.72, 0.0), (0.8, 0.0)]
    width = [(0.0, 0.044), (0.09, 0.046), (0.23, 0.048), (0.355, 0.06), (0.49, 0.074), (0.62, 0.078), (0.8, 0.072)]
    for side in (-1, 1):
        def section(y, grow=0.0):
            s, w = smooth_curve(shift, y), smooth_curve(width, y) + grow
            return square(side * (0.42 - 0.88 * s), 0.265 - 0.47 * s, w, w * 0.9, side * 32), y
        kit.loft([section(0.08 + 0.72 * k / 22) for k in range(23)], "macassar", bevel=0.004)
        kit.loft([section(0.0, -0.002), section(0.04, 0.003), section(0.085, 0.008)], "brass_old", bevel=0.002)
        kit.loft([section(0.085, 0.015), section(0.096, 0.015)], "brass_old", bevel=0.002)

    # L'entretoise cintrée et son fronton à gradins.
    def bar(x0, x1, bottom, top, thick, steps, material="macassar"):
        front, back = [], []
        for f in (0.0, 1.0):
            row_f, row_b = [], []
            for k in range(steps + 1):
                x = x0 + (x1 - x0) * k / steps
                y = bottom(x) + (top(x) - bottom(x)) * f
                z = 0.150 + 0.55 * x * x
                row_f.append((x, y, z + thick / 2))
                row_b.append((x, y, z - thick / 2))
            front.append(row_f)
            back.append(row_b)
        slab(front, back, material, bevel=0.0025)

    def rail(x):
        return 0.225 + 0.028 * (1 - (x / 0.29) ** 2)

    bar(-0.292, 0.292, rail, lambda x: rail(x) + 0.044, 0.026, 20)
    bar(-0.165, 0.165, lambda x: rail(x) + 0.012, lambda x: 0.305, 0.031, 10)
    bar(-0.13, 0.13, lambda x: rail(x) + 0.004, lambda x: 0.323, 0.036, 8)
    bar(-0.092, 0.092, lambda x: rail(x) - 0.006, lambda x: 0.34 + 0.018 * (1 - (x / 0.092) ** 2), 0.043, 12)


# --- Chaise à dossier coquille ---------------------------------------------------------------

def chair_side():
    """Chaise d'appoint : dossier en coquille cannelée, assise de velours bordeaux, sabots de laiton."""
    base_y, tilt = 0.545, math.radians(9)
    half, shoulder = 0.2, 0.30

    def back_point(u, v, w):
        """Du plan du dossier (u à droite, v vers le haut, w vers l'avant) à la chaise."""
        z = w + 0.7 * u * u
        return (u, base_y + v * math.cos(tilt) + z * math.sin(tilt),
                -0.195 - v * math.sin(tilt) + z * math.cos(tilt))

    def oval(v, inset=0.0):
        a, b = half - inset, shoulder - inset
        return a * math.sqrt(max(0.0, 1 - ((shoulder - min(v, shoulder)) / b) ** 2))

    # Le cadre en U qui tient la coquille.
    front, back = [], []
    count = 30
    for k in range(count + 1):
        a = math.pi + math.pi * k / count
        edge = abs(2 * k / count - 1)          # 1 aux épaules, 0 en bas
        band = 0.03 - 0.018 * edge ** 3
        row_f, row_b = [], []
        for offset, height in ((0.0, 0.010), (0.006, 0.017), (band - 0.005, 0.017), (band, 0.010)):
            u, v = (half - offset) * math.cos(a), shoulder + (shoulder - offset) * math.sin(a)
            row_f.append(back_point(u, v, height))
            row_b.append(back_point(u, v, -height))
        front.append(row_f)
        back.append(row_b)
    slab(front, back, "walnut_red")

    # Les sept cannelures : (bord en bas, bord en haut, hauteur du bord vu de l'intérieur / de l'extérieur).
    foot = [0.018, 0.043, 0.072]
    head = [0.062, 0.116, 0.160, 0.199]
    tops = [(0.398, 0.398), (0.391, 0.372), (0.365, 0.342), (0.334, 0.300)]
    rows, cols = 12, 6

    def edge_point(i, t, v_top):
        if i == 3:                              # le bord extérieur suit le cadre
            v = 0.075 + (v_top - 0.075) * t
            return oval(v, 0.008 * (1 - t)), v
        v0 = shoulder - (shoulder - 0.01) * math.sqrt(1 - (foot[i] / (half - 0.01)) ** 2)
        return foot[i] + (head[i] - foot[i]) * t ** 1.55, v0 + (v_top - v0) * t

    def flute(panel, side):
        front, back = [], []
        for r in range(rows + 1):
            t = r / rows
            if panel == 0:
                right = edge_point(0, t, tops[0][1])
                left = (-right[0], right[1])
            else:
                left = edge_point(panel - 1, t, tops[panel][0])
                right = edge_point(panel, t, tops[panel][1])
            row_f, row_b = [], []
            for c in range(cols + 1):
                s = c / cols
                arch = 1 - (2 * s - 1) ** 2
                u = left[0] + (right[0] - left[0]) * s
                v = left[1] + (right[1] - left[1]) * s + arch * t ** 6 * (0.012 if panel == 0 else 0.007)
                w = 0.0035 + 0.0105 * arch ** 0.6
                row_f.append(back_point(side * u, v, w))
                row_b.append(back_point(side * u, v, -w))
            front.append(row_f)
            back.append(row_b)
        slab(front, back, "walnut_red")

    flute(0, 1)
    for panel in (1, 2, 3):
        flute(panel, 1)
        flute(panel, -1)

    # Les montants : ils longent la coquille, se resserrent, puis deviennent les pieds arrière.
    def on_back(y):
        return back_point(0.15, (y - base_y) / math.cos(tilt), 0.0)[2]

    side_x = [(0.0, 0.188), (0.2, 0.18), (0.4, 0.176), (0.46, 0.172), (0.52, 0.158), (0.57, 0.149), (0.62, 0.151), (0.68, 0.167), (0.75, 0.184)]
    side_z = [(0.0, -0.262), (0.2, -0.222), (0.36, -0.197), (0.46, -0.188), (0.55, on_back(0.55)), (0.65, on_back(0.65)), (0.75, on_back(0.75))]
    side_w = [(0.0, 0.028), (0.3, 0.037), (0.46, 0.036), (0.57, 0.031), (0.68, 0.026), (0.75, 0.012)]
    side_d = [(0.0, 0.03), (0.3, 0.042), (0.46, 0.038), (0.57, 0.030), (0.75, 0.022)]
    for side in (-1, 1):
        kit.loft([(square(side * smooth_curve(side_x, y), smooth_curve(side_z, y), smooth_curve(side_w, y), smooth_curve(side_d, y)), y)
                  for y in (0.75 * k / 28 for k in range(29))], "walnut_red", bevel=0.004)

    # L'assise : plus large devant, avec l'avant légèrement bombé.
    def seat(grow=0.0, count=56):
        points = []
        for x, z in kit.superellipse(1.0, 1.0, 7.0, count):
            hw = 0.206 + 0.026 * z + grow
            bow = 0.018 * (1 - x * x) if z > 0 else 0.0
            points.append((x * hw, 0.005 + z * (0.205 + grow) + bow * max(z, 0.0)))
        return points

    kit.loft([(seat(-0.006), 0.352), (seat(-0.006), 0.42)], "walnut_red", bevel=0.003)
    velvet = [(-0.012, 0.418), (0.004, 0.428), (0.009, 0.455), (0.005, 0.482), (-0.004, 0.493),
              (-0.03, 0.503), (-0.075, 0.512), (-0.13, 0.517)]
    kit.loft([(seat(grow), y) for grow, y in velvet], "velvet_burgundy")
    piping(seat(0.006), 0.428, 0.005, "velvet_piping")
    piping(seat(0.002), 0.488, 0.005, "velvet_piping")

    # Les pieds avant : un dé, une gorge, un fuseau carré et un sabot de laiton.
    for side in (-1, 1):
        x, z = side * 0.205, 0.193
        kit.box((x, 0.383, z), (0.054, 0.078, 0.054), "walnut_red", bevel=0.003, segments=2)
        kit.loft([(square(x, z, w, w), y) for w, y in ((0.05, 0.345), (0.037, 0.334), (0.037, 0.329), (0.048, 0.318))], "walnut_red_dark")
        kit.loft([(square(x, z, 0.03, 0.03), 0.045), (square(x, z, 0.049, 0.049), 0.319)], "walnut_red", bevel=0.003)
        kit.loft([(square(x, z, 0.026, 0.026), 0.0), (square(x, z, 0.034, 0.034), 0.046)], "brass_old", bevel=0.002)
        kit.loft([(square(x, z, 0.04, 0.04), 0.045), (square(x, z, 0.04, 0.04), 0.053)], "brass_old", bevel=0.002)


# --- Pile de livres ----------------------------------------------------------------------------

# De bas en haut : cuir, dorure, longueur, profondeur, épaisseur, décalage x, avant (dos), rotation,
# nervures (fraction de la longueur), motif à gradins.
BOOKS = [
    ("#7b2630", "#c79a4e", 0.330, 0.240, 0.056, 0.000, 0.120, 0.0, (0.175, 0.325, 0.625, 0.805), True),
    ("#2f5a3d", "#a89a55", 0.295, 0.220, 0.052, 0.012, 0.112, 3.0, (0.19, 0.345, 0.745), True),
    ("#a85f2c", "#d6ab5c", 0.265, 0.200, 0.050, 0.006, 0.102, 1.0, (0.20, 0.36, 0.72), True),
    ("#2f4a6e", "#cfa75a", 0.250, 0.185, 0.046, 0.022, 0.098, 6.0, (0.215, 0.375, 0.745), False),
    ("#96502a", "#dcb566", 0.215, 0.170, 0.046, 0.012, 0.086, 3.5, (0.20, 0.40, 0.76), True),
]
ATLAS = 2048
DENSITY = 2200.0       # pixels par mètre
MARGIN = 8


def book_profile(depth, thick):
    """Le contour extérieur de la reliure dans le plan (z, y), du haut vers le bas, dos vers +z."""
    spine, bulge, arc = depth / 2 - 0.012, 0.012, 7
    top = [(-depth / 2, thick), (spine - 0.012, thick), (spine - 0.006, thick - 0.0025), (spine, thick - 0.0008)]
    curve = []
    for k in range(1, arc):
        a = math.pi / 2 - math.pi * k / arc
        curve.append((spine + bulge * math.cos(a), thick / 2 + (thick / 2 - 0.0008) * math.sin(a)))
    return top + curve + [(z, thick - y) for z, y in reversed(top)]


def arc_lengths(points):
    lengths = [0.0]
    for a, b in zip(points[:-1], points[1:]):
        lengths.append(lengths[-1] + math.dist(a, b))
    return lengths


def paint_books():
    """Peint la texture : le plat et le dos de chaque livre, et la tranche des pages."""
    atlas = np.zeros((ATLAS, ATLAS, 3), dtype=np.float32)
    atlas[:] = kit.hex_color("#5a3a28")
    rng = np.random.default_rng(1930)
    slots = []
    x0, y0, row_height = MARGIN, MARGIN, 0
    for leather, gilt, length, depth, thick, _, _, _, ribs, stepped in BOOKS:
        profile = book_profile(depth, thick)
        cover = arc_lengths(profile)[3]                    # du bord du plat au début du dos
        total = arc_lengths(profile)[-1] - cover           # le plat et le dos
        w, h = int(length * DENSITY), int(total * DENSITY)
        if x0 + w + MARGIN > ATLAS:
            x0, y0, row_height = MARGIN, y0 + row_height + 2 * MARGIN, 0
        row_height = max(row_height, h)
        grid_y, grid_x = np.mgrid[-MARGIN:h + MARGIN, -MARGIN:w + MARGIN]
        px, ps = (grid_x + 0.5) / DENSITY, (grid_y + 0.5) / DENSITY
        color = np.array(kit.hex_color(leather), dtype=np.float32)
        # Le cuir : quelques nuances larges, peintes, et des bords un peu usés.
        shade = np.ones_like(px)
        for _ in range(7):
            angle, wave, phase = rng.uniform(0, math.pi), rng.uniform(25, 90), rng.uniform(0, 6.28)
            shade += 0.018 * np.sin((px * math.cos(angle) + ps * math.sin(angle)) * wave + phase)
        picture = color * shade[..., None]
        gold = np.zeros_like(px)

        def stroke(points, width=0.0016):
            for (ax, ay), (bx, by) in zip(points[:-1], points[1:]):
                dx, dy = bx - ax, by - ay
                s = np.clip(((px - ax) * dx + (ps - ay) * dy) / max(dx * dx + dy * dy, 1e-12), 0, 1)
                distance = np.hypot(px - ax - s * dx, ps - ay - s * dy)
                np.maximum(gold, np.clip((width / 2 - distance) * DENSITY + 0.5, 0, 1), out=gold)

        # Le plat : un double cadre à coins en gradins et un losange au milieu de chaque côté.
        def frame(inset, step, width):
            a, b, c, d = inset, length - inset, inset, cover - 0.012 - inset
            stroke([(a + 2 * step, c), (b - 2 * step, c), (b - 2 * step, c + step), (b - step, c + step),
                    (b - step, c + 2 * step), (b, c + 2 * step), (b, d - 2 * step), (b - step, d - 2 * step),
                    (b - step, d - step), (b - 2 * step, d - step), (b - 2 * step, d), (a + 2 * step, d),
                    (a + 2 * step, d - step), (a + step, d - step), (a + step, d - 2 * step), (a, d - 2 * step),
                    (a, c + 2 * step), (a + step, c + 2 * step), (a + step, c + step), (a + 2 * step, c + step),
                    (a + 2 * step, c)], width)

        frame(0.012, 0.0, 0.0014)
        frame(0.019, 0.009, 0.0014)
        for my in (0.0155, cover - 0.012 - 0.0155):
            m = length / 2
            stroke([(m - 0.013, my), (m, my - 0.006), (m + 0.013, my), (m, my + 0.006), (m - 0.013, my)], 0.0013)

        # Le dos : filets de chaque côté, motif à gradins vers le milieu, filets le long des nervures.
        s0, s1 = cover + 0.001, total - 0.001
        for mirror in (False, True):
            def at(x):
                return length - x if mirror else x
            for x, width in ((0.013, 0.0032), (0.0185, 0.0015)):
                stroke([(at(x), s0), (at(x), s1)], width)
            if stepped:
                step = min(0.0062, (ribs[0] * length - 0.028) / 4)
                for start, direction in ((s0 + 0.004, 1), (s1 - 0.004, -1)):
                    path, x, s = [(at(0.0225 + 4 * step), start)], 0.0225 + 4 * step, start
                    for _ in range(4):
                        s += direction * step * 0.85
                        path.append((at(x), s))
                        x -= step
                        path.append((at(x), s))
                    stroke(path, 0.0017)
        for rib in ribs[1:-1] if len(ribs) > 3 else ribs[1:2]:
            for offset in (-0.0075, 0.0075):
                stroke([(rib * length + offset, s0), (rib * length + offset, s1)], 0.0012)
        for rib in (ribs[0], ribs[-1]):
            inner = 0.0075 if rib < 0.5 else -0.0075
            stroke([(rib * length + inner, s0), (rib * length + inner, s1)], 0.0012)

        gilding = np.array(kit.hex_color(gilt), dtype=np.float32)
        picture = picture * (1 - gold[..., None]) + gilding * gold[..., None]
        atlas[y0 - MARGIN:y0 + h + MARGIN, x0 - MARGIN:x0 + w + MARGIN] = picture
        slots.append((x0, y0, cover))
        x0 += w + 2 * MARGIN

    # La tranche des pages : des feuillets crème, dans la place qui reste en haut.
    y0 += row_height + 2 * MARGIN
    page_h = 128
    lines = rng.uniform(0.86, 1.03, page_h)
    lines = np.where(np.arange(page_h) % 9 == 0, 0.76, lines)
    paper = np.array(kit.hex_color("#d9c6a0"), dtype=np.float32)
    atlas[y0:y0 + page_h, :256] = paper * lines[:, None, None]

    image = bpy.data.images.new("book_stack", ATLAS, ATLAS, alpha=False)
    pixels = np.ones((ATLAS, ATLAS, 4), dtype=np.float32)
    pixels[..., :3] = np.clip(atlas, 0, 1)
    image.pixels.foreach_set(pixels.ravel())
    image.update()
    image.pack()
    material = bpy.data.materials.new("book_stack")
    material.use_nodes = True
    nodes = material.node_tree.nodes
    texture = nodes.new("ShaderNodeTexImage")
    texture.image = image
    material.node_tree.links.new(texture.outputs["Color"], nodes["Principled BSDF"].inputs["Base Color"])
    nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.6
    kit._MATERIALS["book_stack"] = material
    return slots, (y0, page_h)


def uv_solid(rings, uvs, cap_uv):
    """Relie des contours fermés de même taille ; uvs[i][k] suit le point k du contour i, un point
    de plus que le contour pour refermer sans étirer la texture."""
    bm = bmesh.new()
    layer = bm.loops.layers.uv.new("UVMap")
    verts = [[bm.verts.new(p) for p in ring] for ring in rings]
    n = len(rings[0])

    def face(corners, coordinates):
        made = bm.faces.new(corners)
        for loop, uv in zip(made.loops, coordinates):
            loop[layer].uv = uv

    for i in range(len(rings) - 1):
        for k in range(n):
            m = (k + 1) % n
            face((verts[i][k], verts[i][m], verts[i + 1][m], verts[i + 1][k]),
                 (uvs[i][k], uvs[i][k + 1], uvs[i + 1][k + 1], uvs[i + 1][k]))
    for i in (0, -1):
        face(verts[i], [cap_uv(rings[i][k], uvs[i][k]) for k in range(n)])
    return kit._add(bm, "book_stack", kit.godot_matrix(), recalc=True)


def book_stack():
    """Cinq vieux livres reliés, empilés un peu de travers."""
    slots, (page_y, page_h) = paint_books()
    y = 0.0
    for (_, _, length, depth, thick, shift, front, yaw, ribs, _), (sx, sy, cover) in zip(BOOKS, slots):
        outer = book_profile(depth, thick)
        along = arc_lengths(outer)
        total = along[-1]

        def uv(x, s):
            # Le plat du dessous reprend la texture du plat du dessus.
            if s > total - cover:
                s = total - s
            return ((sx + (x + length / 2) * DENSITY) / ATLAS, (sy + s * DENSITY) / ATLAS)

        def page_uv(p):
            return (0.02 + 0.1 * ((p[2] + depth) % 1.0), (page_y + 4 + (page_h - 8) * p[1] / thick) / ATLAS)

        with kit.group((shift, y, front - depth / 2), (0.0, yaw, 0.0)):
            # La reliure : une coque en U.
            board = 0.0042
            inner = [(-depth / 2, board), (depth / 2 - 0.014, board), (depth / 2 - 0.014, thick - board), (-depth / 2, thick - board)]
            section = outer + inner
            plain = along + [total - 0.004, total - cover, cover, 0.004, 0.0]
            rings, uvs = [], []
            for x in (-length / 2, length / 2):
                rings.append([(x, py, pz) for pz, py in section])
                uvs.append([uv(x, s) for s in plain])
            uv_solid(rings, uvs, lambda _p, own: own)

            # Les pages, en retrait, avec la gouttière creusée.
            z0, z1 = -depth / 2 + 0.005, depth / 2 - 0.013
            low, high = board - 0.0005, thick - board + 0.0005
            block = [(z1, high), (z0, high), (z0 + 0.004, high * 0.75 + low * 0.25), (z0 + 0.0055, (high + low) / 2),
                     (z0 + 0.004, high * 0.25 + low * 0.75), (z0, low), (z1, low)]
            rings, uvs = [], []
            for x in (-length / 2 + 0.0045, length / 2 - 0.0045):
                ring = [(x, py, pz) for pz, py in block]
                rings.append(ring)
                uvs.append([page_uv(p) for p in ring + ring[:1]])
            uv_solid(rings, uvs, lambda p, _own: page_uv(p))

            # Les nervures du dos.
            first, last = 3, len(outer) - 4
            for rib in ribs:
                x = (rib - 0.5) * length
                rings, uvs = [], []
                for k in range(first, last + 1):
                    a, b = outer[k - 1], outer[k + 1]
                    normal = Vector((a[1] - b[1], b[0] - a[0])).normalized()
                    if k in (first, last):
                        normal = Vector((0.3, 1.0 if k == first else -1.0)).normalized()
                    pz, py = outer[k]
                    rise = 0.0006 if k in (first, last) else 0.0028
                    corners = [(x - 0.0042, -0.001), (x - 0.0022, rise), (x + 0.0022, rise), (x + 0.0042, -0.001)]
                    rings.append([(cx, py + normal.y * h, pz + normal.x * h) for cx, h in corners])
                    row = [uv(cx, along[k]) for cx, _ in corners]
                    uvs.append(row + row[:1])
                uv_solid(rings, uvs, lambda _p, own: own)
        y += thick


# --- Lancement -----------------------------------------------------------------------------------

# id : (fonction, direction de la caméra de l'aperçu : la même vue que l'image de référence)
MODELS = {
    "console_deco": (console_deco, (-0.52, 0.42, 1.0)),
    "chair_side": (chair_side, (-0.5, 0.42, 1.0)),
    "book_stack": (book_stack, (0.38, 0.5, 1.0)),
}


def center_on_floor(obj):
    """Origine au sol, au centre."""
    points = [v.co for v in obj.data.vertices]
    low = Vector([min(p[i] for p in points) for i in range(3)])
    high = Vector([max(p[i] for p in points) for i in range(3)])
    obj.data.transform(Matrix.Translation((-(low.x + high.x) / 2, -(low.y + high.y) / 2, -low.z)))
    return high - low


def preview(obj, size, folder, name, view):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x = scene.render.resolution_y = 900
    world = bpy.data.worlds.new("aperçu")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (1, 1, 1, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.75
    scene.world = world
    # De l'espace glTF (devant vers +Z) à celui de Blender (devant vers -Y).
    direction = Vector((view[0], -view[2], view[1])).normalized()
    center = Vector((0, 0, size.z / 2))
    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    camera.data.lens = 60
    camera.location = center + direction * size.length * 2.1
    camera.rotation_euler = (-direction).to_track_quat("-Z", "Y").to_euler()
    sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sun.data.energy = 2.2
    sun.rotation_euler = (math.radians(42), 0, math.radians(-30))
    for extra in (camera, sun):
        scene.collection.objects.link(extra)
    scene.camera = camera
    scene.render.filepath = os.path.join(folder, name + ".png")
    bpy.ops.render.render(write_still=True)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    only = args[args.index("--only") + 1].split(",") if "--only" in args else list(MODELS)
    folder = args[args.index("--preview") + 1] if "--preview" in args else None
    for name in only:
        build, view = MODELS[name]
        kit.reset_scene()
        build()
        obj = kit.finish(name)
        size = center_on_floor(obj)
        triangles = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        kit.OUT_DIR = RAW_DIR
        path = kit.export(obj, name)
        print("Modèle %s : %d triangles, %.2f x %.2f x %.2f m (l, p, h) -> %s"
              % (name, triangles, size.x, size.y, size.z, os.path.relpath(path, kit.ROOT)))
        if folder:
            os.makedirs(folder, exist_ok=True)
            preview(obj, size, folder, name, view)


if __name__ == "__main__":
    main()
