"""Fabrique les plantes du domaine (étape 8.7 quater) : herbes, fleurs, arbustes, arbres d'automne, feuilles
mortes, lierre. Tout est dessiné par ce script, sans rien télécharger ; Python seul suffit.

Chaque plante est UN maillage d'une seule matière, écrit dans assets/models/garden/<id>/<id>.glb, et
dessinée en grand nombre d'un seul coup (world/props/garden_plants.gd, shaders/foliage.gdshader) :
  - COLOR.rgb : la couleur du morceau (tige, feuille, pétale) ;
  - COLOR.a   : sa souplesse (0 = raide, 1 = suit le vent) ;
  - UV.x      : 1 si le morceau prend la teinte de l'exemplaire (feuillage d'automne, pétales) ;
  - les normales suivent la masse de la plante (une boule, un sol), pas chaque feuille : la lumière
    fait alors de grands aplats, comme sur un dessin.

Coordonnées de Godot, en mètres : x à droite, y en haut, l'origine au sol.

Lancement : python tools/garden/make_plants.py [id id ...]
"""

import json
import math
import os
import random
import struct
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT_DIR = os.path.join(ROOT, "assets", "models", "garden")


def add(a, b, k=1.0):
    return (a[0] + b[0] * k, a[1] + b[1] * k, a[2] + b[2] * k)


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def unit(a):
    size = math.sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2]) or 1.0
    return (a[0] / size, a[1] / size, a[2] / size)


def mix(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def color(value, light=1.0):
    """Une couleur « #rrggbb » en lumière linéaire (ce qu'attend le shader), plus ou moins claire."""
    value = value.lstrip("#")
    result = []
    for i in (0, 2, 4):
        c = int(value[i:i + 2], 16) / 255.0
        c = c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
        result.append(min(c * light, 1.0))
    return tuple(result)


def rand_dir(rng, low=-1.0):
    """Une direction au hasard, pas plus basse que low."""
    y = rng.uniform(low, 1.0)
    a = rng.uniform(0, math.tau)
    r = math.sqrt(max(1.0 - y * y, 0.0))
    return (r * math.cos(a), y, r * math.sin(a))


class Plant:
    def __init__(self, seed):
        self.rng = random.Random(seed)
        self.points, self.normals, self.colors, self.uvs, self.faces = [], [], [], [], []

    def vertex(self, at, normal, rgb, flex=0.0, tint=0.0):
        self.points.append(at)
        self.normals.append(unit(normal))
        self.colors.append((*rgb, flex))
        self.uvs.append((tint, 0.0))
        return len(self.points) - 1

    def card(self, center, out, size, rgb, normal, flex=0.0, tint=0.0, ratio=0.6, spin=None, bend=0.12, points=4):
        """Une feuille : un losange (4 points) ou une amande (6), face à out."""
        rng = self.rng
        out = unit(out)
        helper = (0, 1, 0) if abs(out[1]) < 0.9 else (1, 0, 0)
        side = unit(cross(helper, out))
        up = cross(out, side)
        spin = rng.uniform(0, math.tau) if spin is None else spin
        c, s = math.cos(spin), math.sin(spin)
        axis = add((up[0] * c, up[1] * c, up[2] * c), side, s)
        wide = add((side[0] * c, side[1] * c, side[2] * c), up, -s)
        half, w = size * 0.5, size * 0.5 * ratio
        if points == 4:
            outline = [(-half, 0, 0), (-half * 0.1, w, bend), (half, 0, 0), (-half * 0.1, -w, bend)]
        else:
            outline = [(-half, 0, 0), (-half * 0.35, w, bend), (half * 0.35, w * 0.8, bend), (half, 0, 0), (half * 0.35, -w * 0.8, bend), (-half * 0.35, -w, bend)]
        ids = []
        for along, across, lift in outline:
            p = add(add(add(center, axis, along), wide, across), out, -lift * size)
            ids.append(self.vertex(p, normal, rgb, flex, tint))
        for i in range(1, len(ids) - 1):
            self.faces.append((ids[0], ids[i], ids[i + 1]))

    def tube(self, path, radii, rgb, sides=6, flex=(0.0, 0.0)):
        rings = []
        for i, p in enumerate(path):
            before, after = path[max(i - 1, 0)], path[min(i + 1, len(path) - 1)]
            along = unit(add(after, before, -1.0))
            side = unit(cross(along, (0, 0, 1) if abs(along[2]) < 0.9 else (1, 0, 0)))
            other = cross(along, side)
            t = i / max(len(path) - 1, 1)
            ring = []
            for k in range(sides):
                a = math.tau * k / sides
                n = add((side[0] * math.cos(a), side[1] * math.cos(a), side[2] * math.cos(a)), other, math.sin(a))
                ring.append(self.vertex(add(p, n, radii[i]), n, rgb, flex[0] + (flex[1] - flex[0]) * t))
            rings.append(ring)
        for low, high in zip(rings[:-1], rings[1:]):
            for k in range(sides):
                n = (k + 1) % sides
                self.faces += [(low[k], high[k], low[n]), (low[n], high[k], high[n])]

    def ball(self, center, radius, rgb, scale=(1, 1, 1), rings=5, sides=8, jitter=0.0, flex=0.0, tint=0.0, low_light=1.0, normal_from=None):
        """Une boule cabossée (le cœur d'un feuillage) ; low_light : son dessous, plus sombre."""
        rng = self.rng
        grid = []
        for i in range(rings + 1):
            v = math.pi * i / rings
            row = []
            for k in range(sides if 0 < i < rings else 1):
                a = math.tau * (k + 0.5 * (i % 2)) / sides
                d = (math.sin(v) * math.cos(a), math.cos(v), math.sin(v) * math.sin(a))
                r = radius * (1.0 + rng.uniform(-jitter, jitter))
                p = (center[0] + d[0] * r * scale[0], center[1] + d[1] * r * scale[1], center[2] + d[2] * r * scale[2])
                light = low_light + (1.0 - low_light) * (0.5 + 0.5 * d[1])
                normal = d if normal_from is None else mix(d, unit(add(p, normal_from, -1.0)), 0.5)
                row.append(self.vertex(p, normal, tuple(min(c * light, 1.0) for c in rgb), flex, tint))
            grid.append(row)
        for a, b in zip(grid[:-1], grid[1:]):
            for k in range(sides):
                n = (k + 1) % sides
                if len(a) == 1:
                    self.faces.append((a[0], b[n], b[k]))
                elif len(b) == 1:
                    self.faces.append((a[k], a[n], b[0]))
                else:
                    self.faces += [(a[k], a[n], b[k]), (a[n], b[n], b[k])]

    def leafy(self, center, radius, count, size, tones, scale=(1, 1, 1), low=-0.6, flex=0.3, tint=1.0, crown=None, ratio=0.6, points=4, depth=0.0):
        """Des feuilles plantées sur une boule, un peu ébouriffées."""
        rng = self.rng
        for _ in range(count):
            d = rand_dir(rng, low)
            r = radius * rng.uniform(0.96 - depth, 1.08)
            p = (center[0] + d[0] * r * scale[0], center[1] + d[1] * r * scale[1], center[2] + d[2] * r * scale[2])
            normal = d if crown is None else mix(d, unit(add(p, crown, -1.0)), 0.55)
            out = unit(add(d, rand_dir(rng), 0.55))
            tone = rng.choice(tones)
            light = 0.78 + 0.3 * (0.5 + 0.5 * d[1]) + rng.uniform(-0.05, 0.05)
            self.card(p, out, size * rng.uniform(0.75, 1.3), tuple(min(c * light, 1.0) for c in tone), normal, flex, tint, ratio, points=points)

    def blade(self, base, angle, height, width, lean, rgb_low, rgb_high, flex=1.0, normal=(0, 1, 0), tint=0.0):
        """Un brin d'herbe : trois points de large puis une pointe, qui se couche un peu."""
        c, s = math.cos(angle), math.sin(angle)
        side = (-s, 0, c)
        middle = add(add(base, (c, 0, s), lean * 0.35), (0, 1, 0), height * 0.6)
        tip = add(add(base, (c, 0, s), lean), (0, 1, 0), height)
        ids = [
            self.vertex(add(base, side, -width * 0.5), normal, rgb_low, 0.0, tint),
            self.vertex(add(base, side, width * 0.5), normal, rgb_low, 0.0, tint),
            self.vertex(add(middle, side, -width * 0.4), normal, mix(rgb_low, rgb_high, 0.6), flex * 0.4, tint),
            self.vertex(add(middle, side, width * 0.4), normal, mix(rgb_low, rgb_high, 0.6), flex * 0.4, tint),
            self.vertex(tip, normal, rgb_high, flex, tint),
        ]
        self.faces += [(ids[0], ids[2], ids[1]), (ids[1], ids[2], ids[3]), (ids[2], ids[4], ids[3])]

    def write(self, name):
        folder = os.path.join(OUT_DIR, name)
        os.makedirs(folder, exist_ok=True)
        count = len(self.points)
        chunks = [
            b"".join(struct.pack("<3f", *p) for p in self.points),
            b"".join(struct.pack("<3f", *n) for n in self.normals),
            b"".join(struct.pack("<4f", *c) for c in self.colors),
            b"".join(struct.pack("<2f", *u) for u in self.uvs),
            b"".join(struct.pack("<3I", *f) for f in self.faces),
        ]
        views, offset = [], 0
        for i, chunk in enumerate(chunks):
            views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(chunk), "target": 34963 if i == 4 else 34962})
            offset += len(chunk)
        low = [min(p[i] for p in self.points) for i in range(3)]
        high = [max(p[i] for p in self.points) for i in range(3)]
        accessors = [
            {"bufferView": 0, "componentType": 5126, "count": count, "type": "VEC3", "min": low, "max": high},
            {"bufferView": 1, "componentType": 5126, "count": count, "type": "VEC3"},
            {"bufferView": 2, "componentType": 5126, "count": count, "type": "VEC4"},
            {"bufferView": 3, "componentType": 5126, "count": count, "type": "VEC2"},
            {"bufferView": 4, "componentType": 5125, "count": len(self.faces) * 3, "type": "SCALAR"},
        ]
        document = {
            "asset": {"version": "2.0", "generator": "Minuit Pile, tools/garden/make_plants.py"},
            "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": name}],
            "materials": [{"name": "foliage", "pbrMetallicRoughness": {"roughnessFactor": 1.0, "metallicFactor": 0.0}, "doubleSided": True}],
            "meshes": [{"name": name, "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2, "TEXCOORD_0": 3}, "indices": 4, "material": 0}]}],
            "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": offset}],
        }
        text = json.dumps(document, separators=(",", ":")).encode("utf-8")
        text += b" " * (-len(text) % 4)
        binary = b"".join(chunks)
        with open(os.path.join(folder, name + ".glb"), "wb") as out:
            out.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(binary)))
            out.write(struct.pack("<I4s", len(text), b"JSON") + text)
            out.write(struct.pack("<I4s", len(binary), b"BIN\0") + binary)
        print("%-16s %5d triangles, %.2f x %.2f x %.2f m" % (name, len(self.faces), *(high[i] - low[i] for i in range(3))))


# --- Les couleurs ------------------------------------------------------------------------------

BARK = color("#5b4331")
BARK_PALE = color("#8b8474")
GREEN = [color("#4e7a3a"), color("#5f8c42"), color("#3f6a34")]
EVERGREEN = [color("#2f5a37"), color("#3c6b40"), color("#274c31")]
# Les morceaux teintés : presque blancs, la teinte de l'exemplaire fait la couleur.
TINTED = [(1.0, 1.0, 1.0), (0.86, 0.84, 0.8), (0.72, 0.68, 0.62)]


# --- Herbes et fleurs --------------------------------------------------------------------------

def grass_tuft(plant):
    for i in range(9):
        a = math.tau * i / 9 + plant.rng.uniform(-0.3, 0.3)
        r = plant.rng.uniform(0.0, 0.07)
        height = plant.rng.uniform(0.11, 0.21)
        plant.blade((r * math.cos(a), -0.02, r * math.sin(a)), a, height, 0.026, height * plant.rng.uniform(0.3, 0.7),
                    color("#587f35"), color("#7da348", plant.rng.uniform(0.82, 1.08)), tint=1.0)


def grass_tall(plant):
    """Une touffe d'herbes hautes, blondes, avec leurs épis."""
    for i in range(16):
        a = math.tau * i / 16 + plant.rng.uniform(-0.25, 0.25)
        r = plant.rng.uniform(0.0, 0.1)
        height = plant.rng.uniform(0.32, 0.62)
        plant.blade((r * math.cos(a), -0.02, r * math.sin(a)), a, height, 0.03, height * plant.rng.uniform(0.25, 0.6),
                    color("#7c8a3f"), color("#cdb468", plant.rng.uniform(0.85, 1.08)))
    for i in range(5):
        a = plant.rng.uniform(0, math.tau)
        top = (0.16 * math.cos(a), plant.rng.uniform(0.66, 0.82), 0.16 * math.sin(a))
        plant.tube([(0, 0, 0), mix((0, 0, 0), top, 0.6), top], [0.005, 0.004, 0.003], color("#b59a55"), sides=3, flex=(0.0, 1.0))
        plant.card(top, (math.cos(a + 1.5), 0.2, math.sin(a + 1.5)), 0.15, color("#dcc47e"), (0, 1, 0), 1.0, ratio=0.28, spin=0.0)


def leaves_low(plant, count, radius, height, tones, size=0.13, flex=0.25):
    for _ in range(count):
        a = plant.rng.uniform(0, math.tau)
        r = radius * math.sqrt(plant.rng.random())
        d = (math.cos(a), 0, math.sin(a))
        p = (d[0] * r, height * plant.rng.uniform(0.15, 1.0) * (1.0 - 0.45 * r / radius), d[2] * r)
        plant.card(p, add(d, (0, 1, 0), plant.rng.uniform(0.6, 1.6)), size * plant.rng.uniform(0.8, 1.25), plant.rng.choice(tones),
                   add(d, (0, 1, 0), 1.6), flex, ratio=0.5)


def flower_mum(plant):
    """Un coussin de chrysanthèmes : les fleurs de novembre."""
    plant.ball((0, 0.1, 0), 0.24, EVERGREEN[2], scale=(1, 0.75, 1), rings=4, sides=7, jitter=0.1)
    leaves_low(plant, 26, 0.29, 0.22, GREEN)
    for i in range(15):
        d = rand_dir(plant.rng, 0.15)
        center = (d[0] * 0.25, 0.1 + d[1] * 0.23, d[2] * 0.25)
        tone = plant.rng.choice(TINTED[:2])
        size = plant.rng.uniform(0.04, 0.055)
        plant.ball(center, size, tuple(c * 0.8 for c in tone), scale=(1, 0.7, 1), rings=3, sides=6, flex=0.35, tint=1.0)
        for k in range(6):
            a = math.tau * k / 6 + i
            side = unit(cross(d, (0.3, 1, 0.2)))
            other = cross(d, side)
            petal = add((side[0] * math.cos(a), side[1] * math.cos(a), side[2] * math.cos(a)), other, math.sin(a))
            plant.card(add(center, petal, size * 0.95), add(d, petal, 0.5), size * 1.25, tone, d, 0.35, 1.0, ratio=0.75)


def flower_aster(plant):
    """Des asters : de hautes tiges et des étoiles à cœur jaune."""
    leaves_low(plant, 22, 0.2, 0.3, GREEN, size=0.12)
    for i in range(11):
        a = math.tau * i / 11 + plant.rng.uniform(-0.3, 0.3)
        r = plant.rng.uniform(0.05, 0.24)
        top = (r * math.cos(a), plant.rng.uniform(0.34, 0.58), r * math.sin(a))
        plant.tube([(top[0] * 0.3, 0, top[2] * 0.3), top], [0.006, 0.004], GREEN[2], sides=3, flex=(0.0, 0.8))
        face = unit((math.cos(a) * 0.45, 1.0, math.sin(a) * 0.45))
        side = unit(cross(face, (0.2, 0.1, 1)))
        other = cross(face, side)
        for k in range(7):
            b = math.tau * k / 7
            petal = add((side[0] * math.cos(b), side[1] * math.cos(b), side[2] * math.cos(b)), other, math.sin(b))
            tone = plant.rng.choice(TINTED[:2])
            tip, base = add(top, petal, 0.062), add(top, petal, 0.012)
            across = unit(cross(face, petal))
            ids = [plant.vertex(base, face, tone, 0.8, 1.0), plant.vertex(add(mix(base, tip, 0.6), across, 0.017), face, tone, 0.8, 1.0),
                   plant.vertex(tip, face, tone, 0.8, 1.0), plant.vertex(add(mix(base, tip, 0.6), across, -0.017), face, tone, 0.8, 1.0)]
            plant.faces += [(ids[0], ids[1], ids[2]), (ids[0], ids[2], ids[3])]
        plant.ball(add(top, face, 0.006), 0.017, color("#e3b23a"), scale=(1, 0.7, 1), rings=3, sides=6, flex=0.8)


def rose(plant, center, out, size, flex=0.3):
    """Une rose : une boule et deux couronnes de pétales."""
    out = unit(out)
    plant.ball(center, size * 0.55, (0.72, 0.68, 0.68), rings=3, sides=6, flex=flex, tint=1.0)
    side = unit(cross(out, (0.31, 0.9, 0.2)))
    other = cross(out, side)
    for ring, (radius, lift, tone) in enumerate([(0.5, 0.35, 0.88), (0.85, 0.1, 1.0)]):
        for k in range(5):
            a = math.tau * (k + 0.5 * ring) / 5
            petal = add((side[0] * math.cos(a), side[1] * math.cos(a), side[2] * math.cos(a)), other, math.sin(a))
            plant.card(add(add(center, petal, size * radius), out, size * lift), add(out, petal, 0.9), size * 1.15, (tone, tone, tone), out, flex, 1.0, ratio=0.95)


def rose_bush(plant):
    for i in range(6):
        a = math.tau * i / 6 + 0.3
        plant.tube([(0, 0, 0), (0.12 * math.cos(a), 0.3, 0.12 * math.sin(a)), (0.27 * math.cos(a), 0.62, 0.27 * math.sin(a))], [0.016, 0.012, 0.006], color("#54452c"), sides=4, flex=(0.0, 0.3))
    plant.leafy((0, 0.55, 0), 0.34, 95, 0.12, GREEN, scale=(1, 0.95, 1), low=-0.75, flex=0.3, tint=0.0, points=6, depth=0.45)
    for i in range(12):
        d = rand_dir(plant.rng, -0.1)
        rose(plant, (d[0] * 0.36, 0.56 + d[1] * 0.35, d[2] * 0.36), d, plant.rng.uniform(0.05, 0.07))


def climbing_roses(plant):
    """Une brassée de rosier grimpant (1 m), à accrocher le long d'une arche."""
    plant.leafy((0, 0, 0), 0.24, 70, 0.12, GREEN, scale=(1, 2.1, 0.7), low=-1.0, flex=0.12, tint=0.0, points=6, depth=0.3)
    for i in range(8):
        d = rand_dir(plant.rng, -0.9)
        rose(plant, (d[0] * 0.25, d[1] * 0.5, d[2] * 0.19), d, plant.rng.uniform(0.045, 0.062), 0.12)


def fern(plant):
    for i in range(11):
        a = math.tau * i / 11 + plant.rng.uniform(-0.2, 0.2)
        length = plant.rng.uniform(0.4, 0.62)
        d = (math.cos(a), 0, math.sin(a))
        side = (-d[2], 0, d[0])
        tone = plant.rng.choice([color("#8a7a34"), color("#6d8038"), color("#a8702c")])
        for k in range(1, 9):
            t = k / 8.0
            p = add(add((0, 0, 0), d, length * t), (0, 1, 0), 0.46 * math.sin(t * 2.3) * length / 0.6)
            size = 0.17 * math.sin(math.pi * (0.15 + 0.82 * t))
            for s in (-1, 1):
                plant.card(add(p, side, s * size * 0.45), (d[0] * 0.3, 1, d[2] * 0.3), size, tone, add(d, (0, 1, 0), 1.5), t * 0.6, ratio=0.34, bend=0.02)


# --- Arbustes et haies -------------------------------------------------------------------------

def shrub_round(plant):
    """Un buis taillé en boule."""
    plant.ball((0, 0.48, 0), 0.47, EVERGREEN[2], scale=(1, 0.98, 1), rings=6, sides=10, jitter=0.03, low_light=0.6)
    plant.leafy((0, 0.48, 0), 0.49, 230, 0.11, EVERGREEN, low=-0.85, flex=0.06, tint=0.0)


def shrub_wild(plant):
    """Un arbuste libre, qui a pris les couleurs de l'automne."""
    for center, radius in [((0, 0.5, 0), 0.42), ((0.32, 0.38, 0.12), 0.32), ((-0.3, 0.42, -0.1), 0.34), ((0.05, 0.36, -0.34), 0.3), ((-0.08, 0.8, 0.05), 0.28)]:
        plant.ball(center, radius * 0.86, (0.5, 0.44, 0.38), rings=4, sides=7, jitter=0.1, flex=0.12, tint=1.0, low_light=0.55, normal_from=(0, 0.2, 0))
        plant.leafy(center, radius, 60, 0.15, TINTED, low=-0.6, flex=0.3, crown=(0, 0.2, 0))


def hedge_sprig(plant):
    """Des feuilles qui dépassent d'une haie taillée (0,6 m de long), à poser sur ses arêtes."""
    for i in range(22):
        p = (plant.rng.uniform(-0.34, 0.34), plant.rng.uniform(-0.03, 0.05), plant.rng.uniform(-0.07, 0.07))
        plant.card(p, add((0, 1, 0), rand_dir(plant.rng), 0.9), plant.rng.uniform(0.08, 0.13), plant.rng.choice(EVERGREEN), (0, 1, 0.25), 0.15)


def creeper(plant):
    """Une vigne vierge rouge (1,2 m), à plaquer contre un mur : le mur est derrière, vers +Z."""
    for i in range(5):
        x = plant.rng.uniform(-0.4, 0.4)
        plant.tube([(x, -0.6, -0.015), (x * 0.6 + plant.rng.uniform(-0.2, 0.2), 0.0, -0.02), (x * 0.9, 0.6, -0.015)], [0.012, 0.009, 0.006], color("#5a4030"), sides=3)
    for i in range(125):
        a, r = plant.rng.uniform(0, math.tau), 0.66 * math.sqrt(plant.rng.random())
        p = (r * math.cos(a), r * math.sin(a), plant.rng.uniform(-0.09, -0.03))
        plant.card(p, (plant.rng.uniform(-0.4, 0.4), plant.rng.uniform(0.0, 0.6), -1), plant.rng.uniform(0.12, 0.19), plant.rng.choice(TINTED), (0, 0.35, -1), 0.12, 1.0, ratio=0.85, points=6, spin=plant.rng.uniform(2.4, 3.9))


# --- Arbres ------------------------------------------------------------------------------------

def trunk(plant, height, radius, rgb, lean=0.12, branches=5, spread=1.4, start=0.55, rise=1.2):
    rng = plant.rng
    path, radii = [], []
    for i in range(6):
        t = i / 5.0
        path.append((lean * math.sin(t * 2.6), height * t, lean * 0.6 * math.sin(t * 3.4 + 1.0) - lean * 0.5))
        radii.append(radius * (1.0 - 0.62 * t))
    plant.tube([add(path[0], (0, -0.15, 0))] + path, [radius * 1.55] + [radius * 1.28] + radii[1:], rgb, sides=8)
    for k in range(5):
        # Les racines qui affleurent.
        a = math.tau * k / 5 + 0.4
        d = (math.cos(a), 0, math.sin(a))
        plant.tube([add(add(path[0], d, radius * 0.8), (0, 1, 0), radius * 1.3), add(add(path[0], d, radius * 1.8), (0, 1, 0), radius * 0.3), add(add(path[0], d, radius * 2.9), (0, 1, 0), -0.05)],
                   [radius * 0.42, radius * 0.32, radius * 0.12], rgb, sides=5)
    tips = []
    for k in range(branches):
        a = math.tau * k / branches + rng.uniform(-0.3, 0.3)
        base = path[2 + k % 3]
        base = (base[0], height * (start + 0.4 * k / branches), base[2])
        out = spread * rng.uniform(0.8, 1.15)
        tip = (base[0] + out * math.cos(a), base[1] + rise * rng.uniform(0.7, 1.2), base[2] + out * math.sin(a))
        middle = add(mix(base, tip, 0.5), (0, -0.12, 0))
        plant.tube([base, middle, tip], [radius * 0.42, radius * 0.3, radius * 0.14], rgb, sides=5)
        tips.append(tip)
    return path, tips


def crown(plant, blobs, leaves, size, middle, core=0.5, scale=(1, 0.85, 1)):
    for center, radius in blobs:
        plant.ball(center, radius * 0.88, (core, core * 0.92, core * 0.82), scale=scale, rings=4, sides=8, jitter=0.1, flex=0.05, tint=1.0, low_light=0.55, normal_from=middle)
        plant.leafy(center, radius, int(leaves * radius * radius), size, TINTED, scale=scale, low=-0.75, flex=0.35, crown=middle, ratio=0.66, points=6)


def tree_oak(plant):
    """Un grand feuillu à la couronne large (7 m)."""
    path, tips = trunk(plant, 4.2, 0.24, BARK, branches=6, spread=1.5)
    middle = (0, 4.6, 0)
    blobs = [((0, 5.9, 0), 1.25)]
    for tip in tips:
        blobs.append(((tip[0] * 1.05, tip[1] + 0.35, tip[2] * 1.05), plant.rng.uniform(1.0, 1.25)))
    for k in range(4):
        a = math.tau * k / 4 + 0.6
        blobs.append(((0.95 * math.cos(a), 5.3 + 0.25 * (k % 2), 0.95 * math.sin(a)), 1.05))
    crown(plant, blobs, 52, 0.36, middle)


def tree_linden(plant):
    """Un tilleul d'allée, haut et ovale (8 m)."""
    path, tips = trunk(plant, 5.4, 0.2, BARK, lean=0.06, branches=6, spread=1.0, start=0.45, rise=1.3)
    middle = (0, 5.2, 0)
    blobs = [((0, 7.3, 0), 0.85), ((0.2, 6.6, 0.15), 1.1)]
    for level, (y, r, count) in enumerate([(3.7, 1.0, 4), (4.7, 1.15, 5), (5.8, 0.85, 4)]):
        for k in range(count):
            a = math.tau * (k + 0.5 * (level % 2)) / count + 0.2
            blobs.append(((r * math.cos(a), y + plant.rng.uniform(-0.2, 0.2), r * math.sin(a)), plant.rng.uniform(0.85, 1.0)))
    crown(plant, blobs, 50, 0.32, middle)


def tree_birch(plant):
    """Un bouleau : tronc clair, feuillage léger qu'on voit au travers (7 m)."""
    for shift, height, lean in [((0, 0, 0), 6.0, 0.22), ((0.35, 0, 0.18), 5.0, -0.3)]:
        path = [(shift[0] + lean * math.sin(t * 2.4), height * t, shift[2] + lean * 0.5 * t) for t in (0, 0.2, 0.4, 0.6, 0.8, 1.0)]
        plant.tube(path, [0.13, 0.105, 0.09, 0.07, 0.05, 0.025], color("#d9d3c3"), sides=7)
        for k in range(9):
            t = plant.rng.uniform(0.05, 0.75)
            a = plant.rng.uniform(0, math.tau)
            i = int(t * 5)
            p = mix(path[i], path[i + 1], t * 5 - i)
            r = 0.13 * (1.0 - 0.72 * t)
            plant.card(add(p, (math.cos(a), 0, math.sin(a)), r * 1.04), (math.cos(a), 0, math.sin(a)), 0.11, color("#3a3630"), (math.cos(a), 0, math.sin(a)), ratio=0.3, spin=math.pi / 2, bend=0.0)
        for k in range(11):
            t = 0.5 + 0.48 * k / 10.0
            i = min(int(t * 5), 4)
            p = mix(path[i], path[i + 1], t * 5 - i)
            a = k * 2.4 + shift[0]
            out = 1.35 * (1.12 - t)
            tip = add(p, (math.cos(a) * out, 0.35, math.sin(a) * out))
            plant.tube([p, tip], [0.022, 0.008], color("#8b7d6a"), sides=3, flex=(0.0, 0.2))
            size = 0.62 * (1.15 - 0.45 * t)
            plant.ball(tip, size * 0.8, (0.62, 0.57, 0.5), scale=(1, 0.9, 1), rings=5, sides=9, jitter=0.12, flex=0.2, tint=1.0, low_light=0.6, normal_from=(0, 3.6, 0))
            plant.leafy(tip, size, 22, 0.24, TINTED, scale=(1, 1.0, 1), low=-1.0, flex=0.5, crown=(0, 3.6, 0), points=6, ratio=0.66)


def tree_pine(plant):
    """Un sapin sombre, en étages (9 m)."""
    plant.tube([(0, -0.15, 0), (0, 3.0, 0), (0, 8.6, 0)], [0.26, 0.18, 0.03], BARK, sides=7)
    for level in range(9):
        t = level / 8.0
        y, radius = 1.3 + 7.0 * t, 1.95 * (1.0 - t) ** 0.85 + 0.16
        sides = 11
        shift = plant.rng.uniform(0, math.tau)
        top = plant.vertex((0, y + 1.0 - 0.35 * t, 0), (0, 1, 0), EVERGREEN[1], 0.05)
        ring = []
        for k in range(sides * 2):
            a = math.tau * k / (sides * 2) + shift
            r = radius * (1.0 if k % 2 == 0 else 0.68) * plant.rng.uniform(0.93, 1.07)
            d = (math.cos(a), 0, math.sin(a))
            tone = plant.rng.choice(EVERGREEN)
            ring.append(plant.vertex((d[0] * r, y - (0.32 if k % 2 == 0 else 0.1), d[2] * r), add(d, (0, 1, 0), 0.55), tone, 0.2))
        under = plant.vertex((0, y + 0.25, 0), (0, -1, 0), tuple(c * 0.4 for c in EVERGREEN[2]), 0.0)
        for k in range(len(ring)):
            n = (k + 1) % len(ring)
            plant.faces += [(top, ring[n], ring[k]), (under, ring[k], ring[n])]
        for k in range(16):
            a = plant.rng.uniform(0, math.tau)
            r = radius * plant.rng.uniform(0.45, 0.95)
            d = (math.cos(a), 0, math.sin(a))
            plant.card((d[0] * r, y + (1.0 - r / radius) * 0.9 - 0.12, d[2] * r), add(d, (0, 1, 0), 0.9), 0.34, plant.rng.choice(EVERGREEN), add(d, (0, 1, 0), 0.6), 0.2, ratio=0.45)


# --- Feuilles mortes ---------------------------------------------------------------------------

def leaf_scatter(plant):
    """Des feuilles tombées sur 1,2 m."""
    for _ in range(16):
        a, r = plant.rng.uniform(0, math.tau), 0.62 * math.sqrt(plant.rng.random())
        plant.card((r * math.cos(a), plant.rng.uniform(0.012, 0.03), r * math.sin(a)), add((0, 1, 0), rand_dir(plant.rng), 0.18), plant.rng.uniform(0.08, 0.13),
                   plant.rng.choice(TINTED), (0, 1, 0), 0.0, 1.0, ratio=0.7, points=6)


def leaf_pile(plant):
    """Un tas de feuilles ratissées."""
    plant.ball((0, 0.02, 0), 0.62, (0.5, 0.44, 0.38), scale=(1, 0.5, 0.9), rings=5, sides=10, jitter=0.05, tint=1.0, low_light=0.7)
    for _ in range(170):
        d = rand_dir(plant.rng, 0.0)
        plant.card((d[0] * 0.63, 0.02 + d[1] * 0.32, d[2] * 0.57), add(d, rand_dir(plant.rng), 0.6), plant.rng.uniform(0.1, 0.15), plant.rng.choice(TINTED), add(d, (0, 1, 0), 0.6), 0.04, 1.0, ratio=0.7, points=6)
    for _ in range(26):
        a, r = plant.rng.uniform(0, math.tau), plant.rng.uniform(0.6, 1.0)
        plant.card((r * math.cos(a), 0.02, r * 0.9 * math.sin(a)), add((0, 1, 0), rand_dir(plant.rng), 0.2), 0.11, plant.rng.choice(TINTED), (0, 1, 0), 0.0, 1.0, ratio=0.7, points=6)


PLANTS = [grass_tuft, grass_tall, flower_mum, flower_aster, rose_bush, climbing_roses, fern, shrub_round, shrub_wild, hedge_sprig,
          creeper, tree_oak, tree_linden, tree_birch, tree_pine, leaf_scatter, leaf_pile]

if __name__ == "__main__":
    wanted = sys.argv[1:]
    for number, make in enumerate(PLANTS):
        if not wanted or make.__name__ in wanted:
            item = Plant(1937 + number)
            make(item)
            item.write(make.__name__)
