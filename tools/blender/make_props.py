"""Fabrique les meubles, luminaires, véhicules et objets-indices Art déco du manoir (étape 7.12).

Tout est construit par ce script, sans rien télécharger : des formes simples (boîtes arrondies,
pièces tournées, tubes, profils extrudés) dans le style du jeu, des aplats de couleur qui passent
en cel-shading à l'import (tools/import/asset_post_import.gd).

Chaque modèle est écrit dans assets/models/props/<id>/<id>.glb. Les coordonnées du script sont
celles de Godot : x à droite, y en haut, le devant du meuble vers -Z. L'origine est au sol, au
centre du meuble ; pour les luminaires (« light_… »), c'est l'ampoule ; pour les objets-indices,
c'est l'origine du groupe qu'ils remplacent dans tools/manor/story_props.gd.

Lancement (Git Bash) :
  "/c/Program Files/Blender Foundation/Blender 5.0/blender.exe" -b --factory-startup \\
    --python "C:/Users/yasmi/Documents/OuterWild_like/tools/blender/make_props.py" -- \\
    [--only piano_grand,chair_dining] [--preview <dossier des aperçus>]
"""

import math
import os
import random
import sys
from contextlib import contextmanager

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT_DIR = os.path.join(ROOT, "assets", "models", "props")

# Passage des coordonnées de Godot (x, y en haut, z vers l'arrière) à celles de Blender (z en haut).
G2B = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))


# --- Couleurs ------------------------------------------------------------------------------

def hex_color(value: str) -> tuple:
    value = value.lstrip("#")
    return tuple(int(value[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def srgb_to_linear(c: float) -> float:
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


# nom : (couleur, rugosité, métal, [lumière propre], [opacité])
PALETTE = {
    "wood_dark": ("#4a2a17", 0.6, 0.0),
    "wood_mid": ("#8a5a32", 0.6, 0.0),
    "wood_light": ("#c39563", 0.6, 0.0),
    "walnut": ("#5e3520", 0.35, 0.0),
    "lacquer": ("#141416", 0.4, 0.0),
    "red_lacquer": ("#8e1c1f", 0.25, 0.0),
    "brass": ("#d4a24c", 0.35, 0.9),
    "gold": ("#dcb75c", 0.3, 1.0),
    "copper": ("#c06a3a", 0.35, 0.9),
    "chrome": ("#d6d9de", 0.25, 1.0),
    "steel": ("#8b9096", 0.4, 0.8),
    "gunmetal": ("#2c2e33", 0.35, 0.8),
    "iron": ("#3b3c40", 0.6, 0.5),
    "cast_iron": ("#26272a", 0.7, 0.3),
    "safe_green": ("#26392f", 0.45, 0.3),
    "marble": ("#e9e5db", 0.25, 0.0),
    "marble_black": ("#1d1d21", 0.2, 0.0),
    "stone": ("#b4ad9e", 0.9, 0.0),
    "stone_dark": ("#857e70", 0.9, 0.0),
    "stucco": ("#efeadf", 0.8, 0.0),
    "plaster": ("#d8d1c2", 0.9, 0.0),
    "ivory": ("#f3efe2", 0.35, 0.0),
    "enamel": ("#f0f0ea", 0.2, 0.0),
    "enamel_green": ("#2f5a44", 0.3, 0.0),
    "tile_white": ("#e8e6df", 0.3, 0.0),
    "velvet_red": ("#7e1a20", 0.9, 0.0),
    "velvet_green": ("#2c5240", 0.9, 0.0),
    "velvet_rose": ("#b47a84", 0.9, 0.0),
    "silk_rose": ("#d9a7a4", 0.7, 0.0),
    "leather": ("#5c3019", 0.55, 0.0),
    "leather_dark": ("#3a2214", 0.55, 0.0),
    "leather_black": ("#1f1b19", 0.5, 0.0),
    "leather_green": ("#264a35", 0.55, 0.0),
    "book_red": ("#7a1f22", 0.6, 0.0),
    "felt": ("#1f6b3e", 0.95, 0.0),
    "cloth_cream": ("#e9dfc8", 0.9, 0.0),
    "cloth_white": ("#f2f0ea", 0.9, 0.0),
    "fabric_grey": ("#4b4f57", 0.9, 0.0),
    "fabric_camel": ("#b08a5a", 0.9, 0.0),
    "fabric_green": ("#3e6b52", 0.9, 0.0),
    "cane": ("#c9a46a", 0.8, 0.0),
    "paper": ("#efe8d6", 0.9, 0.0),
    "paper_old": ("#dccb9c", 0.9, 0.0),
    "ink": ("#1b1a22", 0.5, 0.0),
    "red_label": ("#a3262a", 0.6, 0.0),
    "rubber": ("#1a1a1a", 0.85, 0.0),
    "whitewall": ("#ecebe4", 0.6, 0.0),
    "slate": ("#3c434b", 0.7, 0.0),
    "soot": ("#1a1614", 0.95, 0.0),
    "ash": ("#6a655f", 0.95, 0.0),
    "trunk": ("#5a4433", 0.95, 0.0),
    "leaf": ("#3d6b35", 0.8, 0.0),
    "leaf_dark": ("#2a4f2a", 0.8, 0.0),
    "leaf_light": ("#5d8a3e", 0.8, 0.0),
    "soil": ("#3a2a1e", 1.0, 0.0),
    "ceramic_blue": ("#2c5a8a", 0.25, 0.0),
    "cork": ("#a9825a", 0.9, 0.0),
    "dynamite": ("#b8312a", 0.7, 0.0),
    "mirror": ("#8a97a1", 0.05, 0.6),
    "glass": ("#d6e8ee", 0.05, 0.0, 0.0, 0.35),
    "glass_brown": ("#5a3416", 0.1, 0.0, 0.0, 0.85),
    "glass_dark": ("#28323b", 0.08, 0.0),
    "water": ("#4f7f93", 0.05, 0.0, 0.0, 0.8),
    "glow": ("#ffe2b0", 0.5, 0.0, 3.0),
    "glow_glass": ("#fff0d4", 0.3, 0.0, 1.3),
    "glow_shade": ("#f2deb6", 0.8, 0.0, 0.7),
    "glow_green": ("#3f8a5a", 0.2, 0.0, 0.5),
    "glow_dial": ("#ffd890", 0.4, 0.0, 1.2),
    "glow_red": ("#ff4a2a", 0.4, 0.0, 2.0),
    "ember": ("#ff7a2a", 0.9, 0.0, 2.5),
    # Peintures des voitures (une variante de modèle par couleur).
    "paint_black": ("#141519", 0.25, 0.1),
    "paint_blue": ("#2b5a86", 0.25, 0.1),
    "paint_wine": ("#5e1a1e", 0.25, 0.1),
    "paint_green": ("#2e4a3c", 0.3, 0.1),
    "paint_cream": ("#e6dcc2", 0.3, 0.0),
}

_MATERIALS = {}


def mat(name: str) -> bpy.types.Material:
    """Le matériau de la palette (créé une fois, gardé d'un modèle à l'autre)."""
    if name in _MATERIALS:
        return _MATERIALS[name]
    entry = PALETTE[name]
    color = hex_color(entry[0])
    roughness, metallic = entry[1], entry[2]
    glow = entry[3] if len(entry) > 3 else 0.0
    alpha = entry[4] if len(entry) > 4 else 1.0
    material = bpy.data.materials.new(name)
    material.use_fake_user = True
    material.use_nodes = True
    bsdf = material.node_tree.nodes["Principled BSDF"]
    linear = tuple(srgb_to_linear(c) for c in color)
    bsdf.inputs["Base Color"].default_value = (*linear, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if glow > 0.0:
        bsdf.inputs["Emission Color"].default_value = (*linear, 1.0)
        bsdf.inputs["Emission Strength"].default_value = glow
    if alpha < 1.0:
        bsdf.inputs["Alpha"].default_value = alpha
        for attribute, value in (("surface_render_method", "BLENDED"), ("blend_method", "BLEND")):
            try:
                setattr(material, attribute, value)
            except (AttributeError, TypeError):
                pass
    # Pour les aperçus (Workbench) : la couleur du matériau.
    material.diffuse_color = (*linear, alpha)
    _MATERIALS[name] = material
    return material


# --- Briques -------------------------------------------------------------------------------

PARTS = []
_PARENT = [Matrix.Identity(4)]


def godot_matrix(center=(0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0)) -> Matrix:
    """Position et rotation (degrés, ordre YXZ comme Godot) dans l'espace de Godot."""
    rx, ry, rz = (math.radians(a) for a in rot)
    rotation = Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rx, 4, "X") @ Matrix.Rotation(rz, 4, "Z")
    return _PARENT[-1] @ Matrix.Translation(Vector(center)) @ rotation


@contextmanager
def group(center=(0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0), scale=1.0):
    """Les pièces construites dans ce bloc sont posées par rapport à ce repère."""
    matrix = godot_matrix(center, rot) @ Matrix.Scale(scale, 4)
    _PARENT.append(matrix)
    try:
        yield
    finally:
        _PARENT.pop()


def _add(bm: bmesh.types.BMesh, material: str, matrix: Matrix, bevel: float = 0.0, segments: int = 2,
         recalc: bool = False) -> bpy.types.Object:
    if recalc:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new("part")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new("part", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.matrix_world = matrix
    obj.data.materials.append(mat(material))
    if bevel > 0.0:
        modifier = obj.modifiers.new("Arrondi", "BEVEL")
        modifier.width = bevel
        modifier.segments = segments
        modifier.limit_method = "ANGLE"
    PARTS.append(obj)
    return obj


def box(center, size, material, bevel=0.0, rot=(0.0, 0.0, 0.0), segments=3):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    bevel = min(bevel, min(size) * 0.45)
    return _add(bm, material, godot_matrix(center, rot), bevel, segments)


def box_pivot(size, pivot, offset, rot, material, bevel=0.0):
    """Une boîte qui tourne autour d'une charnière (un couvercle ouvert, un battant)."""
    rx, ry, rz = (math.radians(a) for a in rot)
    rotation = Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rx, 4, "X") @ Matrix.Rotation(rz, 4, "Z")
    center = Vector(pivot) + (rotation @ Vector((*offset, 1.0))).to_3d()
    return box(tuple(center), size, material, bevel, rot)


def cyl(center, r_top, r_bottom, height, material, sides=16, rot=(0.0, 0.0, 0.0), bevel=0.0):
    """Un cylindre (ou un cône) debout, centré sur center."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=sides, radius1=r_bottom,
                          radius2=r_top, depth=height)
    # Le cône de Blender suit son axe Z : on le redresse sur l'axe Y (vertical dans Godot).
    bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(math.radians(-90), 3, "X"))
    return _add(bm, material, godot_matrix(center, rot), bevel)


def square_leg(x, z, height, top, bottom, material, y0=0.0):
    """Un pied carré fuselé (un cône à 4 faces tourné de 45°)."""
    return cyl((x, y0 + height * 0.5, z), top, bottom, height, material, sides=4, rot=(0, 45, 0))


def sphere(center, radius, material, scale=(1.0, 1.0, 1.0), segments=14, rings=8, rot=(0.0, 0.0, 0.0)):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segments, v_segments=rings, radius=radius)
    for v in bm.verts:
        v.co = Vector((v.co.x * scale[0], v.co.y * scale[1], v.co.z * scale[2]))
    return _add(bm, material, godot_matrix(center, rot))


def blob(center, radius, material, scale=(1.0, 1.0, 1.0), jitter=0.08, seed=0):
    """Une boule bosselée (feuillage, cendres)."""
    rng = random.Random(seed)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=radius)
    for v in bm.verts:
        push = 1.0 + rng.uniform(-jitter, jitter)
        v.co = Vector((v.co.x * scale[0] * push, v.co.y * scale[1] * push, v.co.z * scale[2] * push))
    return _add(bm, material, godot_matrix(center))


def lathe(profile, material, center=(0.0, 0.0, 0.0), sides=24, rot=(0.0, 0.0, 0.0), scale=(1.0, 1.0, 1.0),
          closed=False, angle_offset=0.0, bevel=0.0):
    """Tourne un profil [(rayon, hauteur), ...] autour de l'axe vertical.
    Le profil part de l'axe en bas, monte par l'extérieur et revient à l'axe en haut (une paroi
    intérieure redescend). closed : un anneau (le profil fait une boucle)."""
    bm = bmesh.new()
    rings = []
    for r, y in profile:
        if r <= 1e-6:
            rings.append([bm.verts.new((0.0, y * scale[1], 0.0))])
            continue
        ring = []
        for j in range(sides):
            a = angle_offset + 2.0 * math.pi * j / sides
            ring.append(bm.verts.new((r * math.cos(a) * scale[0], y * scale[1], r * math.sin(a) * scale[2])))
        rings.append(ring)
    count = len(rings) if closed else len(rings) - 1
    for i in range(count):
        a_ring = rings[i]
        b_ring = rings[(i + 1) % len(rings)]
        if len(a_ring) == 1 and len(b_ring) == 1:
            continue
        for j in range(sides):
            k = (j + 1) % sides
            if len(a_ring) == 1:
                verts = [a_ring[0], b_ring[j], b_ring[k]]
            elif len(b_ring) == 1:
                verts = [a_ring[j], b_ring[0], a_ring[k]]
            else:
                verts = [a_ring[j], b_ring[j], b_ring[k], a_ring[k]]
            try:
                bm.faces.new(verts)
            except ValueError:
                pass
    return _add(bm, material, godot_matrix(center, rot), bevel)


def ring(center, radius, thickness, material, sides=32, rot=(0.0, 0.0, 0.0), section=8):
    """Un anneau (tore) horizontal."""
    profile = [(radius + thickness * math.cos(2 * math.pi * i / section), thickness * math.sin(2 * math.pi * i / section))
               for i in range(section)]
    return lathe(profile, material, center, sides, rot, closed=True)


def extrude(points, a0, a1, axis, material, bevel=0.0, center=(0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0), segments=2):
    """Un profil 2D épaissi le long d'un axe.
    axis "z" : points (x, y), épaisseur de z=a0 à z=a1 ; "y" : points (x, z) ; "x" : points (z, y)."""
    bm = bmesh.new()

    def vertex(p, a):
        if axis == "z":
            return bm.verts.new((p[0], p[1], a))
        if axis == "y":
            return bm.verts.new((p[0], a, p[1]))
        return bm.verts.new((a, p[1], p[0]))

    front = [vertex(p, a0) for p in points]
    back = [vertex(p, a1) for p in points]
    bm.faces.new(front)
    bm.faces.new(list(reversed(back)))
    n = len(points)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([front[i], front[j], back[j], back[i]])
    return _add(bm, material, godot_matrix(center, rot), bevel, segments, recalc=True)


def loft(outlines, material, center=(0.0, 0.0, 0.0), bevel=0.0):
    """Des contours horizontaux [(points (x, z), y), ...] (même nombre de points) reliés entre eux."""
    bm = bmesh.new()
    layers = [[bm.verts.new((x, y, z)) for x, z in points] for points, y in outlines]
    bm.faces.new(layers[0])
    bm.faces.new(list(reversed(layers[-1])))
    n = len(layers[0])
    for a, b in zip(layers[:-1], layers[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new([a[i], a[j], b[j], b[i]])
    return _add(bm, material, godot_matrix(center), bevel, recalc=True)


def tube(points, radius, material, smooth=True, closed=False, resolution=8, bevel_resolution=2):
    """Un tube qui suit des points (pieds courbés, fils, rampes)."""
    curve = bpy.data.curves.new("tube", "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = radius
    curve.bevel_resolution = bevel_resolution
    curve.use_fill_caps = True
    curve.resolution_u = resolution
    parent = _PARENT[-1]
    world = [parent @ Vector(p) for p in points]
    if smooth:
        spline = curve.splines.new("BEZIER")
        spline.bezier_points.add(len(world) - 1)
        for point, co in zip(spline.bezier_points, world):
            point.co = co
            point.handle_left_type = "AUTO"
            point.handle_right_type = "AUTO"
    else:
        spline = curve.splines.new("POLY")
        spline.points.add(len(world) - 1)
        for point, co in zip(spline.points, world):
            point.co = (co.x, co.y, co.z, 1.0)
    spline.use_cyclic_u = closed
    obj = bpy.data.objects.new("tube", curve)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(mat(material))
    PARTS.append(obj)
    return obj


def leaf(path, widths, side, material, crease=0.015):
    """Une feuille (ou une palme) : une bande qui suit un chemin, visible des deux côtés."""
    bm = bmesh.new()
    side = Vector(side).normalized()
    left, middle, right = [], [], []
    for p, w in zip(path, widths):
        p = Vector(p)
        up = Vector((0.0, 1.0, 0.0))
        left.append(bm.verts.new(p + side * w))
        middle.append(bm.verts.new(p + up * crease * (1.0 if w > 0.001 else 0.0)))
        right.append(bm.verts.new(p - side * w))
    for i in range(len(path) - 1):
        for a, b in ((left, middle), (middle, right)):
            quad = [a[i], a[i + 1], b[i + 1], b[i]]
            bm.faces.new(quad)
            # La face arrière : les mêmes points, dans l'autre sens, un poil décalés.
            back = [bm.verts.new(v.co - Vector((0.0, 0.002, 0.0))) for v in quad]
            bm.faces.new(list(reversed(back)))
    return _add(bm, material, godot_matrix())


def rounded_rect(width, depth, radius, steps=5):
    """Un rectangle aux coins arrondis, dans le plan (x, z), centré."""
    hw, hd = width * 0.5, depth * 0.5
    radius = min(radius, hw, hd)
    points = []
    for cx, cz, start in ((hw - radius, -hd + radius, -90), (hw - radius, hd - radius, 0),
                          (-hw + radius, hd - radius, 90), (-hw + radius, -hd + radius, 180)):
        for k in range(steps + 1):
            a = math.radians(start + 90.0 * k / steps)
            points.append((cx + radius * math.cos(a), cz + radius * math.sin(a)))
    return points


def superellipse(half_x, half_z, power=4.0, count=40):
    points = []
    for k in range(count):
        a = 2 * math.pi * k / count
        c, s = math.cos(a), math.sin(a)
        x = half_x * math.copysign(abs(c) ** (2.0 / power), c)
        z = half_z * math.copysign(abs(s) ** (2.0 / power), s)
        points.append((x, z))
    return points


def arch_outline(half_width, y0, y_spring, rise, steps=16):
    """Un profil en arc (x, y) : bas droit, haut arrondi."""
    points = [(-half_width, y0), (half_width, y0)]
    for k in range(steps + 1):
        a = math.pi * k / steps
        points.append((half_width * math.cos(a), y_spring + rise * math.sin(a)))
    return points


# --- Sièges --------------------------------------------------------------------------------

def stepped_back(half_width, y0, y1, steps=3, step=0.05):
    """Le contour d'un dossier à gradins (Art déco), dans le plan (x, y)."""
    right = [(half_width, y0), (half_width, y1)]
    x, y = half_width, y1
    for _ in range(steps):
        x -= half_width / (steps + 1)
        right.append((x, y))
        y += step
        right.append((x, y))
    return right + [(-px, py) for px, py in reversed(right)]


def chair_dining(fabric="velvet_red", arms=False):
    hw = 0.23 if not arms else 0.26
    leg_x = hw - 0.04
    for sx in (-1, 1):
        square_leg(sx * leg_x, -0.19, 0.4, 0.024, 0.016, "wood_dark")
        box((sx * leg_x, 0.5, 0.205), (0.036, 1.0, 0.036), "wood_dark", bevel=0.006)
    box((0, 0.385, 0), (hw * 2 - 0.04, 0.06, 0.42), "wood_dark", bevel=0.006)
    box((0, 0.445, -0.01), (hw * 2, 0.075, 0.45), fabric, bevel=0.025, segments=3)
    # Le dossier à gradins : un panneau rembourré dans un cadre de bois.
    outline = stepped_back(hw - 0.08, 0.56, 0.84, steps=3, step=0.045)
    extrude(outline, 0.2, 0.232, "z", fabric, bevel=0.008)
    frame = [(x * 1.14, 0.7 + (y - 0.7) * 1.08) for x, y in outline]
    extrude(frame, 0.232, 0.25, "z", "wood_dark", bevel=0.004)
    box((0, 0.53, 0.205), (hw * 2 - 0.08, 0.035, 0.03), "wood_dark")
    if arms:
        for sx in (-1, 1):
            tube([(sx * (hw - 0.01), 0.45, -0.2), (sx * (hw + 0.005), 0.62, -0.19), (sx * hw, 0.67, -0.08),
                  (sx * (hw - 0.01), 0.66, 0.19)], 0.018, "wood_dark")
            box((sx * hw, 0.685, 0.0), (0.05, 0.028, 0.34), fabric, bevel=0.012)


def chair_simple():
    """Une chaise de bistrot en bois courbé, assise cannée (office, cuisine)."""
    cyl((0, 0.455, 0), 0.205, 0.21, 0.035, "cane", sides=24, bevel=0.008)
    ring((0, 0.43, 0), 0.195, 0.012, "wood_dark")
    ring((0, 0.18, 0), 0.17, 0.009, "wood_dark")
    for sx in (-1, 1):
        tube([(sx * 0.14, 0.44, -0.14), (sx * 0.16, 0.2, -0.17), (sx * 0.19, 0.0, -0.2)], 0.014, "wood_dark")
        tube([(sx * 0.19, 0.0, 0.21), (sx * 0.155, 0.22, 0.18), (sx * 0.15, 0.45, 0.16), (sx * 0.15, 0.7, 0.2),
              (sx * 0.13, 0.88, 0.22)], 0.014, "wood_dark")
    tube([(-0.13, 0.88, 0.22), (-0.07, 0.96, 0.24), (0.07, 0.96, 0.24), (0.13, 0.88, 0.22)], 0.014, "wood_dark")
    tube([(-0.15, 0.62, 0.19), (0.0, 0.66, 0.22), (0.15, 0.62, 0.19)], 0.01, "wood_dark")


def bench_park():
    """Un banc de jardin : flancs en fonte, lattes de bois."""
    for sx in (-1, 1):
        x = sx * 0.72
        box((x, 0.21, -0.17), (0.05, 0.42, 0.05), "cast_iron", bevel=0.01)
        tube([(x, 0.0, 0.21), (x, 0.42, 0.16), (x, 0.88, 0.25)], 0.025, "cast_iron")
        box((x, 0.42, 0.0), (0.05, 0.04, 0.42), "cast_iron", bevel=0.01)
        tube([(x, 0.43, -0.19), (x + sx * 0.02, 0.62, -0.2), (x + sx * 0.02, 0.66, -0.05), (x, 0.62, 0.18)], 0.018, "cast_iron")
        sphere((x + sx * 0.02, 0.63, -0.21), 0.03, "cast_iron")
    for i in range(5):
        box((0, 0.455, -0.18 + 0.08 * i), (1.6, 0.025, 0.06), "wood_mid", bevel=0.006)
    for i, y in enumerate((0.58, 0.68, 0.78)):
        box((0, y, 0.18 + 0.025 * i), (1.56, 0.07, 0.025), "wood_mid", bevel=0.006, rot=(12, 0, 0))


def bench_wood():
    """Un banc de cuisine en bois, avec un dossier bas."""
    box((0, 0.44, -0.02), (1.6, 0.05, 0.36), "wood_mid", bevel=0.01)
    for x in (-0.7, 0.0, 0.7):
        box((x, 0.21, -0.02), (0.05, 0.42, 0.32), "wood_mid", bevel=0.006)
    box((0, 0.12, -0.02), (1.4, 0.05, 0.03), "wood_mid")
    for sx in (-1, 1):
        box((sx * 0.7, 0.66, 0.16), (0.05, 0.48, 0.04), "wood_mid", bevel=0.006)
    box((0, 0.82, 0.17), (1.58, 0.12, 0.03), "wood_mid", bevel=0.008)
    box((0, 0.62, 0.17), (1.5, 0.06, 0.025), "wood_mid", bevel=0.006)


def sofa_deco():
    """Le canapé club du salon (2 m), velours vert, accoudoirs ronds, socle de bois à filet doré."""
    box((0, 0.06, 0), (1.92, 0.12, 0.8), "wood_dark", bevel=0.02)
    box((0, 0.125, -0.401), (1.9, 0.014, 0.012), "gold")
    for sx in (-1, 1):
        for sz in (-1, 1):
            box((sx * 0.88, 0.015, sz * 0.34), (0.08, 0.03, 0.08), "brass", bevel=0.01)
    box((0, 0.29, 0.0), (1.66, 0.34, 0.8), "velvet_green", bevel=0.04)
    for sx in (-1, 1):
        box((sx * 0.42, 0.52, -0.06), (0.83, 0.13, 0.66), "velvet_green", bevel=0.05, segments=4)
        box((sx * 0.42, 0.78, 0.2), (0.8, 0.42, 0.15), "velvet_green", bevel=0.06, segments=4, rot=(-10, 0, 0))
    box((0, 0.74, 0.34), (1.7, 0.62, 0.18), "velvet_green", bevel=0.07, segments=4)
    for sx in (-1, 1):
        box((sx * 0.92, 0.4, 0.0), (0.2, 0.56, 0.84), "velvet_green", bevel=0.05, segments=4)
        cyl((sx * 0.92, 0.68, 0.0), 0.115, 0.115, 0.84, "velvet_green", 20, rot=(90, 0, 0), bevel=0.02)
        cyl((sx * 0.92, 0.68, -0.421), 0.09, 0.09, 0.006, "gold", 20, rot=(90, 0, 0))


def stool_round(center, fabric="velvet_rose"):
    with group(center):
        lathe([(0, 0.34), (0.19, 0.34), (0.205, 0.38), (0.19, 0.44), (0.1, 0.455), (0, 0.46)], fabric, sides=24)
        lathe([(0, 0.0), (0.15, 0.0), (0.15, 0.02), (0.07, 0.05), (0.05, 0.3), (0.12, 0.34), (0, 0.34)], "gold", sides=16)


# --- Musique et salon -----------------------------------------------------------------------

def piano_outline():
    bent = [(0.75, -0.3), (0.73, -0.02), (0.65, 0.22), (0.5, 0.42), (0.34, 0.6), (0.2, 0.78), (0.09, 0.96),
            (-0.05, 1.09), (-0.25, 1.16), (-0.5, 1.17), (-0.67, 1.13), (-0.75, 1.04)]
    return [(-0.75, -0.75), (0.75, -0.75)] + bent


def piano_grand():
    outline = piano_outline()
    extrude(outline, 0.68, 0.98, "y", "lacquer", bevel=0.012)
    centroid = (0.0, 0.25)
    inner = [(centroid[0] + (x - centroid[0]) * 0.93, centroid[1] + (z - centroid[1]) * 0.93) for x, z in outline]
    extrude(inner, 0.975, 0.985, "y", "wood_light")
    plate = [(centroid[0] + (x - centroid[0]) * 0.8, centroid[1] + (z - centroid[1]) * 0.8) for x, z in outline]
    extrude(plate, 0.985, 0.995, "y", "gold")
    # Le couvercle ouvert, sur sa charnière du côté gauche (droit).
    lid = [(-0.75, -0.5), (0.75, -0.5)] + [(x, z) for x, z in outline[2:]]
    hinge = Vector((-0.75, 1.0, 0.0))
    with group((hinge.x, hinge.y, 0.0), (0, 0, 35)):
        extrude([(x + 0.75, z) for x, z in lid], 0.0, 0.025, "y", "lacquer", bevel=0.006)
    tube([(0.45, 0.99, 0.2), (0.32, 1.74, 0.2)], 0.012, "lacquer", smooth=False)
    # Le clavier.
    box((0, 0.72, -0.86), (1.36, 0.08, 0.24), "lacquer", bevel=0.01)
    box((0, 0.775, -0.9), (1.24, 0.025, 0.15), "ivory", bevel=0.003)
    white = 1.24 / 52.0
    for i in range(51):
        if i % 7 in (0, 1, 3, 4, 5):
            box((-0.62 + (i + 1) * white, 0.795, -0.875), (0.012, 0.02, 0.09), "lacquer")
    for sx in (-1, 1):
        box((sx * 0.655, 0.8, -0.88), (0.05, 0.1, 0.24), "lacquer", bevel=0.01)
    box((0, 0.86, -0.77), (1.26, 0.12, 0.03), "lacquer", bevel=0.005, rot=(-8, 0, 0))
    box((0, 1.1, -0.66), (0.7, 0.24, 0.02), "lacquer", bevel=0.004, rot=(14, 0, 0))
    # Pieds, roulettes et lyre des pédales.
    for x, z in ((-0.6, -0.62), (0.6, -0.62), (-0.42, 0.95)):
        lathe([(0, 0.06), (0.06, 0.06), (0.055, 0.12), (0.045, 0.55), (0.065, 0.62), (0.065, 0.68), (0, 0.68)],
              "lacquer", center=(x, 0, z), sides=12)
        sphere((x, 0.035, z), 0.035, "brass")
    box((0, 0.35, -0.6), (0.2, 0.62, 0.05), "lacquer", bevel=0.01)
    for i in range(3):
        box((-0.06 + 0.06 * i, 0.06, -0.66), (0.03, 0.02, 0.1), "brass")
    # La banquette (l'assise du pianiste).
    with group((0, 0, -1.35)):
        box((0, 0.44, 0), (0.9, 0.08, 0.38), "lacquer", bevel=0.012)
        box((0, 0.5, 0), (0.86, 0.05, 0.34), "leather_black", bevel=0.015)
        for sx in (-1, 1):
            for sz in (-1, 1):
                square_leg(sx * 0.4, sz * 0.15, 0.4, 0.024, 0.016, "lacquer")


def lectern():
    box((0, 0.03, 0), (0.64, 0.06, 0.48), "marble_black", bevel=0.01)
    box((0, 0.08, 0), (0.58, 0.04, 0.42), "wood_dark", bevel=0.005)
    box((0, 0.58, 0.01), (0.5, 0.96, 0.36), "walnut", bevel=0.01)
    for i in range(5):
        box((-0.16 + 0.08 * i, 0.58, -0.175), (0.03, 0.82, 0.02), "wood_dark", bevel=0.004)
    box((0, 1.08, 0), (0.6, 0.05, 0.42), "wood_dark", bevel=0.008)
    box((0, 1.15, -0.02), (0.65, 0.04, 0.5), "walnut", bevel=0.008, rot=(-15, 0, 0))
    box_pivot((0.6, 0.03, 0.02), (0, 1.15, -0.02), (0, 0.025, -0.24), (-15, 0, 0), "brass")
    # Le micro à ruban, chromé.
    tube([(0, 1.14, -0.3), (0, 1.35, -0.33), (0, 1.53, -0.35)], 0.01, "chrome", smooth=False)
    ring((0, 1.62, -0.35), 0.06, 0.007, "chrome", rot=(90, 0, 0))
    box((0, 1.62, -0.35), (0.07, 0.11, 0.045), "chrome", bevel=0.02, segments=3)
    for i in range(4):
        box((0, 1.585 + 0.022 * i, -0.374), (0.06, 0.006, 0.004), "ink")


def radio_desk():
    box((0, 0.765, 0), (1.8, 0.05, 0.75), "walnut", bevel=0.01)
    for sx in (-1, 1):
        box((sx * 0.65, 0.37, 0), (0.45, 0.74, 0.62), "wood_dark", bevel=0.01)
        for i in range(2):
            box((sx * 0.65, 0.22 + 0.3 * i, -0.315), (0.38, 0.24, 0.012), "walnut", bevel=0.004)
            box((sx * 0.65, 0.26 + 0.3 * i, -0.326), (0.1, 0.015, 0.015), "brass")
    box((0, 0.55, 0.28), (0.85, 0.36, 0.03), "wood_dark")
    # L'amplificateur : cadrans, boutons, vumètres.
    box((-0.45, 1.0, 0.1), (0.62, 0.42, 0.4), "slate", bevel=0.015)
    for i in range(4):
        cyl((-0.66 + 0.13 * i, 0.93, -0.105), 0.028, 0.03, 0.03, "brass", 16, rot=(90, 0, 0))
    for i in range(2):
        box((-0.55 + 0.2 * i, 1.09, -0.101), (0.15, 0.09, 0.01), "glow_dial")
        box((-0.55 + 0.2 * i, 1.08, -0.108), (0.004, 0.07, 0.003), "ink", rot=(0, 0, 25 - 30 * i))
    box((-0.45, 1.23, 0.1), (0.5, 0.04, 0.3), "steel", bevel=0.01)
    # La platine et son disque.
    box((0.4, 0.84, 0), (0.5, 0.1, 0.45), "wood_dark", bevel=0.01)
    cyl((0.4, 0.896, 0), 0.17, 0.17, 0.012, "felt", 32)
    cyl((0.4, 0.905, 0), 0.165, 0.165, 0.006, "ink", 32)
    cyl((0.4, 0.909, 0), 0.04, 0.04, 0.004, "red_label", 16)
    tube([(0.6, 0.9, 0.16), (0.61, 0.94, 0.1), (0.5, 0.93, -0.06)], 0.008, "chrome")
    # Le micro de table.
    cyl((0.0, 0.8, -0.15), 0.06, 0.07, 0.02, "chrome", 20)
    tube([(0.0, 0.8, -0.15), (0.0, 0.95, -0.16)], 0.008, "chrome", smooth=False)
    box((0.0, 1.0, -0.16), (0.06, 0.09, 0.04), "chrome", bevel=0.015, segments=3)
    tube([(0.85, 0.79, 0.3), (0.92, 0.5, 0.32), (0.88, 0.02, 0.22), (1.1, 0.01, 0.1)], 0.012, "rubber")


def gramophone():
    box((0, 0.5, 0), (0.7, 0.62, 0.5), "walnut", bevel=0.012)
    box((0, 0.17, 0), (0.74, 0.06, 0.54), "wood_dark", bevel=0.01)
    for sx in (-1, 1):
        for sz in (-1, 1):
            cyl((sx * 0.3, 0.07, sz * 0.2), 0.03, 0.02, 0.14, "wood_dark", 8)
        box((sx * 0.165, 0.5, -0.253), (0.3, 0.5, 0.01), "wood_mid", bevel=0.003)
        sphere((sx * 0.03, 0.5, -0.262), 0.012, "brass")
        # Un soleil Art déco sur chaque porte.
        for k in range(5):
            a = math.radians(-40 + 20 * k)
            box((sx * 0.165 + 0.09 * math.sin(a), 0.32 + 0.09 * math.cos(a), -0.259), (0.006, 0.18, 0.004), "gold",
                rot=(0, 0, -math.degrees(a)))
    box((0, 0.82, 0), (0.7, 0.02, 0.5), "wood_dark")
    cyl((0, 0.84, 0.02), 0.16, 0.16, 0.02, "felt", 32)
    cyl((0, 0.852, 0.02), 0.15, 0.15, 0.006, "ink", 32)
    cyl((0, 0.856, 0.02), 0.04, 0.04, 0.003, "red_label", 16)
    box_pivot((0.72, 0.025, 0.52), (0, 0.83, 0.25), (0, 0.012, -0.25), (95, 0, 0), "walnut", bevel=0.006)
    # Le pavillon de cuivre jaune.
    tube([(0.22, 0.86, 0.18), (0.24, 0.95, 0.17), (0.2, 1.05, 0.1)], 0.022, "brass")
    tube([(0.22, 0.87, 0.14), (0.14, 0.88, 0.04), (0.05, 0.87, 0.0)], 0.008, "brass")
    profile = []
    for k in range(13):
        t = k / 12.0
        profile.append((0.022 + 0.22 * t ** 2.6, 0.5 * t))
    inner = [(r - 0.006, y) for r, y in reversed(profile)]
    lathe([(0.0, 0.0)] + profile + inner[:-1] + [(0.0, 0.03)], "brass", center=(0.2, 1.05, 0.1), sides=28, rot=(-40, 0, 0))


def radio_set():
    box((0, 0.78, 0), (0.6, 0.04, 0.4), "walnut", bevel=0.008)
    box((0, 0.7, 0), (0.54, 0.1, 0.34), "wood_dark", bevel=0.005)
    box((0, 0.22, 0), (0.52, 0.02, 0.32), "wood_dark")
    for sx in (-1, 1):
        for sz in (-1, 1):
            cyl((sx * 0.25, 0.38, sz * 0.15), 0.022, 0.016, 0.76, "wood_dark", 4, rot=(0, 45, 0))
    # Le poste « cathédrale ».
    extrude(arch_outline(0.23, 0.8, 1.02, 0.18), -0.13, 0.13, "z", "walnut", bevel=0.01)
    extrude(arch_outline(0.16, 0.92, 1.03, 0.11), -0.137, -0.128, "z", "fabric_camel")
    for i in range(5):
        x = -0.1 + 0.05 * i
        top = 1.03 + 0.11 * math.sqrt(max(0.0, 1.0 - (x / 0.16) ** 2)) - 0.02
        box((x, (0.93 + top) * 0.5, -0.139), (0.014, top - 0.93, 0.008), "wood_dark")
    cyl((0, 0.86, -0.135), 0.045, 0.045, 0.01, "glow_dial", 24, rot=(90, 0, 0))
    for sx in (-1, 1):
        cyl((sx * 0.14, 0.85, -0.14), 0.025, 0.03, 0.025, "wood_dark", 16, rot=(90, 0, 0))


def music_stand():
    for k in range(3):
        a = 2 * math.pi * k / 3 + math.pi / 2
        tube([(0, 0.35, 0), (0.22 * math.cos(a), 0.0, 0.22 * math.sin(a))], 0.008, "cast_iron", smooth=False)
    cyl((0, 0.69, 0), 0.009, 0.012, 0.72, "cast_iron", 8)
    box((0, 1.12, -0.03), (0.45, 0.3, 0.01), "cast_iron", rot=(-20, 0, 0))
    box_pivot((0.45, 0.015, 0.05), (0, 1.12, -0.03), (0, -0.15, -0.025), (-20, 0, 0), "cast_iron")
    box_pivot((0.36, 0.26, 0.004), (0, 1.12, -0.03), (0, 0.01, -0.008), (-20, 0, 0), "paper")


def drum_kit():
    cyl((0, 0.3, 0), 0.3, 0.3, 0.36, "red_lacquer", 32, rot=(90, 0, 0))
    for z in (-0.185, 0.185):
        cyl((0, 0.3, z), 0.29, 0.29, 0.01, "cloth_white", 32, rot=(90, 0, 0))
        ring((0, 0.3, z), 0.3, 0.012, "chrome", rot=(90, 0, 0))
    cyl((0, 0.3, -0.192), 0.12, 0.12, 0.003, "gold", 24, rot=(90, 0, 0))
    for sx in (-1, 1):
        tube([(sx * 0.22, 0.12, -0.1), (sx * 0.34, 0.0, -0.18)], 0.008, "chrome", smooth=False)
    # Le tom, posé sur la grosse caisse.
    tube([(0.05, 0.6, 0.0), (0.1, 0.68, 0.0)], 0.01, "chrome", smooth=False)
    cyl((0.12, 0.74, 0.0), 0.12, 0.12, 0.12, "red_lacquer", 24, rot=(-20, 0, 0))
    cyl((0.12, 0.8, -0.022), 0.115, 0.115, 0.006, "cloth_white", 24, rot=(-20, 0, 0))
    # La caisse claire et son pied.
    with group((0.45, 0, -0.2)):
        for k in range(3):
            a = 2 * math.pi * k / 3
            tube([(0, 0.3, 0), (0.18 * math.cos(a), 0.0, 0.18 * math.sin(a))], 0.008, "chrome", smooth=False)
        cyl((0, 0.4, 0), 0.01, 0.01, 0.26, "chrome", 8)
        cyl((0, 0.6, 0), 0.18, 0.18, 0.14, "chrome", 24)
        cyl((0, 0.675, 0), 0.175, 0.175, 0.008, "cloth_white", 24)
    # La cymbale.
    with group((-0.4, 0, 0.0)):
        for k in range(3):
            a = 2 * math.pi * k / 3 + 0.4
            tube([(0, 0.35, 0), (0.2 * math.cos(a), 0.0, 0.2 * math.sin(a))], 0.008, "chrome", smooth=False)
        cyl((0, 0.68, 0), 0.01, 0.01, 0.66, "chrome", 8)
        lathe([(0, 1.012), (0.03, 1.004), (0.22, 0.985), (0.22, 0.992), (0.03, 1.016), (0, 1.024)], "brass", sides=28)


def coat_rack():
    for k in range(3):
        a = 2 * math.pi * k / 3
        tube([(0, 0.25, 0), (0.12 * math.cos(a), 0.1, 0.12 * math.sin(a)), (0.26 * math.cos(a), 0.012, 0.26 * math.sin(a))],
             0.018, "wood_dark")
    cyl((0, 0.92, 0), 0.022, 0.028, 1.8, "wood_dark", 12)
    sphere((0, 1.84, 0), 0.04, "wood_dark")
    for k in range(4):
        a = math.pi / 4 + math.pi / 2 * k
        c, s = math.cos(a), math.sin(a)
        tube([(0, 1.72, 0), (0.1 * c, 1.74, 0.1 * s), (0.17 * c, 1.66, 0.17 * s), (0.16 * c, 1.6, 0.16 * s)], 0.012, "wood_dark")
    lathe([(0, 0.85), (0.19, 0.85), (0.17, 1.15), (0.13, 1.5), (0.06, 1.64), (0, 1.66)], "fabric_grey",
          center=(0.12, 0, 0.03), scale=(1, 1, 0.55))
    lathe([(0, 0.95), (0.17, 0.95), (0.16, 1.25), (0.12, 1.52), (0.05, 1.62), (0, 1.64)], "fabric_camel",
          center=(-0.12, 0, 0.05), scale=(1, 1, 0.55), rot=(0, 30, 0))
    lathe([(0, 1.79), (0.16, 1.79), (0.16, 1.805), (0.11, 1.81), (0.1, 1.88), (0.07, 1.93), (0, 1.94)], "leather_black",
          center=(0.12, 0, 0.12))


def phone_table():
    extrude(rounded_rect(0.6, 0.45, 0.16), 0.78, 0.81, "y", "walnut", bevel=0.006)
    box((0, 0.46, 0.02), (0.46, 0.6, 0.36), "walnut", bevel=0.01)
    box((0, 0.1, 0.02), (0.5, 0.2, 0.4), "wood_dark", bevel=0.008)
    box((0, 0.025, 0.02), (0.54, 0.05, 0.44), "wood_dark", bevel=0.008)
    box((0, 0.66, -0.165), (0.4, 0.12, 0.01), "wood_mid", bevel=0.003)
    box((0, 0.66, -0.174), (0.1, 0.015, 0.015), "brass")
    # Le téléphone chandelier.
    lathe([(0, 0.81), (0.055, 0.81), (0.055, 0.83), (0.03, 0.85), (0.012, 0.865), (0, 0.865)], "leather_black")
    cyl((0, 0.98, 0), 0.01, 0.012, 0.25, "leather_black", 10)
    lathe([(0, 0.0), (0.014, 0.0), (0.03, 0.055), (0.033, 0.065), (0, 0.065)], "leather_black",
          center=(0, 1.1, -0.01), rot=(-90, 0, 0))
    tube([(0.0, 1.05, 0.0), (0.03, 1.06, 0.0), (0.04, 1.05, 0.0)], 0.004, "brass")
    cyl((0.065, 0.99, 0.0), 0.012, 0.012, 0.13, "leather_black", 10)
    lathe([(0, 0.0), (0.012, 0.0), (0.032, 0.03), (0.032, 0.04), (0, 0.04)], "leather_black", center=(0.065, 1.055, 0.0))
    tube([(0, 0.83, 0.04), (0.08, 0.8, 0.1), (0.12, 0.81, 0.02), (0.065, 0.92, 0)], 0.004, "ink")


def fireplace():
    """La cheminée de marbre Art déco (1,9 m), son foyer et le miroir à gradins au-dessus."""
    for sx in (-1, 1):
        box((sx * 0.8, 0.6, 0), (0.3, 1.2, 0.5), "marble", bevel=0.01)
        box((sx * 0.68, 0.6, -0.02), (0.06, 1.2, 0.5), "marble_black")
        for k in range(3):
            box((sx * (0.92 - 0.04 * k), 0.6 + 0.04 * k, -0.255), (0.03, 1.2 - 0.08 * k, 0.02), "marble", bevel=0.004)
        box((sx * 0.8, 0.04, -0.01), (0.34, 0.08, 0.54), "marble_black", bevel=0.006)
    box((0, 1.1, 0), (1.9, 0.2, 0.5), "marble", bevel=0.01)
    for k in range(3):
        box((0, 1.04 + 0.05 * k, -0.255), (0.9 - 0.25 * k, 0.04, 0.02), "gold")
    box((0, 1.25, -0.04), (2.06, 0.06, 0.6), "marble_black", bevel=0.01)
    box((0, 1.31, -0.05), (2.12, 0.06, 0.62), "marble", bevel=0.012)
    box((0, 0.5, 0.12), (1.3, 1.0, 0.26), "soot")
    box((0, 0.015, -0.12), (1.4, 0.03, 0.5), "marble_black")
    # Le feu : chenets, bûches et braises.
    for sx in (-1, 1):
        box((sx * 0.3, 0.09, -0.02), (0.03, 0.18, 0.3), "cast_iron")
        sphere((sx * 0.3, 0.2, -0.17), 0.03, "brass")
    for k, (x, rot) in enumerate(((-0.1, 8), (0.12, -6), (0.0, 0))):
        cyl((x, 0.13 + 0.07 * (k == 2), 0.02), 0.06, 0.065, 0.55, "trunk", 10, rot=(0, 90 + rot * 3, 90))
    box((0, 0.05, 0.02), (0.6, 0.05, 0.3), "ember")
    blob((0.0, 0.08, 0.05), 0.12, "ember", scale=(2.2, 0.5, 1.0), jitter=0.2, seed=3)
    # Le pare-feu de laiton.
    tube([(-0.62, 0.02, -0.33), (-0.62, 0.22, -0.33), (0.62, 0.22, -0.33), (0.62, 0.02, -0.33)], 0.012, "brass", smooth=False)
    for k in range(13):
        x = -0.6 + 0.1 * k
        cyl((x, 0.12, -0.33), 0.006, 0.006, 0.2, "brass", 6)
    # Le miroir à gradins.
    # Contre le mur (le fond de la cheminée entre de 15 cm dans le mur).
    with group((0, 2.2, 0.03)):
        extrude(stepped_back(0.62, -0.6, 0.48, steps=3, step=0.05), -0.025, 0.025, "z", "mirror")
        frame = [(x * 1.1, y * 1.1 - 0.0) for x, y in stepped_back(0.62, -0.6, 0.48, steps=3, step=0.05)]
        extrude(frame, 0.025, 0.045, "z", "gold", bevel=0.004)
    sphere((-0.65, 1.42, -0.1), 0.06, "ceramic_blue", scale=(1, 1.4, 1))
    lathe([(0, 0), (0.06, 0), (0.07, 0.03), (0.03, 0.12), (0.045, 0.2), (0, 0.2)], "gold", center=(0.65, 1.34, -0.1), sides=16)


# --- Pièces de service, chambres --------------------------------------------------------

def stove():
    box((0, 0.44, 0), (1.8, 0.86, 0.8), "cast_iron", bevel=0.02)
    box((0, 0.885, 0), (1.86, 0.03, 0.86), "steel", bevel=0.01)
    box((0, 0.04, 0), (1.76, 0.08, 0.76), "soot")
    for x in (-0.55, 0.0, 0.55):
        box((x, 0.45, -0.405), (0.48, 0.5, 0.02), "cast_iron", bevel=0.01)
        tube([(x - 0.15, 0.62, -0.43), (x + 0.15, 0.62, -0.43)], 0.012, "brass", smooth=False)
        cyl((x, 0.38, -0.418), 0.05, 0.05, 0.01, "brass", 16, rot=(90, 0, 0))
    tube([(-0.9, 0.8, -0.46), (0.9, 0.8, -0.46)], 0.014, "brass", smooth=False)
    for i in range(4):
        ring((-0.6 + 0.4 * i, 0.905, 0.05), 0.11, 0.008, "cast_iron", sides=20, section=6)
    lathe([(0, 0), (0.16, 0), (0.17, 0.02), (0.17, 0.2), (0.18, 0.21), (0.16, 0.22), (0, 0.22)], "copper",
          center=(-0.4, 0.9, 0.05), sides=20)
    lathe([(0, 0), (0.17, 0), (0.1, 0.04), (0.03, 0.05), (0.03, 0.07), (0, 0.075)], "copper", center=(-0.4, 1.12, 0.05), sides=20)
    with group((0.4, 0.9, 0.0)):
        lathe([(0, 0), (0.12, 0), (0.14, 0.06), (0.12, 0.16), (0.05, 0.2), (0, 0.21)], "copper", sides=20)
        tube([(0.12, 0.05, 0), (0.2, 0.12, 0), (0.24, 0.18, 0)], 0.015, "copper")
        tube([(-0.06, 0.2, 0), (0.0, 0.3, 0), (0.06, 0.2, 0)], 0.008, "brass")
    r_low, r_high = 0.95 * math.sqrt(2), 0.3 * math.sqrt(2)
    lathe([(0, 1.9), (r_low, 1.9), (r_low, 2.0), (r_high, 2.5), (0, 2.5)], "plaster", center=(0, 0, 0.1), sides=4,
          angle_offset=math.pi / 4, scale=(1, 1, 0.47))
    cyl((0, 2.95, 0.15), 0.1, 0.1, 0.9, "cast_iron", 16)


def safe():
    box((0, 0.47, 0), (0.7, 0.86, 0.6), "safe_green", bevel=0.035, segments=3)
    for sx in (-1, 1):
        for sz in (-1, 1):
            cyl((sx * 0.28, 0.025, sz * 0.22), 0.035, 0.03, 0.05, "brass", 12)
    box((0, 0.47, -0.305), (0.56, 0.7, 0.02), "safe_green", bevel=0.01)
    for size, pos in (((0.5, 0.006, 0.004), (0, 0.79, -0.317)), ((0.5, 0.006, 0.004), (0, 0.15, -0.317)),
                      ((0.006, 0.64, 0.004), (-0.25, 0.47, -0.317)), ((0.006, 0.64, 0.004), (0.25, 0.47, -0.317))):
        box(pos, size, "gold")
    cyl((0.1, 0.55, -0.322), 0.07, 0.07, 0.02, "brass", 32, rot=(90, 0, 0))
    cyl((0.1, 0.55, -0.333), 0.056, 0.056, 0.004, "ink", 32, rot=(90, 0, 0))
    cyl((0.1, 0.55, -0.345), 0.02, 0.026, 0.024, "brass", 16, rot=(90, 0, 0))
    cyl((-0.12, 0.42, -0.33), 0.025, 0.025, 0.03, "brass", 12, rot=(90, 0, 0))
    for k in range(3):
        a = math.radians(90 + 120 * k)
        end = (-0.12 + 0.09 * math.cos(a), 0.42 + 0.09 * math.sin(a), -0.345)
        tube([(-0.12, 0.42, -0.345), end], 0.008, "brass", smooth=False)
        sphere(end, 0.018, "brass")
    for y in (0.27, 0.67):
        cyl((0.29, y, -0.31), 0.018, 0.018, 0.1, "brass", 10)
    box((0, 0.74, -0.317), (0.2, 0.04, 0.004), "gold")


def bathtub():
    outlines = [(superellipse(0.4 * s, 0.85 * s), y) for s, y in ((0.82, 0.14), (0.95, 0.45), (1.0, 0.62))]
    loft(outlines, "enamel")
    extrude(superellipse(0.35, 0.78), 0.62, 0.628, "y", "water")
    tube([(x, 0.625, z) for x, z in superellipse(0.4, 0.85, count=32)], 0.025, "enamel", smooth=False, closed=True)
    for sx in (-1, 1):
        for sz in (-1, 1):
            sphere((sx * 0.29, 0.05, sz * 0.66), 0.05, "brass", scale=(1, 0.8, 1.2))
            cyl((sx * 0.28, 0.11, sz * 0.64), 0.03, 0.045, 0.08, "brass", 10)
    tube([(0, 0.6, 0.86), (0, 0.82, 0.86), (0, 0.84, 0.78), (0, 0.76, 0.74)], 0.018, "brass")
    for sx in (-1, 1):
        cyl((sx * 0.08, 0.7, 0.86), 0.012, 0.012, 0.08, "brass", 8)
        box((sx * 0.08, 0.75, 0.86), (0.06, 0.012, 0.012), "brass")


def boiler():
    lathe([(0, 0.1), (0.58, 0.1), (0.6, 0.15), (0.6, 1.45), (0.55, 1.6), (0.35, 1.7), (0, 1.72)], "cast_iron",
          center=(0, 0, 0.05), sides=24)
    for y in (0.4, 0.9, 1.35):
        ring((0, y, 0.05), 0.605, 0.015, "steel", sides=24, section=6)
    for sx in (-1, 1):
        for sz in (-1, 1):
            box((sx * 0.35, 0.05, 0.05 + sz * 0.35), (0.12, 0.1, 0.12), "cast_iron")
    box((0, 0.38, -0.58), (0.5, 0.44, 0.16), "soot", bevel=0.01)
    box((0, 0.38, -0.665), (0.36, 0.3, 0.02), "cast_iron", bevel=0.006)
    box((0, 0.32, -0.677), (0.26, 0.03, 0.004), "ember")
    tube([(-0.1, 0.46, -0.69), (0.1, 0.46, -0.69)], 0.01, "brass", smooth=False)
    cyl((0.28, 1.2, -0.5), 0.07, 0.07, 0.05, "brass", 24, rot=(90, 0, 0))
    cyl((0.28, 1.2, -0.527), 0.058, 0.058, 0.004, "enamel", 24, rot=(90, 0, 0))
    tube([(0, 1.7, 0.05), (0, 2.0, 0.05), (0.1, 2.15, 0.25), (0.1, 2.6, 0.3)], 0.11, "cast_iron")
    tube([(0.45, 0.6, -0.35), (0.7, 0.6, -0.2), (0.75, 0.6, 0.3)], 0.04, "copper")
    ring((0.72, 0.6, 0.0), 0.06, 0.008, "red_label", sides=12, rot=(0, 0, 90))


def dressing_table():
    extrude(rounded_rect(1.42, 0.52, 0.22), 0.73, 0.76, "y", "walnut", bevel=0.006)
    for sx in (-1, 1):
        box((sx * 0.5, 0.37, 0.0), (0.36, 0.72, 0.46), "walnut", bevel=0.008)
        for i in range(3):
            box((sx * 0.5, 0.15 + 0.2 * i, -0.233), (0.3, 0.16, 0.01), "wood_mid", bevel=0.003)
            box((sx * 0.5, 0.15 + 0.2 * i, -0.241), (0.06, 0.012, 0.012), "gold")
    box((0, 0.68, 0.0), (0.64, 0.08, 0.44), "walnut")
    extrude(arch_outline(0.5, 0.85, 1.7, 0.35), 0.2, 0.225, "z", "mirror")
    frame = [(x * 1.08, 1.45 + (y - 1.45) * 1.06) for x, y in arch_outline(0.5, 0.85, 1.7, 0.35)]
    extrude(frame, 0.225, 0.24, "z", "gold", bevel=0.004)
    for k in range(9):
        a = math.pi * k / 8
        sphere((0.56 * math.cos(a), 1.7 + 0.41 * math.sin(a), 0.19), 0.033, "glow", segments=10, rings=6)
    for y in (1.0, 1.3, 1.6):
        for sx in (-1, 1):
            sphere((sx * 0.56, y, 0.19), 0.033, "glow", segments=10, rings=6)
    lathe([(0, 0), (0.035, 0), (0.04, 0.06), (0.012, 0.09), (0.012, 0.11), (0.025, 0.12), (0, 0.13)], "glass",
          center=(-0.35, 0.76, 0.05), sides=12)
    lathe([(0, 0), (0.06, 0), (0.06, 0.04), (0, 0.04)], "velvet_rose", center=(0.3, 0.76, 0.05), sides=16)
    stool_round((0, 0, -0.55))


def folding_screen():
    for i in range(3):
        angle = -25.0 + 25.0 * i
        with group((-0.55 + 0.55 * i, 0.0, 0.08 * abs(i - 1)), (0, angle, 0)):
            box((0, 0.92, 0), (0.55, 1.8, 0.03), "lacquer", bevel=0.008)
            box((0, 0.94, 0), (0.47, 1.6, 0.036), "silk_rose")
            for k in range(7):
                a = math.radians(-36 + 12 * k)
                box((0.18 * math.sin(a), 0.22 + 0.18 * math.cos(a), -0.02), (0.008, 0.36, 0.004), "gold",
                    rot=(0, 0, -math.degrees(a)))
            box((0, 1.86, 0), (0.3, 0.06, 0.03), "lacquer", bevel=0.006)
            box((0, 1.91, 0), (0.14, 0.05, 0.03), "lacquer", bevel=0.006)
            for sx in (-1, 1):
                box((sx * 0.2, 0.03, 0), (0.06, 0.06, 0.05), "lacquer")


def darkroom_tanks():
    box((0, 0.45, 0), (2.0, 0.9, 0.6), "tile_white", bevel=0.01)
    box((0, 0.905, 0), (2.04, 0.03, 0.64), "tile_white", bevel=0.006)
    for i in range(3):
        box((-0.66 + 0.66 * i, 0.45, -0.305), (0.6, 0.7, 0.012), "wood_mid", bevel=0.004)
        box((-0.66 + 0.66 * i + 0.2, 0.6, -0.315), (0.012, 0.1, 0.012), "brass")
    for i in range(3):
        x = -0.6 + 0.6 * i
        box((x, 0.925, 0), (0.45, 0.01, 0.4), "enamel")
        for size, pos in (((0.45, 0.07, 0.015), (0, 0.955, -0.193)), ((0.45, 0.07, 0.015), (0, 0.955, 0.193)),
                          ((0.015, 0.07, 0.4), (-0.218, 0.955, 0)), ((0.015, 0.07, 0.4), (0.218, 0.955, 0))):
            box((x + pos[0], pos[1], pos[2]), size, "enamel")
        box((x, 0.95, 0), (0.42, 0.01, 0.37), "water")
    tube([(-1.0, 1.9, 0.1), (1.0, 1.9, 0.1)], 0.003, "ink", smooth=False)
    for i in range(4):
        x = -0.7 + 0.45 * i
        box((x, 1.74, 0.1), (0.24, 0.3, 0.004), "paper")
        box((x, 1.895, 0.1), (0.015, 0.04, 0.012), "wood_light")
    box((0.82, 1.55, 0.27), (0.2, 0.16, 0.06), "cast_iron", bevel=0.006)
    box((0.82, 1.55, 0.238), (0.16, 0.12, 0.006), "glow_red")
    for i in range(3):
        lathe([(0, 0), (0.04, 0), (0.042, 0.14), (0.015, 0.18), (0.015, 0.21), (0, 0.21)], "glass_brown",
              center=(0.78 + 0.07 * i, 0.92, 0.15), sides=12)


# --- Dehors ---------------------------------------------------------------------------

def palm():
    lathe([(0, 0), (0.15, 0), (0.16, 0.04), (0.13, 0.06), (0.18, 0.2), (0.22, 0.42), (0.23, 0.46), (0.21, 0.48), (0, 0.48)],
          "ceramic_blue", sides=16)
    ring((0, 0.4, 0), 0.205, 0.012, "gold", sides=16, section=6)
    cyl((0, 0.47, 0), 0.19, 0.19, 0.02, "soil", 16)
    cyl((0, 0.62, 0), 0.035, 0.05, 0.3, "trunk", 8)
    rng = random.Random(4)
    for k in range(9):
        a = 2 * math.pi * k / 9 + rng.uniform(-0.15, 0.15)
        length = rng.uniform(0.38, 0.5)
        rise = rng.uniform(0.4, 0.6)
        direction = Vector((math.cos(a), 0, math.sin(a)))
        side = Vector((-math.sin(a), 0, math.cos(a)))
        path, widths = [], []
        for i in range(9):
            t = i / 8.0
            p = Vector((0, 0.75, 0)) + direction * length * t + Vector((0, rise * t - (rise + 0.35) * t * t, 0))
            path.append(tuple(p))
            widths.append(0.13 * math.sin(math.pi * min(t, 0.98)) ** 0.7 * (1.0 - 0.3 * t))
        leaf(path, widths, side, "leaf" if k % 2 == 0 else "leaf_dark")
    for k in range(3):
        a = 2 * math.pi * k / 3 + 0.5
        direction = Vector((math.cos(a), 0, math.sin(a)))
        side = Vector((-math.sin(a), 0, math.cos(a)))
        path = [tuple(Vector((0, 0.75, 0)) + direction * 0.15 * t + Vector((0, 0.6 * t, 0))) for t in (0, 0.25, 0.5, 0.75, 1.0)]
        leaf(path, [0.0, 0.05, 0.06, 0.04, 0.0], side, "leaf_light")


def sundial():
    """Le cadran solaire au milieu de la roseraie."""
    cyl((0, 0.05, 0), 0.52, 0.56, 0.1, "stone", 8)
    cyl((0, 0.13, 0), 0.4, 0.44, 0.08, "stone", 8)
    lathe([(0, 0.16), (0.24, 0.16), (0.25, 0.22), (0.16, 0.28), (0.12, 0.42), (0.17, 0.62), (0.13, 0.82), (0.2, 0.9), (0.31, 0.94), (0.33, 1.0),
           (0.31, 1.03), (0, 1.03)], "stone", sides=20)
    cyl((0, 1.045, 0), 0.25, 0.25, 0.03, "copper", 28)
    ring((0, 1.062, 0), 0.215, 0.006, "gold", sides=32, section=6)
    for h in range(12):
        a = math.pi * (h - 0.5) / 11
        box((0.185 * math.cos(a), 1.064, -0.185 * math.sin(a)), (0.045, 0.006, 0.008), "gold", rot=(0, math.degrees(a), 0))
    # Le style, qui montre l'heure par son ombre.
    for k in range(5):
        t = k / 4.0
        box((0, 1.06 + 0.075 * t, 0.12 - 0.2 * t), (0.01, 0.15 * t + 0.012, 0.055), "brass")
    tube([(0, 1.06, 0.15), (0, 1.22, -0.12)], 0.008, "brass")


def croquet_hoop():
    tube([(-0.1, 0, 0), (-0.1, 0.24, 0), (-0.08, 0.3, 0), (0.08, 0.3, 0), (0.1, 0.24, 0), (0.1, 0, 0)], 0.011, "paint_cream", smooth=False)


def croquet_stand():
    """Le râtelier : six maillets, six boules, laissé sur la pelouse."""
    for sx in (-1, 1):
        box((sx * 0.44, 0.36, 0), (0.05, 0.72, 0.05), "wood_mid", bevel=0.006)
        box((sx * 0.44, 0.03, 0), (0.06, 0.06, 0.42), "wood_mid", bevel=0.006)
    box((0, 0.68, 0), (0.92, 0.05, 0.12), "wood_mid", bevel=0.006)
    box((0, 0.1, 0), (0.86, 0.03, 0.24), "wood_mid", bevel=0.005)
    colors = ["red_lacquer", "ceramic_blue", "lacquer", "gold", "leaf_dark", "paint_cream"]
    for k, paint in enumerate(colors):
        x = -0.33 + 0.132 * k
        cyl((x, 0.54, -0.075), 0.012, 0.014, 0.72, "wood_light", 8)
        cyl((x, 0.2, -0.075), 0.036, 0.036, 0.2, "wood_light", 12, rot=(90, 0, 0))
        cyl((x, 0.72, -0.075), 0.0155, 0.0155, 0.05, paint, 8)
        for sz in (-1, 1):
            cyl((x, 0.2, -0.075 + sz * 0.07), 0.038, 0.038, 0.02, paint, 12, rot=(90, 0, 0))
        sphere((x, 0.16, 0.06), 0.046, paint, segments=14, rings=8)


def rose_arch():
    """L'arche de fer forgé : deux échelles reliées par des arceaux (les rosiers sont des plantes)."""
    for sz in (-1, 1):
        points = [(-1.22, 0, sz * 0.28), (-1.22, 1.9, sz * 0.28)]
        points += [(1.22 * math.cos(a), 1.95 + 0.68 * math.sin(a), sz * 0.28) for a in (math.pi * (1 - k / 12.0) for k in range(1, 12))]
        points += [(1.22, 1.9, sz * 0.28), (1.22, 0, sz * 0.28)]
        tube(points, 0.018, "iron")
    for sx in (-1, 1):
        for k in range(7):
            box((sx * 1.22, 0.22 + 0.28 * k, 0), (0.014, 0.014, 0.56), "iron")
    for k in range(1, 12):
        a = math.pi * k / 12.0
        box((1.22 * math.cos(a), 1.95 + 0.68 * math.sin(a), 0), (0.014, 0.014, 0.56), "iron")
    sphere((0, 2.7, -0.28), 0.045, "gold")
    sphere((0, 2.7, 0.28), 0.045, "gold")


def rake():
    """Un râteau à feuilles, posé dans l'herbe à côté de son tas."""
    tube([(0, 0.04, 0.75), (0, 0.07, -0.55)], 0.014, "wood_light")
    for k in range(9):
        a = math.radians(-32 + 8 * k)
        tube([(0, 0.07, -0.52), (0.34 * math.sin(a), 0.075, -0.52 - 0.36 * math.cos(a)), (0.38 * math.sin(a), 0.01, -0.52 - 0.42 * math.cos(a))], 0.0045, "wood_mid", smooth=False)
    tube([(-0.12, 0.078, -0.76), (0, 0.08, -0.78), (0.12, 0.078, -0.76)], 0.006, "iron")


def fountain():
    lathe([(0, 0.0), (3.1, 0.0), (3.1, 0.5), (3.15, 0.55), (3.15, 0.62), (2.9, 0.62), (2.9, 0.25), (0, 0.25)], "stone", sides=48)
    cyl((0, 0.52, 0), 2.9, 2.9, 0.02, "water", 48)
    lathe([(0, 0.25), (0.45, 0.25), (0.45, 0.4), (0.3, 0.5), (0.26, 1.4), (0.32, 1.45), (0, 1.45)], "stone", sides=16)
    lathe([(0, 1.45), (0.3, 1.45), (0.88, 1.85), (0.92, 1.95), (0.86, 1.95), (0.3, 1.75), (0, 1.75)], "stone", sides=28)
    cyl((0, 1.86, 0), 0.6, 0.6, 0.02, "water", 24)
    lathe([(0, 1.75), (0.18, 1.75), (0.18, 1.85), (0.12, 1.85), (0.12, 2.0), (0.07, 2.0), (0.07, 2.2), (0, 2.3)], "stone",
          sides=8)


def gazebo():
    lathe([(0, 0), (3.7, 0), (3.7, 0.4), (0, 0.4)], "stone", sides=8, angle_offset=math.pi / 8)
    for k in range(8):
        a = math.pi / 8 + 2 * math.pi * k / 8
        lathe([(0, 0.4), (0.17, 0.4), (0.17, 0.52), (0.12, 0.6), (0.1, 3.0), (0.16, 3.05), (0.16, 3.12), (0, 3.12)], "stucco",
              center=(3.3 * math.cos(a), 0, 3.3 * math.sin(a)), sides=12)
    lathe([(3.1, 3.12), (3.55, 3.12), (3.55, 3.4), (3.1, 3.4)], "stucco", sides=8, angle_offset=math.pi / 8, closed=True)
    lathe([(0, 3.38), (4.1, 3.38), (4.1, 3.48), (2.6, 4.0), (1.0, 4.35), (0.25, 4.5), (0, 4.55)], "slate", sides=8,
          angle_offset=math.pi / 8)
    lathe([(0, 4.5), (0.12, 4.5), (0.05, 4.7), (0.1, 4.85), (0, 5.05)], "gold", sides=12)


def gate_pillar():
    box((0, 0.15, 0), (0.84, 0.3, 0.84), "stone", bevel=0.01)
    box((0, 1.5, 0), (0.7, 2.4, 0.7), "stone", bevel=0.01)
    for a in range(4):
        with group((0, 0, 0), (0, 90 * a, 0)):
            for sx in (-1, 1):
                box((sx * 0.15, 1.5, -0.352), (0.04, 2.0, 0.01), "stone_dark")
    box((0, 2.76, 0), (0.86, 0.12, 0.86), "stone", bevel=0.01)
    box((0, 2.86, 0), (0.7, 0.08, 0.7), "stone", bevel=0.008)
    cyl((0, 2.94, 0), 0.16, 0.2, 0.08, "stone", 16)
    sphere((0, 3.15, 0), 0.24, "stone", segments=24, rings=14)


def billiard():
    box((0, 0.7, 0), (2.7, 0.16, 1.55), "walnut", bevel=0.02)
    box((0, 0.785, 0), (2.45, 0.02, 1.3), "felt")
    for z in (-0.66, 0.66):
        box((0, 0.805, z), (2.4, 0.04, 0.06), "felt", bevel=0.01)
    for x in (-1.24, 1.24):
        box((x, 0.805, 0), (0.06, 0.04, 1.24), "felt", bevel=0.01)
    for x in (-1.24, 0.0, 1.24):
        for z in (-0.66, 0.66):
            cyl((x, 0.79, z), 0.055, 0.055, 0.05, "ink", 12)
    box((0, 0.55, 0), (2.4, 0.14, 1.25), "wood_dark", bevel=0.01)
    for x in (-1.15, 0.0, 1.15):
        for z in (-0.6, 0.6):
            lathe([(0, 0), (0.09, 0), (0.09, 0.05), (0.06, 0.1), (0.08, 0.3), (0.05, 0.5), (0.07, 0.62), (0, 0.62)], "walnut",
                  center=(x, 0, z), sides=12)
    for i, material in enumerate(("ivory", "red_label", "brass", "red_label")):
        sphere((-0.5 + 0.18 * i, 0.826, 0.1 * (i % 2)), 0.03, material, segments=12, rings=8)
    tube([(-0.9, 0.835, 0.35), (0.5, 0.83, 0.42)], 0.008, "wood_light", smooth=False)


def lamp_post():
    lathe([(0, 0), (0.2, 0), (0.2, 0.08), (0.15, 0.12), (0.15, 0.3), (0.1, 0.38), (0.08, 0.45), (0, 0.45)], "cast_iron",
          sides=8, angle_offset=math.pi / 8)
    lathe([(0, 0.45), (0.06, 0.45), (0.045, 2.6), (0, 2.6)], "cast_iron", sides=12)
    ring((0, 1.2, 0), 0.055, 0.012, "cast_iron", sides=12, section=6)
    lathe([(0, 2.58), (0.05, 2.58), (0.16, 2.72), (0, 2.72)], "cast_iron", sides=4, angle_offset=math.pi / 4)
    lathe([(0, 2.72), (0.15, 2.72), (0.21, 3.12), (0, 3.12)], "glow_glass", sides=4, angle_offset=math.pi / 4)
    for k in range(4):
        a = math.pi / 4 + math.pi / 2 * k
        tube([(0.155 * math.cos(a), 2.72, 0.155 * math.sin(a)), (0.215 * math.cos(a), 3.12, 0.215 * math.sin(a))], 0.012,
             "cast_iron", smooth=False)
    lathe([(0, 3.12), (0.27, 3.12), (0.27, 3.15), (0.05, 3.32), (0, 3.32)], "cast_iron", sides=4, angle_offset=math.pi / 4)
    sphere((0, 3.36, 0), 0.035, "cast_iron")


def telephone_pole():
    cyl((0, 3.5, 0), 0.11, 0.14, 7.0, "trunk", 10)
    box((0, 6.6, 0), (1.4, 0.1, 0.1), "trunk", bevel=0.01)
    for i in range(3):
        x = -0.5 + 0.5 * i
        cyl((x, 6.7, 0), 0.008, 0.008, 0.1, "iron", 6)
        lathe([(0, 0), (0.035, 0), (0.04, 0.03), (0.025, 0.06), (0.03, 0.08), (0, 0.09)], "enamel", center=(x, 6.72, 0), sides=10)
    box((0, 1.3, -0.15), (0.3, 0.4, 0.15), "slate", bevel=0.01)


# --- Véhicules --------------------------------------------------------------------------

def wheel(center, axis_x=True, size=1.0):
    rot = (0, 0, 90) if axis_x else (90, 0, 0)
    with group(center, rot, size):
        lathe([(0.24, -0.1), (0.36, -0.11), (0.39, -0.06), (0.39, 0.06), (0.36, 0.11), (0.24, 0.1)], "rubber", sides=24,
              closed=True)
        lathe([(0.25, -0.114), (0.33, -0.114), (0.33, -0.108), (0.25, -0.108)], "whitewall", sides=24, closed=True)
        lathe([(0.25, 0.108), (0.33, 0.108), (0.33, 0.114), (0.25, 0.114)], "whitewall", sides=24, closed=True)
        lathe([(0, -0.12), (0.08, -0.12), (0.25, -0.1), (0.25, 0.1), (0.08, 0.12), (0, 0.12)], "chrome", sides=20)


def fender(z_center, side):
    """L'aile au-dessus d'une roue, du côté side (+1 droite, -1 gauche)."""
    outer = [(z_center + 0.5 * math.cos(math.radians(a)), 0.38 + 0.5 * math.sin(math.radians(a))) for a in range(0, 181, 15)]
    inner = [(z_center + 0.43 * math.cos(math.radians(a)), 0.38 + 0.43 * math.sin(math.radians(a))) for a in range(180, -1, -15)]
    points = outer + inner
    x0, x1 = (0.62, 0.94) if side > 0 else (-0.94, -0.62)
    return points, x0, x1


def car(paint="paint_black", trim="paint_cream"):
    box((0, 0.72, 0.35), (1.62, 0.5, 2.9), paint, bevel=0.06, segments=3)
    box((0, 0.86, -1.5), (1.1, 0.42, 1.5), paint, bevel=0.05, segments=3)
    for sx in (-1, 1):
        for i in range(6):
            box((sx * 0.552, 0.9, -1.9 + 0.13 * i), (0.008, 0.18, 0.05), "chrome")
    box((0, 0.82, -2.25), (0.78, 0.66, 0.08), "chrome", bevel=0.03)
    for i in range(9):
        box((-0.28 + 0.07 * i, 0.82, -2.292), (0.025, 0.54, 0.01), "lacquer")
    sphere((0, 1.17, -2.22), 0.03, "chrome")
    cabin = [(-0.62, 1.0), (-0.5, 1.66), (1.35, 1.68), (1.75, 1.45), (1.9, 1.0)]
    extrude(cabin, -0.76, 0.76, "x", trim, bevel=0.04)
    for sx in (-1, 1):
        a0, a1 = (0.758, 0.772) if sx > 0 else (-0.772, -0.758)
        extrude([(-0.45, 1.1), (-0.37, 1.58), (0.45, 1.6), (0.45, 1.1)], a0, a1, "x", "glass_dark")
        extrude([(0.56, 1.1), (0.56, 1.6), (1.3, 1.61), (1.6, 1.42), (1.65, 1.1)], a0, a1, "x", "glass_dark")
        box((sx * 0.77, 1.05, 0.5), (0.02, 0.02, 0.1), "chrome")
    box((0, 1.33, -0.575), (1.4, 0.62, 0.02), "glass_dark", rot=(10, 0, 0))
    box((0, 1.57, 1.57), (1.0, 0.3, 0.02), "glass_dark", rot=(-60, 0, 0))
    for z in (-1.45, 1.45):
        for side in (-1, 1):
            points, x0, x1 = fender(z, side)
            extrude(points, x0, x1, "x", paint, bevel=0.015)
    for sx in (-1, 1):
        box((sx * 0.79, 0.42, 0.0), (0.3, 0.04, 1.95), "rubber", bevel=0.01)
    for sx in (-1, 1):
        for z in (-1.45, 1.45):
            wheel((sx * 0.85, 0.38, z))
    for sx in (-1, 1):
        sphere((sx * 0.55, 1.0, -2.12), 0.13, "chrome", scale=(1, 1, 0.8))
        cyl((sx * 0.55, 1.0, -2.215), 0.105, 0.105, 0.02, "glow", 20, rot=(90, 0, 0))
        tube([(sx * 0.55, 0.9, -2.08), (sx * 0.6, 0.8, -1.9)], 0.015, "chrome", smooth=False)
        box((sx * 0.62, 0.82, 1.86), (0.08, 0.06, 0.03), "glow_red")
    box((0, 0.45, -2.42), (1.75, 0.08, 0.06), "chrome", bevel=0.02)
    box((0, 0.45, 2.0), (1.75, 0.08, 0.06), "chrome", bevel=0.02)
    box((0, 0.86, 1.92), (1.2, 0.44, 0.26), paint, bevel=0.04)
    wheel((0, 0.85, 2.15), axis_x=False, size=0.9)


def van():
    box((0, 1.45, 0.65), (2.0, 2.0, 3.6), "paint_cream", bevel=0.05)
    box((0, 1.05, -1.6), (1.9, 1.3, 1.2), "paint_green", bevel=0.06, segments=3)
    box((0, 0.85, -2.35), (1.2, 0.6, 0.4), "paint_green", bevel=0.05)
    box((0, 0.82, -2.56), (0.7, 0.5, 0.05), "chrome", bevel=0.02)
    box((0, 1.42, -2.21), (1.7, 0.5, 0.03), "glass_dark")
    for sx in (-1, 1):
        box((sx * 0.955, 1.4, -1.6), (0.02, 0.45, 0.8), "glass_dark")
        box((sx * 1.012, 1.7, 0.65), (0.02, 0.6, 2.4), "red_label")
        box((sx * 1.014, 1.7, 0.65), (0.02, 0.04, 2.3), "gold")
        for z in (-1.4, 1.8):
            wheel((sx * 0.95, 0.4, z), size=1.05)
        points, x0, x1 = fender(-1.4, sx)
        extrude([(z, y) for z, y in points], x0 + sx * 0.04, x1 + sx * 0.04, "x", "paint_green", bevel=0.015)
        sphere((sx * 0.6, 1.0, -2.45), 0.12, "chrome", scale=(1, 1, 0.8))
        cyl((sx * 0.6, 1.0, -2.54), 0.1, 0.1, 0.02, "glow", 20, rot=(90, 0, 0))
    box((0, 0.45, -2.6), (1.9, 0.08, 0.06), "chrome", bevel=0.02)
    box((0, 0.45, 2.5), (2.0, 0.08, 0.06), "chrome", bevel=0.02)
    cyl((0.6, 3.25, 1.5), 0.015, 0.02, 1.6, "iron", 6)
    for z, a in ((0.2, -100), (1.2, 100)):
        lathe([(0, 0), (0.03, 0), (0.2, 0.35), (0.2, 0.36), (0, 0.06)], "chrome", center=(-0.4, 2.6, z), rot=(a, 0, 0), sides=16)
        box((-0.4, 2.5, z), (0.08, 0.1, 0.08), "iron")


# --- Luminaires (origine : l'ampoule) ----------------------------------------------------

def light_chandelier():
    sphere((0, 0, 0), 0.07, "glow")
    lathe([(0, -0.18), (0.08, -0.18), (0.3, -0.06), (0.34, 0.0), (0.32, 0.02), (0.08, -0.1), (0, -0.1)], "glow_glass", sides=32)
    ring((0, 0.005, 0), 0.335, 0.012, "brass", sides=32, section=6)
    lathe([(0.2, 0.06), (0.24, 0.06), (0.24, 0.16), (0.2, 0.16)], "glow_glass", sides=32, closed=True)
    for y in (0.06, 0.16):
        ring((0, y, 0), 0.243, 0.008, "brass", sides=32, section=6)
    lathe([(0.12, 0.22), (0.15, 0.22), (0.15, 0.3), (0.12, 0.3)], "glow_glass", sides=24, closed=True)
    ring((0, 0.3, 0), 0.153, 0.007, "brass", sides=24, section=6)
    cyl((0, 0.25, 0), 0.015, 0.015, 0.5, "brass", 10)
    lathe([(0, 0.38), (0.1, 0.38), (0.06, 0.44), (0.02, 0.46), (0, 0.46)], "brass", sides=16)
    for k in range(4):
        a = math.pi / 4 + math.pi / 2 * k
        c, s = math.cos(a), math.sin(a)
        tube([(0, 0.36, 0), (0.24 * c, 0.16, 0.24 * s)], 0.006, "brass", smooth=False)
        tube([(0.24 * c, 0.06, 0.24 * s), (0.33 * c, 0.005, 0.33 * s)], 0.006, "brass", smooth=False)
    for k in range(16):
        a = 2 * math.pi * k / 16
        sphere((0.33 * math.cos(a), -0.05, 0.33 * math.sin(a)), 0.016, "glass", scale=(1, 1.8, 1), segments=8, rings=5)


def light_pendant():
    sphere((0, 0, 0), 0.05, "glow")
    lathe([(0, -0.14), (0.06, -0.14), (0.2, -0.06), (0.24, 0.02), (0.22, 0.03), (0.06, -0.08), (0, -0.08)], "glow_glass", sides=28)
    ring((0, 0.025, 0), 0.235, 0.008, "brass", sides=28, section=6)
    for k in range(3):
        a = 2 * math.pi * k / 3
        tube([(0.23 * math.cos(a), 0.025, 0.23 * math.sin(a)), (0, 0.36, 0)], 0.004, "brass", smooth=False)
    lathe([(0, 0.35), (0.06, 0.35), (0.04, 0.4), (0, 0.4)], "brass", sides=12)


def light_enamel():
    lathe([(0.045, 0.055), (0.195, -0.06), (0.19, -0.05), (0.04, 0.06)], "enamel_green", sides=24, closed=True)
    cyl((0, 0.085, 0), 0.035, 0.045, 0.05, "enamel_green", 12)
    sphere((0, -0.02, 0), 0.045, "glow")
    cyl((0, 0.25, 0), 0.006, 0.006, 0.3, "ink", 6)


def light_floor_lamp():
    lathe([(0, 0), (0.18, 0), (0.18, 0.03), (0.13, 0.05), (0.13, 0.08), (0.06, 0.1), (0, 0.1)], "brass", sides=8,
          angle_offset=math.pi / 8)
    cyl((0, 0.8, 0), 0.014, 0.014, 1.4, "brass", 10)
    sphere((0, 1.0, 0), 0.025, "brass")
    lathe([(0.134, 1.72), (0.234, 1.45), (0.24, 1.45), (0.14, 1.72)], "glow_shade", sides=24, closed=True)
    sphere((0, 1.55, 0), 0.05, "glow")


def light_desk_lamp():
    """La lampe de bureau à abat-jour vert (origine : l'ampoule)."""
    lathe([(0, -0.3), (0.09, -0.3), (0.09, -0.285), (0.05, -0.27), (0, -0.27)], "brass", sides=20)
    cyl((0, -0.15, 0.03), 0.01, 0.01, 0.26, "brass", 8)
    tube([(0, -0.03, 0.03), (0, 0.02, 0.0)], 0.008, "brass", smooth=False)
    shade = [(0.075 * math.cos(math.radians(a)), -0.02 + 0.065 * math.sin(math.radians(a))) for a in range(0, 181, 15)]
    extrude(shade, -0.13, 0.13, "x", "glow_green", bevel=0.004)
    sphere((0, -0.03, 0), 0.03, "glow")


def light_table_lamp():
    """La lampe de table des consoles et des tables de nuit (origine : le pied, posé sur le meuble).
    Refaite par le script : l'abat-jour du modèle fait par une IA était rayé et troué."""
    for x in (-0.085, 0.085):
        for z in (-0.085, 0.085):
            box((x, 0.0075, z), (0.05, 0.015, 0.05), "lacquer", 0.003)
    y = 0.015
    for half, tall, material in ((0.108, 0.022, "lacquer"), (0.09, 0.014, "brass"), (0.074, 0.02, "lacquer"),
                                 (0.06, 0.013, "brass"), (0.046, 0.018, "lacquer")):
        box((0, y + tall / 2, 0), (half * 2, tall, half * 2), material, 0.003)
        y += tall
    lathe([(0, y), (0.036, y), (0.036, y + 0.012), (0.028, y + 0.02), (0.028, y + 0.03), (0, y + 0.03)], "brass", sides=24)
    cyl((0, 0.225, 0), 0.0185, 0.021, 0.19, "wood_light", 24)
    for k in range(12):
        a = 2 * math.pi * k / 12
        cyl((0.0205 * math.cos(a), 0.225, 0.0205 * math.sin(a)), 0.0032, 0.0036, 0.19, "wood_light", 6)
    lathe([(0, 0.315), (0.024, 0.315), (0.034, 0.332), (0.034, 0.344), (0.012, 0.35), (0.008, 0.4), (0, 0.4)], "brass", sides=24)
    # L'abat-jour : une paroi mince, un galon doré en haut et en bas.
    lathe([(0.168, 0.335), (0.152, 0.585), (0.148, 0.585), (0.164, 0.335)], "glow_shade", sides=40, closed=True)
    ring((0, 0.338, 0), 0.1675, 0.0035, "brass", sides=40, section=6)
    ring((0, 0.582, 0), 0.1515, 0.0035, "brass", sides=40, section=6)
    sphere((0, 0.44, 0), 0.032, "glow", segments=12, rings=8)
    for k in range(3):
        a = 2 * math.pi * k / 3
        tube([(0, 0.57, 0), (0.15 * math.cos(a), 0.575, 0.15 * math.sin(a))], 0.0022, "brass", smooth=False, bevel_resolution=1)
    cyl((0, 0.5, 0), 0.0035, 0.0035, 0.18, "brass", 8)
    sphere((0, 0.6, 0), 0.01, "brass", segments=10, rings=6)


def radiator_cast_iron():
    """Un radiateur en fonte à quatorze éléments, avec son robinet et son retour en laiton."""
    count, step = 14, 0.082
    first = -step * (count - 1) / 2
    for i in range(count):
        x = first + i * step
        ends = i in (0, count - 1)
        # Chaque élément : deux colonnes arrondies reliées en haut et en bas.
        for z in (-0.05, 0.05):
            cyl((x, 0.44, z), 0.024, 0.024, 0.56, "enamel", 12)
        for y in (0.16, 0.72):
            box((x, y, 0), (0.05, 0.075, 0.165), "enamel", 0.022, segments=2)
        box((x, 0.44, 0), (0.016, 0.5, 0.08), "enamel")
        if ends:
            for z in (-0.06, 0.06):
                cyl((x, 0.065, z), 0.022, 0.015, 0.13, "enamel", 10)
                cyl((x, 0.008, z), 0.02, 0.024, 0.016, "enamel", 10)
    for y in (0.16, 0.72):
        cyl((0, y, 0), 0.021, 0.021, step * count, "enamel", 12, rot=(0, 0, 90))
    for side in (-1, 1):
        x = side * 0.625
        cyl((side * 0.592, 0.16, 0), 0.013, 0.013, 0.07, "brass", 10, rot=(0, 0, 90))
        cyl((x, 0.09, 0), 0.011, 0.011, 0.18, "brass", 10)
        lathe([(0, 0.0), (0.028, 0.0), (0.028, 0.008), (0.014, 0.014), (0, 0.014)], "brass", (x, 0, 0), sides=16)
        lathe([(0, -0.024), (0.018, -0.024), (0.022, 0), (0.018, 0.024), (0, 0.024)], "brass", (x, 0.16, 0), sides=12)
    cyl((-0.625, 0.2, 0), 0.006, 0.006, 0.05, "brass", 8)
    lathe([(0, -0.012), (0.024, -0.012), (0.03, 0.0), (0.024, 0.012), (0, 0.012)], "brass", (-0.625, 0.228, 0), sides=8)


# --- Objets de l'histoire (origine : celle du groupe remplacé dans StoryProps) ----------

def revolver():
    box((0.02, 0.0, 0), (0.1, 0.055, 0.022), "gunmetal", bevel=0.004)
    cyl((0.0, 0.0, 0), 0.022, 0.022, 0.045, "gunmetal", 12, rot=(0, 0, 90))
    cyl((-0.085, 0.012, 0), 0.009, 0.009, 0.13, "gunmetal", 12, rot=(0, 0, 90))
    box((-0.145, 0.024, 0), (0.006, 0.008, 0.004), "gunmetal")
    box((0.07, 0.035, 0), (0.015, 0.02, 0.008), "gunmetal", rot=(0, 0, -30))
    extrude([(0.05, -0.02), (0.085, -0.02), (0.13, -0.09), (0.115, -0.105), (0.075, -0.1), (0.045, -0.04)], -0.013, 0.013, "z",
            "walnut", bevel=0.004)
    tube([(0.0, -0.025, 0), (0.01, -0.05, 0), (0.04, -0.05, 0), (0.05, -0.028, 0)], 0.003, "gunmetal")
    box((0.025, -0.035, 0), (0.004, 0.02, 0.004), "gunmetal")


def hatbox_console():
    box((0, 0.785, 0), (0.92, 0.03, 0.42), "walnut", bevel=0.006)
    box((0, 0.72, 0), (0.84, 0.1, 0.36), "walnut", bevel=0.004)
    box((0, 0.15, 0), (0.84, 0.02, 0.34), "wood_dark")
    for sx in (-1, 1):
        for sz in (-1, 1):
            square_leg(sx * 0.42, sz * 0.17, 0.77, 0.022, 0.015, "wood_dark")
    lathe([(0, 0.8), (0.2, 0.8), (0.2, 1.02), (0, 1.02)], "fabric_green", center=(0.15, 0, 0), sides=28)
    for y in (0.86, 0.96):
        ring((0.15, y, 0), 0.201, 0.004, "gold", sides=28, section=4)
    lathe([(0, 1.0), (0.21, 1.0), (0.21, 1.04), (0, 1.04)], "cloth_cream", center=(0.15, 0, 0), sides=28)
    box((0.15, 1.043, 0), (0.43, 0.006, 0.04), "velvet_red")
    box((0.15, 1.043, 0), (0.04, 0.006, 0.43), "velvet_red")
    sphere((0.15, 1.055, 0), 0.03, "velvet_red", scale=(1.6, 0.6, 1.0))
    lathe([(0, 0.8), (0.15, 0.8), (0.15, 0.98), (0, 0.98)], "cloth_cream", center=(-0.25, 0, 0.02), sides=24)
    lathe([(0, 0.96), (0.155, 0.96), (0.155, 0.99), (0, 0.99)], "velvet_rose", center=(-0.25, 0, 0.02), sides=24)


def tome():
    for sx in (-1, 1):
        box((sx * 0.023, 0.12, -0.03), (0.004, 0.24, 0.17), "book_red", bevel=0.001)
    box((0, 0.12, 0.052), (0.05, 0.24, 0.012), "book_red", bevel=0.004)
    box((0, 0.12, -0.035), (0.042, 0.23, 0.158), "paper")
    for y in (0.04, 0.2):
        box((0, y, 0.059), (0.046, 0.008, 0.002), "gold")


def record_sleeve():
    cyl((0.07, 0.004, -0.02), 0.15, 0.15, 0.003, "ink", 40)
    cyl((0.07, 0.0058, -0.02), 0.045, 0.045, 0.0008, "red_label", 20)
    box((0, 0.004, 0), (0.31, 0.006, 0.31), "velvet_red")
    box((0.03, 0.0075, 0.03), (0.15, 0.002, 0.17), "paper")
    box((0.03, 0.0085, 0.035), (0.11, 0.001, 0.12), "slate")
    box((0.0, 0.0075, -0.11), (0.24, 0.002, 0.04), "gold")
    for k in range(5):
        box((-0.13 + 0.004 * k, 0.0078, 0.0), (0.002, 0.001, 0.29), "gold")


def key_board():
    box((0, 0.22, 0.012), (0.68, 0.52, 0.02), "wood_mid", bevel=0.006)
    box((0, 0.22, 0.0), (0.62, 0.46, 0.03), "wood_dark", bevel=0.004)
    box((0, 0.47, -0.005), (0.3, 0.06, 0.03), "wood_mid", bevel=0.006)
    for i in range(4):
        x = -0.22 + i * 0.147
        box((x, 0.08, -0.018), (0.09, 0.03, 0.003), "paper")
        cyl((x, 0.3, -0.03), 0.006, 0.006, 0.04, "brass", 6, rot=(90, 0, 0))


def key(material):
    ring((0, 0.03, 0), 0.012, 0.003, material, sides=16, section=6, rot=(90, 0, 0))
    cyl((0, -0.01, 0), 0.0035, 0.0035, 0.07, material, 8)
    box((0.006, -0.035, 0), (0.012, 0.012, 0.004), material)
    box((0.005, -0.02, 0), (0.01, 0.006, 0.004), material)


def key_iron():
    key("iron")


def key_brass():
    key("brass")


def sketch_tools():
    with group((0.14, 0.0, -0.12)):
        cyl((0, 0.008, 0), 0.036, 0.036, 0.004, "glass", 24)
        ring((0, 0.008, 0), 0.038, 0.004, "brass", sides=24, section=6)
        tube([(0.035, 0.008, 0.02), (0.1, 0.012, 0.06)], 0.007, "walnut", smooth=False)
    with group((-0.1, 0.0, 0.18)):
        for sx in (-1, 1):
            tube([(0, 0.004, -0.06), (sx * 0.006, 0.006, 0.06)], 0.002, "steel", smooth=False)


def vial():
    lathe([(0, 0), (0.024, 0), (0.026, 0.005), (0.026, 0.08), (0.016, 0.094), (0.011, 0.098), (0.011, 0.104), (0, 0.104)],
          "glass", sides=16)
    cyl((0, 0.11, 0), 0.013, 0.012, 0.025, "cork", 10)
    box((0, 0.05, -0.0255), (0.03, 0.035, 0.002), "paper")
    box((0, 0.062, -0.0262), (0.03, 0.004, 0.001), "red_label")


def suitcase():
    for sz in (-1, 1):
        tube([(-0.3, 0.0, sz * 0.15), (0.3, 0.38, sz * 0.15)], 0.014, "wood_mid", smooth=False)
        tube([(0.3, 0.0, sz * 0.15), (-0.3, 0.38, sz * 0.15)], 0.014, "wood_mid", smooth=False)
    for sx in (-1, 1):
        box((sx * 0.3, 0.39, 0), (0.03, 0.025, 0.36), "wood_mid", bevel=0.005)
    for x in (-0.15, 0.0, 0.15):
        box((x, 0.395, 0), (0.06, 0.006, 0.34), "fabric_camel")
    box((0, 0.5, 0), (0.64, 0.2, 0.4), "leather", bevel=0.02, segments=3)
    for sx in (-1, 1):
        box((sx * 0.18, 0.5, 0), (0.05, 0.205, 0.405), "leather_dark")
        box((sx * 0.18, 0.55, -0.205), (0.03, 0.03, 0.01), "brass")
        for sz in (-1, 1):
            box((sx * 0.31, 0.59, sz * 0.19), (0.04, 0.04, 0.04), "brass", bevel=0.008)
    tube([(-0.07, 0.52, -0.205), (-0.06, 0.52, -0.24), (0.06, 0.52, -0.24), (0.07, 0.52, -0.205)], 0.012, "leather_dark")


def disc_case():
    box((0, 0.19, 0), (0.46, 0.36, 0.12), "leather_black", bevel=0.012, segments=3)
    box((0, 0.19, 0), (0.465, 0.01, 0.125), "steel")
    for sx in (-1, 1):
        box((sx * 0.15, 0.36, -0.03), (0.03, 0.02, 0.02), "brass")
        box((sx * 0.13, 0.25, -0.062), (0.03, 0.04, 0.006), "brass")
    tube([(-0.07, 0.37, 0), (-0.06, 0.41, 0), (0.06, 0.41, 0), (0.07, 0.37, 0)], 0.012, "leather_black")
    box((0.1, 0.24, -0.062), (0.12, 0.05, 0.003), "paper")


def ashes_tray():
    box((0, 0.006, 0), (0.5, 0.012, 0.34), "cast_iron")
    for size, pos in (((0.5, 0.04, 0.012), (0, 0.02, -0.164)), ((0.5, 0.04, 0.012), (0, 0.02, 0.164)),
                      ((0.012, 0.04, 0.34), (-0.244, 0.02, 0)), ((0.012, 0.04, 0.34), (0.244, 0.02, 0))):
        box(pos, size, "cast_iron")
    for i, (x, z, r) in enumerate(((-0.1, 0.03, 0.1), (0.06, -0.02, 0.09), (0.14, 0.06, 0.07), (-0.02, 0.08, 0.08))):
        blob((x, 0.02, z), r, "ash" if i % 2 else "soot", scale=(1.0, 0.3, 1.0), jitter=0.2, seed=i)
    for i in range(3):
        box((-0.12 + 0.1 * i, 0.05, -0.05 + 0.04 * i), (0.05, 0.003, 0.04), "soot", rot=(0, 30 * i, 8))
    box((0.12, 0.068, -0.06), (0.08, 0.004, 0.06), "paper_old", rot=(0, -25, 0))
    box((0.155, 0.069, -0.045), (0.03, 0.004, 0.05), "soot", rot=(0, -25, 0))


def old_plan():
    box((0, 0.012, 0), (0.66, 0.024, 0.46), "leather", bevel=0.006)
    for sx in (-1, 1):
        box((sx * 0.16, 0.03, 0), (0.3, 0.012, 0.42), "paper_old", bevel=0.003)
    box((0, 0.03, 0), (0.016, 0.016, 0.42), "leather_dark", bevel=0.004)
    box((0.02, 0.026, 0.25), (0.012, 0.002, 0.1), "velvet_red", rot=(20, 0, 0))


def secretaire():
    """Le secrétaire du maître : le corps (portes et brouillon restent dans StoryProps)."""
    box((0, 0.4, 0), (1.0, 0.72, 0.5), "walnut", bevel=0.01)
    box((0, 0.03, 0), (1.04, 0.06, 0.54), "wood_dark", bevel=0.008)
    for i in range(3):
        box((0, 0.17 + 0.2 * i, -0.252), (0.92, 0.17, 0.01), "wood_mid", bevel=0.003)
        for sx in (-1, 1):
            box((sx * 0.25, 0.17 + 0.2 * i, -0.261), (0.08, 0.015, 0.012), "brass")
    box((0, 0.775, -0.44), (1.0, 0.03, 0.42), "walnut", bevel=0.005)
    box((0, 0.792, -0.44), (0.86, 0.004, 0.32), "leather_green")
    box((0, 0.775, -0.12), (1.0, 0.03, 0.26), "walnut")
    # Le haut : une niche ouverte (les portes s'y ferment), des casiers, une étagère.
    with group((0, 0, 0.07)):
        box((0, 1.29, 0.165), (1.0, 1.0, 0.03), "walnut")
        for sx in (-1, 1):
            box((sx * 0.485, 1.29, 0), (0.03, 1.0, 0.36), "walnut", bevel=0.004)
        box((0, 1.775, 0), (1.0, 0.03, 0.36), "walnut")
        box((0, 0.805, 0), (1.0, 0.03, 0.36), "walnut")
        for x in (-0.2, 0.2):
            box((x, 1.45, 0.05), (0.015, 0.6, 0.26), "wood_mid")
        for y in (1.3, 1.55):
            box((0, y, 0.05), (0.94, 0.015, 0.26), "wood_mid")
        for i, x in enumerate((-0.35, -0.3, 0.32)):
            box((x, 1.37, 0.08), (0.03, 0.12, 0.18), ("book_red", "leather_green", "paper_old")[i])
    box((0, 1.02, 0.04), (0.94, 0.02, 0.28), "wood_mid")
    box((0, 1.84, 0.05), (1.08, 0.06, 0.42), "wood_mid", bevel=0.008)
    box((0, 1.9, 0.07), (0.7, 0.06, 0.36), "wood_mid", bevel=0.008)
    box((0, 1.95, 0.08), (0.3, 0.05, 0.3), "wood_mid", bevel=0.008)
    lathe([(0, 0), (0.03, 0), (0.035, 0.035), (0.02, 0.05), (0.02, 0.06), (0, 0.06)], "ink", center=(0.35, 0.79, -0.52), sides=10)
    tube([(0.33, 0.83, -0.53), (0.25, 0.9, -0.58)], 0.004, "gold", smooth=False)


def satchel_ledger():
    box((0, 0.09, 0), (0.42, 0.18, 0.12), "leather", bevel=0.03, segments=3)
    box((0, 0.13, -0.062), (0.42, 0.1, 0.01), "leather_dark", bevel=0.004)
    box((0, 0.1, -0.07), (0.05, 0.03, 0.01), "brass")
    tube([(-0.08, 0.18, 0), (-0.06, 0.24, 0), (0.06, 0.24, 0), (0.08, 0.18, 0)], 0.012, "leather_dark")
    box((0, 0.2, 0.0), (0.26, 0.05, 0.34), "book_red", bevel=0.004)
    box((0.004, 0.2, -0.004), (0.25, 0.04, 0.33), "paper")


def deputy_jacket():
    outline = [(-0.31, 0.37), (0.31, 0.37), (0.31, 0.8), (0.24, 0.87), (0.08, 0.88), (0.0, 0.8), (-0.08, 0.88), (-0.24, 0.87),
               (-0.31, 0.8)]
    extrude(outline, 0.12, 0.18, "z", "fabric_grey", bevel=0.015)
    for sx in (-1, 1):
        extrude([(sx * 0.02, 0.6), (sx * 0.12, 0.86), (sx * 0.06, 0.87), (sx * 0.0, 0.8)], 0.112, 0.12, "z", "slate")
        tube([(sx * 0.27, 0.82, 0.15), (sx * 0.32, 0.6, 0.12), (sx * 0.31, 0.4, 0.1)], 0.04, "fabric_grey")
    box((0.12, 0.6, 0.114), (0.14, 0.012, 0.01), "slate")
    box((0.1, 0.63, 0.11), (0.1, 0.06, 0.004), "paper_old", rot=(0, 0, 8))
    for y in (0.5, 0.58):
        sphere((0.0, y, 0.115), 0.01, "ink")


def dynamite_charge():
    for i in range(5):
        x = -0.06 + 0.03 * i
        y = 0.75 + (0.02 if i % 2 else -0.01)
        cyl((x, y, 0), 0.016, 0.016, 0.28, "dynamite", 12, rot=(90, 0, 0))
    for z in (-0.08, 0.08):
        box((0, 0.755, z), (0.17, 0.06, 0.025), "ink", bevel=0.01)
    box((0.0, 0.8, 0.0), (0.06, 0.04, 0.09), "steel", bevel=0.006)
    tube([(0.0, 0.82, 0.0), (0.05, 0.86, 0.06), (0.1, 0.8, 0.14)], 0.004, "red_label")
    tube([(0.01, 0.82, 0.02), (-0.04, 0.86, 0.08), (-0.08, 0.8, 0.15)], 0.004, "ink")


def detonator_box():
    box((0, 0.045, 0), (0.4, 0.09, 0.22), "iron", bevel=0.006)
    box_pivot((0.4, 0.008, 0.22), (0, 0.09, 0.11), (0, 0.004, -0.11), (110, 0, 0), "iron")
    tube([(-0.1, 0.09, 0), (-0.06, 0.12, 0), (0.06, 0.12, 0), (0.1, 0.09, 0)], 0.008, "iron")
    ring((0.06, 0.1, 0.0), 0.05, 0.01, "red_label", sides=16, section=6)
    for i in range(3):
        cyl((-0.12 + 0.04 * i, 0.1, -0.03), 0.008, 0.008, 0.05, "brass", 8, rot=(0, 0, 80))


# --- Liste des modèles -------------------------------------------------------------------

MODELS = {
    "chair_dining": lambda: chair_dining(),
    "chair_armchair": lambda: chair_dining(arms=True),
    "chair_simple": chair_simple,
    "sofa_deco": sofa_deco,
    "bench_park": bench_park,
    "bench_wood": bench_wood,
    "piano_grand": piano_grand,
    "lectern": lectern,
    "radio_desk": radio_desk,
    "gramophone": gramophone,
    "radio_set": radio_set,
    "music_stand": music_stand,
    "drum_kit": drum_kit,
    "coat_rack": coat_rack,
    "phone_table": phone_table,
    "stove": stove,
    "safe": safe,
    "bathtub": bathtub,
    "boiler": boiler,
    "dressing_table": dressing_table,
    "folding_screen": folding_screen,
    "darkroom_tanks": darkroom_tanks,
    "billiard": billiard,
    "fireplace": fireplace,
    "palm": palm,
    "sundial": sundial,
    "croquet_hoop": croquet_hoop,
    "croquet_stand": croquet_stand,
    "rose_arch": rose_arch,
    "rake": rake,
    "fountain": fountain,
    "gazebo": gazebo,
    "gate_pillar": gate_pillar,
    "lamp_post": lamp_post,
    "telephone_pole": telephone_pole,
    "car_black": lambda: car("paint_black", "paint_cream"),
    "car_black_plain": lambda: car("paint_black", "paint_black"),
    "car_wine": lambda: car("paint_wine", "paint_cream"),
    "car_blue": lambda: car("paint_blue", "paint_blue"),
    "van": van,
    "light_chandelier": light_chandelier,
    "light_pendant": light_pendant,
    "light_enamel": light_enamel,
    "light_floor_lamp": light_floor_lamp,
    "light_desk_lamp": light_desk_lamp,
    "light_table_lamp": light_table_lamp,
    "radiator_cast_iron": radiator_cast_iron,
    "revolver": revolver,
    "hatbox_console": hatbox_console,
    "tome": tome,
    "record_sleeve": record_sleeve,
    "key_board": key_board,
    "key_iron": key_iron,
    "key_brass": key_brass,
    "sketch_tools": sketch_tools,
    "vial": vial,
    "suitcase": suitcase,
    "disc_case": disc_case,
    "ashes_tray": ashes_tray,
    "old_plan": old_plan,
    "secretaire": secretaire,
    "satchel_ledger": satchel_ledger,
    "deputy_jacket": deputy_jacket,
    "dynamite_charge": dynamite_charge,
    "detonator_box": detonator_box,
}


# --- Fabrication -------------------------------------------------------------------------

def reset_scene():
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    for mesh in list(bpy.data.meshes):
        if mesh.users == 0:
            bpy.data.meshes.remove(mesh)
    for curve in list(bpy.data.curves):
        if curve.users == 0:
            bpy.data.curves.remove(curve)
    PARTS.clear()


def finish(model_id: str) -> bpy.types.Object:
    """Fusionne les pièces en un seul objet, passe aux axes de Blender et lisse les arrondis."""
    bpy.ops.object.select_all(action="DESELECT")
    for obj in PARTS:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = PARTS[0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = model_id
    obj.data.name = model_id
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.data.transform(G2B)
    obj.data.shade_smooth()
    obj.data.set_sharp_from_angle(angle=math.radians(35.0))
    return obj


def export(obj: bpy.types.Object, model_id: str) -> str:
    folder = os.path.join(OUT_DIR, model_id)
    os.makedirs(folder, exist_ok=True)
    path = os.path.join(folder, model_id + ".glb")
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True,
                              export_apply=True, export_animations=False, export_materials="EXPORT")
    return path


def render_preview(obj: bpy.types.Object, folder: str, model_id: str) -> None:
    """Une vue de trois quarts face (Workbench), pour vérifier le modèle à l'œil."""
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_object_outline = True
    scene.render.resolution_x = 360
    scene.render.resolution_y = 360
    scene.render.film_transparent = False
    corners = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
    low = Vector((min(c.x for c in corners), min(c.y for c in corners), min(c.z for c in corners)))
    high = Vector((max(c.x for c in corners), max(c.y for c in corners), max(c.z for c in corners)))
    center = (low + high) * 0.5
    size = max((high - low).length, 0.05)
    camera_data = bpy.data.cameras.new("preview")
    camera_data.type = "ORTHO"
    camera_data.ortho_scale = size * 1.05
    camera = bpy.data.objects.new("preview", camera_data)
    scene.collection.objects.link(camera)
    # Le devant du modèle regarde -Z dans Godot, donc +Y dans Blender.
    direction = Vector((0.55, 1.0, 0.55)).normalized()
    camera.location = center + direction * size * 3.0
    camera.rotation_euler = (center - camera.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = camera
    scene.render.filepath = os.path.join(folder, model_id + ".png")
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(camera, do_unlink=True)


def main() -> None:
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    only = None
    preview = None
    i = 0
    while i < len(args):
        if args[i] == "--only":
            only = set(args[i + 1].split(","))
            i += 1
        elif args[i] == "--preview":
            preview = args[i + 1]
            i += 1
        i += 1
    if preview:
        os.makedirs(preview, exist_ok=True)
    for model_id, build in MODELS.items():
        if only and model_id not in only:
            continue
        reset_scene()
        build()
        obj = finish(model_id)
        triangles = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        export(obj, model_id)
        if preview:
            render_preview(obj, preview, model_id)
        print("Modèle %s : %d triangles" % (model_id, triangles))


if __name__ == "__main__":
    main()
