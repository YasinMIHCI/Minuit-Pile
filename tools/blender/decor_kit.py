"""Outils des modèles de décor détaillés (étape 8.7, lots 2 et suivants).

Ce que ce fichier ajoute aux briques de make_props.py :
  - Canvas : une image peinte par le script (cartes à jouer, marqueterie, galons, filets dorés) ;
  - des matières peintes (bois veiné, marbre, métal avec ses reflets, tissu) ;
  - sweep, cloth : une moulure qui suit un chemin, une nappe avec ses plis ;
  - bake : tout est « cuit » dans une seule texture par modèle, avec les creux assombris et les
    arêtes éclaircies, comme les textures des modèles faits par une IA.

Espace de travail : celui de make_decor_raw.py (x à droite, y en haut, le devant vers +Z), en mètres.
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

# Matière : [finition, poids dans la texture, fabrique de la couleur, réglages]
FINISHES = {
    # finition : (rugosité, métal, opacité) du matériau final (voir ToonMaterial.gloss_for).
    "matte": (0.75, 0.0, 1.0),
    "satin": (0.45, 0.0, 1.0),
    "gloss": (0.3, 0.0, 1.0),
    "metal": (0.4, 0.6, 1.0),
    "glass": (0.1, 0.0, 0.3),
    "glow_red": (0.3, 0.0, 1.0),
    "glow_amber": (0.3, 0.0, 1.0),
}
# Les finitions qui ont leur propre lumière : (couleur, force).
GLOWS = {"glow_red": ("#7a0a08", 0.75), "glow_amber": ("#ff9a3c", 0.55)}
_INFO = {}


# --- Image peinte ------------------------------------------------------------------------------

def rgb(value):
    return np.array(kit.hex_color(value), dtype=np.float32)


class Canvas:
    """Une image en mètres, l'origine en bas à gauche (ou en x0, y0)."""

    def __init__(self, width, height, color, density=600, x0=0.0, y0=0.0):
        self.width, self.height, self.x0, self.y0, self.density = width, height, x0, y0, density
        w, h = max(int(width * density), 4), max(int(height * density), 4)
        rows, cols = np.mgrid[0:h, 0:w].astype(np.float32)
        self.x = x0 + (cols + 0.5) / w * width
        self.y = y0 + (rows + 0.5) / h * height
        self.data = np.empty((h, w, 3), dtype=np.float32)
        self.data[:] = rgb(color)

    def cover(self, mask, color):
        """Pose une couleur là où mask vaut 1 (0 à 1 sur les bords)."""
        self.data += (rgb(color) - self.data) * np.clip(mask, 0, 1)[..., None]

    def shade(self, factor):
        self.data *= factor[..., None]

    def edge(self, distance):
        """Une distance signée (négative dedans) devient un masque lissé sur un pixel."""
        return np.clip(0.5 - distance * self.density, 0, 1)

    def line(self, points, width, color, closed=False):
        points = list(points)
        if closed:
            points.append(points[0])
        for (ax, ay), (bx, by) in zip(points[:-1], points[1:]):
            # Seulement les pixels autour du trait : l'image entière serait bien trop lente.
            reach = width / 2 + 2.0 / self.density
            window = self.window(min(ax, bx) - reach, min(ay, by) - reach, max(ax, bx) + reach, max(ay, by) + reach)
            x, y = self.x[window], self.y[window]
            dx, dy = bx - ax, by - ay
            s = np.clip(((x - ax) * dx + (y - ay) * dy) / max(dx * dx + dy * dy, 1e-12), 0, 1)
            nearest = np.hypot(x - ax - s * dx, y - ay - s * dy)
            self.data[window] += (rgb(color) - self.data[window]) * self.edge(nearest - width / 2)[..., None]

    def window(self, x0, y0, x1, y1):
        """Les lignes et colonnes de l'image qui couvrent ce rectangle."""
        h, w = self.x.shape
        a, b = int((x0 - self.x0) / self.width * w), int((x1 - self.x0) / self.width * w) + 1
        c, d = int((y0 - self.y0) / self.height * h), int((y1 - self.y0) / self.height * h) + 1
        return slice(min(max(c, 0), h), min(max(d, 0), h)), slice(min(max(a, 0), w), min(max(b, 0), w))

    def rect(self, x0, y0, x1, y1, color, radius=0.0, turn=0.0):
        cx, cy, hw, hh = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2, (y1 - y0) / 2
        c, s = math.cos(turn), math.sin(turn)
        px, py = self.x - cx, self.y - cy
        qx, qy = np.abs(px * c + py * s) - hw + radius, np.abs(-px * s + py * c) - hh + radius
        d = np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - radius
        self.cover(self.edge(d), color)

    def disc(self, cx, cy, radius, color, inner=0.0):
        r = np.hypot(self.x - cx, self.y - cy)
        self.cover(self.edge(r - radius) * (1.0 if inner <= 0 else 1 - self.edge(r - inner)), color)

    def poly(self, points, color):
        """Un polygone quelconque."""
        inside = np.zeros(self.x.shape, dtype=bool)
        n = len(points)
        for i in range(n):
            (ax, ay), (bx, by) = points[i], points[(i + 1) % n]
            if ay == by:
                continue
            crosses = (ay > self.y) != (by > self.y)
            inside ^= crosses & (self.x < (bx - ax) * (self.y - ay) / (by - ay) + ax)
        self.cover(inside.astype(np.float32), color)

    def grain(self, along="y", strength=0.12, scale=1.0, seed=1):
        """Des veines de bois peintes par-dessus les couleurs."""
        rng = np.random.default_rng(seed)
        a, b = (self.y, self.x) if along == "y" else (self.x, self.y)
        wave = np.zeros_like(a)
        for k in range(9):
            f = rng.uniform(25, 260) / scale
            wave += np.sin(b * f + 2.4 * np.sin(a * rng.uniform(1.0, 4.5) / scale + rng.uniform(0, 6.28)) + rng.uniform(0, 6.28)) / (1 + f * 0.006)
        self.shade(1 + strength * wave / 3.2)

    def image(self, name):
        h, w = self.data.shape[:2]
        image = bpy.data.images.new(name, w, h, alpha=False)
        pixels = np.ones((h, w, 4), dtype=np.float32)
        pixels[..., :3] = np.clip(self.data, 0, 1)
        image.pixels.foreach_set(pixels.ravel())
        image.update()
        image.pack()
        return image


# --- Matières ----------------------------------------------------------------------------------

class Nodes:
    """Petit raccourci pour écrire des matériaux Blender à nœuds."""

    def __init__(self, material):
        self.tree = material.node_tree
        self.tree.nodes.clear()

    def node(self, kind, inputs=None, **settings):
        node = self.tree.nodes.new(kind)
        for key, value in settings.items():
            setattr(node, key, value)
        for key, value in (inputs or {}).items():
            socket = node.inputs[key]
            if isinstance(value, bpy.types.NodeSocket):
                self.tree.links.new(value, socket)
            else:
                socket.default_value = value
        return node

    def math(self, operation, a, b=0.0, c=0.0):
        return self.node("ShaderNodeMath", {0: a, 1: b, 2: c}, operation=operation).outputs[0]

    def mix(self, factor, a, b, blend="MIX"):
        node = self.node("ShaderNodeMix", data_type="RGBA", blend_type=blend, clamp_factor=True)
        for index, value in ((0, factor), (6, a), (7, b)):
            if isinstance(value, bpy.types.NodeSocket):
                self.tree.links.new(value, node.inputs[index])
            else:
                node.inputs[index].default_value = value
        return node.outputs[2]

    def ramp(self, factor, stops, interpolation="LINEAR"):
        node = self.node("ShaderNodeValToRGB", {0: factor})
        ramp = node.color_ramp
        ramp.interpolation = interpolation
        while len(ramp.elements) < len(stops):
            ramp.elements.new(0.5)
        for element, (position, value) in zip(ramp.elements, stops):
            element.position = position
            element.color = value if isinstance(value, tuple) else (value, value, value, 1.0)
        return node.outputs[0]

    def position(self):
        return self.node("ShaderNodeNewGeometry").outputs["Position"]

    def stretched(self, scale):
        return self.node("ShaderNodeVectorMath", {0: self.position(), 1: scale}, operation="MULTIPLY").outputs[0]

    def noise(self, scale, detail=3.0, vector=None, distortion=0.0, roughness=0.5):
        return self.node("ShaderNodeTexNoise", {"Vector": vector or self.position(), "Scale": scale, "Detail": detail,
                                                "Distortion": distortion, "Roughness": roughness}).outputs[0]


def linear(value):
    return (*[kit.srgb_to_linear(c) for c in kit.hex_color(value)], 1.0)


def define(name, finish, color, weight=1.0, cavity=1.0, edges=0.35, reach=None):
    """Déclare une matière : color(nodes) rend la prise de la couleur."""
    material = bpy.data.materials.new(name)
    material.use_fake_user = True
    material.use_nodes = True
    kit._MATERIALS[name] = material
    _INFO[name] = {"finish": finish, "color": color, "weight": weight, "cavity": cavity, "edges": edges, "reach": reach}


def plain(name, value, finish="matte", variation=0.06, **options):
    def color(n):
        tone = n.ramp(n.noise(9.0), [(0.3, 1.0 - variation), (0.7, 1.0 + variation)])
        return n.mix(1.0, linear(value), tone, "MULTIPLY")
    define(name, finish, color, **options)


def wood(name, dark, light, axis="x", finish="satin", scale=1.0, **options):
    """Bois veiné dans le sens de axis (x, y en haut, z en profondeur)."""
    long, wide = 1.6 / scale, 22.0 / scale
    stretch = {"x": (long, wide, wide), "z": (wide, long, wide), "y": (wide, wide, long)}[axis]

    def color(n):
        grain = n.noise(1.0, 5.0, n.stretched(stretch), 1.2, 0.6)
        fine = n.noise(1.0, 2.0, n.stretched(tuple(s * 5 for s in stretch)))
        value = n.math("ADD", n.math("MULTIPLY", grain, 0.75), n.math("MULTIPLY", fine, 0.25))
        return n.ramp(value, [(0.34, linear(dark)), (0.62, linear(light))])
    define(name, finish, color, **options)


def marble(name, base, second, vein, scale=1.0, finish="gloss", bold=0.9, **options):
    """Marbre : des nuages, quelques larges veines en biais et de fines veines nettes."""
    def color(n):
        cloud = n.ramp(n.noise(3.4 * scale, 5.0, None, 0.4), [(0.3, linear(second)), (0.68, linear(base))])

        def veins(direction, frequency, waves, width, strength):
            along = n.node("ShaderNodeVectorMath", {0: n.position(), 1: direction}, operation="DOT_PRODUCT").outputs[1]
            drift = n.math("MULTIPLY", n.noise(waves * scale, 4.0, None, 0.0, 0.6), 1.5)
            phase = n.math("FRACT", n.math("ADD", n.math("MULTIPLY", along, frequency * scale), drift))
            distance = n.math("ABSOLUTE", n.math("SUBTRACT", phase, 0.5))
            # La veine s'épaissit et s'efface par endroits.
            body = n.math("MULTIPLY", n.ramp(n.noise(5.0 * scale, 2.0), [(0.35, 0.12), (0.65, 1.0)]), width)
            soft = n.math("SUBTRACT", 1.0, n.math("DIVIDE", distance, body))
            return n.math("MULTIPLY", n.ramp(soft, [(0.0, 0.0), (0.45, 0.8), (0.7, 1.0)]), strength)
        broad = veins((0.55, 0.45, -1.0), 2.6, 2.2, 0.085, bold)
        fine = veins((-0.7, 0.5, -0.8), 5.0, 3.0, 0.022, bold * 0.75)
        thin = veins((0.9, -0.6, 0.35), 6.5, 4.0, 0.016, bold * 0.5)
        return n.mix(n.math("MAXIMUM", n.math("MAXIMUM", broad, fine), thin), cloud, linear(vein))
    define(name, finish, color, **options)


def metal(name, value, contrast=1.0, finish="metal", **options):
    """Métal : le reflet d'une pièce imaginaire peint selon l'orientation de chaque face."""
    def color(n):
        axes = n.node("ShaderNodeSeparateXYZ", {0: n.node("ShaderNodeNewGeometry").outputs["Normal"]})
        height = n.math("MULTIPLY_ADD", axes.outputs[2], 0.5, 0.5)

        def soft(v):
            return 1.0 + (v - 1.0) * contrast
        vertical = n.ramp(height, [(0.0, soft(0.4)), (0.28, soft(0.3)), (0.41, soft(0.56)), (0.5, soft(0.8)), (0.58, soft(1.05)),
                                   (0.68, soft(0.62)), (0.85, soft(0.85)), (1.0, soft(1.1))])
        around = n.math("ARCTAN2", axes.outputs[0], axes.outputs[1])
        waves = n.math("ADD", n.math("SINE", n.math("MULTIPLY_ADD", around, 3.0, 0.9)), n.math("SINE", n.math("MULTIPLY_ADD", around, 5.0, 2.0)))
        bands = n.math("MULTIPLY_ADD", waves, 0.17 * contrast, 1.0)
        brushed = n.ramp(n.noise(14.0, 3.0), [(0.3, 0.95), (0.7, 1.05)])
        tone = n.mix(1.0, vertical, brushed, "MULTIPLY")
        tone = n.mix(1.0, tone, n.node("ShaderNodeCombineColor", {0: bands, 1: bands, 2: bands}).outputs[0], "MULTIPLY")
        return n.mix(1.0, linear(value), tone, "MULTIPLY")
    define(name, finish, color, **options)


def painted(name, canvas, axis="z", finish="matte", repeat=False, **options):
    """Une image peinte, projetée : "z" de face, "y" du dessus, "x" de côté, "uv" le long d'un contour."""
    made = {}

    def color(n):
        # L'image n'est peinte que si un modèle s'en sert (canvas est la fonction qui la peint).
        if not made:
            made["canvas"] = canvas()
            made["image"] = made["canvas"].image(name)
        c, image = made["canvas"], made["image"]
        if axis == "uv":
            source = n.node("ShaderNodeUVMap", uv_map="src").outputs[0]
        else:
            source = n.position()
        parts = n.node("ShaderNodeSeparateXYZ", {0: source}).outputs
        u, v = {"uv": (parts[0], parts[1]), "z": (parts[0], parts[2]), "y": (parts[0], parts[1]),
                "x": (parts[1], parts[2])}[axis]
        vector = n.node("ShaderNodeCombineXYZ", {0: n.math("DIVIDE", n.math("SUBTRACT", u, c.x0), c.width),
                                                 1: n.math("DIVIDE", n.math("SUBTRACT", v, c.y0), c.height)})
        return n.node("ShaderNodeTexImage", {0: vector.outputs[0]}, image=image,
                      extension="REPEAT" if repeat else "EXTEND").outputs[0]
    define(name, finish, color, **options)


def glass(name, value, alpha):
    """Verre : une couleur transparente, sans texture."""
    kit._MATERIALS[name] = None
    material = bpy.data.materials.new(name)
    material.use_fake_user = True
    material.use_nodes = True
    kit._MATERIALS[name] = material
    _INFO[name] = {"finish": "glass", "value": value, "alpha": alpha}


# --- Formes ------------------------------------------------------------------------------------

def sweep(path, section, material, normal=(0, 0, 1), closed=False, scales=None, bevel=0.0):
    """Une section [(u, v), ...] qui suit un chemin plat. normal : la perpendiculaire au plan du chemin ;
    v la suit, u part sur le côté (vers l'extérieur d'un contour antihoraire). Coins d'onglet."""
    normal = Vector(normal).normalized()
    path = [Vector(p) for p in path]
    n = len(path)
    bm = bmesh.new()
    rings = []
    for i, p in enumerate(path):
        before = (p - path[i - 1]) if (closed or i > 0) else None
        after = (path[(i + 1) % n] - p) if (closed or i < n - 1) else None
        before = (before or after).normalized()
        after = (after or before).normalized()
        s0, s1 = before.cross(normal), after.cross(normal)
        side = (s0 + s1).normalized()
        side = side / max(side.dot(s0), 0.35)
        su, sv = scales[i] if scales else (1.0, 1.0)
        rings.append([bm.verts.new(p + side * u * su + normal * v * sv) for u, v in section])
    m = len(section)
    for i in range(n if closed else n - 1):
        a, b = rings[i], rings[(i + 1) % n]
        for k in range(m):
            j = (k + 1) % m
            bm.faces.new((a[k], a[j], b[j], b[k]))
    if not closed:
        bm.faces.new(rings[0])
        bm.faces.new(list(reversed(rings[-1])))
    return kit._add(bm, material, kit.godot_matrix(), bevel, recalc=True)


def bar(width, height):
    """Une section rectangulaire centrée."""
    return [(-width / 2, -height / 2), (width / 2, -height / 2), (width / 2, height / 2), (-width / 2, height / 2)]


def rail(outline, y, width, height, material):
    """Un rail rectangulaire fermé qui suit un contour horizontal [(x, z), ...]."""
    return sweep([(x, y, z) for x, z in outline], bar(width, height), material, (0, -1, 0), closed=True)


def spline(points, steps=6, closed=False):
    """Des points intermédiaires sur une courbe lisse (Catmull-Rom), en 2D ou en 3D."""
    points = [np.array(p, dtype=float) for p in points]
    n = len(points)
    out = []
    for i in range(n if closed else n - 1):
        if closed:
            a, b, c, d = points[i - 1], points[i], points[(i + 1) % n], points[(i + 2) % n]
        else:
            b, c = points[i], points[i + 1]
            a = points[i - 1] if i > 0 else 2 * b - c
            d = points[i + 2] if i + 2 < n else 2 * c - b
        for k in range(steps):
            t = k / steps
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3)))
    if not closed:
        out.append(tuple(points[-1]))
    return out


def grid_surface(rows, material, uvs=None, closed=False, bevel=0.0):
    """Une surface faite de rangées de points. uvs : les coordonnées (en mètres) dans l'image peinte."""
    bm = bmesh.new()
    layer = bm.loops.layers.uv.new("src")
    verts = [[bm.verts.new(p) for p in row] for row in rows]
    count = len(rows[0])
    for i in range(len(rows) - 1):
        for k in range(count if closed else count - 1):
            m = (k + 1) % count
            face = bm.faces.new((verts[i][k], verts[i][m], verts[i + 1][m], verts[i + 1][k]))
            if uvs:
                for loop, (a, b) in zip(face.loops, ((i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k))):
                    loop[layer].uv = uvs[a][b]
    return kit._add(bm, material, kit.godot_matrix(), bevel, recalc=False)


def wrap(outline, y0, y1, material, bevel=0.0):
    """Les côtés d'un contour horizontal, avec l'image peinte déroulée autour (u : longueur, v : hauteur)."""
    n = len(outline)
    along = [0.0]
    for k in range(n):
        a, b = outline[k], outline[(k + 1) % n]
        along.append(along[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
    rows = [[(x, y, z) for x, z in outline] for y in (y0, y1)]
    obj = grid_surface(rows, material, [[(s, y) for s in along] for y in (y0, y1)], closed=True)
    return obj, along


def outline_at(outline, along):
    """Le point et la normale (vers l'extérieur) d'un contour fermé, à la distance along."""
    n = len(outline)
    total = 0.0
    for k in range(n):
        a, b = outline[k], outline[(k + 1) % n]
        length = math.hypot(b[0] - a[0], b[1] - a[1])
        if along <= total + length or k == n - 1:
            t = 0.0 if length == 0 else min(max((along - total) / length, 0), 1)
            return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t), ((b[1] - a[1]) / max(length, 1e-9), -(b[0] - a[0]) / max(length, 1e-9))
        total += length
    return outline[0], (0, 0)


def perimeter(outline):
    return sum(math.hypot(outline[(k + 1) % len(outline)][0] - p[0], outline[(k + 1) % len(outline)][1] - p[1])
               for k, p in enumerate(outline))


def cloth(outline, height, material, folds, depth, flare, corners=(), corner_flare=0.0, count=120, hem=0.0, seed=3):
    """Une nappe jusqu'au sol. outline : le bord du plateau ; folds : nombre de plis ; corners : où
    (en longueur) la nappe tombe en pointe. Rend la longueur du tour et l'ombre des plis (pour la peindre)."""
    rng = np.random.default_rng(seed)
    total = perimeter(outline)
    phases = rng.uniform(-0.5, 0.5, folds)
    depths = rng.uniform(0.65, 1.2, folds)

    def fold(s):
        k = s / total * folds
        i = int(k) % folds
        t = k - int(k)
        a = depths[i] * (1 - t) + depths[(i + 1) % folds] * t
        shift = phases[i] * (1 - t) + phases[(i + 1) % folds] * t
        return a * math.cos(2 * math.pi * (k + shift * 0.5))

    levels = (0.0, 0.012, 0.05, 0.14, 0.3, 0.5, 0.75, 1.0)
    rows, uvs = [], []
    # La courbure entre le plateau et le tombant.
    for inset, drop in ((0.014, 0.0), (0.004, 0.004)):
        row = []
        for j in range(count):
            (x, z), (nx, nz) = outline_at(outline, total * j / count)
            row.append((x - nx * inset, height - drop, z - nz * inset))
        rows.append(row)
        uvs.append([(total * j / count, height - drop) for j in range(count + 1)])
    for t in levels[1:]:
        row = []
        for j in range(count):
            s = total * j / count
            (x, z), (nx, nz) = outline_at(outline, s)
            ease = t ** 0.75
            corner = sum(math.exp(-(min(abs(s - c), total - abs(s - c)) / 0.11) ** 2) for c in corners)
            out = flare * ease + depth * t ** 0.6 * fold(s) + corner_flare * corner * t
            # Aux angles, la normale saute : on pousse en diagonale depuis le centre.
            if corner > 0.02:
                length = math.hypot(x, z)
                mix = min(corner, 1.0)
                nx, nz = nx * (1 - mix) + x / length * mix, nz * (1 - mix) + z / length * mix
            y = height * (1 - t) + hem * t * (0.5 - 0.5 * fold(s)) * (1 - min(corner, 1.0))
            row.append((x + nx * out, max(y, 0.002), z + nz * out))
        rows.append(row)
        uvs.append([(total * j / count, height * (1 - t)) for j in range(count + 1)])
    grid_surface(rows, material, uvs, closed=True)
    # Le dessus.
    kit.extrude([(x - outline_at(outline, 0)[1][0] * 0, z) for x, z in [(p[0], p[2]) for p in rows[0]]],
                height - 0.004, height, "y", material + "_top")
    return total, fold


def lathe(profile, material, center=(0, 0, 0), sides=20, **options):
    return kit.lathe(profile, material, center, sides, **options)


# --- Cuisson -------------------------------------------------------------------------------------

def wire(name, reach, bevel, target=None):
    """Branche une matière pour la cuisson : sa couleur, plus sombre dans les creux, plus claire aux arêtes."""
    info = _INFO[name]
    material = kit._MATERIALS[name]
    n = Nodes(material)
    color = info["color"](n)
    ao = n.node("ShaderNodeAmbientOcclusion", {"Distance": info["reach"] or reach}, samples=12).outputs["AO"]
    low = 1.0 - 0.62 * info["cavity"]
    shade = n.ramp(ao, [(0.0, low), (0.35, low + (1 - low) * 0.42), (0.8, 1.0)])
    color = n.mix(1.0, color, shade, "MULTIPLY")
    if info["edges"] > 0.0 and bevel > 0.0:
        round_normal = n.node("ShaderNodeBevel", {"Radius": bevel}, samples=6).outputs[0]
        true_normal = n.node("ShaderNodeNewGeometry").outputs["Normal"]
        dot = n.node("ShaderNodeVectorMath", {0: round_normal, 1: true_normal}, operation="DOT_PRODUCT").outputs[1]
        worn = n.math("MULTIPLY", n.ramp(n.math("SUBTRACT", 1.0, dot), [(0.02, 0.0), (0.2, 1.0)]), info["edges"])
        # Seulement les arêtes ouvertes : dans un creux, l'ombre l'emporte.
        worn = n.math("MULTIPLY", worn, n.ramp(ao, [(0.55, 0.0), (0.8, 1.0)]))
        color = n.mix(worn, color, n.mix(0.55, color, (1.0, 0.97, 0.9, 1.0)))
    emission = n.node("ShaderNodeEmission", {0: color})
    n.node("ShaderNodeOutputMaterial", {0: emission.outputs[0]})
    if target is not None:
        n.tree.nodes.active = n.node("ShaderNodeTexImage", image=target)


def unwrap(obj, texture, angle=62.0, margin=3):
    """Déplie le modèle pour sa texture finale. Les matières qui comptent prennent plus de place."""
    mesh = obj.data
    layer = mesh.uv_layers.get("bake") or mesh.uv_layers.new(name="bake")
    mesh.uv_layers.active = layer
    layer.active_render = True
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(angle), island_margin=0.0, area_weight=0.0, correct_aspect=True)
    bpy.ops.object.mode_set(mode="OBJECT")
    weights = [_INFO.get(m.name, {}).get("weight", 1.0) if _INFO.get(m.name, {}).get("finish") != "glass" else 0.02
               for m in mesh.materials]
    if any(w != 1.0 for w in weights):
        uv = np.empty(len(mesh.loops) * 2, dtype=np.float32)
        layer = mesh.uv_layers["bake"]
        layer.data.foreach_get("uv", uv)
        uv = uv.reshape(-1, 2)
        for polygon in mesh.polygons:
            uv[polygon.loop_start:polygon.loop_start + polygon.loop_total] *= weights[polygon.material_index]
        layer.data.foreach_set("uv", uv.ravel())
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method="FRACTION", margin=margin / texture, shape_method="AABB")
    bpy.ops.object.mode_set(mode="OBJECT")


def final_material(name, image, finish):
    roughness, metallic, _ = FINISHES[finish]
    material = bpy.data.materials.new("%s_%s" % (name, finish))
    material.use_nodes = True
    nodes = material.node_tree.nodes
    bsdf = nodes["Principled BSDF"]
    texture = nodes.new("ShaderNodeTexImage")
    texture.image = image
    material.node_tree.links.new(texture.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if finish in GLOWS:
        bsdf.inputs["Emission Color"].default_value = linear(GLOWS[finish][0])
        bsdf.inputs["Emission Strength"].default_value = GLOWS[finish][1]
    return material


def glass_material(name):
    info = _INFO[name]
    material = bpy.data.materials.new("verre_" + name)
    material.use_nodes = True
    bsdf = material.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = linear(info["value"])
    bsdf.inputs["Roughness"].default_value = 0.25
    bsdf.inputs["Alpha"].default_value = info["alpha"]
    material.surface_render_method = "BLENDED"
    return material


def cycles(samples):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    # Au processeur : quelques secondes par modèle, alors que la carte graphique mettait plusieurs
    # minutes à préparer ses programmes pour les creux et les arêtes.
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = False
    scene.view_settings.view_transform = "Standard"


def bake(obj, name, texture=1024, samples=48, source=None):
    """Cuit toutes les matières dans une texture. source : un modèle très détaillé à la même place,
    dont le relief est peint sur obj (les sculptures)."""
    size = max(obj.dimensions)
    reach, bevel = min(max(size * 0.07, 0.02), 0.16), min(size * 0.005, 0.006)
    image = bpy.data.images.new(name, texture, texture, alpha=False)
    unwrap(obj, texture)
    cycles(samples)
    slots = [m.name for m in obj.data.materials]
    hidden = []
    if source is None:
        for slot in slots:
            if _INFO[slot]["finish"] == "glass":
                n = Nodes(kit._MATERIALS[slot])
                n.node("ShaderNodeOutputMaterial", {0: n.node("ShaderNodeBsdfTransparent").outputs[0]})
                n.tree.nodes.active = n.node("ShaderNodeTexImage", image=image)
            else:
                wire(slot, reach, bevel, image)
        # Le verre ne fait pas d'ombre dans les creux : on le sort pendant la cuisson.
        glassy = [i for i, slot in enumerate(slots) if _INFO[slot]["finish"] == "glass"]
        if glassy:
            hidden = split_glass(obj, glassy)
    else:
        for material in obj.data.materials:
            n = Nodes(material)
            n.tree.nodes.active = n.node("ShaderNodeTexImage", image=image)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    if source is not None:
        source.select_set(True)
    bpy.context.view_layer.objects.active = obj
    options = {}
    if source is not None:
        options = {"use_selected_to_active": True, "cage_extrusion": size * 0.005, "max_ray_distance": size * 0.03}
    bpy.ops.object.bake(type="EMIT", margin=6, margin_type="EXTEND", use_clear=True, target="IMAGE_TEXTURES", **options)
    image.pack()
    finishes, mapping = [], []
    for slot in slots:
        finish = _INFO[slot]["finish"]
        key = slot if finish == "glass" else finish
        if key not in finishes:
            finishes.append(key)
        mapping.append(finishes.index(key))
    if hidden:
        bpy.ops.object.select_all(action="DESELECT")
        for extra in [*hidden, obj]:
            extra.hide_render = False
            extra.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.join()
        slots_now = [m.name for m in obj.data.materials]
        mapping = [mapping[slots.index(s)] for s in slots_now]
    indices = [mapping[p.material_index] for p in obj.data.polygons]
    obj.data.materials.clear()
    for key in finishes:
        obj.data.materials.append(glass_material(key) if key in _INFO else final_material(name, image, key))
    obj.data.polygons.foreach_set("material_index", indices)
    for layer in [l.name for l in obj.data.uv_layers if l.name != "bake"]:
        obj.data.uv_layers.remove(obj.data.uv_layers[layer])
    obj.data.uv_layers["bake"].name = "UVMap"
    return image


def split_glass(obj, glassy):
    """Sort les faces en verre dans un second objet, caché pendant la cuisson."""
    mesh = obj.data
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="DESELECT")
    bpy.ops.object.mode_set(mode="OBJECT")
    mesh.polygons.foreach_set("select", [p.material_index in glassy for p in mesh.polygons])
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.separate(type="SELECTED")
    bpy.ops.object.mode_set(mode="OBJECT")
    parts = [o for o in bpy.context.selected_objects if o != obj]
    for part in parts:
        part.hide_render = True
    return parts


# --- Sortie --------------------------------------------------------------------------------------

def center_on_floor(obj):
    """Origine au sol, au centre."""
    points = np.empty(len(obj.data.vertices) * 3, dtype=np.float32)
    obj.data.vertices.foreach_get("co", points)
    points = points.reshape(-1, 3)
    low, high = Vector(points.min(0).tolist()), Vector(points.max(0).tolist())
    obj.data.transform(Matrix.Translation((-(low.x + high.x) / 2, -(low.y + high.y) / 2, -low.z)))
    return high - low


def triangles(obj):
    return sum(len(p.vertices) - 2 for p in obj.data.polygons)


def preview(obj, size, path, view, resolution=700, ambient=0.7, target=0.5, zoom=1.0):
    """Une image du modèle fini, sous l'angle de l'image de référence."""
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x = scene.render.resolution_y = resolution
    world = bpy.data.worlds.get("aperçu") or bpy.data.worlds.new("aperçu")
    world.use_nodes = True
    background = world.node_tree.nodes["Background"]
    background.inputs[0].default_value = (1, 1, 1, 1)
    background.inputs[1].default_value = ambient
    scene.world = world
    direction = Vector((view[0], -view[2], view[1])).normalized()
    center = Vector((0, 0, size.z * target))
    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    camera.data.lens = 60
    camera.location = center + direction * size.length * 1.85 / zoom
    camera.rotation_euler = (-direction).to_track_quat("-Z", "Y").to_euler()
    sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sun.data.energy = 1.6
    sun.rotation_euler = (math.radians(42), 0, math.radians(-30))
    for extra in (camera, sun):
        scene.collection.objects.link(extra)
    scene.camera = camera
    # Comme dans le jeu, l'envers d'une face ne se voit pas : une face retournée saute aux yeux.
    for material in obj.data.materials:
        material.use_backface_culling = True
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    for extra in (camera, sun):
        bpy.data.objects.remove(extra, do_unlink=True)


def export_raw(obj, name):
    """Écrit sources/models/<id>/<id>.glb (texture en JPEG)."""
    folder = os.path.join(RAW_DIR, name)
    os.makedirs(folder, exist_ok=True)
    path = os.path.join(folder, name + ".glb")
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True,
                              export_apply=True, export_animations=False, export_image_format="JPEG",
                              export_image_quality=92)
    return path


def run(models):
    """--only a,b : seulement ces modèles ; --preview <dossier> : une image de chacun ; --fast : cuisson rapide."""
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    only = args[args.index("--only") + 1].split(",") if "--only" in args else list(models)
    folder = args[args.index("--preview") + 1] if "--preview" in args else None
    for name in only:
        build, view, texture = models[name]
        kit.reset_scene()
        build()
        obj = kit.finish(name)
        bake(obj, name, texture, 12 if "--fast" in args else 64)
        size = center_on_floor(obj)
        path = export_raw(obj, name)
        print("Modèle %s : %d triangles, %.2f x %.2f x %.2f m (l, p, h), %d matériaux -> %s"
              % (name, triangles(obj), size.x, size.y, size.z, len(obj.data.materials), os.path.relpath(path, kit.ROOT)))
        if folder:
            os.makedirs(folder, exist_ok=True)
            preview(obj, size, os.path.join(folder, name + ".png"), view)
