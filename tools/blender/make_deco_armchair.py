"""Fabrique le fauteuil club Art déco de test : le premier meuble qui passe par toute la
chaîne d'assets (Blender -> clean_asset.py -> Godot). Il remplace les fauteuils en blocs.

Le modèle « brut » est écrit dans sources/models/armchair_deco/ (dossier ignoré par Godot),
le devant vers -Y comme un modèle venu d'une IA ou d'une bibliothèque. Ensuite :
  clean_asset.py sources/models/armchair_deco/armchair_deco_raw.glb
                 assets/models/props/armchair_deco/armchair_deco.glb --height 0.8

Lancement (PowerShell) :
  & "C:\Program Files\Blender Foundation\Blender 5.0\blender.exe" -b --factory-startup `
    --python tools/blender/make_deco_armchair.py -- sources/models/armchair_deco/armchair_deco_raw.glb
"""

import math
import os
import sys

import bpy

OUTPUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "sources/models/armchair_deco/armchair_deco_raw.glb"


def srgb_to_linear(value: float) -> float:
    return value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4


def make_material(name: str, srgb: tuple, metallic: float = 0.0, roughness: float = 0.9) -> bpy.types.Material:
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    bsdf = material.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*(srgb_to_linear(c) for c in srgb), 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    return material


def smooth(obj: bpy.types.Object, angle_degrees: float = 40.0) -> None:
    """Lisse les arrondis, garde les arêtes vives (meilleur pour le cel-shading)."""
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(angle_degrees))


def add_bevel(obj: bpy.types.Object, width: float, segments: int) -> None:
    modifier = obj.modifiers.new("Arrondi", "BEVEL")
    modifier.width = width
    modifier.segments = segments
    modifier.limit_method = "ANGLE"


def box(name: str, size: tuple, center: tuple, material: bpy.types.Material, bevel: float = 0.0,
        segments: int = 2, tilt_degrees: float = 0.0) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=center, rotation=(math.radians(tilt_degrees), 0, 0))
    obj = bpy.context.object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(material)
    if bevel > 0.0:
        add_bevel(obj, bevel, segments)
    smooth(obj)
    return obj


def shell(material: bpy.types.Material) -> bpy.types.Object:
    """Le dossier et les accoudoirs d'un seul tenant, en forme de U (fauteuil « club »)."""
    radius = 0.39
    back_center_y = 0.05
    front_y = -0.36
    bottom_z = 0.12
    arm_top = 0.60
    back_rise = 0.18
    outline = []
    for step in range(3):  # accoudoir droit, de l'avant vers l'arrière
        outline.append((radius, front_y + (back_center_y - front_y) * step / 3.0, arm_top))
    for step in range(17):  # dossier arrondi, plus haut au milieu
        angle = math.pi * step / 16.0
        outline.append((radius * math.cos(angle), back_center_y + radius * math.sin(angle),
                        arm_top + back_rise * math.sin(angle)))
    for step in range(1, 4):  # accoudoir gauche, de l'arrière vers l'avant
        outline.append((-radius, back_center_y + (front_y - back_center_y) * step / 3.0, arm_top))
    vertices = []
    for x, y, top in outline:
        vertices.append((x, y, bottom_z))
        vertices.append((x, y, top))
    faces = [(2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1) for i in range(len(outline) - 1)]
    mesh = bpy.data.meshes.new("Shell")
    mesh.from_pydata(vertices, [], faces)
    obj = bpy.data.objects.new("Shell", mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(material)
    solidify = obj.modifiers.new("Epaisseur", "SOLIDIFY")
    solidify.thickness = 0.13
    solidify.offset = 0.0
    solidify.use_even_offset = True
    add_bevel(obj, 0.03, 3)
    smooth(obj)
    return obj


def leg(name: str, x: float, y: float, wood: bpy.types.Material, brass: bpy.types.Material) -> None:
    bpy.ops.mesh.primitive_cone_add(vertices=12, radius1=0.022, radius2=0.03, depth=0.1, location=(x, y, 0.07))
    obj = bpy.context.object
    obj.name = name
    obj.data.materials.append(wood)
    smooth(obj, 60.0)
    bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.026, depth=0.02, location=(x, y, 0.01))
    foot = bpy.context.object
    foot.name = name + "_Sabot"
    foot.data.materials.append(brass)
    smooth(foot, 60.0)


def main() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    velvet = make_material("Velours", (0.52, 0.13, 0.13), roughness=0.95)
    wood = make_material("Bois", (0.24, 0.14, 0.08), roughness=0.6)
    brass = make_material("Laiton", (0.80, 0.62, 0.27), metallic=0.85, roughness=0.35)

    shell(velvet)
    box("Base", (0.76, 0.72, 0.24), (0.0, -0.02, 0.24), velvet, bevel=0.02)
    box("Coussin", (0.6, 0.6, 0.11), (0.0, -0.07, 0.415), velvet, bevel=0.04, segments=3)
    box("CoussinDos", (0.56, 0.12, 0.34), (0.0, 0.27, 0.64), velvet, bevel=0.04, segments=3, tilt_degrees=-10.0)
    box("Liseré", (0.62, 0.012, 0.018), (0.0, -0.386, 0.3), brass, bevel=0.004, segments=1)
    for name, x, y in (("PiedAvG", -0.31, -0.3), ("PiedAvD", 0.31, -0.3), ("PiedArG", -0.31, 0.36), ("PiedArD", 0.31, 0.36)):
        leg(name, x, y, wood, brass)

    os.makedirs(os.path.dirname(os.path.abspath(OUTPUT)), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(OUTPUT), export_format="GLB", export_apply=True)
    print("Fauteuil brut écrit :", OUTPUT)


if __name__ == "__main__":
    main()
