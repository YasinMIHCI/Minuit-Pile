"""Nettoie un modèle 3D pour Minuit Pile et l'exporte en .glb, prêt pour Godot.

Ce que fait le script :
  1. importe le modèle (.glb, .gltf, .fbx ou .obj) dans une scène vide ;
  2. garde seulement les maillages (et le squelette pour un personnage) ;
  3. applique rotation et échelle, fusionne les points en double, recalcule les normales ;
  4. réduit le nombre de triangles s'il dépasse le budget ;
  5. met le modèle à la bonne hauteur (en mètres), l'origine au sol au centre,
     et le tourne pour que son devant regarde vers -Z dans Godot ;
  6. simplifie les matériaux (couleur de base et sa texture, rien d'autre) et réduit les
     textures trop grandes ;
  7. exporte en .glb et affiche un petit rapport.

Lancement (PowerShell), voir aussi docs/pipeline_assets.md :
  & "C:\\Program Files\\Blender Foundation\\Blender 5.0\\blender.exe" -b --factory-startup `
    --python tools/blender/clean_asset.py -- <entrée> <sortie.glb> --height 0.85
"""

import argparse
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

# Budgets de triangles (docs/architecture.md §13).
BUDGETS = {"prop": 10000, "character": 20000}
MAX_TEXTURE_SIZE = 1024


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Nettoie un modèle pour Minuit Pile.")
    parser.add_argument("input", help="fichier d'origine (.glb, .gltf, .fbx, .obj)")
    parser.add_argument("output", help="fichier .glb à écrire")
    parser.add_argument("--kind", choices=sorted(BUDGETS), default="prop",
                        help="prop (meuble, objet) ou character (personnage avec squelette)")
    parser.add_argument("--height", type=float, default=0.0,
                        help="hauteur voulue en mètres (0 = garder la taille d'origine)")
    parser.add_argument("--max-tris", type=int, default=0,
                        help="budget de triangles (0 = budget du type)")
    parser.add_argument("--turn", type=float, default=180.0,
                        help="rotation (degrés, autour de la verticale) pour que le devant regarde -Z "
                             "dans Godot. Un modèle glTF « normal » regarde +Z : 180 le retourne.")
    return parser.parse_args(argv)


def import_model(path: str) -> None:
    extension = os.path.splitext(path)[1].lower()
    if extension in (".glb", ".gltf"):
        bpy.ops.import_scene.gltf(filepath=path)
    elif extension == ".fbx":
        bpy.ops.import_scene.fbx(filepath=path)
    elif extension == ".obj":
        bpy.ops.wm.obj_import(filepath=path)
    else:
        raise SystemExit(f"Format non pris en charge : {extension}")


def meshes() -> list:
    return [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]


def count_triangles(objects: list) -> int:
    total = 0
    for obj in objects:
        for polygon in obj.data.polygons:
            total += len(polygon.vertices) - 2
    return total


def bounds(objects: list) -> tuple:
    points = [obj.matrix_world @ Vector(corner) for obj in objects for corner in obj.bound_box]
    low = Vector((min(p.x for p in points), min(p.y for p in points), min(p.z for p in points)))
    high = Vector((max(p.x for p in points), max(p.y for p in points), max(p.z for p in points)))
    return low, high


def select_only(objects: list) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    if objects:
        bpy.context.view_layer.objects.active = objects[0]


def remove_extras(kind: str) -> None:
    """Retire caméras, lumières et objets vides ; garde le squelette d'un personnage."""
    keep = {"MESH", "ARMATURE"} if kind == "character" else {"MESH"}
    if kind == "prop":
        # Sans parent, chaque maillage garde sa place dans le monde.
        select_only(meshes())
        bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    for obj in list(bpy.context.scene.objects):
        if obj.type not in keep and not any(child.type in keep for child in obj.children_recursive):
            bpy.data.objects.remove(obj, do_unlink=True)


def clean_geometry(objects: list) -> None:
    """Fusionne les points en double et remet les normales vers l'extérieur."""
    for obj in objects:
        mesh = obj.data
        # 0,1 mm dans le monde, quelle que soit l'échelle de l'objet (souvent x100 sur un squelette).
        scale = max(abs(value) for value in obj.matrix_world.to_scale()) or 1.0
        work = bmesh.new()
        work.from_mesh(mesh)
        bmesh.ops.remove_doubles(work, verts=work.verts, dist=0.0001 / scale)
        bmesh.ops.recalc_face_normals(work, faces=work.faces)
        work.to_mesh(mesh)
        work.free()


def decimate(objects: list, budget: int) -> None:
    total = count_triangles(objects)
    if total <= budget:
        return
    ratio = max(budget / total, 0.05)
    for obj in objects:
        modifier = obj.modifiers.new("Reduction", "DECIMATE")
        modifier.ratio = ratio
        select_only([obj])
        bpy.ops.object.modifier_apply(modifier=modifier.name)


def place(objects: list, roots: list, height: float, turn_degrees: float) -> None:
    """Hauteur voulue, devant vers -Z dans Godot, origine au sol au centre."""
    for root in roots:
        root.matrix_world = Matrix.Rotation(math.radians(turn_degrees), 4, "Z") @ root.matrix_world
    bpy.context.view_layer.update()
    low, high = bounds(objects)
    if height > 0.0 and high.z - low.z > 0.0:
        factor = height / (high.z - low.z)
        for root in roots:
            root.matrix_world = Matrix.Scale(factor, 4) @ root.matrix_world
        bpy.context.view_layer.update()
        low, high = bounds(objects)
    offset = Vector(((low.x + high.x) / 2.0, (low.y + high.y) / 2.0, low.z))
    for root in roots:
        root.matrix_world = Matrix.Translation(-offset) @ root.matrix_world
    bpy.context.view_layer.update()
    if all(obj.type == "MESH" for obj in bpy.context.scene.objects):
        select_only(list(bpy.context.scene.objects))
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    # Personnage : on n'applique pas la transformation au squelette, sinon les animations
    # qui déplacent des os (les hanches qui montent et descendent) seraient faussées.
    # Elle reste sur le nœud du squelette, et Godot la lit telle quelle.


def simplify_materials() -> list:
    """Garde la couleur de base et sa texture : le cel-shading du jeu n'utilise rien d'autre."""
    report = []
    for material in bpy.data.materials:
        if not material.use_nodes:
            continue
        nodes = material.node_tree.nodes
        links = material.node_tree.links
        for node in nodes:
            if node.type != "BSDF_PRINCIPLED":
                continue
            for socket_name in ("Normal", "Roughness", "Metallic", "Emission Color", "Alpha"):
                socket = node.inputs.get(socket_name)
                if socket is not None:
                    for link in list(socket.links):
                        links.remove(link)
        report.append(material.name)
    for image in bpy.data.images:
        if image.size[0] > MAX_TEXTURE_SIZE or image.size[1] > MAX_TEXTURE_SIZE:
            scale = MAX_TEXTURE_SIZE / max(image.size[0], image.size[1])
            image.scale(max(int(image.size[0] * scale), 1), max(int(image.size[1] * scale), 1))
            image.pack()
    return report


def main() -> None:
    args = parse_args()
    budget = args.max_tris or BUDGETS[args.kind]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    import_model(os.path.abspath(args.input))
    remove_extras(args.kind)
    objects = meshes()
    if not objects:
        raise SystemExit("Aucun maillage dans " + args.input)
    triangles_before = count_triangles(objects)

    if args.kind == "prop":
        select_only(objects)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        if len(objects) > 1:
            bpy.ops.object.join()
        objects = meshes()
        objects[0].name = os.path.splitext(os.path.basename(args.output))[0]
        roots = objects
    else:
        roots = [obj for obj in bpy.context.scene.objects if obj.parent is None]

    clean_geometry(objects)
    decimate(objects, budget)
    place(objects, roots, args.height, args.turn)
    materials = simplify_materials()

    os.makedirs(os.path.dirname(os.path.abspath(args.output)), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=os.path.abspath(args.output),
        export_format="GLB",
        export_yup=True,
        export_apply=True,
        export_animations=args.kind == "character",
    )
    low, high = bounds(meshes())
    size = high - low
    print("=== Rapport ===")
    print(f"Fichier   : {args.output}")
    print(f"Triangles : {triangles_before} -> {count_triangles(meshes())} (budget {budget})")
    print(f"Taille    : {size.x:.2f} m de large, {size.y:.2f} m de profondeur, {size.z:.2f} m de haut")
    print(f"Matériaux : {', '.join(materials) or 'aucun'}")
    print(f"Textures  : {', '.join(image.name for image in bpy.data.images) or 'aucune'}")


if __name__ == "__main__":
    main()
