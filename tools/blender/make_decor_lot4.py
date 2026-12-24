"""Modélise les objets du lot 4 (chambres et salles de bains) d'après leurs images.

Onze modèles : lit double, lit simple, chevet, armoire, commode, bureau de dame, bergère, malle de
voyage, lavabo, WC à chasse haute, porte-serviettes. Mêmes outils que les lots 2 et 3. Chaque modèle
brut est écrit dans sources/models/<id>/<id>.glb ; il passe ensuite par clean_asset.py
(docs/pipeline_assets.md).

Lancement (Git Bash) :
  "/c/Program Files/Blender Foundation/Blender 5.0/blender.exe" -b --factory-startup \\
    --python tools/blender/make_decor_lot4.py -- [--only bed_double,washbasin] [--preview <dossier>] [--fast]
"""

import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import make_props as kit  # noqa: E402
from decor_kit import (Canvas, bar, glass, grid_surface, lathe, metal, painted, plain, rail, rgb, run,  # noqa: E402
                       spline, sweep, wood)
from make_decor_lot2 import rounded  # noqa: E402 (et toutes les matières du lot 2)
from make_decor_lot3 import moulding, side_panel  # noqa: E402 (et toutes celles du lot 3)

PI = math.pi

# --- Matières ------------------------------------------------------------------------------------

for _axis in "xyz":
    wood("veneer_" + _axis, "#56321f", "#744733", _axis, edges=0.2)
    wood("beech_" + _axis, "#5c3d28", "#7d573c", _axis, edges=0.25)
    wood("tank_" + _axis, "#6b3a2a", "#87503b", _axis, edges=0.25)
plain("rose_fabric", "#d2a9a3", "matte", variation=0.035, edges=0.12, cavity=1.0)
plain("rose_piping", "#c89c97", "matte", variation=0.03, edges=0.2)
plain("ceramic", "#efeeea", "gloss", variation=0.01, edges=0.12, cavity=0.75)
plain("towel", "#e6e9ec", "matte", variation=0.02, edges=0.1, cavity=0.95)
plain("linen_ivory", "#e9dfca", "matte", variation=0.02, edges=0.0, cavity=0.9)
plain("leather_strap", "#5e3423", "satin", variation=0.12, edges=0.35)
plain("leather_blotter", "#5a2a28", "satin", variation=0.1, edges=0.2)
metal("brass_old", "#a88a4c", contrast=0.75, edges=0.4)
metal("chrome_soft", "#b4b9be", contrast=1.0)
glass("inkwell_glass", "#d5dfe0", 0.24)


# --- Outils ------------------------------------------------------------------------------------------

def chamfered(w, d, c, steps=5, x=0.0, z=0.0, back=None):
    """Un rectangle aux coins coupés, avec autant de points que rounded(w, d, r, steps)."""
    out = []
    front = c
    for sx, sz, first in ((1, -1, "z"), (1, 1, "x"), (-1, 1, "z"), (-1, -1, "x")):
        c = front if sz > 0 or back is None else back
        a, b = (sx * (w / 2 - c), sz * d / 2), (sx * w / 2, sz * (d / 2 - c))
        if first == "x":
            a, b = b, a
        out += [(x + a[0] + (b[0] - a[0]) * k / steps, z + a[1] + (b[1] - a[1]) * k / steps) for k in range(steps + 1)]
    return out


def skin(rings, material, cap_top=False, cap_bottom=False):
    """Une peau faite de contours [(points (x, z), y), ...], du haut vers le bas."""
    rows = [[(x, y, z) for x, z in points] for points, y in rings]
    for cap, row, first in ((cap_top, rows[0], True), (cap_bottom, rows[-1], False)):
        if cap:
            cx, cz = sum(p[0] for p in row) / len(row), sum(p[2] for p in row) / len(row)
            middle = [(cx + (p[0] - cx) * 0.001, p[1], cz + (p[2] - cz) * 0.001) for p in row]
            rows = [middle] + rows if first else rows + [middle]
    return grid_surface(rows, material, closed=True)


def pillow(w, h, thick, material, nx=12, ny=9):
    """Un coussin debout, face vers +z, centré à l'origine."""
    front, back, uvs = [], [], []
    for i in range(ny + 1):
        v = -1 + 2 * i / ny
        row, behind, uv = [], [], []
        for k in range(nx + 1):
            u = -1 + 2 * k / nx
            puff = max((1 - u ** 4) * (1 - v ** 4), 0.0) ** 0.6
            x = w / 2 * u * (1 - 0.05 * (1 - v * v))
            y = h / 2 * v * (1 - 0.07 * (1 - u * u))
            crease = 0.05 * math.sin(5 * u + 3 * v) * puff
            row.append((x, y, thick / 2 * puff * (1 + crease)))
            behind.append((x, y, -thick / 2 * puff))
            uv.append((w / 2 * u, h / 2 * v))
        front.append(row)
        back.append(behind[::-1])
        uvs.append(uv)
    grid_surface(front, material, uvs)
    grid_surface(back, material, uvs)


def stud(x, y, z, axis="z", r=0.0062, material="brass_old", face=1):
    """Un clou de tapissier."""
    rot = {"z": (90 * face, 0, 0), "x": (0, 0, -90 * face), "y": (0, 0, 0)}[axis]
    kit.cyl((x, y, z), r * 0.45, r, r * 0.8, material, 6, rot)


# --- Lits ---------------------------------------------------------------------------------------------

def cover_canvas(base, light, seed, hem=None):
    """Le couvre-lit : de longs reflets de satin et des plis doux. u : en travers, v : vers la tête."""
    def paint():
        c = Canvas(2.6, 2.4, base, 380, -1.3, -1.2)
        rng = np.random.default_rng(seed)
        for _ in range(16):
            angle, f = rng.uniform(-0.6, 0.6), rng.uniform(2, 7)
            wave = np.sin((c.x * math.cos(angle) + c.y * math.sin(angle)) * f + 1.4 * np.sin(c.y * rng.uniform(1, 3) + rng.uniform(0, 6)) + rng.uniform(0, 6))
            c.cover(np.clip(wave - 0.68, 0, 1) * 0.9, light)
            c.shade(1 - 0.12 * np.clip(-wave - 0.66, 0, 1))
        if hem:
            for y in (0.0, 0.022):
                c.line([(-1.3, y), (1.3, y)], 0.004, hem)
        return c
    return paint


def pillow_canvas(w, h, line):
    def paint():
        c = Canvas(w, h, "#ded3bd", 700, -w / 2, -h / 2)
        for inset, width in ((0.05, 0.006), (0.066, 0.003)):
            x, y = w / 2 - inset, h / 2 - inset
            c.line([(-x, -y), (x, -y), (x, y), (-x, y)], width, line, True)
        rng = np.random.default_rng(4)
        for _ in range(9):
            a, f = rng.uniform(0, PI), rng.uniform(12, 30)
            c.shade(1 + 0.018 * np.sin((c.x * math.cos(a) + c.y * math.sin(a)) * f + rng.uniform(0, 6)))
        return c
    return paint


painted("cover_ivory", cover_canvas("#dfd2ba", "#f1e8d6", 3), "uv", "satin", edges=0.0, cavity=1.0)
painted("cover_green", cover_canvas("#1f4a33", "#2f6448", 5), "uv", "matte", edges=0.0, cavity=1.0)
painted("pillow_ivory", pillow_canvas(0.66, 0.44, "#b9a98a"), "uv", "satin", edges=0.0, cavity=0.9)
painted("pillow_green", pillow_canvas(0.66, 0.44, "#8f8a5c"), "uv", "satin", edges=0.0, cavity=0.9)


def arc_points(a, b, bulge, n=8):
    """Un arc de a à b, qui s'écarte de « bulge » au milieu (vers la gauche du trajet)."""
    (ax, ay), (bx, by) = a, b
    dx, dy = bx - ax, by - ay
    length = math.hypot(dx, dy)
    nx, ny = -dy / length, dx / length
    return [(ax + dx * t + nx * bulge * 4 * t * (1 - t), ay + dy * t + ny * bulge * 4 * t * (1 - t)) for t in np.linspace(0, 1, n + 1)]


def drape(width, z_foot, z_head, top, low, material, lift=0.0, folds=True, count=22, foot_drop=True):
    """Un tissu posé sur le matelas, qui retombe des deux côtés (et au pied)."""
    hw = width / 2 + lift
    top += lift
    section = [(-hw - 0.006, low), (-hw - 0.004, (low + top) / 2), (-hw, top - 0.05), (-hw + 0.015, top - 0.017), (-hw + 0.05, top)]
    inner = np.linspace(-hw + 0.05, hw - 0.05, 13)[1:-1]
    section = section + [(x, top) for x in inner] + [(-x, y) for x, y in reversed(section)]
    zs = list(np.linspace(z_foot, z_head, count))
    drops = [0.0] * count
    if foot_drop:
        zs = [z_foot + 0.004, z_foot + 0.004, z_foot, z_foot - 0.016] + list(np.linspace(z_foot - 0.055, z_head, count))
        drops = [1.0, 0.5, 0.18, 0.05] + [0.0] * count
    else:
        zs = [z_foot, z_foot] + zs[1:-1] + [z_head, z_head]
        drops = [0.1, 0.0] + [0.0] * (count - 2) + [0.0, 0.1]
    rows, uvs = [], []
    for z, drop in zip(zs, drops):
        row, uv, along = [], [], 0.0
        for k, (x, y) in enumerate(section):
            if k:
                along += math.hypot(x - section[k - 1][0], y - section[k - 1][1])
            y = min(y, top - (top - low) * drop)
            side = max(abs(x) - (hw - 0.06), 0) / 0.06
            if folds:
                y += (1 - drop) * 0.0085 * math.sin(4.1 * x + 3.0 * z) * math.sin(5.3 * z + 1.0) * (1 - side)
                near = max(0.0, 1 - (z_foot - z) / 0.5)
                y -= 0.017 * near * (0.5 + 0.5 * math.sin(16 * x + 9 * z)) * (1 - 0.6 * side)
                x += math.copysign(0.007 * side * math.sin(11 * z + (2 if x > 0 else 0)), x)
            row.append((x, y, z))
            uv.append((along - 1.0, -z))
        rows.append(row)
        uvs.append(uv)
    grid_surface(rows, material, uvs)


def bed(w, high, cover, pillow_material, pillows, notch):
    """Un lit Art déco : tête en éventail à gradins, pied bas aux angles ronds, filets dorés."""
    length = 2.1
    head, foot = -length / 2, length / 2
    scale = high / 1.2
    v = "veneer_y"

    def y(value):
        return 0.3 + (value - 0.3) * (high - 0.3) / 0.9

    # La tête : trois plans, du plus reculé (les bouts) au plus avancé (l'éventail du milieu).
    r = 0.17 * min(scale, 1.0)
    end_top = y(0.95)
    corner = [(w / 2 - r + r * math.cos(a), end_top - r + r * math.sin(a)) for a in np.linspace(0, PI / 2, 7)]
    kit.extrude([(-w / 2, 0.14), (w / 2, 0.14)] + corner + [(-x, py) for x, py in reversed(corner)], head, head + 0.055, "z", v, bevel=0.005, segments=1)
    for s in (-1, 1):
        kit.box((s * (w / 2 - 0.05), 0.07, head + 0.03), (0.1, 0.15, 0.06), v)
        fillet = [(w / 2 - 0.035, 0.42)] + [(w / 2 - 0.035 - (r - 0.035) * (1 - math.cos(a)), end_top - r + (r - 0.035) * math.sin(a)) for a in np.linspace(0, PI / 2, 7)] + [(w * 0.385, end_top - 0.035)]
        sweep([(s * x, py, head + 0.056) for x, py in fillet], bar(0.009, 0.005), "gold", (0, 0, 1))
    for half0, half1, y1, rise, thick in ((0.27 * w, 0.4 * w, y(1.035), None, 0.075), (0.18 * w, 0.31 * w, y(1.11), y(1.2) - y(1.11), 0.1)):
        right = arc_points((half0, 0.3), (half1, y1), 0.026 * w)
        if rise is None:
            top = arc_points((half1, y1), (0.0, y(1.16)), -0.018 * w)
        else:
            top = arc_points((half1, y1), (-half1, y1), -rise, 14)[:8]
        half = right + top[1:]
        if half[-1][0] < 1e-6:
            half = half[:-1] + [(0.0, half[-1][1])]
        outline = half + [(-x, py) for x, py in reversed(half[:-1])]
        kit.extrude(outline, head, head + thick, "z", v, bevel=0.004, segments=1)
        # La moulure du haut, et le filet doré qui suit le bord.
        crest = top + [(-x, py) for x, py in reversed(top[:-1])]
        sweep([(x, py - 0.004, head + thick / 2 + 0.006) for x, py in crest], bar(0.026, thick + 0.022), "veneer_x", (0, 0, 1), bevel=0.003)
        inset = 0.03
        edge = [(x - inset, py) for x, py in right[1:-1]] + [(half1 - inset * 0.9, y1 - inset * 0.8)]
        line = edge + [(x * (1 - inset / half1 * 0.9), py - inset) for x, py in top[1:]]
        if rise is None:
            line = [p for p in line if p[0] > half1 * 0.5]
            for s in (-1, 1):
                sweep([(s * x, py, head + thick + 0.0005) for x, py in line], bar(0.009, 0.005), "gold", (0, 0, 1))
        else:
            sweep([(x, py, head + thick + 0.0005) for x, py in line + [(-x, py) for x, py in reversed(line[:-1])]], bar(0.009, 0.005), "gold", (0, 0, 1))
    # Les longs pans et leur filet.
    for s in (-1, 1):
        kit.box((s * (w / 2 - 0.025), 0.265, 0), (0.034, 0.21, length - 0.2), "veneer_z", bevel=0.004, segments=1)
        kit.box((s * (w / 2 - 0.007), 0.182, 0), (0.004, 0.008, length - 0.24), "gold")
    # Le pied : un panneau, et deux montants arrondis sur leur socle de laiton.
    post, pw = 0.17, w / 2 - 0.17
    ear = [(pw, 0.42), (pw - 0.012, 0.445), (pw - 0.035, 0.462), (pw - 0.04, 0.48)] if notch else [(pw, 0.455), (pw - 0.015, 0.475)]
    panel = [(-pw, 0.13), (pw, 0.13)] + ear + [(-x, py) for x, py in reversed(ear)]
    kit.extrude(panel, foot - 0.05, foot, "z", "veneer_x", bevel=0.005, segments=1)
    for yy in (0.168, 0.43):
        kit.box((0, yy, foot + 0.001), (2 * pw - 0.03, 0.009, 0.005), "gold")
    for s in (-1, 1):
        def corner_shape(grow, back=0.19):
            rr = 0.11 + grow
            x1, z1 = w / 2 + grow - 0.004, foot - 0.014 + grow
            pts = [(pw - 0.01 - grow, z1 - back), (x1, z1 - back)] + [(x1 - rr + rr * math.cos(a), z1 - rr + rr * math.sin(a)) for a in np.linspace(0, PI / 2, 7)] + [(pw - 0.01 - grow, z1)]
            return [(s * x, z) for x, z in pts]
        kit.extrude(corner_shape(0.0), 0.13, 0.425, "y", "veneer_x", bevel=0.004, segments=1)
        for yy in (0.168, 0.395):
            kit.extrude(corner_shape(0.003), yy - 0.0045, yy + 0.0045, "y", "gold")
        kit.extrude(corner_shape(-0.016, 0.14), 0.045, 0.135, "y", "veneer_x", bevel=0.004, segments=1)
        kit.extrude(corner_shape(-0.004, 0.155), 0.036, 0.062, "y", "veneer_x", bevel=0.006, segments=1)
        kit.extrude(corner_shape(0.004, 0.165), 0.0, 0.04, "y", "brass", bevel=0.004, segments=1)
    # La literie.
    mw, top = w - 0.13, 0.545
    kit.box((0, 0.385, -0.005), (mw - 0.004, 0.27, length - 0.18), "linen_ivory", bevel=0.045, segments=3)
    drape(mw, foot - 0.062, head + 0.56, top, 0.33, cover)
    drape(mw, head + 0.75, head + 0.5, top, 0.34, cover, 0.022, False, 7, False)
    for x, dz, dy, size in pillows:
        with kit.group((x, top + 0.17 + dy, head + 0.24 + dz), (-34, 0, 0), size):
            pillow(0.66, 0.44, 0.17, pillow_material)


def bed_double():
    bed(1.7, 1.2, "cover_ivory", "pillow_ivory", [(-0.35, -0.02, 0.0, 1.0), (0.35, -0.02, 0.0, 1.0), (-0.41, -0.13, 0.015, 0.97), (0.41, -0.13, 0.015, 0.97)], True)


def bed_single():
    bed(1.1, 1.06, "cover_green", "pillow_green", [(0.0, -0.02, 0.0, 1.0)], False)


# --- Chevet --------------------------------------------------------------------------------------------

def front_rounded(w, d, r, grow=0.0, steps=6):
    """Un contour carré derrière, aux coins arrondis devant."""
    x, z, r = w / 2 + grow, d / 2 + grow, r + grow
    right = [(x - r + r * math.sin(a), z - r + r * math.cos(a)) for a in np.linspace(0, PI / 2, steps + 1)]
    return [(-px, pz) for px, pz in reversed(right)] + right + [(x, -z), (-x, -z)]


def nightstand():
    """Chevet en noyer : un tiroir, une niche en lyre, un socle doré sur quatre pieds fuselés."""
    w, d, h = 0.52, 0.4, 0.6
    m = "veneer_x"
    kit.extrude(front_rounded(w, d, 0.055, -0.012), h - 0.014, h, "y", m, bevel=0.004, segments=1)
    kit.extrude(front_rounded(w, d, 0.055, 0.002), h - 0.034, h - 0.012, "y", m, bevel=0.005, segments=1)
    kit.extrude(front_rounded(w, d, 0.055, 0.001), h - 0.042, h - 0.033, "y", "gold", bevel=0.0015, segments=1)
    kit.extrude(front_rounded(w, d, 0.055), 0.36, h - 0.041, "y", m, bevel=0.003, segments=1)
    z = d / 2
    kit.box((0, 0.461, z + 0.0005), (0.388, 0.148, 0.004), "gap")
    kit.box((0, 0.461, z + 0.004), (0.382, 0.142, 0.012), m, bevel=0.003, segments=1)
    # La poignée : un anneau barré de trois lames.
    kit.ring((0, 0.461, z + 0.021), 0.032, 0.0048, "gold", 24, (90, 0, 0), section=6)
    for k in (-1, 0, 1):
        kit.box((0, 0.461 + 0.0085 * k, z + 0.021), (0.106 - 0.012 * abs(k), 0.0062, 0.012), "gold", bevel=0.001, segments=1)
    kit.box((0, 0.461, z + 0.024), (0.026, 0.026, 0.014), "gold", bevel=0.002, segments=1)
    kit.cyl((0, 0.461, z + 0.012), 0.008, 0.008, 0.012, "gold", 8, (90, 0, 0))
    # La niche : une coque en U, évasée vers le haut.
    outer = spline([(0.252, 0.362), (0.234, 0.34), (0.219, 0.3), (0.21, 0.245), (0.203, 0.2), (0.189, 0.165), (0.163, 0.147), (0.13, 0.142)], 2)
    inner = spline([(0.224, 0.362), (0.207, 0.333), (0.194, 0.295), (0.186, 0.245), (0.179, 0.208), (0.168, 0.183), (0.15, 0.17), (0.125, 0.166)], 2)
    shell = outer + [(-x, y) for x, y in reversed(outer)] + [(-x, y) for x, y in inner] + [(x, y) for x, y in reversed(inner)]
    kit.extrude(shell, -d / 2 + 0.01, d / 2 - 0.012, "z", "veneer_z", bevel=0.003, segments=1)
    kit.extrude(inner + [(-x, y) for x, y in reversed(inner)], -d / 2 + 0.01, -d / 2 + 0.028, "z", m)
    for grow, y0, y1, material in ((-0.006, 0.128, 0.143, "gold"), (0.008, 0.115, 0.129, "gold"), (0.026, 0.088, 0.116, m)):
        kit.extrude(rounded(0.4 + 2 * grow, d - 0.08 + 2 * grow, 0.03), y0, y1, "y", material, bevel=0.004, segments=1)
    for sx in (-1, 1):
        for sz in (-1, 1):
            lathe([(0.0, 0.0), (0.0125, 0.0), (0.0135, 0.03), (0.0, 0.03)], "brass", (sx * 0.185, 0, sz * 0.142), 14)
            lathe([(0.0138, 0.029), (0.0215, 0.09)], "veneer_y", (sx * 0.185, 0, sz * 0.142), 14)


# --- Armoire ---------------------------------------------------------------------------------------------

def wardrobe_canvas():
    """Les portes : un placage en losanges emboîtés, dans un cadre à fil droit."""
    c = Canvas(1.2, 1.7, "#6d4230", 800, -0.6, 0.2)
    rng = np.random.default_rng(9)
    straight = sum(np.sin(c.x * f + 2.2 * np.sin(c.y * g + p) + q) for f, g, p, q in zip(rng.uniform(40, 260, 8), rng.uniform(1, 4, 8), rng.uniform(0, 6, 8), rng.uniform(0, 6, 8))) / 8
    c.shade(1 + 0.16 * straight)
    for s in (-1, 1):
        cx, cy, hw, hh = s * 0.335, 1.035, 0.165, 0.72
        dx, dy = np.abs(c.x - cx), np.abs(c.y - cy)
        inside = c.edge(np.maximum(dx - hw, dy - hh))
        # La distance en losange, un peu tordue comme une vraie loupe de noyer.
        wobble = 0.004 * np.sin(dy * 17 + 2 * np.sin(dx * 30)) + 0.002 * np.sin(dy * 41 + dx * 25)
        level = dx * 1.55 + dy * 0.62 + wobble
        bands = sum(np.sin(level * f + p) for f, p in ((52, 0.4), (97, 1.7), (163, 0.2), (271, 2.0))) / 4
        tone = 1 + 0.17 * bands - 0.06 * np.clip(1 - level / 0.25, 0, 1)
        base = rgb("#744835")[None, None, :] * tone[..., None]
        c.data += (base - c.data) * inside[..., None]
        for core, color in ((0.055, "#5b3324"), (0.025, "#7d5039")):
            c.cover(c.edge(level - core) * inside * 0.55, color)
        # Les joints du placage : la croix du milieu et le cadre à onglets.
        seam = np.minimum(np.abs(c.x - cx), np.abs(c.y - cy))
        c.shade(1 - 0.22 * c.edge(seam - 0.0008) * inside)
        frame = np.abs(np.maximum(dx - hw, dy - hh))
        c.shade(1 - 0.35 * c.edge(frame - 0.0016))
        for ex in (-1, 1):
            for ey in (-1, 1):
                c.line([(cx + ex * hw, cy + ey * hh), (cx + ex * (hw + 0.045), cy + ey * (hh + 0.045))], 0.0014, "#4c2c1e")
    return c


def wardrobe_mirror():
    c = Canvas(0.2, 1.6, "#a7adae", 600, -0.1, 0.25)
    t = (c.y - 0.3) / 1.48
    c.cover(np.clip(1 - np.abs(t - 0.38) / 0.35, 0, 1) * 0.8, "#d5d9d9")
    c.cover(c.edge(0.047 - np.abs(c.x)) * 0.75, "#c3c9ca")
    c.cover(c.edge(np.abs(np.abs(c.x) - 0.047) - 0.0012), "#eef1f1")
    return c


painted("wardrobe_doors", wardrobe_canvas, "z", "satin", edges=0.12, weight=1.5)
painted("wardrobe_glass", wardrobe_mirror, "z", "gloss", edges=0.0, cavity=0.5)


def wardrobe():
    """Armoire à deux portes : noyer en losanges, bande de miroir au milieu, couronnement à gradins."""
    w, d, h = 1.2, 0.52, 2.1
    y0, y1 = 0.24, 1.83
    kit.box((0, (y0 + y1) / 2, 0), (w - 0.024, y1 - y0, d - 0.02), "veneer_y")
    for s in (-1, 1):
        side_panel(s * (w / 2 - 0.012), y0, y1, d - 0.02, "veneer_y", "veneer_z", 0.06, s)
    kit.box((0, (y0 + y1) / 2, -d / 2 + 0.008), (w - 0.02, y1 - y0, 0.016), "veneer_y")
    # Le socle, son tablier découpé, les pieds fuselés.
    moulding(w, d, [(0.018, 0.185, 0.232), (0.01, 0.23, 0.244)], "veneer_x", 0.004)
    kit.extrude([(-0.3, 0.19), (0.3, 0.19), (0.29, 0.176), (0.275, 0.168), (-0.275, 0.168), (-0.29, 0.176)], d / 2 - 0.02, d / 2 + 0.014, "z", "veneer_x", bevel=0.002, segments=1)
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * (w / 2 - 0.045), sz * (d / 2 - 0.045)

            def sq(a):
                return [(x - a, z - a), (x + a, z - a), (x + a, z + a), (x - a, z + a)]
            kit.loft([(sq(0.031), 0.045), (sq(0.044), 0.187)], "veneer_y")
            kit.loft([(sq(0.028), 0.0), (sq(0.0325), 0.046), (sq(0.036), 0.048), (sq(0.036), 0.056), (sq(0.032), 0.056)], "brass")
    # Le couronnement.
    moulding(w, d, [(0.026, y1, 1.885), (0.012, 1.884, 1.902), (-0.045, 1.901, 1.955), (-0.05, 1.963, 1.976), (-0.115, 1.975, 2.035), (-0.12, 2.043, 2.055), (-0.165, 2.054, h)], "veneer_x", 0.004)
    moulding(w, d, [(-0.041, 1.954, 1.964), (-0.111, 2.034, 2.044)], "gold", 0.002)
    # Les portes et le miroir.
    z = d / 2 - 0.01
    kit.box((0, (y0 + y1) / 2, z + 0.001), (w - 0.09, y1 - y0 - 0.006, 0.004), "gap")
    for s in (-1, 1):
        kit.box((s * (w / 2 - 0.0225), (y0 + y1) / 2, z + 0.006), (0.045, y1 - y0, 0.014), "veneer_y", bevel=0.002, segments=1)
        kit.box((s * 0.335, 1.035, z + 0.009), (0.432, 1.578, 0.018), "wardrobe_doors", bevel=0.003, segments=1)
        kit.box((s * 0.0955, 1.035, z + 0.0055), (0.045, 1.578, 0.011), "veneer_y")
        kit.box((0, 1.035 + s * 0.767, z + 0.0055), (0.15, 0.045, 0.011), "veneer_x")
    kit.box((0, 1.035, z + 0.006), (0.146, 1.49, 0.005), "wardrobe_glass")
    a, b = 0.075, 0.747
    sweep([(-a, 1.035 - b, z + 0.01), (a, 1.035 - b, z + 0.01), (a, 1.035 + b, z + 0.01), (-a, 1.035 + b, z + 0.01)], bar(0.008, 0.01), "gold", (0, 0, 1), closed=True)
    # Les ferrures : platines à gradins, poignées, charnières, coins en escalier.
    for s in (-1, 1):
        x, zz = s * 0.152, z + 0.019
        for width, high in ((0.03, 0.26), (0.018, 0.29), (0.009, 0.31)):
            kit.box((x, 1.03, zz + 0.0015), (width, high, 0.005), "gold", bevel=0.001, segments=1)
        kit.box((x, 1.055, zz + 0.026), (0.022, 0.14, 0.012), "gold", bevel=0.002, segments=1)
        kit.box((x, 1.055, zz + 0.034), (0.012, 0.12, 0.008), "gold", bevel=0.001, segments=1)
        for yy in (1.005, 1.105):
            kit.box((x, yy, zz + 0.012), (0.012, 0.014, 0.022), "gold")
        kit.cyl((x, 0.945, zz + 0.0045), 0.0048, 0.0048, 0.0015, "gap", 8, (90, 0, 0))
        kit.box((x, 0.934, zz + 0.0045), (0.0045, 0.018, 0.0015), "gap")
        for yy in (0.42, 1.03, 1.64):
            kit.cyl((s * 0.5535, yy, z + 0.017), 0.0055, 0.0055, 0.09, "brass", 8)
        for yy, flip in ((y1, -1), (y0, 1)):
            for k, (reach, high) in enumerate(((0.062, 0.02), (0.046, 0.038), (0.032, 0.062), (0.019, 0.095), (0.01, 0.12))):
                kit.box((s * (w / 2 + 0.001 - reach / 2), yy + flip * high / 2, z + 0.0145), (reach, high, 0.004), "brass", bevel=0.0008, segments=1)
                kit.box((s * (w / 2 + 0.002), yy + flip * high / 2, z + 0.0165 - reach / 2), (0.004, high, reach), "brass")


# --- Commode ------------------------------------------------------------------------------------------------

CHEST_W, CHEST_D = 0.92, 0.46


def serpentine(x, amount=0.055):
    """La façade galbée : bombée au milieu, creuse vers les bords."""
    t = min(abs(x) / 0.37, 1.0)
    return amount * (0.5 + 0.5 * math.cos(PI * t))


def chest_outline(grow, amount=0.055):
    x1, z1 = CHEST_W / 2 + grow, CHEST_D / 2 + grow
    r = 0.045 + max(grow, 0)
    front = [(x, z1 + serpentine(x, amount)) for x in np.linspace(-0.37, 0.37, 15)]
    corner = [(x1 - r + r * math.sin(a), z1 - r + r * math.cos(a)) for a in np.linspace(0, PI / 2, 6)]
    return front + corner + [(x1, -CHEST_D / 2 - max(grow, 0) * 0.3), (-x1, -CHEST_D / 2 - max(grow, 0) * 0.3)] + [(-x, z) for x, z in reversed(corner)]


def chest_drawers():
    """Commode galbée à trois tiroirs, poignées d'ivoire, filets de laiton sur les montants ronds."""
    h = 0.85
    m = "veneer_x"
    kit.extrude(chest_outline(0.0), 0.15, 0.79, "y", m)
    kit.extrude(chest_outline(0.006), 0.15, 0.192, "y", m, bevel=0.004, segments=1)
    for grow, y0, y1, bevel in ((0.01, 0.782, 0.795, 0.003), (0.024, 0.793, 0.832, 0.014), (0.008, 0.83, h, 0.005)):
        kit.extrude(chest_outline(grow), y0, y1, "y", m, bevel=bevel, segments=3 if bevel > 0.01 else 1)
    # Le tablier et les pieds sabre.
    front = [(x, CHEST_D / 2 + serpentine(x) + 0.005) for x in np.linspace(-0.4, 0.4, 13)]
    rows = [[(x, 0.152, z) for x, z in front], [(x, 0.152 - 0.045 * (0.5 + 0.5 * math.cos(PI * min(abs(x) / 0.4, 1))), z) for x, z in front]]
    grid_surface(rows[::-1], m)
    grid_surface([[(x, y, z - 0.02) for x, y, z in row] for row in rows], m)
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * (CHEST_W / 2 - 0.03), sz * (CHEST_D / 2 - 0.03)

            def sq(a, lean):
                cx, cz = x + sx * lean, z + (sz * lean if sz > 0 else 0)
                return [(cx - a, cz - a), (cx + a, cz - a), (cx + a, cz + a), (cx - a, cz + a)]
            kit.loft([(sq(0.0185, 0.018), 0.036), (sq(0.022, 0.006), 0.08), (sq(0.03, 0.0), 0.125), (sq(0.036, 0.0), 0.155)], "veneer_y")
            kit.loft([(sq(0.0185, 0.026), 0.0), (sq(0.02, 0.0175), 0.037)], "brass")
    # Trois tiroirs qui suivent le galbe.
    xs = np.linspace(-0.385, 0.385, 17)

    def band(y0, y1, lift, material, half=0.385, bevel=0.0):
        points = [(x * half / 0.385, CHEST_D / 2 + serpentine(x * half / 0.385) + lift) for x in xs]
        kit.extrude(points + [(x, z - lift - 0.006) for x, z in reversed(points)], y0, y1, "y", material, bevel=bevel, segments=1)
    for k in range(3):
        cy = 0.3 + 0.193 * k
        band(cy - 0.084, cy + 0.084, 0.001, "gap")
        band(cy - 0.08, cy + 0.08, 0.009, m, 0.381, 0.002)
        z = CHEST_D / 2 + serpentine(0.1) + 0.009
        for s in (-1, 1):
            kit.box((s * 0.1, cy + 0.004, z + 0.002), (0.026, 0.032, 0.012), "gold", bevel=0.002, segments=1)
            kit.box((s * 0.1, cy, z + 0.025), (0.014, 0.022, 0.05), "gold", bevel=0.002, segments=1)
            kit.box((s * 0.121, cy, z + 0.04), (0.018, 0.017, 0.019), "ivory", bevel=0.003, segments=1)
        profile = [(0.0, -0.108), (0.0085, -0.108), (0.0095, -0.09), (0.0145, -0.03), (0.0145, 0.03), (0.0095, 0.09), (0.0085, 0.108), (0.0, 0.108)]
        lathe(profile, "ivory", (0, cy, z + 0.04), 8, rot=(0, 0, 90), angle_offset=PI / 8)
    # Les filets des montants.
    for s in (-1, 1):
        a, b = 0.21, 0.765
        z = CHEST_D / 2
        kit.box((s * 0.398, (a + b) / 2, z + 0.0015), (0.0045, b - a, 0.005), "gold")
        kit.box((s * (CHEST_W / 2 + 0.0015), (a + b) / 2, z - 0.05), (0.005, b - a, 0.0045), "gold")
        for y in (a, b):
            path = [(s * 0.398, z + 0.0015)] + [(s * (CHEST_W / 2 - 0.045 + 0.0465 * math.sin(t)), z - 0.045 + 0.0465 * math.cos(t)) for t in np.linspace(0, PI / 2, 6)] + [(s * (CHEST_W / 2 + 0.0015), z - 0.05)]
            sweep([(x, y, zz) for x, zz in path], bar(0.005, 0.0045), "gold", (0, 1, 0))


# --- Bureau de dame -------------------------------------------------------------------------------------------

LADY_W, LADY_D, LADY_TOP = 1.1, 0.6, 0.76


def lady_leather():
    c = Canvas(LADY_W, LADY_D, "#24402f", 1100, -LADY_W / 2, -LADY_D / 2)
    rng = np.random.default_rng(6)
    c.shade(1 + 0.1 * sum(np.sin(c.x * rng.uniform(4, 20) + rng.uniform(0, 6)) * np.sin(c.y * rng.uniform(4, 20) + rng.uniform(0, 6)) for _ in range(6)) / 3)
    gold = "#a8904e"
    x, y0, y1 = 0.465, -0.23, 0.12
    for inset in (0.0, 0.018):
        c.line([(-x + inset, y0 + inset), (x - inset, y0 + inset), (x - inset, y1), (-x + inset, y1)], 0.002, gold, True)
    period = 0.012
    for (ax, ay), (bx, by) in (((-x, y0 + 0.009), (x, y0 + 0.009)), ((-x + 0.009, y0), (-x + 0.009, y1)), ((x - 0.009, y0), (x - 0.009, y1))):
        along, across = (c.x, c.y - ay) if ay == by else (c.y, c.x - ax)
        c.cover(c.edge(np.abs(along % period - period / 2) + np.abs(across) - 0.0045) * (np.abs(c.x) < x) * (c.y > y0) * (c.y < y1), gold)
    return c


painted("lady_leather", lady_leather, "y", "satin", edges=0.0, cavity=0.8, weight=1.5)


def writing_desk():
    """Bureau de dame : pieds fuselés cannelés, gradin à casiers, cuir vert, encrier et sous-main."""
    w, d, top = LADY_W, LADY_D, LADY_TOP
    # Le plateau et son cuir.
    kit.box((0, top - 0.0175, 0), (w, 0.035, d), "veneer_x", bevel=0.004, segments=1)
    kit.box((0, top, 0.055), (0.95, 0.003, 0.38), "lady_leather")
    # La ceinture : un tiroir devant, des filets de laiton.
    apron, half = 0.125, w / 2 - 0.045
    y = top - 0.035 - apron / 2
    for s in (-1, 1):
        kit.box((0, y, s * (d / 2 - 0.05)), (w - 0.13, apron, 0.03), "veneer_x")
        kit.box((s * (half - 0.005), y, 0), (0.03, apron, d - 0.13), "veneer_z")
    z = d / 2 - 0.035
    kit.box((0, y, z + 0.001), (0.89, 0.1, 0.004), "gap")
    kit.box((0, y, z + 0.005), (0.882, 0.092, 0.012), "veneer_x", bevel=0.002, segments=1)
    a, b = 0.427, 0.034
    sweep([(-a, y - b, z + 0.0115), (a, y - b, z + 0.0115), (a, y + b, z + 0.0115), (-a, y + b, z + 0.0115)], bar(0.004, 0.003), "gold", (0, 0, 1), closed=True)
    for s in (-1, 1):
        sweep([(s * (half + 0.0105), y - b, -0.2), (s * (half + 0.0105), y - b, 0.2), (s * (half + 0.0105), y + b, 0.2), (s * (half + 0.0105), y + b, -0.2)], bar(0.004, 0.003), "gold", (1, 0, 0), closed=True)
        kit.box((s * 0.058, y, z + 0.021), (0.012, 0.014, 0.024), "gold", bevel=0.002, segments=1)
        kit.box((s * 0.068, y, z + 0.032), (0.018, 0.008, 0.008), "gold")
    lathe([(0.0, -0.052), (0.0055, -0.05), (0.0085, 0.0), (0.0055, 0.05), (0.0, 0.052)], "ivory", (0, y, z + 0.032), 8, rot=(0, 0, 90))
    # Les pieds : dé, bague de laiton, fût fuselé à trois cannelures, sabot.
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, zz = sx * (w / 2 - 0.045), sz * (d / 2 - 0.045)

            def sq(q):
                return [(x - q, zz - q), (x + q, zz - q), (x + q, zz + q), (x - q, zz + q)]
            kit.loft([(sq(0.032), top - 0.17), (sq(0.032), top - 0.034)], "veneer_y")
            kit.loft([(sq(0.03), top - 0.18), (sq(0.0355), top - 0.178), (sq(0.0355), top - 0.17), (sq(0.03), top - 0.168)], "brass")
            kit.loft([(sq(0.0165), 0.058), (sq(0.031), top - 0.205), (sq(0.031), top - 0.196), (sq(0.026), top - 0.188), (sq(0.026), top - 0.179)], "veneer_y")
            kit.loft([(sq(0.0145), 0.0), (sq(0.0185), 0.055), (sq(0.021), 0.057), (sq(0.021), 0.064), (sq(0.017), 0.065)], "brass")
            for face in range(4):
                with kit.group((x, 0, zz), (0, 90 * face, 0)):
                    for k in (-1, 0, 1):
                        kit.loft([([(k * p - q, r - 0.001), (k * p + q, r - 0.001), (k * p + q, r + 0.0008), (k * p - q, r + 0.0008)], yy)
                                  for p, q, r, yy in ((0.0088, 0.0018, 0.0182, 0.1), (0.0165, 0.0032, 0.0305, top - 0.215))], "gap")
    # Le gradin du fond : quatre tiroirs, des casiers, des joues galbées.
    back, high, deep = -d / 2 + 0.015, 0.21, 0.19
    zf = back + deep
    kit.box((0, top + high / 2, back + 0.008), (w - 0.09, high, 0.016), "veneer_x")
    kit.box((0, top + high + 0.008, back + deep / 2 + 0.004), (w - 0.05, 0.018, deep + 0.024), "veneer_x", bevel=0.004, segments=1)
    kit.box((0, top + high - 0.004, back + deep / 2 + 0.002), (w - 0.075, 0.012, deep + 0.01), "veneer_x")
    for s in (-1, 1):
        cheek = [(back, top), (zf + 0.125, top), (zf + 0.125, top + 0.022)] + spline([(zf + 0.125, top + 0.022), (zf + 0.07, top + 0.045), (zf + 0.028, top + 0.1), (zf + 0.012, top + high)], 4)[1:] + [(back, top + high)]
        kit.extrude(cheek, s * (w / 2 - 0.045) - 0.012, s * (w / 2 - 0.045) + 0.012, "x", "veneer_z", bevel=0.002, segments=1)
        kit.box((s * 0.215, top + high / 2, back + deep / 2), (0.014, high, deep - 0.004), "veneer_z")
        for k in range(2):
            cy = top + 0.052 + 0.1 * k
            kit.box((s * 0.3575, cy, zf - 0.012), (0.27, 0.1, 0.004), "gap")
            kit.box((s * 0.3575, cy, zf - 0.006), (0.262, 0.092, 0.012), "veneer_x", bevel=0.0025, segments=1)
            kit.box((s * 0.3575, cy, zf + 0.0045), (0.022, 0.022, 0.01), "gold", bevel=0.002, segments=1)
            kit.box((s * 0.3575, cy, zf + 0.013), (0.019, 0.019, 0.01), "ivory", bevel=0.003, segments=1)
        kit.box((s * 0.105, top + 0.155, back + deep / 2 - 0.004), (0.01, 0.1, deep - 0.02), "veneer_z")
    kit.box((0, top + 0.1, back + deep / 2 - 0.004), (0.42, 0.012, deep - 0.012), "veneer_x")
    # Le sous-main, l'encrier et la plume.
    t = top + 0.0015
    with kit.group((0.02, t, 0.1), (0, 0, 0)):
        kit.box((0, 0.004, 0), (0.34, 0.008, 0.2), "leather_blotter", bevel=0.002, segments=1)
        for sx in (-1, 1):
            for sz in (-1, 1):
                cx, cz = sx * 0.1715, sz * 0.1015
                kit.extrude([(cx, cz), (cx - sx * 0.05, cz), (cx, cz - sz * 0.05)], 0.0, 0.0105, "y", "brass", bevel=0.001, segments=1)
    with kit.group((-0.31, t, 0.02), (0, 14, 0)):
        kit.box((0, 0.013, 0), (0.05, 0.018, 0.05), "ink", bevel=0.003, segments=1)
        kit.box((0, 0.026, 0), (0.078, 0.052, 0.078), "inkwell_glass", bevel=0.006, segments=1)
        lathe([(0.0, 0.051), (0.026, 0.051), (0.029, 0.058), (0.029, 0.064), (0.025, 0.07), (0.0, 0.07)], "brass", sides=14)
        lathe([(0.025, 0.07), (0.031, 0.077), (0.025, 0.09), (0.0, 0.096)], "inkwell_glass", sides=10)
    with kit.group((-0.22, t + 0.006, 0.09), (0, 24, 0)):
        lathe([(0.0, -0.09), (0.004, -0.088), (0.0058, -0.02), (0.0055, 0.04)], "leather_blotter", rot=(0, 0, -90), sides=8)
        lathe([(0.0056, 0.038), (0.006, 0.042), (0.0056, 0.052), (0.004, 0.056)], "gold", rot=(0, 0, -90), sides=8)
        kit.extrude([(0.055, -0.0035), (0.074, -0.0045), (0.096, 0.0), (0.074, 0.0045), (0.055, 0.0035)], -0.0008, 0.0008, "y", "silver")


# --- Bergère -----------------------------------------------------------------------------------------------------

def armchair_bergere():
    """Bergère de tissu rose : cadre de hêtre mouluré, joues galbées, coussin épais, pieds galbés."""
    f, p = "rose_fabric", "rose_piping"
    seat_w, front, back = 0.66, 0.35, -0.33
    half = seat_w / 2
    # La ceinture : devant ondulée, côtés droits.
    ts = np.linspace(-1, 1, 21)
    lower = [(t * half, 0.29 - 0.028 * (0.5 + 0.5 * math.cos(PI * t)) + 0.014 * (0.5 - 0.5 * math.cos(3 * PI * t))) for t in ts]
    upper = [(t * half, 0.345 - 0.016 * (0.5 + 0.5 * math.cos(PI * t)) + 0.008 * (0.5 - 0.5 * math.cos(3 * PI * t))) for t in ts]
    kit.extrude(lower + upper[::-1], front - 0.02, front + 0.024, "z", "beech_x", bevel=0.006, segments=1)
    sweep([(x, y + 0.004, front + 0.026) for x, y in lower[1:-1]], bar(0.007, 0.006), "beech_x", (0, 0, 1))
    for s in (-1, 1):
        kit.box((s * (half + 0.012), 0.318, 0.0), (0.04, 0.056, front - back - 0.02), "beech_z", bevel=0.006, segments=1)
        kit.box((s * (half + 0.034), 0.298, 0.0), (0.006, 0.008, front - back - 0.04), "beech_z")
    kit.box((0, 0.318, back), (seat_w, 0.056, 0.04), "beech_x")
    # Les pieds : galbés devant, sabre derrière.
    section = [(math.cos(2 * PI * k / 8 + PI / 8), math.sin(2 * PI * k / 8 + PI / 8)) for k in range(8)]
    for s in (-1, 1):
        path = spline([(s * 0.325, 0.345, front), (s * 0.343, 0.27, front + 0.018), (s * 0.338, 0.17, front + 0.014), (s * 0.327, 0.075, front + 0.002), (s * 0.334, 0.022, front + 0.012), (s * 0.342, 0.0, front + 0.022)], 3)
        widths = np.interp(np.linspace(0, 1, len(path)), (0, 0.2, 0.45, 0.72, 0.88, 1.0), (0.044, 0.045, 0.031, 0.02, 0.022, 0.025))
        sweep(path, section, "beech_y", (1, 0, 0), scales=[(q, q) for q in widths])
        path = spline([(s * 0.31, 0.33, back), (s * 0.312, 0.2, back - 0.008), (s * 0.316, 0.09, back - 0.035), (s * 0.322, 0.0, back - 0.075)], 3)
        widths = np.linspace(0.034, 0.02, len(path))
        sweep(path, section, "beech_y", (1, 0, 0), scales=[(q, q) for q in widths])
    # Le profil d'une joue : montant de devant, accotoir, aile qui remonte vers le dossier (z, y).
    post = spline([(front + 0.012, 0.335), (front + 0.016, 0.4), (front - 0.018, 0.48), (front - 0.052, 0.55), (front - 0.04, 0.602), (front - 0.01, 0.63)], 4)
    arm = [(front - 0.03, 0.648), (0.2, 0.65), (0.06, 0.648), (-0.04, 0.655)]
    wing = spline([(-0.04, 0.655), (-0.105, 0.69), (-0.142, 0.765), (-0.17, 0.85), (-0.215, 0.9), (-0.272, 0.905)], 4)
    side_x = half + 0.005
    for s in (-1, 1):
        # Le tissu : une joue épaisse, un liseré dehors.
        cheek = [(back + 0.0, 0.34)] + [(z - 0.018, y) for z, y in post] + [(z, y - 0.016) for z, y in arm[1:]] + [(z - 0.012, y - 0.008) for z, y in wing[1:]] + [(back - 0.002, 0.885)]
        kit.extrude(cheek, s * side_x - 0.028, s * side_x + 0.026, "x", f, bevel=0.012, segments=2)
        outer = [(back + 0.0, 0.358)] + [(z - 0.042, max(y, 0.358)) for z, y in post[1:-3]] + [(z - 0.02, y - 0.038) for z, y in arm[1:]] + [(z - 0.03, y - 0.026) for z, y in wing[1:-3]]
        sweep([(s * (side_x + 0.027), y, z) for z, y in outer], bar(0.006, 0.006), p, (1, 0, 0))
        # Le bois : montant, volute, accotoir, aile, d'un seul mouvement.
        x = s * (side_x + 0.002)
        profile = [(-0.021, -0.027), (0.012, -0.027), (0.021, -0.019), (0.016, -0.008), (0.021, 0.0), (0.016, 0.008), (0.021, 0.019), (0.012, 0.027), (-0.021, 0.027)]
        sweep([(x, y, z) for z, y in post], profile, "beech_y", (-1, 0, 0), scales=[(q, 1.0) for q in np.interp(np.linspace(0, 1, len(post)), (0, 0.35, 0.8, 1), (1.25, 1.15, 0.95, 1.0))])
        kit.cyl((x, 0.638, front + 0.002), 0.029, 0.029, 0.062, "beech_z", 16, (0, 0, 90), bevel=0.004)
        for e in (-1, 1):
            kit.ring((x + e * 0.031, 0.638, front + 0.002), 0.017, 0.0035, "beech_z", 14, (0, 0, 90), section=5)
            kit.sphere((x + e * 0.031, 0.638, front + 0.002), 0.007, "beech_z", segments=8, rings=5)
        crest = [(z, y) for z, y in arm] + wing[1:]
        sweep([(x, y, z) for z, y in crest], profile, "beech_z", (-1, 0, 0), scales=[(q, q) for q in np.interp(np.linspace(0, 1, len(crest)), (0, 0.2, 1), (0.95, 0.9, 0.9))])
        # Le petit coussin de l'accotoir.
        rows = []
        for a in np.linspace(0, PI, 9):
            rows.append([(x + 0.036 * math.cos(a) * q, 0.668 + 0.032 * math.sin(a) ** 0.8 * q, z) for z, q in ((0.245, 0.02), (0.24, 0.7), (0.215, 0.95), (0.1, 1.0), (0.0, 1.0), (-0.022, 0.75), (-0.027, 0.02))])
        grid_surface(rows, f)
    # Le dossier : la face bombée, le dos plat, la traverse en accolade.
    top_edge = [(-0.335, 0.905), (-0.29, 0.912), (-0.262, 0.935), (-0.235, 0.952), (-0.12, 0.972), (0.0, 0.978), (0.12, 0.972), (0.235, 0.952), (0.262, 0.935), (0.29, 0.912), (0.335, 0.905)]

    def lean(y):
        return -0.2 - 0.085 * (y - 0.42) / 0.55

    rows = []
    for i in range(10):
        t = i / 9
        row = []
        for k in range(15):
            u = -1 + 2 * k / 14
            x = u * 0.312
            high = float(np.interp(x, [q[0] for q in top_edge], [q[1] for q in top_edge])) - 0.012
            y = 0.4 + (high - 0.4) * t
            bulge = 0.052 * (1 - abs(u) ** 3) * (1 - abs(2 * t - 0.9) ** 3 * 0.8)
            row.append((x, y, lean(y) + max(bulge, 0) - 0.012))
        rows.append(row)
    grid_surface(rows, f)
    rows = [[(x, 0.335 + (y - 0.335) * t, -0.334) for x, y in reversed(top_edge)] for t in np.linspace(0, 1, 5)]
    grid_surface(rows, f)
    sweep([(x * 0.955, 0.335 + (y - 0.335) * 0.96, -0.336) for x, y in top_edge], bar(0.006, 0.006), p, (0, 0.15, -1))
    section = [(-0.02, -0.036), (0.012, -0.036), (0.021, -0.026), (0.015, -0.012), (0.021, 0.0), (0.015, 0.012), (0.021, 0.026), (0.012, 0.036), (-0.02, 0.036)]
    crest = spline(top_edge, 2)
    sweep([(x, y, lean(y) - 0.03) for x, y in crest], section, "beech_x", (0, 0.15, -1))
    # L'assise : la platebande et son liseré, puis le gros coussin.
    kit.box((0, 0.362, 0.02), (seat_w - 0.045, 0.095, front - back - 0.02), f, bevel=0.012, segments=2)
    for y in (0.352, 0.4):
        kit.tube([(-half + 0.03, y, front - 0.004), (half - 0.03, y, front - 0.004)], 0.0045, p, smooth=False, bevel_resolution=1)

    def cushion(grow, bulge):
        hw, z0, z1, r = 0.302 + grow, -0.215 - grow, front + 0.012 + grow, 0.045 + grow
        points = []
        for cx, cz, start in ((hw - r, z0 + r, -90), (hw - r, z1 - r, 0), (-hw + r, z1 - r, 90), (-hw + r, z0 + r, 180)):
            points += [(cx + r * math.cos(math.radians(start + 22.5 * k)), cz + r * math.sin(math.radians(start + 22.5 * k))) for k in range(5)]
        # Un point de plus au milieu de chaque grand côté, pour bomber.
        return [(x, z + (bulge * (1 - (x / hw) ** 2) if z > z1 - 0.02 else 0)) for x, z in points]
    rings = []
    for grow, y in ((-0.17, 0.553), (-0.1, 0.549), (-0.05, 0.54), (-0.018, 0.526), (0.0, 0.508), (0.007, 0.465), (0.0, 0.422), (-0.012, 0.414), (-0.05, 0.408)):
        rings.append((cushion(grow, 0.0) if grow > -0.04 else [(x * (1 + grow * 2.4), 0.074 + (z - 0.074) * (1 + grow * 2.4)) for x, z in cushion(0.0, 0.0)], y))
    skin(rings, f, cap_top=True)
    for y in (0.51, 0.421):
        rail(cushion(0.003, 0.0), y, 0.008, 0.008, p)


# --- Malle de voyage ------------------------------------------------------------------------------------------------

TRUNK_W, TRUNK_D, TRUNK_H, TRUNK_LID = 1.0, 0.56, 0.56, 0.42


def marks(c, cx, cy, r, count, color, a0=0.0, a1=2 * PI, size=0.004):
    """De fausses lettres autour d'une étiquette : de petits traits, illisibles exprès."""
    rng = np.random.default_rng(int(abs(cx * 991) + abs(cy * 577) * 7 + count))
    for k in range(count):
        a = a0 + (a1 - a0) * (k + 0.5) / count
        if rng.random() < 0.12:
            continue
        x, y = cx + r * math.cos(a), cy + r * math.sin(a)
        dx, dy = math.cos(a) * size, math.sin(a) * size
        c.line([(x - dx, y - dy), (x + dx, y + dy)], 0.0021, color)
        if rng.random() < 0.6:
            s = rng.choice((-1, 0, 1))
            c.line([(x + dx * s, y + dy * s), (x + dx * s - math.sin(a) * size, y + dy * s + math.cos(a) * size)], 0.0018, color)


def label_scene(c, cx, cy, w, h, kind, sky, ground, clip):
    """Le petit paysage d'une étiquette : montagne, paquebot, voilier ou fronton. clip : le masque du cadre."""
    before = c.data.copy()
    c.rect(cx - w, cy - h, cx + w, cy + h, sky)
    c.cover(c.edge(c.y - (cy - h * 0.25)), ground)
    if kind == "mountain":
        for dx, k, color in ((-0.35, 0.75, "#8d9aa8"), (0.25, 1.0, "#6f8296")):
            c.poly([(cx + w * (dx - 0.75), cy - h * 0.25), (cx + w * dx, cy + h * 0.75 * k), (cx + w * (dx + 0.75), cy - h * 0.25)], color)
            c.poly([(cx + w * (dx - 0.22), cy + h * (0.45 * k)), (cx + w * dx, cy + h * 0.75 * k), (cx + w * (dx + 0.22), cy + h * (0.42 * k)), (cx + w * (dx + 0.06), cy + h * 0.52 * k)], "#f0ede0")
    elif kind == "liner":
        c.poly([(cx - w * 0.8, cy + h * 0.1), (cx + w * 0.85, cy + h * 0.2), (cx + w * 0.62, cy - h * 0.35), (cx - w * 0.62, cy - h * 0.35)], "#26282f")
        c.rect(cx - w * 0.5, cy + h * 0.1, cx + w * 0.45, cy + h * 0.32, "#efe8d6")
        for k in (-0.3, 0.0, 0.3):
            c.poly([(cx + w * (k - 0.07), cy + h * 0.32), (cx + w * (k + 0.07), cy + h * 0.32), (cx + w * (k + 0.03), cy + h * 0.72), (cx + w * (k - 0.11), cy + h * 0.72)], "#b5402f")
    elif kind == "sail":
        c.poly([(cx - w * 0.45, cy - h * 0.2), (cx + w * 0.5, cy - h * 0.2), (cx + w * 0.3, cy - h * 0.45), (cx - w * 0.3, cy - h * 0.45)], "#6b3a2a")
        c.poly([(cx, cy - h * 0.15), (cx, cy + h * 0.8), (cx + w * 0.45, cy - h * 0.1)], "#f2ead8")
        c.poly([(cx - w * 0.05, cy - h * 0.15), (cx - w * 0.05, cy + h * 0.6), (cx - w * 0.38, cy - h * 0.1)], "#d9765a")
    else:
        c.poly([(cx - w * 0.6, cy + h * 0.25), (cx, cy + h * 0.7), (cx + w * 0.6, cy + h * 0.25)], "#efe3c4")
        for k in range(5):
            c.rect(cx + w * (-0.5 + 0.23 * k), cy - h * 0.4, cx + w * (-0.4 + 0.23 * k), cy + h * 0.25, "#efe3c4")
        c.rect(cx - w * 0.62, cy - h * 0.55, cx + w * 0.62, cy - h * 0.38, "#efe3c4")
    c.data = before + (c.data - before) * np.clip(clip, 0, 1)[..., None]


def sticker(c, x, y, shape, size, turn, ring, kind, sky="#e8c078", ground="#3f7f83"):
    """Une étiquette d'hôtel ou de paquebot : ronde, ovale, losange ou rectangle, un peu passée."""
    t = math.radians(turn)
    # On travaille dans une petite image droite, posée ensuite en biais.
    w, h = {"round": (size, size), "oval": (size * 1.3, size * 0.85), "rect": (size * 1.25, size * 0.85), "diamond": (size * 1.3, size * 0.8), "card": (size, size * 0.95)}[shape]
    m = Canvas(2 * w + 0.02, 2 * h + 0.02, "#ece2c8", 1500, -w - 0.01, -h - 0.01)
    if shape in ("round", "oval"):
        d = (np.hypot(m.x / w, m.y / h) - 1) * min(w, h)
    elif shape == "diamond":
        d = (np.abs(m.x) / w + np.abs(m.y) / h - 1) * h * 0.8
    else:
        cut = 0.25 * min(w, h) if shape == "card" else 0.0
        d = np.maximum(np.maximum(np.abs(m.x) - w, np.abs(m.y) - h), (np.abs(m.x) - w + np.abs(m.y) - h + cut) * 0.707)
    band = min(w, h) * (0.32 if shape in ("round", "oval") else 0.16)
    m.cover(m.edge(d + 0.004), ring)
    if shape in ("round", "oval"):
        inner = m.edge(d + band)
        if kind == "crest":
            m.cover(inner, "#ece2c8")
            m.poly([(-w * 0.28, h * 0.32), (w * 0.28, h * 0.32), (w * 0.26, -h * 0.05), (0, -h * 0.38), (-w * 0.26, -h * 0.05)], ring)
            m.line([(-w * 0.2, h * 0.2), (w * 0.18, -h * 0.12)], 0.005, "#e0b95a")
            for s in (-1, 1):
                m.poly([(s * w * 0.34, -h * 0.3), (s * w * 0.42, h * 0.3), (s * w * 0.56, h * 0.1), (s * w * 0.48, -h * 0.28)], "#a9823f")
            m.poly([(-w * 0.22, h * 0.36), (-w * 0.24, h * 0.52), (0, h * 0.42), (w * 0.24, h * 0.52), (w * 0.22, h * 0.36)], "#a9823f")
        else:
            label_scene(m, 0, 0, w * 0.7, h * 0.7, kind, sky, ground, inner)
        m.cover(m.edge(np.abs(d + band) - 0.0012), "#ece2c8")
        for k in range(2):
            a0 = PI * 0.12 + PI * k
            n = max(int(size * 190), 8)
            for j in range(n):
                a = a0 + PI * 0.76 * (j + 0.5) / n
                px, py = (w - band * 0.52) * math.cos(a), (h - band * 0.52) * math.sin(a)
                q = band * 0.24
                m.line([(px - math.cos(a) * q, py - math.sin(a) * q), (px + math.cos(a) * q, py + math.sin(a) * q)], 0.0022, "#ece2c8")
    else:
        inner = m.edge(d + band * 0.7)
        label_scene(m, 0, h * 0.06, w * 0.95, h * 0.86, kind, sky, ground, inner)
        m.rect(-w * 0.6, -h * 0.82, w * 0.6, -h * 0.58, "#ece2c8")
        for j in range(9):
            px = -w * 0.5 + w * 0.125 * j
            m.line([(px, -h * 0.77), (px + 0.001 * (j % 3), -h * 0.63)], 0.0024, ring)
    # L'usure.
    rng = np.random.default_rng(int(abs(x) * 1000 + abs(y) * 333))
    worn = sum(np.sin(m.x * rng.uniform(60, 220) + rng.uniform(0, 6)) * np.sin(m.y * rng.uniform(60, 220) + rng.uniform(0, 6)) for _ in range(5)) / 5
    m.cover(np.clip(worn - 0.28, 0, 1) * 1.3, "#d6c6a2")
    m.cover(np.full(m.x.shape, 0.14), "#8a6a45")
    reach = math.hypot(w, h) + 0.004
    window = c.window(x - reach, y - reach, x + reach, y + reach)
    px, py = c.x[window] - x, c.y[window] - y
    lx, ly = px * math.cos(t) + py * math.sin(t), -px * math.sin(t) + py * math.cos(t)
    col = np.clip(((lx + m.width / 2) / m.width * m.data.shape[1]).astype(int), 0, m.data.shape[1] - 1)
    row = np.clip(((ly + m.height / 2) / m.height * m.data.shape[0]).astype(int), 0, m.data.shape[0] - 1)
    inside = (np.abs(lx) < m.width / 2) & (np.abs(ly) < m.height / 2) & (d[row, col] < 0)
    c.data[window] = np.where(inside[..., None], m.data[row, col], c.data[window])


def trunk_cloth(c):
    """La toile brune tissée, un peu tachée."""
    rng = np.random.default_rng(12)
    c.shade(1 + 0.05 * np.sin(c.x * 2 * PI / 0.0042) * np.sin(c.y * 2 * PI / 0.0042))
    c.shade(1 + 0.1 * sum(np.sin(c.x * rng.uniform(5, 28) + rng.uniform(0, 6)) * np.sin(c.y * rng.uniform(5, 28) + rng.uniform(0, 6)) for _ in range(7)) / 2.5)


def trunk_border(c, x0, y0, x1, y1, width=0.034):
    """Le bord de cuir, sa couture et ses petits clous."""
    d = np.minimum(np.minimum(c.x - x0, x1 - c.x), np.minimum(c.y - y0, y1 - c.y))
    d = np.where(d < 0, 9.0, d)             # dehors : rien à peindre
    c.cover(c.edge(d - width), "#61331f")
    c.shade(1 - 0.35 * c.edge(np.abs(d - width) - 0.0012))
    for a, b, fixed, along_x in ((x0, x1, y0, True), (x0, x1, y1, True), (y0, y1, x0, False), (y0, y1, x1, False)):
        inside = width - 0.008
        q = fixed + inside if fixed in (x0, y0) else fixed - inside
        along, across = (c.x, c.y - q) if along_x else (c.y, c.x - q)
        c.cover(c.edge(np.hypot((along % 0.021) - 0.0105, across) - 0.0024) * (along > a + inside) * (along < b - inside) * (d < width), "#b08d55")


def trunk_front():
    c = Canvas(TRUNK_W, TRUNK_H, "#57392a", 1000, -TRUNK_W / 2, 0)
    trunk_cloth(c)
    sticker(c, -0.2, 0.285, "round", 0.062, 0, "#b23a30", "crest")
    sticker(c, 0.16, 0.315, "card", 0.056, -4, "#3f7f6a", "sail", "#e2a068", "#3b7d84")
    sticker(c, -0.165, 0.085, "oval", 0.056, 5, "#b5462f", "mountain", "#e5b25e", "#2f5f86")
    sticker(c, 0.15, 0.09, "card", 0.055, 2, "#3f7f5a", "liner", "#e6bf58", "#3b7d74")
    sticker(c, 0.4, 0.125, "round", 0.048, 0, "#2f5687", "crest")
    sticker(c, -0.39, 0.085, "rect", 0.058, 14, "#5f9a90", "mountain", "#e2b866", "#4f8f8a")
    trunk_border(c, -0.5, 0.0, 0.5, 0.4)
    trunk_border(c, -0.5, 0.42, 0.5, TRUNK_H, 0.024)
    return c


def trunk_side():
    c = Canvas(TRUNK_D, TRUNK_H, "#573929", 1000, -TRUNK_D / 2, 0)
    trunk_cloth(c)
    sticker(c, 0.15, 0.14, "round", 0.055, 6, "#2f5a86", "front", "#e2b45c", "#c98f4a")
    sticker(c, -0.09, 0.09, "round", 0.052, 0, "#b23a30", "crest")
    sticker(c, 0.02, 0.085, "rect", 0.045, -12, "#8d3a33", "liner", "#c9584a", "#3a5f7d")
    trunk_border(c, -TRUNK_D / 2, 0.0, TRUNK_D / 2, 0.4)
    trunk_border(c, -TRUNK_D / 2, 0.42, TRUNK_D / 2, TRUNK_H, 0.024)
    return c


def trunk_top():
    c = Canvas(TRUNK_W, TRUNK_D, "#5a3b2b", 1000, -TRUNK_W / 2, -TRUNK_D / 2)
    trunk_cloth(c)
    for args in ((-0.4, 0.17, "rect", 0.04, 12, "#a94a38", "sail", "#d98a5a", "#c25a48"), (-0.37, 0.0, "round", 0.045, 0, "#b23a30", "crest"), (-0.36, -0.185, "round", 0.045, 0, "#2f5687", "liner", "#e4b48a", "#3b6d8a"),
                 (-0.14, 0.185, "rect", 0.045, -6, "#2f5f8a", "sail", "#e2a45c", "#2f6d8a"), (-0.13, 0.0, "round", 0.043, 0, "#3f7f6a", "crest"), (-0.07, -0.19, "rect", 0.045, 6, "#9a8046", "liner", "#d8b866", "#4a7f7a"),
                 (0.11, 0.185, "round", 0.04, 0, "#a83c33", "mountain", "#e6c080", "#4f8f8a"), (0.12, 0.0, "oval", 0.045, 0, "#b5403a", "mountain", "#efe0b8", "#8aa0b4"), (0.17, -0.19, "diamond", 0.055, 0, "#4f9a90", "liner", "#d9e0c0", "#3f8f8a"),
                 (0.4, 0.19, "round", 0.043, 0, "#2f5687", "mountain", "#e8dcc0", "#5f86a8"), (0.39, 0.0, "diamond", 0.05, 8, "#7fa05a", "sail", "#e4d08a", "#4f9a8a"), (0.4, -0.19, "rect", 0.04, -6, "#b03a44", "mountain", "#e6c8a0", "#b04a50")):
        sticker(c, *args)
    trunk_border(c, -0.5, -TRUNK_D / 2, 0.5, TRUNK_D / 2)
    return c


painted("trunk_front", trunk_front, "z", "matte", edges=0.15, weight=1.3)
painted("trunk_side", trunk_side, "x", "matte", edges=0.15, weight=1.1)
painted("trunk_top", trunk_top, "y", "matte", edges=0.15, weight=1.3)


def trunk_travel():
    """Malle-cabine : toile brune, sangles et bords de cuir, lattes, ferrures et étiquettes de voyage."""
    w, d, h, lid = TRUNK_W, TRUNK_D, TRUNK_H, TRUNK_LID
    x1, z1 = w / 2, d / 2
    # La caisse : chaque face a sa propre image.
    for s in (-1, 1):
        for y0, y1, out in ((0.004, lid - 0.022, 0.0), (lid, h - 0.004, 0.004)):
            kit.box((0, (y0 + y1) / 2, s * (z1 - 0.01 + out)), (w - 0.006, y1 - y0, 0.02), "trunk_front", bevel=0.003, segments=1)
            kit.box((s * (x1 - 0.01 + out), (y0 + y1) / 2, 0), (0.02, y1 - y0, d - 0.006), "trunk_side", bevel=0.003, segments=1)
        # La ceinture de cuir cloutée, à la fermeture.
        kit.box((0, lid - 0.018, s * (z1 + 0.003)), (w, 0.042, 0.012), "leather_strap", bevel=0.003, segments=1)
        kit.box((s * (x1 + 0.003), lid - 0.018, 0), (0.012, 0.042, d), "leather_strap", bevel=0.003, segments=1)
        for k in range(9):
            if k not in (4,):
                stud(-0.42 + 0.105 * k, lid - 0.018, s * (z1 + 0.0105), "z", 0.0075, face=s)
        for k in range(6):
            stud(s * (x1 + 0.0105), lid - 0.018, -0.2 + 0.08 * k, "x", 0.0075, face=s)
    kit.box((0, h - 0.006, 0), (w + 0.004, 0.014, d + 0.004), "trunk_top", bevel=0.004, segments=1)
    kit.box((0, 0.006, 0), (w - 0.01, 0.012, d - 0.01), "leather_strap")
    kit.box((0, lid - 0.014, 0), (w - 0.03, 0.02, d - 0.03), "gap")
    # Les lattes de bois, avec leurs bouts de laiton.
    for z in (-0.095, 0.095):
        kit.box((0, h + 0.006, z), (w - 0.09, 0.012, 0.034), "beech_x", bevel=0.003, segments=1)
        for s in (-1, 1):
            kit.box((s * (x1 - 0.035), h + 0.0075, z), (0.085, 0.013, 0.04), "brass_old", bevel=0.003, segments=1)
            kit.box((s * (x1 + 0.0065), h - 0.03, z), (0.008, 0.085, 0.04), "brass_old", bevel=0.003, segments=1)
            stud(s * (x1 + 0.011), h - 0.055, z, "x", 0.006, face=s)
            stud(s * (x1 - 0.06), h + 0.0155, z, "y", 0.006)
        for x in (-0.36, -0.12, 0.12, 0.36):
            stud(x, h + 0.0135, z, "y", 0.006)
    for s in (-1, 1):
        kit.box((0, 0.2, s * (z1 + 0.005)), (w - 0.02, 0.036, 0.012), "beech_x", bevel=0.003, segments=1)
        for x in (-0.38, -0.12, 0.0, 0.12, 0.38):
            stud(x, 0.2, s * (z1 + 0.012), "z", 0.0068, face=s)
    # Les deux sangles : tout le tour, passants et boucles devant.
    for x in (-0.235, 0.235):
        kit.box((x, h + 0.0145, 0), (0.05, 0.008, d + 0.04), "leather_strap", bevel=0.002, segments=1)
        for s in (-1, 1):
            kit.box((x, h / 2 + 0.006, s * (z1 + 0.0155)), (0.05, h + 0.016, 0.008), "leather_strap", bevel=0.002, segments=1)
            kit.box((x, 0.2, s * (z1 + 0.021)), (0.12, 0.04, 0.007), "leather_strap", bevel=0.003, segments=1)
            for e in (-1, 1):
                stud(x + e * 0.046, 0.2, s * (z1 + 0.026), "z", 0.0075, face=s)
            stud(x, 0.05, s * (z1 + 0.021), "z", 0.006, face=s)
        z = z1 + 0.026
        y = lid - 0.035
        sweep([(x - 0.032, y - 0.022, z), (x + 0.032, y - 0.022, z), (x + 0.032, y + 0.022, z), (x - 0.032, y + 0.022, z)], bar(0.007, 0.008), "brass_old", (0, 0, 1), closed=True)
        kit.box((x, y, z + 0.004), (0.006, 0.046, 0.005), "brass_old")
        tongue = [(x - 0.022, y + 0.01), (x + 0.022, y + 0.01), (x + 0.022, y - 0.105), (x, y - 0.13), (x - 0.022, y - 0.105)]
        kit.extrude(tongue[::-1], z - 0.004, z + 0.003, "z", "leather_strap", bevel=0.002, segments=1)
        for k in range(3):
            kit.cyl((x, y - 0.05 - 0.024 * k, z + 0.0035), 0.0034, 0.0034, 0.0015, "gap", 6, (90, 0, 0))
        kit.box((x, y - 0.042, z + 0.003), (0.056, 0.014, 0.01), "leather_strap", bevel=0.002, segments=1)
    # Les coins : trois plaques soudées par une boule.
    for sx in (-1, 1):
        for sz in (-1, 1):
            for y, sy in ((h, 1), (0.0, -1)):
                a = 0.072
                cx, cz = sx * (x1 + 0.004), sz * (z1 + 0.004)
                plate = [(0, 0), (a, 0), (a, a * 0.4), (a * 0.72, a * 0.72), (a * 0.4, a), (0, a)]
                cy = y + sy * 0.005
                kit.extrude([(cx - sx * p, cy - sy * q) for p, q in plate], cz - sz * 0.001, cz + sz * 0.004, "z", "brass_old", bevel=0.0015, segments=1)
                kit.extrude([(cz - sz * p, cy - sy * q) for p, q in plate], cx - sx * 0.001, cx + sx * 0.004, "x", "brass_old", bevel=0.0015, segments=1)
                if sy > 0:
                    kit.extrude([(cx - sx * p, cz - sz * q) for p, q in plate], cy + 0.001, cy + 0.006, "y", "brass_old", bevel=0.0015, segments=1)
                kit.sphere((cx - sx * 0.004, cy - sy * 0.002, cz - sz * 0.004), 0.0125, "brass_old", segments=8, rings=6)
                for p, q in ((0.054, 0.016), (0.016, 0.054)):
                    stud(cx - sx * p, cy - sy * q, cz + sz * 0.006, "z", 0.0055, face=sz)
                    stud(cx + sx * 0.006, cy - sy * q, cz - sz * p, "x", 0.0055, face=sx)
            # Les équerres le long des arêtes.
            for y, high in ((lid + 0.022, 0.034), (lid - 0.062, 0.03), (0.2, 0.034)):
                kit.box((sx * (x1 - 0.03), y, sz * (z1 + 0.0115)), (0.066, high, 0.006), "brass_old", bevel=0.002, segments=1)
                kit.box((sx * (x1 + 0.0115), y, sz * (z1 - 0.028)), (0.006, high, 0.085), "brass_old", bevel=0.002, segments=1)
                stud(sx * (x1 - 0.04), y, sz * (z1 + 0.0155), "z", 0.0055, face=sz)
                stud(sx * (x1 + 0.0155), y, sz * (z1 - 0.05), "x", 0.0055, face=sx)
    # La serrure et les deux fermoirs.
    z = z1 + 0.011
    kit.box((0, lid - 0.075, z), (0.125, 0.095, 0.008), "brass_old", bevel=0.003, segments=1)
    kit.box((0, lid + 0.018, z), (0.1, 0.045, 0.008), "brass_old", bevel=0.006, segments=1)
    kit.box((0, lid - 0.01, z + 0.011), (0.042, 0.085, 0.014), "brass_old", bevel=0.005, segments=2)
    kit.box((0, lid - 0.052, z + 0.016), (0.056, 0.03, 0.02), "brass_old", bevel=0.006, segments=2)
    kit.cyl((0, lid - 0.092, z + 0.0045), 0.006, 0.006, 0.0015, "gap", 8, (90, 0, 0))
    kit.box((0, lid - 0.103, z + 0.0045), (0.005, 0.02, 0.0015), "gap")
    for sx in (-1, 1):
        for sy in (-1, 1):
            stud(sx * 0.05, lid - 0.075 + sy * 0.036, z + 0.006, "z", 0.0055)
        stud(sx * 0.038, lid + 0.02, z + 0.006, "z", 0.0055)
        x = sx * 0.36
        for y, wide, high in ((lid + 0.016, 0.07, 0.04), (lid - 0.045, 0.062, 0.056), (lid - 0.082, 0.036, 0.034)):
            kit.box((x, y, z), (wide, high, 0.008), "brass_old", bevel=0.007, segments=1)
        kit.box((x, lid - 0.025, z + 0.01), (0.032, 0.085, 0.014), "brass_old", bevel=0.005, segments=2)
        for e in (-1, 1):
            stud(x + e * 0.026, lid + 0.02, z + 0.006, "z", 0.005)
            stud(x + e * 0.024, lid - 0.055, z + 0.006, "z", 0.005)
        stud(x, lid - 0.088, z + 0.006, "z", 0.005)
        # La poignée de cuir de chaque côté.
        px = sx * (x1 + 0.008)
        for e in (-1, 1):
            kit.box((px, 0.31, e * 0.095), (0.008, 0.075, 0.032), "brass_old", bevel=0.004, segments=1)
            kit.box((px + sx * 0.014, 0.318, e * 0.095), (0.026, 0.014, 0.036), "brass_old", bevel=0.003, segments=1)
        path = spline([(px + sx * 0.012, 0.298, -0.135), (px + sx * 0.022, 0.31, -0.095), (px + sx * 0.036, 0.296, 0.0), (px + sx * 0.022, 0.31, 0.095), (px + sx * 0.012, 0.298, 0.135)], 4)
        sweep(path, bar(0.034, 0.012), "leather_strap", (sx, 0.3, 0), bevel=0.003)


# --- Lavabo --------------------------------------------------------------------------------------------------------

def tap(x, y, z):
    """Un robinet à croisillon."""
    with kit.group((x, y, z)):
        lathe([(0.0, 0.0), (0.026, 0.0), (0.026, 0.006), (0.019, 0.012), (0.0165, 0.03), (0.019, 0.034), (0.012, 0.042), (0.0095, 0.052), (0.013, 0.058), (0.013, 0.072), (0.009, 0.078), (0.0, 0.079)], "chrome", sides=14)
        for turn in (25, 115):
            with kit.group((0, 0.066, 0), (0, turn, 0)):
                lathe([(0.0, -0.036), (0.006, -0.034), (0.0068, -0.029), (0.0042, -0.02), (0.0042, 0.02), (0.0068, 0.029), (0.006, 0.034), (0.0, 0.036)], "chrome", sides=8, rot=(0, 0, 90))


def washbasin():
    """Lavabo sur colonne : cuve à pans coupés, dosseret à gradins, robinets à croisillon."""
    m = "ceramic"
    w, d, y = 0.62, 0.46, 0.8
    n = 5
    # La cuve : du fond vers le bord, puis les gradins sous le bord.
    bowl = [(rounded(0.2, 0.09, 0.04, n, 0, 0.035), y - 0.125), (rounded(0.3, 0.17, 0.07, n, 0, 0.035), y - 0.118), (rounded(0.385, 0.235, 0.08, n, 0, 0.035), y - 0.075), (rounded(0.42, 0.262, 0.07, n, 0, 0.035), y - 0.02),
            (rounded(0.435, 0.275, 0.066, n, 0, 0.035), y - 0.004), (rounded(0.452, 0.29, 0.066, n, 0, 0.035), y)]
    rim = [(chamfered(w - 0.012, d - 0.012, 0.086, n, back=0.012), y), (chamfered(w, d, 0.09, n, back=0.012), y - 0.007), (chamfered(w, d, 0.09, n, back=0.012), y - 0.05), (chamfered(w - 0.012, d - 0.012, 0.086, n, back=0.012), y - 0.054),
           (chamfered(w - 0.014, d - 0.014, 0.086, n, back=0.012), y - 0.074), (chamfered(w - 0.034, d - 0.034, 0.08, n, back=0.012), y - 0.078), (chamfered(w - 0.036, d - 0.036, 0.08, n, back=0.012), y - 0.097),
           (chamfered(w - 0.07, d - 0.07, 0.07, n, back=0.012), y - 0.102), (rounded(0.44, 0.3, 0.1, n), y - 0.125), (rounded(0.32, 0.23, 0.1, n), y - 0.165), (rounded(0.2, 0.17, 0.05, n), y - 0.185)]
    skin(bowl + rim, m, cap_top=True)
    lathe([(0.0, 0.0), (0.02, 0.0), (0.02, 0.004), (0.0, 0.005)], "chrome", (0, y - 0.1255, 0.035), 14)
    kit.box((0, y - 0.045, -0.091), (0.036, 0.013, 0.006), "chrome", bevel=0.004, segments=1, rot=(-14, 0, 0))
    kit.box((0, y - 0.045, -0.0885), (0.026, 0.007, 0.004), "gap", rot=(-14, 0, 0))
    # Le dosseret à gradins et ses joues.
    back = -d / 2
    half = [(w / 2, y - 0.03), (w / 2, y + 0.062), (0.225, y + 0.062), (0.185, y + 0.1), (0.0, y + 0.1)]
    shape = half + [(-x, py) for x, py in reversed(half[:-1])]
    kit.extrude(shape, back, back + 0.034, "z", m, bevel=0.006, segments=2)
    inner = [(w / 2 - 0.026, y + 0.0), (w / 2 - 0.026, y + 0.046), (0.217, y + 0.046), (0.178, y + 0.084), (0.0, y + 0.084)]
    kit.extrude(inner + [(-x, py) for x, py in reversed(inner[:-1])], back + 0.03, back + 0.042, "z", m, bevel=0.004, segments=1)
    for s in (-1, 1):
        kit.extrude([(back, y - 0.02), (back, y + 0.062), (back + 0.085, y + 0.062), (back + 0.135, y + 0.004), (back + 0.135, y - 0.02)], s * (w / 2 - 0.022) - 0.022, s * (w / 2 - 0.022) + 0.022, "x", m, bevel=0.007, segments=2)
    # La robinetterie.
    tz = back + 0.084
    tap(-0.135, y, tz)
    tap(0.135, y, tz)
    with kit.group((0, y, tz)):
        lathe([(0.0, 0.0), (0.028, 0.0), (0.028, 0.006), (0.021, 0.012), (0.0195, 0.034), (0.014, 0.05), (0.006, 0.056), (0.006, 0.066), (0.0125, 0.072), (0.0115, 0.084), (0.0, 0.086)], "chrome", sides=14)
        path = spline([(0, 0.02, 0.0), (0, 0.042, 0.03), (0, 0.058, 0.068), (0, 0.054, 0.098), (0, 0.036, 0.106)], 3)
        section = [(math.cos(2 * PI * k / 10), math.sin(2 * PI * k / 10)) for k in range(10)]
        sweep(path, section, "chrome", (1, 0, 0), scales=[(q, q * 1.15) for q in np.linspace(0.0165, 0.0095, len(path))])
        kit.cyl((0, 0.033, 0.106), 0.0115, 0.0115, 0.009, "chrome", 10)
    # La colonne : chapiteau, fût à pans, socle à gradins.
    column = [(0.21, 0.18, 0.05, 0.665), (0.21, 0.18, 0.05, 0.64), (0.196, 0.166, 0.046, 0.634), (0.196, 0.166, 0.046, 0.612), (0.17, 0.142, 0.04, 0.592), (0.162, 0.134, 0.038, 0.56), (0.182, 0.152, 0.042, 0.19),
              (0.196, 0.164, 0.045, 0.158), (0.226, 0.194, 0.05, 0.148), (0.226, 0.194, 0.05, 0.126), (0.25, 0.216, 0.056, 0.12), (0.25, 0.216, 0.056, 0.098), (0.276, 0.24, 0.062, 0.09), (0.28, 0.244, 0.064, 0.0)]
    skin([(chamfered(a, b, c, 1), yy) for a, b, c, yy in column], m)
    for s in (-1, 1):
        for k in (0, 1):
            kit.loft([([(s * (px + 0.016 * k) + e * 0.0052, pz + q) for e, q in ((-1, -0.008), (1, -0.008), (1, 0.0045), (-1, 0.0045))], yy) for px, pz, yy in ((0.054, 0.082, 0.15), (0.05, 0.076, 0.2), (0.037, 0.067, 0.555), (0.043, 0.072, 0.6))], m)


# --- WC à chasse haute ------------------------------------------------------------------------------------------------

def egg(length, width, z0=0.0, grow=0.0, count=28):
    """Un ovale de cuvette : rond devant, plus carré derrière. z0 : l'arrière."""
    points = []
    for k in range(count):
        a = 2 * PI * k / count
        c, s = math.cos(a), math.sin(a)
        zz = (s * 0.5 + 0.5) * length
        power = 0.72 if s < 0 else 1.0
        points.append((math.copysign(abs(c) ** power, c) * (width / 2 + grow), z0 + zz + s * grow))
    return points


def toilet_1930():
    """WC des années 30 : réservoir de bois en hauteur, tuyau chromé, chaîne à poignée de porcelaine."""
    m, back = "ceramic", -0.33
    # Le socle et le pied de la cuvette.
    skin([(chamfered(0.2, 0.36, 0.04, 6, 0, 0.0), 0.12), (chamfered(0.215, 0.4, 0.045, 6, 0, 0.0), 0.075), (chamfered(0.215, 0.4, 0.045, 6, 0, 0.0), 0.062), (chamfered(0.232, 0.45, 0.05, 6, 0, -0.01), 0.056),
          (chamfered(0.232, 0.45, 0.05, 6, 0, -0.01), 0.042), (chamfered(0.25, 0.5, 0.055, 6, 0, -0.02), 0.034), (chamfered(0.25, 0.5, 0.055, 6, 0, -0.02), 0.0)], m, cap_top=True)
    foot = chamfered(0.2, 0.235, 0.045, 6, 0, 0.075)
    waist = chamfered(0.19, 0.215, 0.04, 6, 0, 0.08)
    start = 7                                # l'ovale part de +x comme les pans coupés
    def turned(points):
        return points[start:] + points[:start]
    rings = [(egg(0.44, 0.335, -0.155, -0.045), 0.385), (egg(0.44, 0.335, -0.155, -0.035), 0.398), (egg(0.44, 0.335, -0.155, 0.0), 0.398), (egg(0.44, 0.335, -0.155, 0.007), 0.39), (egg(0.44, 0.335, -0.155, 0.007), 0.35),
             (egg(0.44, 0.335, -0.155, -0.004), 0.343), (egg(0.43, 0.325, -0.15, -0.012), 0.31), (egg(0.37, 0.27, -0.115, -0.01), 0.255), (egg(0.25, 0.195, -0.045, 0.0), 0.2)]
    skin(rings, m, cap_top=True)
    skin([(waist, 0.262), (waist, 0.2), (foot, 0.115)], m)
    # Le dessus de la cuvette derrière, et le siphon.
    kit.box((0, 0.372, -0.225), (0.25, 0.05, 0.2), m, bevel=0.012, segments=2)
    kit.tube([(0, 0.35, -0.2), (0, 0.26, -0.235), (0, 0.185, -0.17), (0, 0.13, -0.19), (0, 0.05, -0.235)], 0.048, m, resolution=5, bevel_resolution=3)
    # L'abattant et le couvercle.
    seat = egg(0.45, 0.35, -0.16, 0.002)
    kit.extrude(seat, 0.402, 0.424, "y", "tank_z", bevel=0.007, segments=2)
    kit.extrude(egg(0.45, 0.35, -0.16, -0.004), 0.427, 0.45, "y", "tank_z", bevel=0.009, segments=2)
    for s in (-1, 1):
        kit.cyl((s * 0.075, 0.425, -0.17), 0.011, 0.011, 0.04, "chrome", 10, (0, 0, 90))
        kit.cyl((s * 0.075, 0.405, -0.17), 0.012, 0.014, 0.02, "chrome", 10)
    # Le tuyau, ses bagues et ses colliers.
    px, pz = -0.0, back + 0.055
    pipe = spline([(0, 0.4, pz), (0, 1.0, pz), (0, 1.3, pz), (0, 1.375, pz + 0.004), (0, 1.45, pz + 0.042), (0, 1.52, pz + 0.046), (0, 1.6, pz + 0.046)], 3)
    kit.tube(pipe, 0.0205, "chrome", smooth=False, bevel_resolution=3)
    for yy, z, r, high in ((0.41, pz, 0.031, 0.03), (0.437, pz, 0.026, 0.02), (1.545, pz + 0.046, 0.029, 0.034), (1.575, pz + 0.046, 0.037, 0.022)):
        kit.cyl((0, yy, z), r, r, high, "chrome", 12, bevel=0.003)
    for yy in (0.74, 1.2):
        kit.cyl((0, yy, pz), 0.025, 0.025, 0.026, "chrome", 14, bevel=0.002)
        kit.box((0, yy, pz - 0.022), (0.105, 0.024, 0.008), "chrome", bevel=0.003, segments=1)
        for s in (-1, 1):
            kit.cyl((s * 0.042, yy, pz - 0.016), 0.007, 0.007, 0.006, "chrome", 8, (90, 0, 0))
    # Le réservoir : caisse, moulures, cadres en escalier et pointes de diamant.
    tw, td, y0, y1 = 0.5, 0.21, 1.6, 1.945
    tz = back + td / 2 + 0.008
    with kit.group((0, 0, tz)):
        kit.box((0, (y0 + y1) / 2, 0), (tw, y1 - y0, td), "tank_x", bevel=0.003, segments=1)
        moulding(tw, td, [(0.012, y0 - 0.012, y0 + 0.012), (0.01, y1 - 0.004, y1 + 0.012), (0.022, y1 + 0.01, y1 + 0.026), (0.036, y1 + 0.024, y1 + 0.044), (0.03, y1 + 0.043, 2.0)], "tank_x", 0.004)

        def frame(hw, y_low, y_high, step, place, normal):
            path = [(-hw + 2 * step, y_low), (hw - 2 * step, y_low), (hw - 2 * step, y_low + step), (hw - step, y_low + step), (hw - step, y_low + 2 * step), (hw, y_low + 2 * step),
                    (hw, y_high - 2 * step), (hw - step, y_high - 2 * step), (hw - step, y_high - step), (hw - 2 * step, y_high - step), (hw - 2 * step, y_high),
                    (-hw + 2 * step, y_high), (-hw + 2 * step, y_high - step), (-hw + step, y_high - step), (-hw + step, y_high - 2 * step), (-hw, y_high - 2 * step), (-hw, y_low + 2 * step),
                    (-hw + step, y_low + 2 * step), (-hw + step, y_low + step), (-hw + 2 * step, y_low + step)]
            sweep([place(a, b) for a, b in path], [(-0.006, -0.002), (0.006, -0.002), (0.004, 0.006), (-0.004, 0.006)], "tank_x", normal, closed=True)
        z = td / 2
        frame(0.205, y0 + 0.04, y1 - 0.035, 0.026, lambda a, b: (a, b, z), (0, 0, 1))
        kit.extrude([(-0.14, y0 + 0.056), (0.14, y0 + 0.056), (0.14, y0 + 0.082), (0.166, y0 + 0.082), (0.166, y1 - 0.077), (0.14, y1 - 0.077), (0.14, y1 - 0.051), (-0.14, y1 - 0.051), (-0.14, y1 - 0.077), (-0.166, y1 - 0.077), (-0.166, y0 + 0.082), (-0.14, y0 + 0.082)],
                    z - 0.002, z + 0.006, "z", "tank_x", bevel=0.002, segments=1)
        for sx in (-1, 1):
            for yy in (y0 + 0.047, y1 - 0.042):
                kit.cyl((sx * 0.2, yy, z + 0.006), 0.0008, 0.0195, 0.013, "tank_x", 4, (90, 0, 0))
            frame(0.075, y0 + 0.04, y1 - 0.035, 0.017, lambda a, b, s=sx: (s * tw / 2, b, a), (sx, 0, 0))
            # Les consoles galbées sous le réservoir.
            x = sx * 0.17
            kit.box((x, y0 - 0.1, -td / 2 + 0.012), (0.045, 0.19, 0.022), "tank_y", bevel=0.003, segments=1)
            kit.box((x, y0 - 0.022, 0.0), (0.045, 0.022, td - 0.02), "tank_z", bevel=0.003, segments=1)
            curve = spline([(td / 2 - 0.03, y0 - 0.03), (td / 2 - 0.055, y0 - 0.062), (-0.02, y0 - 0.085), (-0.055, y0 - 0.13), (-0.075, y0 - 0.165)], 3)
            kit.extrude(curve + [(zz - 0.026, yy + 0.014) for zz, yy in reversed(curve)], x - 0.016, x + 0.016, "x", "tank_z", bevel=0.002, segments=1)
        # Le levier, la chaîne et sa poignée.
        lx = tw / 2 + 0.055
        kit.cyl((tw / 2 + 0.024, y1 - 0.05, 0.0), 0.0065, 0.0065, 0.06, "chrome", 8, (0, 0, 90))
        kit.cyl((tw / 2 + 0.004, y1 - 0.05, 0.0), 0.012, 0.012, 0.01, "chrome", 10, (0, 0, 90))
        kit.sphere((lx, y1 - 0.05, 0.0), 0.012, "chrome", segments=10, rings=7)
        top_chain, low_chain = y1 - 0.062, 1.33
        count = 26
        for k in range(count):
            yy = top_chain + (low_chain - top_chain) * (k + 0.5) / count
            link = [(0.0062 * math.cos(a), yy + 0.0135 * math.sin(a)) for a in np.linspace(0, 2 * PI, 9)[:-1]]
            if k % 2:
                kit.tube([(lx + p, q, 0.0) for p, q in link], 0.0019, "chrome", smooth=False, closed=True, bevel_resolution=0)
            else:
                kit.tube([(lx, q, p) for p, q in link], 0.0019, "chrome", smooth=False, closed=True, bevel_resolution=0)
        lathe([(0.0, 1.335), (0.006, 1.332), (0.0085, 1.322), (0.0115, 1.31), (0.0115, 1.302)], "chrome", (lx, 0, 0), 12)
        lathe([(0.0, 1.304), (0.01, 1.303), (0.0115, 1.285), (0.019, 1.235), (0.0195, 1.215), (0.014, 1.196), (0.0, 1.192)], m, (lx, 0, 0), 14)
        kit.sphere((lx, 1.19, 0.0), 0.0055, "chrome", segments=8, rings=5)


# --- Porte-serviettes -----------------------------------------------------------------------------------------------------

def towel(x, y, z, width, front, back, seed):
    """Une serviette pliée en trois, à cheval sur une barre ; deux liteaux en bas."""
    rng = np.random.default_rng(seed)
    for layer, (inner, thick, shrink, down) in enumerate(((0.0135, 0.012, 0.03, -0.012), (0.027, 0.014, 0.0, 0.0))):
        w = width - 2 * shrink
        cols = 9
        phase = rng.uniform(0, 6)

        def ring(offset):
            """Le trajet dans le plan (z, y), du bas devant au bas derrière."""
            points = [(offset, -front - down + 0.0), (offset, -front * 0.66), (offset, -front * 0.33), (offset, -0.02)]
            points += [(offset * math.cos(a), offset * 0.9 * math.sin(a)) for a in np.linspace(0, PI, 8)]
            return points + [(-offset, -0.02), (-offset, -back * 0.5), (-offset, -back - down)]
        outer, lining = ring(inner + thick), ring(inner)
        loop = outer + lining[::-1]
        rows = []
        for k in range(cols + 1):
            u = k / cols
            row = []
            for zz, yy in loop:
                hang = min(max(-yy, 0) / front, 1.0)
                wave = 0.0045 * hang * math.sin(u * 7 + phase)
                skew = 0.012 * hang * (u - 0.5) * (1 if layer else -1)
                row.append((x - w / 2 + w * u + (shrink * 0.5 if layer == 0 else 0), y + yy + skew * 0.6, z + zz + math.copysign(wave, zz) if zz else z + zz))
            rows.append(row[::-1])
        # Bouts arrondis : la première et la dernière rangée se resserrent.
        ends = []
        for row, dx in ((rows[0], -0.005), (rows[-1], 0.005)):
            n = len(outer)
            ends.append([((p[0] + dx), (p[1] + row[len(loop) - 1 - k][1]) / 2, (p[2] + row[len(loop) - 1 - k][2]) / 2) for k, p in enumerate(row)])
        grid_surface([ends[0]] + rows + [ends[1]], "towel", closed=True)
    # Les liteaux, un peu en relief.
    zf = z + 0.027 + 0.014
    for yy, high in ((-front + 0.075, 0.009), (-front + 0.05, 0.004), (-front + 0.012, 0.012)):
        rows = [[(x - width / 2 + width * k / 9, y + yy + q + 0.0072 * (k / 9 - 0.5) * (-yy / front), zf + lift + 0.0045 * (-yy / front) * abs(math.sin(k / 9 * 7 + phase))) for k in range(10)]
                for q, lift in ((-high / 2 - 0.002, -0.001), (-high / 2, 0.0032), (high / 2, 0.0032), (high / 2 + 0.002, -0.001))]
        grid_surface(rows, "towel")


def towel_rail():
    """Porte-serviettes chromé : deux cadres, coins en grecque, pieds à gradins, deux serviettes."""
    m = "chrome_soft"
    w, zb, zf = 0.56, -0.075, 0.075
    t = 0.022
    for z, high in ((zb, 0.9), (zf, 0.8)):
        for s in (-1, 1):
            x = s * w / 2
            kit.box((x, (0.06 + high) / 2, z), (t, high - 0.06, t), m, bevel=0.0025, segments=1)
            for k, (wide, lift) in enumerate(((0.034, 0.0), (0.028, 0.009), (0.02, 0.017), (0.012, 0.025))):
                kit.box((x, high + 0.003 + lift, z), (wide, 0.0105, wide), m, bevel=0.0015, segments=1)
            # Le coin en grecque.
            corner = [(0.0, 0.085), (0.0, 0.066), (0.02, 0.066), (0.02, 0.044), (0.04, 0.044), (0.04, 0.022), (0.062, 0.022), (0.062, 0.0)]
            place = [(x - s * (t / 2 + 0.004 + a), high - 0.03 - b, z) for a, b in corner]
            sweep(place, bar(0.0055, 0.0055), m, (0, 0, 1))
            second = [(0.02, 0.02), (0.02, 0.066)], [(0.04, 0.0), (0.04, 0.044)], [(0.0, 0.044), (0.04, 0.044)], [(0.0, 0.022), (0.062, 0.022)]
            for (a0, b0), (a1, b1) in second:
                kit.box((x - s * (t / 2 + 0.004 + (a0 + a1) / 2), high - 0.03 - (b0 + b1) / 2, z), (abs(a1 - a0) + 0.005, abs(b1 - b0) + 0.005, 0.005), m)
        kit.box((0, high - 0.03 + 0.008, z), (w - t, 0.02, 0.018), m, bevel=0.0025, segments=1)
    kit.box((0, 0.5, zf), (w - t, 0.02, 0.018), m, bevel=0.0025, segments=1)
    kit.box((0, 0.07, 0.0), (w - t, 0.018, 0.02), m, bevel=0.0025, segments=1)
    for s in (-1, 1):
        x = s * w / 2
        kit.box((x, 0.665, 0), (0.018, 0.018, zf - zb - t), m, bevel=0.002, segments=1)
        # Le pied : un patin à gradins.
        for reach, y0, y1, wide in ((0.112, 0.036, 0.062, 0.036), (0.096, 0.06, 0.074, 0.03)):
            kit.box((x, (y0 + y1) / 2, 0), (wide, y1 - y0, 2 * reach), m, bevel=0.002, segments=1)
        for e in (-1, 1):
            for c, half, y0, y1 in ((0.142, 0.03, 0.0, 0.014), (0.136, 0.028, 0.013, 0.026), (0.126, 0.026, 0.025, 0.038)):
                kit.box((x, (y0 + y1) / 2, e * c), (0.05 - 0.005 * (y0 > 0) - 0.004 * (y0 > 0.02), y1 - y0, 2 * half), m, bevel=0.002, segments=1)
    towel(0.01, 0.878, zb, 0.27, 0.29, 0.26, 3)
    towel(0.02, 0.5, zf, 0.27, 0.29, 0.25, 8)


# id : (fonction, direction de la caméra de l'aperçu : la vue de l'image de référence, taille de la texture)
MODELS = {
    "bed_double": (bed_double, (0.62, 0.42, 1.0), 2048),
    "bed_single": (bed_single, (0.72, 0.5, 1.0), 2048),
    "nightstand": (nightstand, (-0.5, 0.4, 1.0), 1024),
    "wardrobe": (wardrobe, (0.45, 0.08, 1.0), 2048),
    "chest_drawers": (chest_drawers, (0.38, 0.28, 1.0), 1024),
    "writing_desk": (writing_desk, (0.45, 0.62, 1.0), 2048),
    "armchair_bergere": (armchair_bergere, (-0.62, 0.35, 1.0), 1024),
    "trunk_travel": (trunk_travel, (-0.52, 0.55, 1.0), 2048),
    "washbasin": (washbasin, (-0.5, 0.42, 1.0), 1024),
    "toilet_1930": (toilet_1930, (-0.45, 0.1, 1.0), 1024),
    "towel_rail": (towel_rail, (-0.55, 0.35, 1.0), 1024),
}


if __name__ == "__main__":
    run(MODELS)
