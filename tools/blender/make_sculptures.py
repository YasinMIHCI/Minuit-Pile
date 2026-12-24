"""Sculpte les deux bustes de marbre et le bronze Art déco du lot 2, d'après leurs images (étape 8.7).

Les formes sont modelées dans de la « pâte » (clay.py), avec beaucoup de détails, puis réduites à
un budget de jeu ; les détails perdus sont peints dans la texture (decor_kit.bake). Écrit
sources/models/<id>/<id>.glb, comme make_decor_lot2.py. Unité de sculpture : le centimètre.

Lancement (Git Bash) :
  "/c/Program Files/Blender Foundation/Blender 5.0/blender.exe" -b --factory-startup \\
    --python tools/blender/make_sculptures.py -- [--only bust_lady] [--preview <dossier>] [--fast] [--draft]
--draft : seulement une image de la sculpture détaillée, sans texture.
"""

import math
import os
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import decor_kit as deco  # noqa: E402
import make_props as kit  # noqa: E402
from make_decor_raw import slab  # noqa: E402
from clay import Clay, smooth_max  # noqa: E402
from decor_kit import linear, marble, metal, spline  # noqa: E402

PI = math.pi



def relief(n, color, dark, light, small, large, depth=1.0):
    """Peint le relief d'une sculpture : l'ombre des creux (petits et grands), les crêtes plus claires
    et une douce lumière venue d'en haut et de devant. Le jeu n'éclaire qu'en trois tons : sans cela
    les traits du visage et les plis ne se verraient pas."""
    def shadow(reach, stops):
        ao = n.node("ShaderNodeAmbientOcclusion", {"Distance": reach}, samples=3).outputs["AO"]
        return n.ramp(ao, stops)
    fine = shadow(small, [(0.15, 1.0), (0.55, 0.55), (0.92, 0.0)])
    broad = shadow(large, [(0.1, 0.95), (0.5, 0.42), (0.95, 0.0)])
    point = n.node("ShaderNodeNewGeometry").outputs["Pointiness"]
    crease = n.ramp(point, [(0.40, 0.75), (0.47, 0.22), (0.5, 0.0)])
    crest = n.ramp(point, [(0.505, 0.0), (0.55, 0.6), (0.62, 1.0)])
    normal = n.node("ShaderNodeNewGeometry").outputs["Normal"]
    facing = n.node("ShaderNodeVectorMath", {0: normal, 1: (0.36, -0.55, 0.75)}, operation="DOT_PRODUCT").outputs[1]
    side = n.ramp(n.math("MULTIPLY_ADD", facing, 0.5, 0.5), [(0.1, 0.6), (0.45, 0.3), (0.8, 0.0)])
    dim = n.math("MAXIMUM", n.math("MAXIMUM", fine, broad), n.math("MAXIMUM", crease, side))
    dim = n.math("MINIMUM", n.math("MULTIPLY", dim, depth), 1.0)
    color = n.mix(dim, color, n.mix(1.0, color, linear(dark), "MULTIPLY"))
    return n.mix(n.math("MULTIPLY", crest, 0.55), color, linear(light))


def carrara_color(n):
    """Marbre blanc cassé, à peine nuagé, avec quelques veines pâles."""
    cloud = n.ramp(n.noise(5.0, 5.0, None, 0.5), [(0.3, linear("#dfd6c6")), (0.65, linear("#eee8dc"))])
    vein = n.math("ABSOLUTE", n.math("SUBTRACT", n.noise(3.2, 6.0, None, 0.8, 0.62), 0.5))
    cloud = n.mix(n.ramp(vein, [(0.0, 0.26), (0.008, 0.1), (0.02, 0.0)]), cloud, linear("#a79c8b"))
    return relief(n, cloud, "#85745f", "#fbf6ea", 0.012, 0.07)


deco.define("carrara", "satin", carrara_color, cavity=0.0, edges=0.0)
marble("nero", "#1d1d20", "#141416", "#6d6d70", scale=1.2, finish="gloss", bold=0.13, edges=0.3)
metal("bronze_line", "#a98546", contrast=0.5)


def sheen(n, color):
    """Le reflet d'une pièce sur du métal poli : sombre dessous, une bande claire de trois quarts."""
    axes = n.node("ShaderNodeSeparateXYZ", {0: n.node("ShaderNodeNewGeometry").outputs["Normal"]})
    height = n.math("MULTIPLY_ADD", axes.outputs[2], 0.5, 0.5)
    tone = n.ramp(height, [(0.0, 0.32), (0.3, 0.42), (0.46, 0.7), (0.58, 1.0), (0.66, 1.5), (0.74, 1.05), (0.88, 0.85), (1.0, 1.35)])
    around = n.math("ARCTAN2", axes.outputs[0], axes.outputs[1])
    bands = n.math("MULTIPLY_ADD", n.math("SINE", n.math("MULTIPLY_ADD", around, 3.0, 0.6)), 0.24, 1.0)
    color = n.mix(1.0, color, tone, "MULTIPLY")
    return n.mix(1.0, color, n.node("ShaderNodeCombineColor", {0: bands, 1: bands, 2: bands}).outputs[0], "MULTIPLY")


def bronze_color(n):
    """Bronze patiné : brun doré, vert-de-gris sur les étoffes (attribut « patina »)."""
    brown = n.ramp(n.noise(12.0, 4.0), [(0.3, linear("#71512e")), (0.7, linear("#8b673a"))])
    patina = n.node("ShaderNodeAttribute", attribute_name="patina").outputs["Fac"]
    return relief(n, sheen(n, n.mix(patina, brown, verdigris(n))), "#4a3a2c", "#d9ae6c", 0.03, 0.12, 1.0)


def verdigris(n):
    return n.ramp(n.noise(9.0, 4.0), [(0.4, linear("#4f5741")), (0.62, linear("#7a6640"))])


def cloth_color(n):
    """Les étoffes du bronze, plus vertes que la peau."""
    return relief(n, sheen(n, verdigris(n)), "#3c3a30", "#c39f63", 0.04, 0.14, 1.0)


deco.define("bronze", "satin", bronze_color, cavity=0.0, edges=0.0)
deco.define("bronze_cloth", "satin", cloth_color, cavity=0.0, edges=0.45)


# --- Tête ----------------------------------------------------------------------------------------------

def head(c, man, detail=1.0):
    """Un visage et un crâne. Repère : le milieu de la tête, x à droite, y en haut, le visage vers +z ;
    le menton à -11, le sommet du crâne à 12. detail < 1 : une petite tête, sans les traits fins."""
    m = 1.0 if man else 0.0

    def mix(a, b):
        return a * m + b * (1 - m)

    # Le crâne, le front, le bas du visage.
    c.ball((0, 3.4, -1.2), (mix(7.5, 7.1), 8.5, 9.4), 0.1)
    c.ball((0, 4.6, 2.6), (mix(6.7, 6.3), 5.8, 6.3), 2.0)
    c.ball((0, -2.4, 2.6), (mix(6.1, 5.6), 7.6, 6.7), 2.5)
    for s in (-1, 1):
        c.limb((s * mix(5.5, 4.9), -5.2, 0.5), (s * mix(2.0, 1.2), mix(-9.3, -9.2), 6.6), mix(1.9, 1.5), mix(1.9, 1.6), 2.2)
        c.limb((s * mix(5.8, 5.2), -1.0, -0.5), (s * mix(5.5, 4.9), -5.2, 0.5), 1.6, 1.6, 2.0)
        # Pommettes et tempes.
        c.ball((s * mix(4.7, 4.4), -1.3, 5.6), (2.0, 1.5, 2.0), 2.0)
        c.ball((s * mix(3.3, 3.2), -4.6, 6.2), (2.0, 2.6, 1.9), 2.2)
        c.ball((s * 7.7, 3.2, 4.6), (1.4, 2.6, 2.4), 1.8, mode="cut")
    c.ball((0, mix(-9.6, -9.2), mix(8.3, 8.0)), (mix(2.2, 1.5), 1.5, 1.5), 1.6)
    # Les orbites, l'arcade.
    for s in (-1, 1):
        c.ball((s * 3.25, 1.0, 9.9), (2.3, 1.55, 2.0), 1.3, mode="cut")
        c.ball((s * 1.75, 0.9, 9.7), (0.7, 1.1, 1.3), 0.8, mode="cut")
        if man:
            c.cord(spline([(s * 0.9, 2.2, 9.1), (s * 2.4, 2.65, 9.15), (s * 4.0, 2.9, 8.2), (s * 5.4, 2.1, 6.5)], 3), [0.6, 0.75, 0.6, 0.35], 0.8)
        else:
            c.cord(spline([(s * 1.2, 2.45, 8.8), (s * 2.6, 3.0, 8.6), (s * 4.2, 2.9, 7.5), (s * 5.3, 2.1, 6.2)], 3), [0.4, 0.5, 0.45, 0.3], 0.9)
        eye = (s * 3.2, 0.75, mix(7.0, 6.95))
        c.ball(eye, mix(1.3, 1.24), 0.12)
        if detail >= 0.6:
            # L'iris, à peine creusé, comme sur les bustes d'autrefois.
            look = np.array(eye) + np.array((0, -0.02, mix(1.3, 1.24)))
            c.limb(look + (0, 0, mix(-0.02, 0.1)), look + (0, 0, 0.3), 0.5, 0.5, 0.06, mode="cut")
        inner, outer = (s * 1.75, 0.35, 7.95), (s * 4.75, 0.6, 7.35)
        c.cord(spline([inner, (s * 2.4, mix(1.2, 1.15), 8.42), (s * 3.3, mix(1.42, 1.4), 8.42), (s * 4.2, mix(1.05, 1.1), 7.95), outer], 4), [0.18, mix(0.4, 0.3), mix(0.46, 0.35), mix(0.4, 0.3), 0.2], 0.35)
        c.cord(spline([inner, (s * 2.5, -0.05, 8.2), (s * 3.3, -0.2, 8.2), (s * 4.1, 0.05, 7.85), outer], 4), [mix(0.16, 0.12), mix(0.26, 0.17), mix(0.32, 0.2), mix(0.26, 0.17), 0.12], 0.6)
        if man:
            # Les poches sous les yeux et les rides du front.
            c.cord(spline([(s * 1.9, -0.7, 8.45), (s * 3.0, -1.5, 8.75), (s * 4.3, -1.15, 8.0)], 5), [0.1, 0.18, 0.08], 0.5, mode="cut")
            c.cord(spline([(s * 0.42, 1.6, 9.35), (s * 0.62, 2.6, 9.65), (s * 0.5, 3.7, 9.2)], 3), [0.1, 0.2, 0.08], 0.3, mode="cut")
            c.cord(spline([(s * 0.3, 4.8, 9.1), (s * 2.6, 5.05, 8.75), (s * 4.6, 4.7, 7.4)], 4), 0.09, 0.4, mode="cut")
            c.cord(spline([(s * 0.3, 6.1, 8.95), (s * 2.4, 6.3, 8.55), (s * 4.0, 6.0, 7.5)], 4), 0.08, 0.4, mode="cut")
    # Le nez.
    tip = (0, mix(-2.7, -2.35), mix(11.1, 10.75))
    c.cord(spline([(0, 2.0, 8.75), (0, 0.4, mix(9.5, 9.2)), (0, -1.2, mix(10.5, 10.05)), tip], 4), [mix(0.75, 0.6), mix(0.72, 0.52), mix(0.85, 0.6), mix(1.02, 0.74)], 0.9)
    for s in (-1, 1):
        c.ball((s * mix(1.3, 1.0), mix(-3.15, -2.8), mix(9.95, 9.75)), (mix(0.75, 0.6), mix(0.66, 0.55), 0.95), mix(0.8, 0.8))
        if detail >= 0.6:
            c.ball((s * mix(0.62, 0.48), mix(-3.75, -3.3), mix(10.5, 10.2)), (mix(0.32, 0.24), mix(0.28, 0.2), mix(0.55, 0.42)), 0.2, mode="cut")
    # La bouche.
    c.ball((0, -5.6, 7.1), (3.0, 2.5, 2.55), 1.6)
    wide = mix(2.65, 2.35)
    for s in (-1, 1):
        if man:
            c.cord(spline([(0, -5.55, 9.85), (s * 0.7, -5.4, 9.85), (s * 1.7, -5.75, 9.2), (s * wide, -6.15, 8.3)], 4), [0.3, 0.32, 0.26, 0.12], 0.3)
            c.cord(spline([(0, -6.65, 9.7), (s * 1.1, -6.6, 9.4), (s * wide, -6.25, 8.2)], 4), [0.42, 0.36, 0.12], 0.35)
        else:
            c.cord(spline([(0, -5.35, 9.9), (s * 0.55, -5.2, 9.85), (s * 1.4, -5.55, 9.35), (s * wide, -5.85, 8.35)], 4), [0.26, 0.32, 0.25, 0.1], 0.35)
            c.cord(spline([(0, -6.55, 9.7), (s * 1.0, -6.42, 9.45), (s * wide, -5.95, 8.3)], 4), [0.4, 0.34, 0.1], 0.4)
        y = mix(-6.05, -5.85)
        c.cord(spline([(0, y, 10.25), (s * 1.0, y + 0.08, 9.95), (s * wide, y - (0.12 if man else -0.08), 8.75), (s * (wide + 0.35), y - (0.35 if man else -0.15), 8.2)], 4), [0.13, 0.13, 0.12, 0.1], 0.16, mode="cut")
        # Du nez au coin des lèvres.
        if man:
            c.cord(spline([(s * 1.9, -2.7, 9.35), (s * 2.9, -4.3, 9.0), (s * 3.55, -6.3, 8.05)], 4), [0.1, 0.22, 0.06], 0.8, mode="cut")
            c.cord(spline([(s * 3.2, -6.6, 8.15), (s * 3.3, -8.0, 7.9)], 4), [0.12, 0.05], 0.6, mode="cut")
    c.limb((0, -4.0, 10.1), (0, -4.9, 10.15), 0.16, 0.24, 0.35, mode="cut")
    c.ball((0, mix(-7.75, -7.6), 9.75), (1.5, 0.42, 0.55), 0.7, mode="cut")
    if man:
        c.ball((0, -9.9, 10.05), (0.22, 0.6, 0.3), 0.6, mode="cut")


def ear(c, s):
    """Une oreille, du côté s."""
    with c.at((s * 7.0, -0.7, -0.9), (0, s * 22, s * -6)):
        c.ball((0, 0, 0), (0.75, 3.0, 1.75), 0.6)
        c.ball((s * 0.75, 0.25, 0.1), (0.55, 2.0, 1.0), 0.35, mode="cut")
        rim = [(s * 0.55, -0.9, 1.35), (s * 0.7, 0.7, 1.5), (s * 0.75, 2.3, 1.0), (s * 0.75, 2.95, -0.2), (s * 0.75, 2.2, -1.45), (s * 0.7, 0.3, -1.65), (s * 0.55, -1.5, -0.95), (s * 0.35, -2.7, 0.2)]
        c.cord(spline(rim, 4), [0.22, 0.34, 0.4, 0.4, 0.36, 0.32, 0.4, 0.5], 0.2)
        c.cord(spline([(s * 0.6, 1.7, 0.3), (s * 0.75, 0.6, -0.75), (s * 0.65, -0.9, -0.2)], 4), [0.18, 0.3, 0.25], 0.25)
        c.ball((s * 0.4, -0.3, 1.25), (0.4, 0.5, 0.35), 0.25)


class Scalp:
    """Des points sur un crâne étiré : az = 0 devant, 90 sur le côté (signe : gauche ou droite), el = hauteur."""

    def __init__(self, center, radii):
        self.center, self.radii = np.array(center, float), np.array(radii, float)

    def at(self, az, el, lift=0.0):
        a, e = math.radians(az), math.radians(el)
        n = np.array((math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)))
        return self.center + n * self.radii + n * lift

    def lock(self, keys, wave=0.0, turns=2.0, phase=0.0, steps=5):
        """Une mèche qui passe par [(az, el, lift), ...], ondulée."""
        path = spline([(az / 40, el / 40, lift) for az, el, lift in keys], steps)
        n = len(path) - 1
        out = []
        for i, (az, el, lift) in enumerate(path):
            before, after = path[max(i - 1, 0)], path[min(i + 1, n)]
            dx, dy = after[0] - before[0], after[1] - before[1]
            length = math.hypot(dx, dy) or 1.0
            swing = wave * math.sin(2 * PI * turns * i / n + phase) * min(1.0, 3.0 * i / n)
            out.append(self.at((az - dy / length * swing * 0.15) * 40, (el + dx / length * swing * 0.15) * 40, lift + 0.25 * swing))
        return out


# --- Buste d'ancêtre ---------------------------------------------------------------------------------------

def smoothstep(v, a, b):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def polygon(x, y, points):
    """Distance signée à un polygone plan (négative dedans)."""
    best = np.full(np.broadcast(x, y).shape, 1e9, dtype=np.float32)
    inside = np.zeros(best.shape, dtype=bool)
    n = len(points)
    for i in range(n):
        (ax, ay), (bx, by) = points[i], points[(i + 1) % n]
        dx, dy = bx - ax, by - ay
        t = np.clip(((x - ax) * dx + (y - ay) * dy) / max(dx * dx + dy * dy, 1e-9), 0, 1)
        best = np.minimum(best, np.hypot(x - ax - t * dx, y - ay - t * dy))
        if ay != by:
            inside ^= ((ay > y) != (by > y)) & (x < (bx - ax) * (y - ay) / (by - ay) + ax)
    return np.where(inside, -best, best)


def segment(x, y, a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    t = np.clip(((x - a[0]) * dx + (y - a[1]) * dy) / (dx * dx + dy * dy), 0, 1)
    return np.hypot(x - a[0] - t * dx, y - a[1] - t * dy)


def on_surface(c, points, lift):
    """Pose des points (x, y) sur la face avant de ce qui est déjà sculpté."""
    out = []
    _, origin, _ = c.frames[-1]
    for x, y in points:
        i, j = int(round((x + origin[0] - c.low[0]) / c.step)), int(round((y + origin[1] - c.low[1]) / c.step))
        column = c.field[min(max(i, 0), c.shape[0] - 1), min(max(j, 0), c.shape[1] - 1)]
        solid = np.nonzero(column < 0)[0]
        z = c.low[2] + solid[-1] * c.step if len(solid) else 0.0
        out.append((x, y, z - origin[2] + lift))
    return out


def cut_bust(c, bottom, half, slope):
    """La coupe d'un buste : plate en bas, en biais sous chaque épaule, le dos évidé."""
    def distance(x, y, z):
        side = (np.abs(x) - half) * slope - (y - bottom) * (1 - slope)
        side = side / math.hypot(slope, 1 - slope)
        return smooth_max(side, bottom - y, 2.0)
    c.apply((-30, -45, -20), (30, 12, 20), lambda x, y, z: np.where(y > -11.5, -5.0, distance(x, y, z)).astype(np.float32), 0.35, "keep")


def bust_ancestor():
    c = Clay((-25, -38, -15), (25, 18, 15), 0.17)
    # Le torse en redingote, plus large que la vie comme sur les bustes officiels.
    with c.at((0, -4.0, -0.8)):
        c.ball((0, -25, -0.5), (18, 12, 10.2), 0.1)
        c.ball((0, -28, 1.2), (13.5, 12, 9.6), 3.0)
        for s in (-1, 1):
            c.limb((s * 4, -13.2, -3.2), (s * 16, -18.6, -2.4), 4.6, 5.8, 3.0)
            c.ball((s * 17.5, -23, -1.8), (6.0, 8.5, 6.2), 3.0)
        c.limb((0, -8, -1.6), (0, -16, -2.6), 5.6, 6.6, 1.5)

        # Les étoffes : chaque couche soulève la surface de quelques millimètres.
        def layers(x, y, z):
            front = smoothstep(z, 0.5, 3.0)
            total = np.zeros_like(x)
            # Le gilet, ouvert en V sur la cravate.
            vest = polygon(x, y, [(-6.4, -17), (-0.2, -27.6), (0.9, -29.0), (6.4, -17), (9, -17), (9, -40), (-9, -40), (-9, -17)])
            total += 0.45 * smoothstep(-vest, -0.26, 0.26)
            total -= 0.28 * np.exp(-(segment(x, y, (0.9, -29.0), (0.5, -40)) / 0.16) ** 2)
            for s in (-1, 1):
                total -= 0.16 * np.exp(-(segment(x, y, (s * 7.2, -17), (0.8 if s > 0 else -1.0, -29.4)) / 0.14) ** 2)
            # La redingote : ouverte, puis ses revers et son col, posés dessus.
            coat = polygon(x, y, [(4.9, -10), (6.0, -18), (3.6, -31), (3.2, -40), (40, -40), (40, -5), (4.9, -5)])
            coat = np.minimum(coat, polygon(x, y, [(-4.9, -10), (-6.0, -18), (-3.6, -31), (-3.2, -40), (-40, -40), (-40, -5), (-4.9, -5)]))
            total += 1.0 * smoothstep(-coat, -0.26, 0.26)
            for s in (-1, 1):
                u = x * s
                lapel = polygon(u, y, [(5.9, -18.2), (12.6, -20.4), (13.4, -21.9), (6.6, -31.2), (3.7, -34), (3.6, -30)])
                total += 0.62 * smoothstep(-lapel, -0.26, 0.26)
                total -= 0.16 * np.exp(-((np.abs(lapel) - 0.55) / 0.16) ** 2) * (lapel < 0)
                collar = polygon(u, y, [(4.6, -8), (5.9, -17.6), (11.7, -19.5), (12.6, -17.2), (10.6, -13.6), (8.2, -8)])
                total += 0.6 * smoothstep(-collar, -0.26, 0.26)
                total -= 0.16 * np.exp(-((np.abs(collar) - 0.5) / 0.16) ** 2) * (collar < 0)
                # La boutonnière.
                slot = segment(u, y, (9.6, -22.4), (11.2, -21.9))
                total -= 0.22 * np.exp(-(slot / 0.13) ** 2)
                # Les plis de la manche.
                for k in range(3):
                    fold = segment(u, y, (15.6, -20.5 - 3.0 * k), (22.0, -25.0 - 2.2 * k))
                    total += 0.28 * np.exp(-(fold / 1.0) ** 2) * smoothstep(u, 14.5, 17.5)
            return total * front
        c.push((-25, -34, -1), (25, -9, 15), layers)
        c.ball((0.95, -31.3, 11.6), (0.72, 0.72, 0.4), 0.15)
        cut_bust(c, -33.0, 9.0, 0.47)

    # Le cou, le faux col à pointes et la cravate enroulée.
    c.limb((0, -7, -1.3), (0, -17, -2.0), 5.3, 5.8, 0.8)
    for k, (y, r) in enumerate(((-18.6, 7.3), (-17.0, 7.0), (-15.4, 6.6), (-13.9, 6.25), (-12.6, 5.95))):
        ring = [(math.sin(a) * r * 1.02, y - 0.9 * math.cos(a) + 0.35 * math.sin(3 * a + 1.7 * k), -1.5 + math.cos(a) * r * 1.03) for a in np.linspace(-PI, PI, 25)]
        c.cord(ring, 0.95, 0.35)

    def stand_collar(x, y, z):
        turn = np.abs(np.degrees(np.arctan2(x, z + 1.6)))     # 0 devant, 180 derrière
        top = np.interp(turn.ravel(), [0, 12, 24, 60, 110, 180], [-14.5, -12.2, -9.2, -9.0, -9.6, -10.2]).reshape(x.shape)
        near = smoothstep(8.6 - np.hypot(x, z + 1.6), 0.0, 1.0) * smoothstep(y, -15.6, -13.2)
        return 0.62 * smoothstep(top - y, -0.2, 0.2) * smoothstep(turn, 9, 12) * near
    c.push((-10, -16, -12), (10, -8, 10), stand_collar)
    knot = np.array(on_surface(c, [(0.0, -20.4)], 0.55)[0])
    c.ball(knot, (2.1, 1.75, 1.6), 0.3)
    for s in (-1, 0, 1):
        c.cord(spline([knot + (s * 0.9, 1.35, 0.7), knot + (s * 1.25, 0.0, 1.45), knot + (s * 0.7, -1.3, 0.8)], 4), 0.24, 0.25)
    tail = on_surface(c, [(0, -22.0), (0.1, -24.5), (0.0, -27.5), (0.2, -31.0)], 0.35)
    c.cord(spline(tail, 4), [1.1, 2.7, 2.5, 0.7], 0.35, flat=0.42, flat_axis=(0, 0.25, 1))
    for s, x in ((-1, 1.4), (0, 0.1), (1, 1.2)):
        c.cord(spline([np.array(tail[0]) + (s * 0.35, 0.2, 0.55), np.array(tail[1]) + (s * x, 0, 1.05), np.array(tail[2]) + (s * x * 0.7, 0, 0.95)], 4), [0.15, 0.42, 0.12], 0.4)

    # La tête, à peine tournée.
    with c.at((0, 1.0, 0.4), (1, -6, 0)):
        head(c, True)
        for s in (-1, 1):
            ear(c, s)
        hair_ancestor(c)
    return c, "carrara", socle(-37.0, -50.0, 10.8, 7.6)


def hair_ancestor(c):
    """Des cheveux ondulés rejetés en arrière, une raie à gauche, des favoris bouclés."""
    rng = np.random.default_rng(12)
    scalp = Scalp((0, 3.6, -1.6), (7.9, 8.9, 9.6))
    c.ball((0, 4.9, -2.9), (7.9, 8.5, 9.0), 0.6)
    c.ball((0, 0.5, -5.2), (7.0, 7.6, 6.0), 1.0)
    c.ball((-1.5, 9.2, 2.2), (6.2, 3.4, 5.6), 1.0)
    c.ball((5.0, 8.0, 1.5), (3.0, 4.0, 5.0), 1.0)
    # De la raie (az ~ 28, à la gauche du personnage) vers l'autre côté : de grandes vagues.
    for row in range(10):
        front = 1.0 - row / 10
        for k in range(2):
            shift = 5.0 * k + rng.uniform(-1.0, 1.0)
            up = 0.55 * (k % 2)
            keys = [(27 - 2 * k, 37 + row * 6.8 + shift * 0.4, 0.4),
                    (3 - row * 1.5 + shift, 43 + row * 6 + shift * 0.5, 1.0 + 0.9 * front + up),
                    (-31 - row * 7 + shift, 37 + row * 4.2 - shift * 0.4, 1.2 + 0.7 * front + up),
                    (-60 - row * 9.5 + shift, 23 + row * 1.8 - shift, 0.9 + up),
                    (-76 - row * 9 + shift, 9 - shift * 0.8, 1.0 + up)]
            c.cord(scalp.lock(keys, 1.1, 1.6, 0.6 * row + k), [0.3, 0.85, 0.95, 0.8, 0.25], 0.1)
    # De la raie vers la gauche : plus court, gonflé au-dessus de l'oreille.
    for row in range(10):
        for k in range(2):
            shift = 5.0 * k + rng.uniform(-1.0, 1.0)
            up = 0.5 * (k % 2)
            keys = [(30 + row * 3, 38 + row * 5.8 + shift * 0.3, 0.4), (47 + row * 6 + shift, 32 + row * 4.0 + shift * 0.4, 1.1 + up),
                    (62 + row * 9 + shift, 19 + row * 2.0 - shift * 0.6, 1.2 + up), (74 + row * 10 + shift, 9 - shift * 0.7, 1.3 + up)]
            c.cord(scalp.lock(keys, 1.1, 1.4, k * 2 + 0.7 * row), [0.3, 0.82, 0.88, 0.25], 0.1)
    # Au-dessus des oreilles et sur la nuque : des boucles vers l'arrière.
    for s in (-1, 1):
        c.cord(spline([(s * 6.5, 2.4, 1.7), (s * 6.3, -2.4, 2.1), (s * 5.4, -6.2, 3.2), (s * 4.6, -8.2, 4.2)], 4), [0.7, 1.3, 1.5, 0.7], 0.6)
        for layer in range(3):
            for k in range(9):
                az = 98 + k * 10.5 + 5 * (layer % 2)
                el = 14 - layer * 11 + rng.uniform(-2, 2)
                if az > 186 or (az < 112 and layer > 1):
                    continue
                keys = [(s * (az - 6), el + 9, 0.2), (s * az, el, 0.95), (s * (az + 5), el - 9, 0.9), (s * (az + 13), el - 14, 1.35)]
                c.cord(scalp.lock(keys, 0.9, 0.9, k * 1.7 + layer), [0.4, 0.85, 0.75, 0.2], 0.12)
        for k in range(5):
            az = 58 + k * 9
            keys = [(s * (az - 6), 27, 0.9), (s * az, 17, 1.6), (s * (az + 7), 9, 1.35), (s * (az + 14), 6, 1.9)]
            c.cord(scalp.lock(keys, 0.9, 1.0, k * 1.7), [0.4, 0.85, 0.7, 0.2], 0.12)
        # Les favoris : de l'oreille à la mâchoire, des boucles en désordre.
        for k in range(64):
            t = (k + rng.uniform(0, 1)) / 64
            y = 3.0 - 9.9 * t
            x = np.interp(t, [0, 0.5, 1], [7.0, 6.55, 5.0])
            z = np.interp(t, [0, 0.4, 1], [1.7, 2.1, 3.6]) + rng.uniform(-1, 1) * np.interp(t, [0, 0.35, 1], [0.8, 1.6, 1.8])
            x -= 0.16 * max(z - 2.2, 0) - 0.25
            bend = rng.choice((-1, 1))
            size = rng.uniform(0.8, 1.15)
            curl = [(s * (x - 0.1), y + 0.9 * size, z), (s * (x + 0.55), y + 0.35 * size, z + 0.45 * bend), (s * (x + 0.65), y - 0.4 * size, z + 0.25 * bend), (s * (x + 0.4), y - 1.0 * size, z - 0.45 * bend)]
            c.cord(spline(curl, 3), [0.25, 0.5, 0.44, 0.12], 0.12)


def socle(top, bottom, half, neck):
    """Le socle carré à gorge, en vraies arêtes (posé sous la sculpture). Rend une fonction qui le bâtit."""
    def build(material):
        def sq(w, y):
            return [(-w, -w), (w, -w), (w, w), (-w, w)], y
        h = top - bottom
        cm = 0.01

        def block(y0, y1, w, bevel):
            kit.box((0, (y0 + y1) / 2 * cm, 0), (2 * w * cm, (y1 - y0) * cm, 2 * w * cm), material, bevel=bevel * cm, segments=2)
        block(bottom, bottom + h * 0.2, half, 0.3)
        block(bottom + h * 0.2, bottom + h * 0.31, half * 0.95, 0.65)
        block(bottom + h * 0.3, bottom + h * 0.36, half * 0.87, 0.1)
        profile = []
        for k in range(9):
            t = k / 8
            w = neck * (0.8 + 0.34 * abs(1 - t * 1.6) ** 2.2 if t < 0.625 else 0.8 + 0.2 * ((t - 0.625) / 0.375) ** 2)
            profile.append(sq(w * cm, (bottom + h * (0.35 + 0.5 * t)) * cm))
        kit.loft(profile, material)
        block(bottom + h * 0.85, bottom + h * 0.93, neck * 1.09, 0.3)
        block(bottom + h * 0.92, top + 0.9, neck * 0.98, 0.1)
    return build


# --- Buste de dame --------------------------------------------------------------------------------------------

def bust_lady():
    c = Clay((-25, -38, -17), (25, 18, 16), 0.17)
    # Le buste nu, les épaules tombantes, drapé d'une étoffe.
    with c.at((0, -4.0, 0)):
        c.ball((0, -24.5, -1.0), (14.5, 12, 8.6), 0.1)
        for s in (-1, 1):
            c.limb((s * 3.0, -13.4, -2.8), (s * 13.6, -18.0, -2.0), 3.0, 4.6, 3.5)
            c.ball((s * 15.2, -20.0, -1.6), (4.9, 5.4, 4.9), 2.5)
            c.limb((s * 16.0, -20, -1.4), (s * 18.0, -31, -0.6), 4.6, 4.4, 2.0)
            c.ball((s * 6.4, -26.6, 5.2), (5.6, 5.4, 4.9), 2.4)
            # Les clavicules et le creux du cou.
            c.cord(spline([(s * 1.4, -15.6, 4.1), (s * 5.0, -15.2, 4.4), (s * 9.0, -14.9, 2.2), (s * 12.5, -14.9, 0.0)], 4), [0.5, 0.45, 0.45, 0.3], 1.0)
            c.ball((s * 5.5, -13.4, 3.4), (3.0, 0.9, 1.4), 1.4, mode="cut")
        c.ball((0, -15.4, 5.4), (0.75, 0.7, 0.8), 0.8, mode="cut")
        c.limb((0, 0, -1.6), (0, -15, -2.2), 4.4, 5.0, 1.0)
        c.limb((0, -14, -2.2), (0, -17, -2.2), 5.0, 7.5, 3.0)

        # L'étoffe : une bande drapée d'une épaule à l'autre, croisée devant, et des plis dessous.
        def drape(x, y, z):
            s = np.where(x < 0, -1.0, 1.0)
            u = np.abs(x)
            # Le bord haut : du bras au creux de la poitrine.
            edge = np.interp(u.ravel(), [0, 3, 7, 11, 15, 19, 23], [-27.2, -25.4, -22.9, -20.8, -19.5, -18.8, -18.6]).reshape(u.shape)
            below = smoothstep(edge - y, -0.25, 0.35)
            # Les plis partent des épaules et se resserrent au milieu.
            spread = (edge - y) * (0.62 + 0.03 * u) + 0.5 * np.sin(u * 0.45 + s * 0.8)
            fade = np.exp(-np.maximum(edge - y - 3.0, 0) / 6.0)
            folds = (np.abs(np.sin(spread * 1.35 + 0.35 * s)) ** 0.7 - 0.45) * 0.62 * fade
            sag = 0.4 * np.sin(x * 0.55 + (y + 27) * 0.75) * smoothstep(edge - y, 3.5, 8.0)
            return below * (0.55 + folds + sag)
        c.push((-24, -34, -15), (24, -17, 16), drape)

        # Le bourrelet torsadé qui croise la poitrine.
        left = [(-19.5, -18.6), (-16.5, -19.4), (-12, -21.0), (-7.5, -23.6), (-3.5, -26.2), (1.0, -28.4), (4.5, -30.5)]
        right = [(19.5, -18.8), (16.5, -19.4), (12, -20.8), (8, -22.8), (4, -25.0), (0.5, -26.6), (-3.5, -28.8), (-6.5, -31.0)]
        for path, order in ((left, 0), (right, 1)):
            fine = spline(path, 5)
            for k, (offset, radius) in enumerate(((0.0, 0.95), (-1.05, 0.7), (0.85, 0.55))):
                row = [(x, y + offset * (0.7 + 0.5 * math.sin(i * 0.28 + k * 2))) for i, (x, y) in enumerate(fine)]
                c.cord(on_surface(c, row, 0.05 + 0.35 * order), [radius * 0.9, radius, radius, radius * 0.9, radius * 0.45], 0.3)
        cut_bust(c, -33.0, 8.0, 0.42)

    # La tête, tournée vers sa droite et un peu penchée.
    for s in (-1, 1):
        c.cord(spline([(s * 5.2, -4.5, -2.6), (s * 3.7, -11.5, 0.6), (s * 1.3, -18.6, 3.4)], 4), [1.2, 1.0, 0.6], 1.8)
    with c.at((0, 0, 0), (3, -20, 0)):
        head(c, False)
        for s in (-1, 1):
            ear(c, s)
        hair_lady(c)
    return c, "carrara", socle(-37.0, -50.0, 9.6, 6.9)


def hair_lady(c):
    """Raie au milieu, bandeaux ondulés vers l'arrière, chignon haut et quelques boucles."""
    rng = np.random.default_rng(5)
    scalp = Scalp((0, 3.7, -1.4), (7.5, 8.7, 9.5))
    c.ball((0, 5.0, -2.7), (7.6, 8.4, 8.9), 0.5)
    c.ball((0, 0.0, -5.0), (6.6, 7.4, 5.9), 1.0)
    c.ball((0, 8.2, 2.6), (6.0, 3.6, 5.0), 1.0)
    c.ball((0, 10.6, 0.5), (4.5, 2.7, 5.0), 0.8)
    for s in (-1, 1):
        # Les bandeaux : de la raie, ils ondulent au-dessus de l'oreille jusqu'au chignon.
        for row in range(8):
            for k in range(2):
                shift = 4.4 * k + rng.uniform(-0.7, 0.7)
                up = 0.42 * k
                keys = [(s * 1.3, 35 + row * 8.8 + shift * 0.6, 0.35),
                        (s * (26 + shift * 0.5), 30 + row * 8.8 + shift, 0.95 + up),
                        (s * (52 + shift), 15 + row * 9.2 + shift, 1.35 + up),
                        (s * (84 + shift), 5 + row * 9.0 + shift, 1.35 + up),
                        (s * (118 + shift), 13 + row * 7.5 + shift, 0.9 + up),
                        (s * 150, 32 + row * 4.0, 0.7)]
                c.cord(scalp.lock(keys, 1.25, 2.6, 0.5 + row * 0.35), [0.25, 0.68, 0.8, 0.8, 0.68, 0.4], 0.08)
        # La torsade du bas, qui cache le haut de l'oreille.
        for phase in (0.0, 2.1, 4.2):
            path = [scalp.at(s * az, el + 4.6 * math.sin(phase + az * 0.11), 1.35 + 0.6 * math.cos(phase + az * 0.11))
                    for az, el in zip(np.linspace(58, 166, 30), np.interp(np.linspace(0, 1, 30), [0, 0.2, 0.5, 1], [6, -1, -6, -4]))]
            c.cord(path, [0.5, 0.75, 0.9, 0.85, 0.75], 0.4)
        # Une boucle souple devant l'oreille.
        for k in range(2):
            c.cord(spline([(s * 6.7, 2.6, 2.6 - 0.9 * k), (s * 6.9, 0.8, 3.1 - 1.1 * k), (s * 6.5, -1.0, 2.4 - 0.7 * k), (s * 6.4, -2.8, 2.9 - 0.9 * k), (s * 5.9, -4.4 + 0.8 * k, 2.5 - 0.7 * k)], 5),
                   [0.5, 0.5, 0.42, 0.32, 0.08], 0.45)
        # La nuque relevée.
        for k in range(8):
            az = 112 + k * 9
            c.cord(scalp.lock([(s * az, -40, 0.0), (s * (az + 4), -18, 0.55 + 0.35 * (k % 2)), (s * (az + 6), 6, 0.9)], 0.7, 1.2, k), [0.25, 0.8, 0.6], 0.1)
    # Le ruban tressé.
    for phase in (0.0, 2.09, 4.19):
        path = [scalp.at(az, 62 - 0.0022 * az * az + 2.6 * math.sin(phase + az * 0.17), 1.7 + 0.42 * math.cos(phase + az * 0.17)) for az in np.linspace(-118, 118, 60)]
        c.cord(path, 0.48, 0.12)
    # Le chignon : des coques enroulées, au sommet et à l'arrière.
    with c.at((0, 11.6, -8.2), (-38, 0, 0)):
        c.ball((0, 0, 0), (4.2, 3.6, 4.2), 0.4)
        for k in range(11):
            a = 2 * PI * k / 11
            path = []
            for t in np.linspace(0, 1, 12):
                r = 4.7 * math.sin(PI * (0.12 + 0.8 * t))
                b = a + 1.5 * t
                path.append((r * math.cos(b), 3.9 * math.cos(PI * (0.12 + 0.8 * t)), r * math.sin(b)))
            c.cord(path, [0.6, 1.2, 1.3, 1.1, 0.6], 0.2)
        c.cord([(2.0 * math.cos(a), 3.6 + 0.12 * a, 1.7 * math.sin(a)) for a in np.linspace(0, 5.2, 18)], [0.6, 1.15, 1.0, 0.5], 0.2)
    for k in range(3):
        c.cord(spline([(1.8 - 1.8 * k, -2.0, -9.3), (2.4 - 2.2 * k, -4.6, -9.6), (1.5 - 1.6 * k, -7.0, -8.4), (2.2 - 2.0 * k, -9.0, -7.9)], 4), [0.7, 0.75, 0.55, 0.15], 0.2)


# --- Bronze : la femme au lévrier ------------------------------------------------------------------------------------

def statue_deco_bronze():
    """Échelle : la femme mesure 165 cm ; le tout est réduit ensuite."""
    c = Clay((-78, -1, -36), (92, 172, 36), 0.62)
    # Le socle est à y = 0. La femme court vers +x ; le lévrier devant elle.
    hip = np.array((-6, 88, 0.0))
    chest = np.array((-9, 117, 0))
    neck = np.array((-9.5, 137, 0))
    # Le tronc : bassin, taille fine, cage, épaules.
    c.ball(hip + (0, 2, 0), (12.0, 10.5, 14.5), 0.1)
    c.ball(hip + (-5.5, -2, 5), (7.5, 8, 7.5), 4)
    c.ball(hip + (-5.5, -2, -5), (7.5, 8, 7.5), 4)
    c.limb(hip + (0, 8, 0), chest + (0, -6, 0), 9.4, 9.6, 5)
    c.ball(chest, (9.6, 13, 12.8), 5)
    c.limb(chest + (-1, 12, -12), chest + (-1, 12, 12), 5.0, 5.0, 5)
    for s in (-1, 1):
        c.ball(chest + (5.6, 1.0, s * 5.4), (4.9, 5.6, 5.0), 4.0)
    c.limb(chest + (0, 13, 0), neck + (2.5, 6, 0), 5.2, 4.6, 3)
    # La tête, de profil, le chignon bas.
    with c.at(neck + (4.2, 14.8, 0.5), (0, 78, 0), 0.9):
        head(c, False, 0.5)
        hair_statue(c)

    # Bras avant (à gauche, vers +x) : tendu, la main ouverte.
    shoulder = chest + (1, 13, 13)
    elbow, wrist = shoulder + (25, 9, 4), shoulder + (48, 21, 2)
    c.ball(shoulder, 5.6, 3)
    c.limb(shoulder, elbow, 4.7, 3.5, 2.5)
    c.ball(shoulder + (13, 6, 2), (6.5, 4.3, 4.2), 3, (0, 0, 20))
    c.limb(elbow, wrist, 3.7, 2.3, 1.5)
    hand(c, wrist, (0.92, 0.14, 0.0), (0.1, -0.95, 0.3), spread=True)
    # Bras arrière : plié, le coude en arrière, la main tient la laisse.
    shoulder = chest + (-3, 12, -13)
    elbow, wrist = shoulder + (-14, -21, -5), chest + (3, -10, -15.5)
    wrist = np.array((-7.0, 104.5, 17.5))
    shoulder2 = chest + (-3, 12, 0)
    c.ball(shoulder, 5.4, 3)
    c.limb(shoulder, elbow, 4.5, 3.5, 2.5)
    wrist = np.array((-5.0, 104.0, -16.5))
    c.limb(elbow, wrist, 3.6, 2.4, 1.5)
    hand(c, wrist, (0.95, 0.1, 0.25), (0, 0, -1), spread=False)

    # Jambe avant : grande foulée, le pied à plat devant.
    a, knee, ankle = hip + (3, -5, 7.5), np.array((15, 49, 9.0)), np.array((34, 9, 8.0))
    c.limb(a, knee, 9.4, 5.6, 3)
    c.ball((a + knee) / 2 + (1, 6, 0), (8.6, 15, 8.2), 4, (0, 0, 32))
    c.ball(knee + (1.5, 0.5, 0), 5.3, 2)
    c.limb(knee, ankle, 5.0, 2.7, 2)
    c.ball(knee + (3.2, -12, 0), (4.9, 11, 4.9), 3, (0, 0, 27))
    foot(c, ankle, (0.97, -0.24, 0.0))
    # Jambe arrière : fléchie, sur la pointe.
    a, knee, ankle = hip + (-2, -6, -7.5), np.array((-12, 46, -9.0)), np.array((-32, 15.5, -8.0))
    c.limb(a, knee, 9.0, 5.4, 3)
    c.ball(knee, 5.2, 2)
    c.limb(knee, ankle, 4.9, 2.7, 2)
    c.ball(knee + (-6.5, -7.5, 0), (4.8, 10.5, 4.8), 3, (0, 0, -34))
    foot(c, ankle, (0.62, -0.78, 0.0), tip=True)

    skin = c.field.copy()
    dress(c)
    cloth = c.field < skin - 0.25
    greyhound(c)
    c.patina = cloth
    return c, "bronze", stepped_base


def hand(c, wrist, direction, palm, spread):
    """Une main : la paume et cinq doigts."""
    d, up = np.array(direction, float), np.array(palm, float)
    d /= np.linalg.norm(d)
    side = np.cross(d, up)
    side /= np.linalg.norm(side)
    center = wrist + d * 5
    c.limb(wrist, center + d * 2.5, 2.2, 2.7, 1.2, flat=0.6, flat_axis=up)
    for k in range(4):
        base = wrist + d * 8 + side * (k - 1.5) * 1.55
        if spread:
            bend = up * (0.6 - 1.1 * k + 1.2) * 0.9
            tip = base + d * (7.4 - abs(k - 1.2) * 0.8) + side * (k - 1.5) * 0.8 + bend * 1.2
            middle = (base + tip) / 2 - up * 0.8
        else:
            middle = base + d * 2.2 + up * 1.2
            tip = base + d * 0.4 + up * 3.4
        c.cord([base - d * 1.2, middle, tip], [1.05, 0.9, 0.62], 0.4)
    thumb = wrist + d * 4 - side * 2.2
    c.cord([thumb, thumb + d * 3 - side * (1.8 if spread else 0.6) + up * 1.0, thumb + d * 6 - side * (2.0 if spread else -0.4) + up * 2.0], [1.2, 1.0, 0.7], 0.5)


def foot(c, ankle, direction, tip=False):
    """Un pied nu : talon, cou-de-pied, orteils."""
    d = np.array(direction, float)
    d /= np.linalg.norm(d)
    c.ball(ankle, 3.1, 1.5)
    heel = ankle + ((-3.2, -5.0, 0) if not tip else (-4.4, -0.8, 0))
    ball_at = ankle + d * (13.0 if not tip else 13.5)
    ball_at[1] = max(ball_at[1], 2.0)
    c.ball(heel, (3.0, 2.9, 2.6), 2.0)
    c.limb(ankle + (0, -1.5, 0), ball_at, 2.9, 2.2, 2.0)
    c.limb(heel, ball_at, 2.4, 2.1, 2.0)
    c.limb(ball_at + (0, 0, -2.0), ball_at + (0, 0, 2.0), 1.9, 1.9, 1.5)
    for k in range(5):
        z = (k - 2) * 1.35
        base = ball_at + (1.2, -0.2, z)
        c.limb(base, base + (4.4 - 0.45 * abs(k - (0 if ankle[2] > 0 else 4)), -0.6, z * 0.1), 1.05, 0.8, 0.35)


def hair_statue(c):
    """Cheveux crantés des années 30 et chignon bas."""
    scalp = Scalp((0, 3.6, -1.4), (7.5, 8.7, 9.6))
    c.ball((0, 5.0, -2.8), (8.2, 8.9, 9.3), 0.6)
    for s in (-1, 1):
        for row in range(6):
            keys = [(s * 4, 50 + row * 14, 0.6), (s * 38, 36 + row * 13, 1.2), (s * 72, 14 + row * 14, 1.4), (s * 112, 0 + row * 13, 1.2), (s * 150, -14 + row * 10, 0.6)]
            c.cord(scalp.lock(keys, 1.1, 2.4, 0.6), [0.7, 1.25, 1.35, 1.2, 0.8], 0.25)
    c.ball((0, -5.0, -10.2), (5.2, 4.2, 3.8), 0.8)
    for k in range(5):
        a = 2 * PI * k / 5
        c.ball((3.0 * math.cos(a), -5.0 + 2.4 * math.sin(a), -12.2), (2.1, 2.0, 1.9), 0.3)


def dress(c):
    """Le corsage et le haut de la jupe, près du corps : on épaissit la peau."""
    def bodice(x, y, z):
        front = smoothstep(x, -9, -5)
        top = 127 - front * 1.15 * np.maximum(9 - np.abs(z), 0)
        on = smoothstep(top - y, -0.7, 0.7) * smoothstep(y, 79, 87) * smoothstep(20 - np.abs(z), 0, 3)
        belt = 1.1 * np.exp(-((y - 98 - 0.22 * z) / 2.6) ** 4) + 0.9 * np.exp(-((y - 91 + 0.3 * np.abs(z) - 3) / 1.3) ** 4)
        folds = 0.35 * np.sin(np.arctan2(z, x + 7) * 16) * smoothstep(90 - y, 0, 8)
        return (0.8 + belt + folds) * on
    c.push((-30, 68, -20), (16, 132, 20), bodice)
    for s in (-1, 1):
        c.cord(spline([(-1.0, 121, s * 5.5), (-3.5, 129, s * 7.5), (-9, 133.0, s * 9.0), (-15, 126, s * 7)], 4), 1.3, 0.8)


def veils(material):
    """Les étoffes qui flottent, en vraies nappes : la jupe balayée vers l'arrière et le long voile."""
    def sheet(rows, thick):
        """Une nappe épaisse : chaque point est dédoublé de part et d'autre de la surface."""
        grid = np.array(rows, float)
        du, dv = np.gradient(grid, axis=0), np.gradient(grid, axis=1)
        normal = np.cross(du, dv)
        normal /= np.maximum(np.linalg.norm(normal, axis=2, keepdims=True), 1e-6)
        slab((grid + normal * thick / 2).tolist(), (grid - normal * thick / 2).tolist(), material)

    def strip(path, across, widths, folds=2.5, deep=1.6, drift=0.0, steps=4, columns=9):
        """Un voile : une bande qui suit un chemin, plissée dans sa largeur."""
        path = np.array(spline(path, steps))
        n = len(path)
        t = np.linspace(0, 1, n)
        axis = np.stack([np.interp(t, np.linspace(0, 1, len(across)), [v[i] for v in across]) for i in range(3)], 1)
        axis /= np.linalg.norm(axis, axis=1, keepdims=True)
        width = np.interp(t, np.linspace(0, 1, len(widths)), widths)
        tangent = np.gradient(path, axis=0)
        tangent /= np.linalg.norm(tangent, axis=1, keepdims=True)
        up = np.cross(axis, tangent)
        rows = []
        for i in range(n):
            row = []
            for k in range(columns):
                u = k / (columns - 1) * 2 - 1
                lift = deep * (0.5 + 0.5 * t[i]) * (0.7 * math.sin(PI * folds * u + drift * t[i] * 2 * PI) + 0.35 * math.sin(PI * 2.3 * folds * u + 1.3 + 3.0 * t[i]))
                row.append(tuple(path[i] + axis[i] * u * width[i] + up[i] * lift))
            rows.append(row)
        sheet(rows, 0.9)

    with kit.group(scale=0.01):
        # La jupe : du tour des hanches, elle s'ouvre vers l'arrière ; la jambe avant sort par la fente.
        rows = []
        columns, levels = 38, 11
        for j in range(levels):
            t = j / (levels - 1)
            row = []
            for i in range(columns):
                u = i / (columns - 1)
                a = math.radians(-168 + 318 * u)              # 0 : derrière ; + : du côté de la jambe avant
                back = max(math.cos(a), -0.35)
                x0, z0 = -7.5 - 14.0 * math.cos(a), 16.0 * math.sin(a)
                length = 30 + 40 * max(back, 0.0) ** 0.8 + 7 * max(-math.sin(a), 0)
                blow = max(back, 0.0) ** 0.7 * t ** 1.25
                x = x0 - length * 0.72 * blow + 8.0 * t * max(-math.cos(a), 0) + 2.0 * t
                y = 85 - length * (t - 0.42 * blow * t) - 1.5 * math.sin(a) * t
                z = z0 * (1 + 0.22 * t)
                fold = math.sin(a * 6.5 + 1.0 + 0.9 * t) + 0.35 * math.sin(a * 14 + 2 * t)
                deep = 3.6 * t ** 0.8
                x += -math.cos(a) * fold * deep * 0.5
                z += math.sin(a) * fold * deep * 0.6 + 0.8 * fold * deep * abs(math.cos(a)) * 0.6
                y += fold * deep * 0.9 * max(back, 0.0)
                row.append((x, y, z))
            rows.append(row)
        sheet(rows, 0.9)
        # Le voile : du bras tendu, il passe derrière le dos…
        strip([(27, 143, 17), (25, 133, 21), (21, 118, 23.5), (13, 104, 24), (2, 96, 20), (-10, 95, 17)], [(0.65, -0.2, -0.7), (0.8, 0.1, -0.5), (0.8, 0.45, -0.3), (0.5, 0.8, 0.0), (0.1, 1, 0.1)],
              [3.0, 5.0, 6.0, 5.5, 4.0], 1.3, 1.5)
        # … puis entoure le bras plié, retombe en boucle et s'envole vers l'arrière.
        strip([(-14, 96, -15), (-20, 80, -21), (-31, 77, -24), (-37, 90, -23), (-31, 104, -21), (-24, 108, -17)], [(0.2, 0.6, -0.6), (0.3, 0.8, -0.5), (0.7, 0.5, -0.5), (0.9, 0.1, 0.4), (0.4, -0.5, 0.7)],
              [3.5, 6.0, 6.5, 5.5, 3.0], 1.3, 1.5)
        strip([(-24, 109, -21), (-32, 106, -25), (-37, 92, -26), (-41, 78, -25), (-51, 71, -24), (-62, 72, -23), (-72, 63, -23)],
              [(0.3, -0.3, 0.9), (0.6, 0.3, 0.7), (0.85, 0.25, 0.45), (0.75, 0.6, 0.2), (0.3, 0.95, 0.0), (0.2, 0.95, 0.2), (0.6, 0.8, 0.1)], [2.6, 5.0, 6.0, 7.0, 8.0, 8.5, 8.0], 1.4, 2.3, 0.7)
        # La laisse, de la main au collier, et sa boucle.
        start, end = np.array((0.0, 105.0, -16.0)), np.array((64.0, 61.5, -1.5))
        lead = [tuple(start + (end - start) * t + np.array((0, -2.0 * math.sin(PI * t), 0))) for t in np.linspace(0, 1, 9)]
        loop = [(-3, 102, -19), (-9, 95, -20), (-13, 88, -20.5), (-10.5, 85.5, -21), (-7, 91, -20.5), (-4, 100, -19)]
        section = [(0.6 * math.cos(2 * PI * k / 6), 0.6 * math.sin(2 * PI * k / 6)) for k in range(6)]
        deco.sweep(lead, section, material, (0, 0, 1))
        deco.sweep(spline(loop, 3), section, material, (0, 0, 1))


def greyhound(c):
    """Le lévrier en plein élan : poitrine profonde, ventre rentré, pattes avant lancées."""
    # Le corps, de la croupe à la poitrine.
    body = spline([(14, 38, -2), (24, 47, -2), (37, 49.5, -2), (50, 49.5, -2), (59, 51, -2)], 4)
    c.cord(body, [6.0, 6.6, 6.2, 7.8, 7.2], 2.0)
    c.ball((49, 44.5, -2), (12.5, 9.8, 6.8), 3, (0, 0, 6))
    c.ball((35, 45, -2), (9, 5.2, 4.8), 3, (0, 0, 8))
    c.ball((62, 50, -2), (5.8, 7.2, 5.6), 3)
    for s in (-1, 1):
        for k in range(6):
            c.cord(spline([(40 + 3.0 * k, 51, -2 + s * 5.6), (39 + 3.1 * k, 45, -2 + s * 7.2), (41 + 3.0 * k, 38.5, -2 + s * 5.0)], 3), [0.2, 0.45, 0.2], 1.4)
    # Le cou, le collier, la tête fine.
    c.cord(spline([(60, 53, -2), (66, 61, -2), (70, 68, -2)], 4), [6.0, 4.4, 3.8], 2.0)
    c.cord([(63.8 + 4.6 * math.cos(a), 62.8 - 3.4 * math.cos(a), -2 + 5.0 * math.sin(a)) for a in np.linspace(0, 2 * PI, 17)], 1.0, 0.2)
    c.ball((73.5, 70, -2), (5.6, 4.1, 3.7), 1.5, (0, 0, -12))
    c.cord(spline([(76, 69.3, -2), (82, 67.2, -2), (88.5, 65.2, -2)], 4), [3.0, 2.1, 1.35], 1.2)
    c.cord([(78, 66.6, -2), (87, 63.9, -2)], [1.5, 1.0], 0.5)
    c.ball((89.3, 65.4, -2), (1.0, 0.9, 1.0), 0.2)
    for s in (-1, 1):
        c.ball((76.6, 70.7, -2 + s * 2.6), (0.9, 0.7, 0.6), 0.2)
        c.cord(spline([(71, 72.5, -2 + s * 2.6), (67.5, 75, -2 + s * 3.6), (63.5, 73.6, -2 + s * 4.4), (61.5, 71.2, -2 + s * 4.6)], 3), [1.5, 1.8, 1.4, 0.6], 0.5, flat=0.5, flat_axis=(0.2, 0.7, 0.7 * s))
        # Pattes avant : lancées, repliées au poignet.
        z = -2 + s * 5
        lift = 0.0 if s > 0 else 5.5
        front = [(60, 47, z), (68, 39.5 + lift, z), (81, 34.5 + lift, z + s), (88.5, 29.5 + lift, z + s)]
        c.cord(spline(front, 4), [4.6, 3.0, 2.0, 1.5], 1.2)
        c.cord([(88, 30 + lift, z + s), (91.2, 27.4 + lift, z + s)], [1.9, 1.5], 0.5)
        # Pattes arrière : poussées contre le socle.
        x = 0.0 if s > 0 else 8.0
        c.ball((15 + x * 0.4, 35, z), (7.0, 10.5, 4.6), 2.5, (0, 0, -24))
        hind = [(15 + x * 0.4, 33, z), (15 + x * 0.6, 24, z), (6 + x, 15, z), (3.5 + x, 6, z), (4.0 + x, 2.6, z)]
        c.cord(spline(hind, 4), [5.2, 3.7, 2.1, 1.5, 1.6], 1.0)
        c.cord([(3.5 + x, 2.0, z), (8.0 + x, 1.4, z)], [1.8, 1.6], 0.4)
        for k in (-1, 0, 1):
            c.limb((7.5 + x, 1.3, z + k * 1.2), (9.8 + x, 1.0, z + k * 1.3), 0.95, 0.7, 0.2)
    # La queue.
    c.cord(spline([(10, 38, -2), (2, 28, -2), (-7, 23.5, -2), (-14, 25, -2), (-17, 29, -2)], 5), [2.2, 1.5, 1.2, 1.0, 0.7], 1.0)


def stepped_base(_material):
    veils("bronze_cloth")
    """Le socle de marbre noir à quatre gradins, un filet de bronze."""
    for k, (w, d, h) in enumerate(((172, 80, 11), (156, 68, 9), (142, 57, 9), (128, 47, 9))):
        y = -38 + (0, 11, 20, 29)[k]
        kit.box((0.07, (y + h / 2) * 0.01, 0), (w * 0.01, h * 0.01, d * 0.01), "nero", bevel=0.007, segments=2)
        if k == 1:
            kit.box((0.07, (y + 1.6) * 0.01, 0), ((w + 1.4) * 0.01, 0.016, (d + 1.4) * 0.01), "bronze_line", bevel=0.002, segments=1)


# --- Pierre : la nymphe à l'amphore ---------------------------------------------------------------------------------------

PEDESTAL = -79.0


def garden_stone_color(n):
    """Pierre de jardin : beige gris, taches et coulures sombres, mousse au pied."""
    cloud = n.ramp(n.noise(4.0, 6.0, None, 0.5), [(0.3, linear("#a89f8c")), (0.5, linear("#c4bba8")), (0.7, linear("#d6cebd"))])
    streaks = n.ramp(n.noise(1.0, 5.0, n.stretched((14.0, 14.0, 2.2)), 0.7), [(0.5, 0.0), (0.74, 0.5)])
    cloud = n.mix(streaks, cloud, linear("#85796a"))
    pits = n.ramp(n.noise(60.0, 3.0), [(0.3, 0.35), (0.4, 0.0)])
    cloud = n.mix(pits, cloud, linear("#7d7263"))
    height = n.math("SUBTRACT", n.node("ShaderNodeSeparateXYZ", {0: n.position()}).outputs[2], PEDESTAL * 0.01)
    # La mousse : au ras du sol, et sur les replats du piédestal.
    low = n.ramp(height, [(0.0, 0.9), (0.1, 0.45), (0.22, 0.0), (0.68, 0.0), (0.76, 0.5), (0.86, 0.35), (0.98, 0.0)])
    spots = n.ramp(n.noise(7.0, 5.0), [(0.45, 0.0), (0.62, 1.0)])
    cloud = n.mix(n.math("MULTIPLY", low, spots), cloud, linear("#74793f"))
    return relief(n, cloud, "#5f5647", "#ebe5d6", 0.02, 0.1)


deco.define("garden_stone", "matte", garden_stone_color, cavity=0.0, edges=0.0)


def ridges(phase, sharp=0.75):
    """Des plis d'étoffe : des crêtes rondes, des creux pincés. Entre -0.5 et 0.5."""
    return np.abs(np.sin(phase * 0.5)) ** sharp - 0.5


def garden_statue():
    """Une nymphe drapée porte une amphore contre elle. Échelle : elle mesure 165 cm, les pieds à y = 0."""
    c = Clay((-40, -1, -30), (46, 174, 36), 0.55)
    # Le corps sous l'étoffe : l'appui sur la jambe droite (à gauche de l'image), le genou gauche en avant.
    c.limb((-5, 88, -1), (-6, 6, -2), 14.0, 11.5, 1)
    c.ball((-2.5, 90, -1), (17.0, 13, 11.5), 5)
    c.ball((-3, 87, -6), (14, 12, 8), 4)
    c.limb((6, 82, 2), (10, 50, 11), 10.5, 7.8, 5)
    c.limb((10, 50, 11), (12, 10, 1), 7.6, 5.6, 5)
    c.limb((-9, 24, -1), (-11, 2, 0), 10.5, 13.0, 6)
    c.limb((7, 24, -3), (13, 2, -3), 8.5, 10.0, 6)
    # Le buste.
    c.limb((-2.5, 96, -0.5), (-1, 112, 0), 11.0, 11.0, 5)
    c.ball((-0.5, 121, 0), (14.0, 14, 9.6), 5)
    c.limb((-11.5, 133.0, -1.5), (11.5, 134.0, -1.5), 5.0, 5.0, 5)
    for s in (-1, 1):
        c.ball((s * 6.4 - 0.5, 120.5, 6.6), (5.6, 5.8, 5.2), 3.5)
    c.limb((0, 133, -1.5), (1.0, 146, 0), 6.4, 4.9, 4)
    for s in (-1, 1):
        c.limb((s * 2.0, 139, -2.0), (s * 10.5, 135.5, -2.0), 4.2, 4.6, 4)

    def tunic(x, y, z):
        """La jupe de dessous : des plis droits, plus profonds vers le sol."""
        a = np.arctan2(x + 1, z + 1)
        deep = smoothstep(56 - y, 0, 50)
        fold = ridges(a * 15 + 0.9 * np.sin(y * 0.07) + 0.8 * np.sin(a * 4)) + 0.4 * ridges(a * 31 + 2.0 + 0.05 * y)
        knee = 1 - 0.75 * np.exp(-((x - 10) ** 2 + (y - 50) ** 2) / 160.0) * smoothstep(z, 0, 8)
        return (0.6 + 3.0 * deep * fold * knee) * smoothstep(92 - y, 0, 4)
    c.push((-34, 0, -28), (36, 94, 34), tunic)

    def blouse(x, y, z):
        """Le corsage : des plis en V qui tombent des épaules, bouffants au-dessus de la ceinture."""
        neck = 131.0 - 6.0 * smoothstep(z, 0, 6) + 0.055 * x * x
        on = smoothstep(neck - y, -0.6, 0.6) * smoothstep(y, 99, 102) * smoothstep(21 - np.abs(x), 0, 2)
        front = smoothstep(z, -4, 4)
        v = ridges((y - 0.052 * x * x) * 1.35 + 0.6 * np.sin(x * 0.35), 0.8) * front * smoothstep(y, 113, 120)
        a = np.arctan2(x, z)
        low = ridges(a * 17 + 0.5 * np.sin(y * 0.3), 0.8) * smoothstep(121 - y, 0, 7)
        puff = 1.8 * np.exp(-((y - 107.5) / 4.2) ** 2)
        return (1.1 + 1.15 * v + 1.0 * low + puff) * on
    c.push((-24, 97, -22), (24, 141, 24), blouse)
    # L'encolure, la ceinture.
    c.cord(spline([(-13.5, 138.6, -1), (-8.5, 134, 6.0), (0, 127.8, 9.6), (8.5, 134, 6.0), (13.5, 138.6, -1)], 5), [0.9, 0.7, 0.6, 0.7, 0.9], 0.8)
    c.cord([(-1.5 + 12.4 * math.sin(a), 101.5 + 0.6 * math.sin(a), -0.2 + 11.6 * math.cos(a)) for a in np.linspace(0, 2 * PI, 33)], 1.15, 0.35)
    c.cord([(-1.5 + 12.6 * math.sin(a), 99.6 + 0.6 * math.sin(a), -0.2 + 11.8 * math.cos(a)) for a in np.linspace(0, 2 * PI, 33)], 0.6, 0.25)

    def mantle(x, y, z):
        """Le manteau noué aux hanches : de grands plis en berceau, l'ourlet en biais."""
        front = smoothstep(z, -8, 4)
        top = 90 + 0.16 * x
        hem = 27 + front * 0.85 * np.maximum(x + 6, 0) + 2.0 * np.sin(x * 0.5) - 5 * (1 - front)
        on = smoothstep(top - y, -0.8, 0.8) * smoothstep(y - hem, -0.7, 0.7)
        cradle = (y - 0.045 * (x - 2.0) ** 2 + 0.22 * x) * 0.62
        swag = ridges(cradle + 0.7 * np.sin(x * 0.23 + 0.05 * y), 0.8) * (0.55 + 0.45 * np.sin(y * 0.11 + 1.0) ** 2)
        a = np.arctan2(x + 1, z + 1)
        back = ridges(a * 13 + 0.02 * y, 0.8)
        fold = swag * front + back * (1 - front)
        knee = 1 - 0.6 * np.exp(-((x - 10) ** 2 + (y - 52) ** 2) / 120.0) * front
        return (1.8 + 2.1 * fold * knee * smoothstep(top - y, 2, 14)) * on
    c.push((-34, 14, -28), (36, 100, 36), mantle)
    # Le bourrelet du manteau, de la hanche droite jusque sous l'amphore.
    for k, (dy, dz, r) in enumerate(((0.0, 0.0, 3.0), (-4.2, 1.2, 2.7), (3.2, -0.6, 2.2), (-8.0, 1.2, 2.0))):
        roll = [(14, 97 + dy * 0.6, 8 + dz), (6, 91.5 + dy, 13.0 + dz), (-4, 86.5 + dy, 13.2 + dz), (-13, 84.5 + dy, 9.4 + dz), (-19.0, 87 + dy, 0.5), (-16, 91 + dy, -9.5 - dz), (-4, 93 + dy, -14 - dz), (9, 95 + dy, -11.5 - dz), (17, 97 + dy * 0.7, -2)]
        c.cord(spline(roll, 5), [r * 0.75, r, r * 1.1, r, r * 0.9, r * 0.8], 0.7)
    # Le pan qui tombe sur la hanche droite, l'ourlet en cascade.
    for k in range(4):
        x, z = -18.2 + 1.2 * k, -2.5 + 3.6 * k
        c.cord(spline([(x + 1, 84, z), (x - 1.4, 66, z + 0.6), (x - 1.0, 46, z + 0.2), (x - 0.2 + 0.6 * (k % 2), 33 - 5 * k, z)], 4), [1.4, 1.7, 1.8, 1.2], 1.0)

    # Le bras droit (à gauche de l'image) : la main soutient le bas de l'amphore.
    shoulder, elbow, wrist = np.array((-15.8, 132.0, -1.5)), np.array((-21.5, 104.5, 1.5)), np.array((1.0, 92.5, 18.5))
    c.ball(shoulder, 5.2, 4)
    c.limb(shoulder, elbow, 4.8, 3.9, 2.5)
    c.ball(shoulder + (-1.4, -11, 1.0), (4.6, 7.0, 4.7), 3)
    c.limb(elbow, wrist, 4.1, 2.5, 1.6)
    c.ball(elbow + (5.0, -2.2, 4.6), (5.8, 3.8, 4.0), 3, (0, -35, -20))
    hand(c, wrist, (0.93, -0.12, 0.2), (0.1, 0.9, -0.42), spread=False)
    # Le bras gauche : il passe derrière l'amphore, la main sur son flanc.
    shoulder2, elbow2, wrist2 = np.array((15.4, 132.5, -1.5)), np.array((25.5, 108.0, -3.5)), np.array((32.5, 103.5, 10.0))
    c.ball(shoulder2, 5.2, 4)
    c.limb(shoulder2, elbow2, 5.0, 3.9, 2.5)
    c.limb(elbow2, wrist2, 4.0, 2.5, 1.6)
    hand(c, wrist2, (-0.1, 0.12, 1.0), (-1.0, 0.0, 0.1), spread=False)

    def sleeves(x, y, z):
        """Les manches courtes, agrafées sur l'épaule."""
        side = np.abs(x)
        on = smoothstep(side, 11.0, 14.5) * smoothstep(y, 116.5, 118) * smoothstep(140.5 - y, 0, 2.5) * smoothstep(26 - side, 0, 1.5)
        fold = ridges(np.arctan2(z + 1.5, 1.0) * 5 + side * 0.9 - y * 0.25, 0.8)
        return (0.9 + 0.9 * fold) * on
    c.push((-28, 114, -14), (28, 143, 12), sleeves)
    for s in (-1, 1):
        for k in range(3):
            c.ball((s * (12.4 + 2.5 * k), 138.4 - 0.8 * k - 0.6 * k * k, 0.6), 0.9, 0.25)

    # L'amphore, penchée contre l'épaule.
    with c.at((20.0, 105.0, 12.5), (4, 0, -15)):
        c.ball((0, 1.5, 0), (10.6, 12.5, 10.6), 0.4)
        c.limb((0, -4, 0), (0, -15.5, 0), 7.6, 3.0, 4)
        c.limb((0, -16, 0), (0, -17.6, 0), 3.6, 3.9, 0.4)
        c.limb((0, 10, 0), (0, 21.5, 0), 5.0, 3.7, 2.5)
        for y, r, thick in ((11.6, 5.6, 0.7), (22.8, 4.6, 1.3), (24.4, 4.9, 0.9)):
            c.cord([(r * math.cos(a), y, r * math.sin(a)) for a in np.linspace(0, 2 * PI, 25)], thick, 0.3)
        c.limb((0, 22.0, 0), (0, 24.6, 0), 4.2, 4.6, 0.4)
        c.limb((0, 23.6, 0), (0, 28, 0), 2.7, 3.2, 0.3, mode="cut")
        for s in (-1, 1):
            c.cord(spline([(s * 3.8, 20.5, 0), (s * 8.4, 22.0, 0), (s * 10.6, 17.5, 0), (s * 9.4, 9.0, 0)], 5), [1.0, 1.15, 1.15, 1.3], 0.5)

    # Les pieds nus sous l'ourlet.
    for at, turn in (((-9.5, 0, 8.5), -100), ((13.5, 0, 9.0), -62)):
        with c.at(at, (0, turn, 0)):
            foot(c, np.array((0.0, 7.5, 0.0)), (0.97, -0.26, 0.0))

    # La tête, tournée vers l'amphore et un peu baissée ; une mèche tombe sur l'épaule.
    with c.at((1.2, 154.8, 1.6), (14, 36, 0), 0.97):
        head(c, False)
        for s in (-1, 1):
            ear(c, s)
        hair_lady(c)
    for k in range(3):
        c.cord(spline([(-7.0 - 0.6 * k, 154, -2.0 - 1.6 * k), (-9.4 - 0.4 * k, 147, -2.6 - 1.2 * k), (-8.6 - 1.0 * k, 140.5, -1.0 - 1.6 * k), (-10.6 - 0.6 * k, 134.5, 1.6 - 1.4 * k), (-9.4 - 0.8 * k, 129, 4.2 - 1.6 * k)], 5), [1.2, 1.5, 1.35, 1.1, 0.35], 0.4)
    return c, "garden_stone", garden_pedestal


def scooped(half_w, y0, y1, r, steps=5):
    """Un rectangle aux coins rentrés en quart de rond."""
    out = []
    for cx, cy, start in ((half_w, y1, -0.5), (-half_w, y1, 0.0), (-half_w, y0, 0.5), (half_w, y0, 1.0)):
        for k in range(steps):
            a = PI * (start - 0.5 * k / (steps - 1))
            out.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return out


def garden_pedestal(material):
    """Le piédestal carré : base et corniche moulurées, un panneau aux coins rentrés sur chaque face."""
    cm = 0.01

    def slab_(half, y0, y1, bevel=0.6):
        kit.box((0, (y0 + y1) / 2 * cm, 0), (2 * half * cm, (y1 - y0) * cm, 2 * half * cm), material, bevel=bevel * cm, segments=1)

    def square(profile):
        kit.loft([([(s * cm, s * cm), (-s * cm, s * cm), (-s * cm, -s * cm), (s * cm, -s * cm)], y * cm) for s, y in profile], material)
    slab_(23.5, -10.0, 0.6)
    y = PEDESTAL
    square([(33.0, y), (33.0, y + 9.5), (31.8, y + 10.0), (30.6, y + 12.5), (29.0, y + 13.4), (28.4, y + 15.6), (27.0, y + 16.4), (27.0, -20.0), (28.2, -19.4), (28.6, -17.6), (30.4, -16.6), (31.0, -14.8), (33.0, -14.2), (33.0, -10.4), (32.4, -9.9)])
    for k in range(4):
        with kit.group((0, 0, 0), (0, 90 * k, 0)):
            z = 27.0 * cm
            ridge = [(-0.011, -0.003), (-0.005, 0.009), (0.005, 0.009), (0.011, -0.003)]
            outline = scooped(0.205, (y + 21.5) * cm, -0.245, 0.05)
            deco.sweep([(px, py, z) for px, py in outline], ridge, material, (0, 0, 1), closed=True)


# --- Fabrication -------------------------------------------------------------------------------------------------------

# id : (fonction, vue de l'image, hauteur finale en mètres, triangles de la sculpture, texture, part gardée des étoffes)
SCULPTURES = {
    "bust_ancestor": (bust_ancestor, (0.62, 0.14, 1.0), 0.75, 9200, 1024, 1.0),
    "bust_lady": (bust_lady, (0.42, 0.16, 1.0), 0.7, 9200, 1024, 1.0),
    "statue_deco_bronze": (statue_deco_bronze, (0.42, 0.2, 1.0), 0.8, 7000, 1024, 0.55),
    "garden_statue": (garden_statue, (0.55, 0.16, 1.0), 2.2, 9000, 2048, 1.0),
}


def add_base(build, material):
    """Bâtit le socle avec les briques habituelles et le rend en un seul objet (axes de Blender)."""
    kit.PARTS.clear()
    build(material)
    base = kit.finish("socle")
    kit.PARTS.clear()
    return base


def paint_patina(obj, c):
    """Garde sur chaque sommet la part d'étoffe (vert-de-gris) lue dans la grille."""
    points = np.empty(len(obj.data.vertices) * 3, dtype=np.float32)
    obj.data.vertices.foreach_get("co", points)
    points = points.reshape(-1, 3) * 100
    points = np.stack((points[:, 0], points[:, 2], -points[:, 1]), 1)
    index = np.clip(np.round((points - c.low) / c.step).astype(int), 0, np.array(c.shape) - 1)
    values = c.patina[index[:, 0], index[:, 1], index[:, 2]].astype(np.float32)
    layer = obj.data.attributes.new("patina", "FLOAT", "POINT")
    layer.data.foreach_set("value", values)


def largest_piece(obj):
    """Retire les miettes : les petits morceaux qui ne touchent pas la sculpture."""
    import bmesh
    work = bmesh.new()
    work.from_mesh(obj.data)
    seen, pieces = set(), []
    for start in work.verts:
        if start in seen:
            continue
        stack, piece = [start], []
        seen.add(start)
        while stack:
            v = stack.pop()
            piece.append(v)
            for edge in v.link_edges:
                other = edge.other_vert(v)
                if other not in seen:
                    seen.add(other)
                    stack.append(other)
        pieces.append(piece)
    pieces.sort(key=len, reverse=True)
    for piece in pieces[1:]:
        bmesh.ops.delete(work, geom=piece, context="VERTS")
    print("  morceaux retirés : %d" % (len(pieces) - 1))
    work.to_mesh(obj.data)
    work.free()


def lighten_cloth(base, ratio):
    """Réduit les étoffes du socle léger (le bronze) sans toucher au reste."""
    index = next((i for i, m in enumerate(base.data.materials) if m.name == "bronze_cloth"), -1)
    if index < 0:
        return base
    group = base.vertex_groups.new(name="etoffe")
    group.add(sorted({v for p in base.data.polygons if p.material_index == index for v in p.vertices}), 1.0, "REPLACE")
    modifier = base.modifiers.new("Reduction", "DECIMATE")
    modifier.ratio, modifier.vertex_group = ratio, group.name
    bpy.ops.object.select_all(action="DESELECT")
    base.select_set(True)
    bpy.context.view_layer.objects.active = base
    bpy.ops.object.modifier_apply(modifier=modifier.name)
    base.vertex_groups.clear()
    return base


def join(objects):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    return objects[0]


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    only = args[args.index("--only") + 1].split(",") if "--only" in args else list(SCULPTURES)
    folder = args[args.index("--preview") + 1] if "--preview" in args else None
    for name in only:
        build, view, height, budget, texture, cloth = SCULPTURES[name]
        kit.reset_scene()
        c, material, base = build()
        fine = c.mesh(name + "_fin")
        largest_piece(fine)
        if hasattr(c, "patina"):
            paint_patina(fine, c)
        fine.data.materials.append(kit.mat(material))
        light = fine.copy()
        light.data = fine.data.copy()
        bpy.context.scene.collection.objects.link(light)
        fine = join([fine, add_base(base, material)])
        if "--draft" in args:
            bpy.data.objects.remove(light, do_unlink=True)
            size = deco.center_on_floor(fine)
            for slot in fine.data.materials:
                slot.node_tree.nodes.clear()
                nodes = deco.Nodes(slot)
                ao = nodes.node("ShaderNodeAmbientOcclusion", {"Distance": 0.03}).outputs[0]
                bsdf = nodes.node("ShaderNodeBsdfPrincipled", {"Base Color": ao, "Roughness": 0.6})
                nodes.node("ShaderNodeOutputMaterial", {0: bsdf.outputs[0]})
            os.makedirs(folder, exist_ok=True)
            for suffix, direction, target, zoom in (("", view, 0.5, 1.15), ("_face", view, 0.78, 2.4), ("_profil", (1.0, 0.1, 0.1), 0.78, 2.4)):
                deco.preview(fine, size, os.path.join(folder, name + suffix + ".png"), direction, 900, 0.33, target, zoom)
            print("Modèle %s (ébauche) : %d faces" % (name, len(fine.data.polygons)))
            continue
        modifier = light.modifiers.new("Reduction", "DECIMATE")
        modifier.ratio = budget / (2.0 * len(light.data.polygons))
        bpy.context.view_layer.objects.active = light
        bpy.ops.object.select_all(action="DESELECT")
        light.select_set(True)
        bpy.ops.object.modifier_apply(modifier=modifier.name)
        light.data.shade_smooth()
        light.data.set_sharp_from_angle(angle=math.radians(70.0))
        light = join([light, lighten_cloth(add_base(base, material), cloth)])
        light.name = light.data.name = name
        for slot in light.data.materials:
            deco.wire(slot.name, max(light.dimensions) * 0.045, max(light.dimensions) * 0.004)
        # La matière du modèle léger ne sert qu'à recevoir la texture.
        slots = [m.name for m in light.data.materials]
        for index, slot in enumerate(slots):
            copy = bpy.data.materials.new(slot + "_cible")
            copy.use_nodes = True
            deco._INFO[copy.name] = dict(deco._INFO[slot])
            light.data.materials[index] = copy
        fast = "--fast" in args
        deco.bake(light, name, texture, 10 if fast else 36, source=fine)
        bpy.data.objects.remove(fine, do_unlink=True)
        size = deco.center_on_floor(light)
        factor = height / size.z
        from mathutils import Matrix
        light.data.transform(Matrix.Scale(factor, 4))
        size = size * factor
        path = deco.export_raw(light, name)
        print("Modèle %s : %d triangles, %.2f x %.2f x %.2f m (l, p, h) -> %s"
              % (name, deco.triangles(light), size.x, size.y, size.z, os.path.relpath(path, kit.ROOT)))
        if folder:
            os.makedirs(folder, exist_ok=True)
            deco.preview(light, size, os.path.join(folder, name + ".png"), view)


if __name__ == "__main__":
    main()
