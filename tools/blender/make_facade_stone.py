"""Fabrique les pierres de la façade vues de près (étape 8.7 quater) : encadrements des fenêtres et des
portes, grande entrée et ses lanternes, soubassement, bandeau, corniche, chaînages.

Les mêmes morceaux, découpés dans un modèle fait par une IA (make_facade.py), étaient flous et tachés
dès qu'on s'en approchait. Ceux-ci sont dessinés par le script : des arêtes nettes et des aplats de
pierre, comme le reste du manoir. make_facade.py ne sert plus qu'aux toits et au fronton à horloge.

Lancer (quelques secondes) :
  <blender.exe> -b --factory-startup --python tools/blender/make_facade_stone.py
Puis réimporter dans Godot et reconstruire le manoir (tools/manor/build_manor.gd).

Repère : celui de Godot, en mètres. Chaque morceau regarde vers +Z, son origine est sur la face
extérieure du mur ; les morceaux d'une ouverture ont leur origine au milieu, en bas de celle-ci.
"""

import math
import os
import sys

import bmesh
import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import make_props as kit  # noqa: E402
from make_props import box, cyl, extrude, sphere, tube  # noqa: E402

OUTPUT = os.path.join(kit.ROOT, "assets", "models", "building", "manor_facade", "manor_facade_stone.glb")

kit.PALETTE.update({
    "trim": ("#d3c7a9", 0.9, 0.0),
    "trim_shade": ("#ada184", 0.9, 0.0),
    "quoin": ("#c6b997", 0.9, 0.0),
    "lantern_iron": ("#24262a", 0.5, 0.5),
})
# Les pierres s'enfoncent un peu dans le mur : jamais deux surfaces au même endroit.
BACK = -0.06

# Profils (avancée, hauteur), de bas en haut.
PLINTH = [(0.0, -0.62), (0.22, -0.62), (0.22, 0.1), (0.17, 0.16), (0.17, 0.2), (0.09, 0.26), (0.0, 0.26)]
BAND = [(0.0, 4.35), (0.08, 4.38), (0.08, 4.52), (0.14, 4.57), (0.14, 4.74), (0.24, 4.82), (0.24, 4.89), (0.0, 4.95)]
CORNICE = [(0.0, 8.5), (0.09, 8.5), (0.09, 8.74), (0.13, 8.77), (0.13, 9.0), (0.3, 9.06), (0.34, 9.14),
           (0.52, 9.2), (0.52, 9.33), (0.6, 9.4), (0.6, 9.48), (0.0, 9.52)]
CORNER_LENGTH, CORNER_RETURN = 0.86, 0.72


def molding(profile, path, material):
    """Une moulure qui suit un chemin : chaque arrêt donne, pour une avancée d, le point (x, z)."""
    bm = bmesh.new()
    rows = [[bm.verts.new((*(lambda p: (p[0], y, p[1]))(stop(d)),)) for d, y in profile] for stop in path]
    for a, b in zip(rows[:-1], rows[1:]):
        for i in range(len(profile) - 1):
            bm.faces.new([a[i], b[i], b[i + 1], a[i + 1]])
    for row, flip in ((rows[0], False), (rows[-1], True)):
        bm.faces.new(list(reversed(row)) if flip else row)
    return kit._add(bm, material, kit.godot_matrix(), 0.0, recalc=False)


def straight(half):
    return [lambda d: (-half, d), lambda d: (half, d)]


def around_corner():
    return [lambda d: (-CORNER_LENGTH, d), lambda d: (d, d), lambda d: (d, -CORNER_RETURN)]


def dentils(count, step, start, along_x=True):
    for i in range(count):
        at = start + i * step
        box((at, 8.885, 0.17) if along_x else (0.17, 8.885, at), (0.13, 0.17, 0.14) if along_x else (0.14, 0.17, 0.13), "trim")


def slab(x0, x1, y0, y1, depth, material="trim", bevel=0.012):
    box(((x0 + x1) / 2, (y0 + y1) / 2, (BACK + depth) / 2), (x1 - x0, y1 - y0, depth - BACK), material, bevel, segments=1)


def keystone(y0, y1, depth):
    extrude([(-0.11, y0), (0.11, y0), (0.17, y1), (-0.17, y1)], BACK, depth, "z", "trim", 0.012)
    extrude([(-0.055, y0 + 0.07), (0.055, y0 + 0.07), (0.085, y1 - 0.07), (-0.085, y1 - 0.07)], depth - 0.01, depth + 0.02, "z", "trim_shade")


def surround(top):
    """Les montants, le linteau à crossettes, la clé et la petite corniche au-dessus d'une ouverture."""
    for side in (-1, 1):
        a, b = sorted((side * 0.7, side * 0.9))
        slab(a, b, 0.0, top, 0.1)
        a, b = sorted((side * 0.84, side * 0.96))
        slab(a, b, 0.0, top + 0.26, 0.15)
        # La crossette : le cadre s'élargit en haut.
        a, b = sorted((side * 0.9, side * 1.06))
        slab(a, b, top - 0.22, top + 0.26, 0.12)
    slab(-0.9, 0.9, top, top + 0.26, 0.1)
    keystone(top - 0.06, top + 0.3, 0.21)
    slab(-1.08, 1.08, top + 0.26, top + 0.33, 0.2)
    slab(-1.14, 1.14, top + 0.33, top + 0.4, 0.28)
    # Le couronnement à gradins, comme sur les portes du manoir.
    slab(-0.42, 0.42, top + 0.4, top + 0.46, 0.2)
    slab(-0.24, 0.24, top + 0.46, top + 0.52, 0.16)


def window():
    surround(2.4)
    slab(-1.12, 1.12, -0.11, 0.0, 0.3, bevel=0.02)
    slab(-1.04, 1.04, -0.19, -0.11, 0.2)
    for x in (-0.8, 0.8):
        extrude([(BACK, -0.19), (0.22, -0.19), (0.21, -0.27), (0.12, -0.36), (0.09, -0.47), (0.04, -0.52), (BACK, -0.52)],
                x - 0.09, x + 0.09, "x", "trim", 0.012)
    slab(-0.6, 0.6, -0.4, -0.19, 0.04, "trim_shade")


def doorway():
    surround(2.4)
    for side in (-1, 1):
        a, b = sorted((side * 0.69, side * 1.0))
        slab(a, b, -0.02, 0.32, 0.19, bevel=0.02)


def lantern(x, y):
    """Une lanterne Art déco à pans, sur son bras de fer."""
    with kit.group((x, y, 0.0)):
        box((0, 0.02, 0.225), (0.13, 0.34, 0.03), "lantern_iron", 0.01)
        tube([(0, 0.12, 0.23), (0, 0.2, 0.3), (0, 0.22, 0.4)], 0.016, "lantern_iron")
        with kit.group((0, 0, 0.4)):
            cyl((0, 0.18, 0), 0.02, 0.05, 0.07, "lantern_iron", 8)
            cyl((0, 0.115, 0), 0.05, 0.135, 0.07, "lantern_iron", 8)
            cyl((0, -0.06, 0), 0.105, 0.085, 0.28, "glow_glass", 8)
            for i in range(8):
                turn = math.radians(22.5 + i * 45)
                c, s = math.cos(turn), math.sin(turn)
                tube([(0.109 * c, 0.08, 0.109 * s), (0.089 * c, -0.2, 0.089 * s)], 0.007, "lantern_iron", bevel_resolution=1)
            cyl((0, -0.215, 0), 0.1, 0.07, 0.04, "lantern_iron", 8)
            sphere((0, -0.26, 0), 0.028, "lantern_iron", segments=10, rings=6)


def entrance():
    """La grande entrée : deux pilastres cannelés, un entablement et un soleil Art déco."""
    top = 2.8
    for side in (-1, 1):
        a, b = sorted((side * 0.8, side * 0.9))
        slab(a, b, 0.0, top, 0.1)
        x = side * 1.09
        slab(x - 0.25, x + 0.25, -0.02, 0.3, 0.34, bevel=0.02)
        slab(x - 0.22, x + 0.22, 0.3, 0.37, 0.29, bevel=0.02)
        slab(x - 0.185, x + 0.185, 0.37, top - 0.2, 0.17, "trim_shade", 0.0)
        for i in range(4):
            rib = x - 0.1425 + i * 0.095
            slab(rib - 0.0335, rib + 0.0335, 0.37, top - 0.2, 0.21, bevel=0.012)
        slab(x - 0.21, x + 0.21, top - 0.2, top - 0.12, 0.25)
        slab(x - 0.24, x + 0.24, top - 0.12, top + 0.02, 0.29)
        lantern(x, 1.75)
    slab(-0.9, 0.9, top, top + 0.1, 0.12)
    slab(-1.34, 1.34, top + 0.02, top + 0.3, 0.27)
    slab(-0.78, 0.78, top + 0.09, top + 0.23, 0.29, "trim_shade")
    slab(-1.39, 1.39, top + 0.3, top + 0.37, 0.38)
    slab(-1.44, 1.44, top + 0.37, top + 0.46, 0.48)
    # Le soleil levant : des rayons qui s'ouvrent depuis le milieu.
    base = top + 0.46
    slab(-0.92, 0.92, base, base + 0.06, 0.24)
    rays, reach = 9, 0.52
    for i in range(rays):
        a0, a1 = math.pi * i / rays, math.pi * (i + 1) / rays
        stretch = 1.55
        long = reach if i % 2 == 0 else reach * 0.86
        points = [(0.16 * stretch * math.cos(a0), base + 0.05 + 0.14 * math.sin(a0)), (stretch * long * math.cos(a0), base + 0.05 + long * math.sin(a0)),
                  (stretch * long * math.cos(a1), base + 0.05 + long * math.sin(a1)), (0.16 * stretch * math.cos(a1), base + 0.05 + 0.14 * math.sin(a1))]
        extrude(points, BACK, 0.18 if i % 2 == 0 else 0.13, "z", "trim" if i % 2 == 0 else "trim_shade", 0.008)
    half = [(0.26 * math.cos(math.pi * i / 10), base + 0.05 + 0.17 * math.sin(math.pi * i / 10)) for i in range(11)]
    extrude(half, BACK, 0.22, "z", "trim", 0.015)


def plinth():
    molding(PLINTH, straight(0.39375), "trim")


def band():
    molding(BAND, straight(0.39375), "trim")


def cornice():
    molding(CORNICE, straight(1.62), "trim")
    dentils(12, 0.27, -1.485)


def quoins(x0, x1):
    """Les hauteurs des pierres d'un étage à l'autre, avec un joint creux entre deux."""
    for low, high in ((0.27, 4.34), (4.96, 8.49)):
        count = 8 if high < 5 else 7
        tall = (high - low) / count
        for i in range(count):
            yield i, low + i * tall + 0.015, low + (i + 1) * tall - 0.015


def corner():
    for profile in (PLINTH, BAND, CORNICE):
        molding(profile, around_corner(), "trim")
    for i, y0, y1 in quoins(0, 0):
        long_side = i % 2 == 0
        a, b = (0.72, 0.46) if long_side else (0.46, 0.68)
        depth = 0.085
        box(((depth - a) / 2, (y0 + y1) / 2, (depth - b) / 2), (a + depth, y1 - y0, b + depth), "quoin", 0.028, segments=1)
    dentils(3, 0.27, -0.72)
    box((0.15, 8.885, 0.15), (0.16, 0.17, 0.16), "trim")
    dentils(3, 0.27, -0.6, along_x=False)


def pilaster():
    for i, y0, y1 in quoins(0, 0):
        half = 0.44 if i % 2 == 0 else 0.36
        box((0, (y0 + y1) / 2, 0.02), (half * 2, y1 - y0, 0.18), "quoin", 0.028, segments=1)


PIECES = {"window": window, "doorway": doorway, "entrance": entrance, "plinth": plinth, "band": band,
          "cornice": cornice, "corner": corner, "pilaster": pilaster}


def main():
    kit.reset_scene()
    done = []
    for name, build in PIECES.items():
        kit.PARTS.clear()
        build()
        obj = kit.finish(name)
        done.append(obj)
        print("Morceau %s : %d triangles" % (name, sum(len(p.vertices) - 2 for p in obj.data.polygons)))
    bpy.ops.object.select_all(action="DESELECT")
    for obj in done:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = done[0]
    bpy.ops.export_scene.gltf(filepath=OUTPUT, export_format="GLB", use_selection=True, export_yup=True,
                              export_apply=True, export_animations=False, export_materials="EXPORT")


if __name__ == "__main__":
    main()
