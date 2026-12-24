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
import numpy as np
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
    parser.add_argument("--split", type=float, default=0.0,
                        help="réduit séparément le bas et le haut, coupés à cette fraction de la "
                             "hauteur (un abat-jour plissé prenait tous les triangles du pied)")
    parser.add_argument("--glow", type=float, nargs=2, metavar=("CLARTÉ", "BAS"),
                        help="luminaire : les faces plus claires que CLARTÉ (0 à 1) au-dessus de la "
                             "fraction BAS de la hauteur (0 à 1) deviennent un abat-jour éclairé")
    parser.add_argument("--texture", type=int, default=MAX_TEXTURE_SIZE,
                        help="côté maximal des textures en pixels (2048 pour un grand meuble qu'on voit de près)")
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


def weld_points(objects: list, distance: float) -> None:
    """Soude les points plus proches que distance (en mètres dans le monde)."""
    for obj in objects:
        scale = max(abs(value) for value in obj.matrix_world.to_scale()) or 1.0
        work = bmesh.new()
        work.from_mesh(obj.data)
        bmesh.ops.remove_doubles(work, verts=work.verts, dist=distance / scale)
        work.to_mesh(obj.data)
        work.free()


def decimate(objects: list, budget: int) -> None:
    """Réduit sous le budget. Un modèle d'IA a souvent 2 millions de triangles : on descend en
    plusieurs passes, la forme se garde mieux qu'en une seule."""
    before = count_triangles(objects)
    total = before
    low, high = bounds(objects)
    weld = (high - low).length * 0.0004
    for turn in range(10):
        if total <= budget:
            break
        # Les modèles d'IA sont faits de milliers de morceaux qui se touchent sans être reliés, et
        # la réduction s'arrête sur leurs bords : on soude d'abord les points voisins, de plus en
        # plus loin à chaque passe.
        if turn > 0:
            weld_points(objects, weld * 1.6 ** turn)
            total = count_triangles(objects)
            if total <= budget:
                break
        ratio = max(budget * 0.985 / total, 0.08)
        for obj in objects:
            modifier = obj.modifiers.new("Reduction", "DECIMATE")
            modifier.ratio = ratio
            select_only([obj])
            bpy.ops.object.modifier_apply(modifier=modifier.name)
        total = count_triangles(objects)
    if before > budget * 4:
        # Les normales d'origine n'ont plus de sens sur une forme aussi réduite.
        for obj in objects:
            select_only([obj])
            if obj.data.has_custom_normals:
                bpy.ops.mesh.customdata_custom_splitnormals_clear()
            obj.data.shade_smooth()
            obj.data.set_sharp_from_angle(angle=math.radians(40.0))


def split_at_height(obj, fraction: float) -> list:
    """Sépare un objet en deux : les faces du bas et celles du haut."""
    mesh = obj.data
    heights = [(obj.matrix_world @ v.co).z for v in mesh.vertices]
    limit = min(heights) + (max(heights) - min(heights)) * fraction
    select_only([obj])
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="DESELECT")
    bpy.ops.object.mode_set(mode="OBJECT")
    mesh.polygons.foreach_set("select", [(obj.matrix_world @ p.center).z > limit for p in mesh.polygons])
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.separate(type="SELECTED")
    bpy.ops.object.mode_set(mode="OBJECT")
    return meshes()


def split_glow(objects: list, minimum: float, low: float) -> None:
    """Un luminaire fait d'un seul matériau : met l'abat-jour (les faces claires, au-dessus de la
    fraction low de la hauteur) dans un second matériau, qui a sa propre lumière."""
    for obj in objects:
        mesh = obj.data
        material = mesh.materials[0]
        texture = next((n for n in material.node_tree.nodes if n.type == "TEX_IMAGE"
                        and any(l.to_socket.name == "Base Color" for l in n.outputs["Color"].links)), None)
        if texture is None:
            continue
        width, height = texture.image.size
        pixels = np.empty(width * height * 4, dtype=np.float32)
        texture.image.pixels.foreach_get(pixels)
        pixels = pixels.reshape(height, width, 4)
        shade = material.copy()
        shade.name = "glow_shade"
        mesh.materials.append(shade)
        bsdf = next(n for n in shade.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        bsdf.inputs["Emission Color"].default_value = (1.0, 0.76, 0.45, 1.0)
        bsdf.inputs["Emission Strength"].default_value = 0.85
        uv = mesh.uv_layers.active.data
        bottom = min(v.co.z for v in mesh.vertices)
        top = max(v.co.z for v in mesh.vertices)
        count = 0
        for polygon in mesh.polygons:
            center = sum((uv[i].uv for i in polygon.loop_indices), Vector((0.0, 0.0))) / polygon.loop_total
            color = pixels[int(center.y * height) % height, int(center.x * width) % width, :3]
            if min(color) >= minimum and polygon.center.z > bottom + (top - bottom) * low:
                polygon.material_index = 1
                count += 1
        print(f"Abat-jour : {count} faces éclairées sur {len(mesh.polygons)}")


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


def simplify_materials(largest: int) -> list:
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
                        # Sans sa carte, un modèle d'IA garderait « 100 % métal ».
                        if socket_name == "Metallic":
                            socket.default_value = 0.0
                        elif socket_name == "Roughness":
                            socket.default_value = 0.6
        report.append(material.name)
    for image in bpy.data.images:
        if image.size[0] > largest or image.size[1] > largest:
            scale = largest / max(image.size[0], image.size[1])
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
    if args.split > 0.0 and args.kind == "prop":
        halves = split_at_height(objects[0], args.split)
        for half in halves:
            decimate([half], budget // 2)
        select_only(halves)
        bpy.ops.object.join()
        objects = meshes()
        roots = objects
    else:
        decimate(objects, budget)
    if args.glow:
        split_glow(objects, args.glow[0], args.glow[1])
    place(objects, roots, args.height, args.turn)
    materials = simplify_materials(args.texture)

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
