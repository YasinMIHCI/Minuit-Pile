"""Découpe la façade d'un manoir complet (sources/models/manor_shell/) en morceaux réutilisables.

Le modèle d'origine (IA, 2 millions de triangles) n'a pas les proportions du manoir du jeu : son
entrée est au milieu, ses fenêtres sont peintes, ses ailes tomberaient sur la cour. On en garde donc
les morceaux (encadrement de fenêtre et de porte, corniche, chaînage d'angle, bandeau, soubassement,
fronton à horloge, toits), que ManorBuilder._build_facade pose autour des vraies ouvertures du plan.

Lancer (environ 30 s) :
  <blender.exe> -b --factory-startup --python tools/blender/make_facade.py
Puis réimporter dans Godot et reconstruire le manoir (tools/manor/build_manor.gd).

Repère de découpe : les pixels des vues à plat (1400 par unité du modèle). x vers l'est, y vers le
nord (la façade principale regarde vers -y), z = hauteur au-dessus du sol. Sortie en mètres : dans
Godot, chaque morceau regarde vers +Z, son origine est sur la face extérieure du mur.
"""

import math
import os
import sys

import bmesh
import bpy
import numpy as np

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
SOURCE = os.path.join(ROOT, "sources", "models", "manor_shell", "manor_shell.glb")
OUTPUT = os.path.join(ROOT, "assets", "models", "building", "manor_facade", "manor_facade.glb")

# Mètres par pixel : en largeur, en hauteur. Le sol du jardin est à -0,6 m dans le manoir.
WIDE = 0.045
HIGH = 0.0384
GROUND = -0.6
# Les faces extérieures du corps principal (world/manor/manor_plan.gd, _facade) : ouest, nord, est, sud.
WEST, NORTH, EAST, SOUTH = -16.2, -20.2, 28.2, 4.2
# Le toit commence en haut de la corniche (pixels).
ROOF_BASE = 262.0
# Plans des murs dans le modèle (pixels, vers le sud) : travée, pavillon d'angle, avant-corps.
WALL_BAY, WALL_PAVILION, WALL_ENTRANCE = 468.6, 474.9, 491.5
EAST_WALL = 973.0


class Source:
    """Le modèle entier, en pixels."""

    def __init__(self):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=SOURCE)
        obj = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
        mesh = obj.data
        points = np.empty(len(mesh.vertices) * 3, dtype=np.float32)
        mesh.vertices.foreach_get("co", points)
        world = np.array(obj.matrix_world)
        points = points.reshape(-1, 3) @ world[:3, :3].T + world[:3, 3]
        self.points = np.stack([
            (points[:, 0] - 0.05734743) * 1400 + 700,
            (points[:, 1] + 0.06681392) * 1400 - 500,
            (points[:, 2] - 0.16256928) * 1400 + 218,
        ], axis=1)
        loops = np.empty(len(mesh.loops), dtype=np.int32)
        mesh.loops.foreach_get("vertex_index", loops)
        self.triangles = loops.reshape(-1, 3)
        uv = np.empty(len(mesh.loops) * 2, dtype=np.float32)
        mesh.uv_layers[0].data.foreach_get("uv", uv)
        self.uv = uv.reshape(-1, 3, 2)
        corners = self.points[self.triangles]
        self.low = corners.min(axis=1)
        self.high = corners.max(axis=1)
        self.material = self.make_material(mesh.materials[0])
        bpy.data.objects.remove(obj)

    @staticmethod
    def make_material(old):
        """Un matériau simple, avec seulement l'image des couleurs."""
        image = None
        for link in old.node_tree.links:
            if link.to_socket.name == "Base Color":
                image = link.from_node.image
        new = bpy.data.materials.new("facade_model")
        new.use_nodes = True
        shader = new.node_tree.nodes["Principled BSDF"]
        shader.inputs["Roughness"].default_value = 0.9
        texture = new.node_tree.nodes.new("ShaderNodeTexImage")
        image.name = "couleurs"
        texture.image = image
        new.node_tree.links.new(texture.outputs["Color"], shader.inputs["Base Color"])
        return new

    def crop(self, box, holes=()):
        """Les triangles dans box ((x0, x1), (sud0, sud1), (z0, z1)), sans ceux dans holes."""
        low, high = limits(box)
        keep = np.all((self.high > low) & (self.low < high), axis=1)
        triangles, uv = self.triangles[keep], self.uv[keep]
        used, index = np.unique(triangles, return_inverse=True)
        index = index.reshape(-1, 3)
        bm = bmesh.new()
        layer = bm.loops.layers.uv.new("UVMap")
        verts = [bm.verts.new(p) for p in self.points[used]]
        for tri, coords in zip(index, uv):
            if len(set(tri)) < 3:
                continue
            try:
                face = bm.faces.new([verts[i] for i in tri])
            except ValueError:
                continue
            for loop, coord in zip(face.loops, coords):
                loop[layer].uv = coord
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.02)
        for axis in range(3):
            normal = [0.0, 0.0, 0.0]
            normal[axis] = 1.0
            for value, inside in ((low[axis], True), (high[axis], False)):
                point = [0.0, 0.0, 0.0]
                point[axis] = value
                bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=point,
                                       plane_no=normal, clear_inner=inside, clear_outer=not inside)
        for hole in holes:
            low, high = limits(hole)
            for axis in range(3):
                normal = [0.0, 0.0, 0.0]
                normal[axis] = 1.0
                for value in (low[axis], high[axis]):
                    point = [0.0, 0.0, 0.0]
                    point[axis] = value
                    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:],
                                           plane_co=point, plane_no=normal)
            inside = [f for f in bm.faces if all(low[a] <= f.calc_center_median()[a] <= high[a] for a in range(3))]
            bmesh.ops.delete(bm, geom=inside, context="FACES")
        return bm


def close_sides(bm, planes, back):
    """Referme une coque creuse le long d'une ouverture : ses bords posés sur planes (axe, valeur, sens
    de la normale) sont tirés jusqu'au mur (y = back). Sinon, depuis le seuil, on voit à travers."""
    layer = bm.loops.layers.uv.verify()
    added = 0
    for axis, value, toward in planes:
        behind = {}
        edges = [e for e in bm.edges if len(e.link_faces) == 1 and all(abs(v.co[axis] - value) < 0.01 for v in e.verts)]
        for edge in edges:
            coords = {loop.vert: loop[layer].uv.copy() for loop in edge.link_faces[0].loops}
            first, second = edge.verts
            if max(back - first.co.y, back - second.co.y) < 0.05:
                continue
            for vert in edge.verts:
                if vert not in behind:
                    behind[vert] = bm.verts.new((vert.co.x, back, vert.co.z))
                coords[behind[vert]] = coords[vert]
            corners = [first, second, behind[second], behind[first]]
            try:
                face = bm.faces.new(corners)
            except ValueError:
                continue
            face.normal_update()
            if face.normal[axis] * toward < 0.0:
                face.normal_flip()
            for loop in face.loops:
                loop[layer].uv = coords[loop.vert]
            added += 1
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    print("Côtés refermés : %d faces" % added)


def limits(box):
    (x0, x1), (s0, s1), (z0, z1) = box
    return np.array([x0, -s1, z0]), np.array([x1, -s0, z1])


def drop_specks(bm, smallest):
    """Retire les miettes : les morceaux détachés plus petits que smallest (pixels)."""
    seen = set()
    for start in list(bm.verts):
        if start in seen:
            continue
        stack, part = [start], []
        seen.add(start)
        while stack:
            vert = stack.pop()
            part.append(vert)
            for edge in vert.link_edges:
                other = edge.other_vert(vert)
                if other not in seen:
                    seen.add(other)
                    stack.append(other)
        size = max(max(v.co[a] for v in part) - min(v.co[a] for v in part) for a in range(3))
        if size < smallest:
            bmesh.ops.delete(bm, geom=part, context="VERTS")


def reduce(bm, budget, specks=3.0):
    """Allège un morceau jusqu'à budget triangles et rend sa géométrie (points, faces, uv)."""
    drop_specks(bm, specks)
    mesh = bpy.data.meshes.new("piece")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new("piece", mesh)
    bpy.context.scene.collection.objects.link(obj)
    for _turn in range(6):
        count = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        if count <= budget:
            break
        modifier = obj.modifiers.new("less", "DECIMATE")
        modifier.ratio = max(0.02, budget / count * 0.97)
        modifier.use_collapse_triangulate = True
        reduced = bpy.data.meshes.new_from_object(obj.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        obj.modifiers.clear()
        obj.data = reduced
        work = bmesh.new()
        work.from_mesh(reduced)
        bmesh.ops.dissolve_degenerate(work, dist=0.02, edges=work.edges)
        bmesh.ops.triangulate(work, faces=work.faces)
        work.to_mesh(reduced)
        work.free()
    mesh = obj.data
    points = np.array([v.co[:] for v in mesh.vertices], dtype=float).reshape(-1, 3)
    faces = [tuple(p.vertices) for p in mesh.polygons]
    layer = mesh.uv_layers[0].data
    uv = [[tuple(layer[i].uv) for i in p.loop_indices] for p in mesh.polygons]
    bpy.data.objects.remove(obj)
    return points, faces, uv


def moved(piece, x=None, y=None, z=None, mirrored=False):
    """Applique une fonction à chaque coordonnée ; mirrored retourne les faces après un miroir."""
    points, faces, uv = piece
    result = points.copy()
    for axis, function in enumerate((x, y, z)):
        if function is not None:
            result[:, axis] = function(points[:, axis])
    if mirrored:
        faces = [tuple(reversed(f)) for f in faces]
        uv = [list(reversed(c)) for c in uv]
    return result, faces, uv


def joined(pieces):
    points, faces, uv, offset = [], [], [], 0
    for piece in pieces:
        points.append(piece[0])
        faces += [tuple(i + offset for i in f) for f in piece[1]]
        uv += piece[2]
        offset += len(piece[0])
    return np.concatenate(points), faces, uv


def export_object(name, piece, material):
    points, faces, uv = piece
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(p) for p in points], [], faces)
    layer = mesh.uv_layers.new(name="UVMap")
    layer.data.foreach_set("uv", [c for f in uv for corner in f for c in corner])
    mesh.materials.append(material)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    for other in bpy.context.scene.objects:
        other.select_set(other == obj)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35))
    size = points.max(axis=0) - points.min(axis=0)
    print("%-14s %5d triangles  %.2f x %.2f x %.2f m" % (name, len(faces), size[0], size[1], size[2]))
    return obj


def flat_piece(corners_list, texel):
    """Des quadrilatères simples (doublure du toit), tous de la couleur d'un point de l'image."""
    points, faces = [], []
    for corners in corners_list:
        faces.append(tuple(range(len(points), len(points) + len(corners))))
        points += corners
    return np.array(points, dtype=float), faces, [[texel] * len(f) for f in faces]


def steps(pairs):
    """Fonction en morceaux : [(pixel, mètre), ...]."""
    pixels, metres = zip(*sorted(pairs))
    return lambda values: np.interp(values, pixels, metres)


def height(values):
    return values * HIGH + GROUND


def make_openings(source):
    """Les encadrements. Origine : milieu et bas de l'ouverture, sur la face du mur."""
    result = {}
    x0, x1, z0, z1 = 706.2, 736.4, 43.5, 109.4
    surround = ((695.5, 745.0), (WALL_BAY, 480), (28.5, 125))
    opening = ((x0, x1), (400, 500), (z0, z1))
    as_window = dict(x=lambda v: (v - (x0 + x1) / 2) * 1.4 / (x1 - x0), y=lambda v: (v + WALL_BAY) * WIDE,
                     z=lambda v: (v - z0) * 2.4 / (z1 - z0))
    sides = [(0, x0, 1.0), (0, x1, -1.0), (2, z1, -1.0)]
    window = source.crop(surround, [opening])
    close_sides(window, sides + [(2, z0, 1.0)], -WALL_BAY)
    result["window"] = moved(reduce(window, 1000), **as_window)
    # Une porte ordinaire : le haut de l'encadrement, sans l'appui.
    bottom = z0 + 6
    above = ((695.5, 745.0), (WALL_BAY, 480), (bottom, 125))
    as_door = dict(as_window, z=lambda v: (v - bottom) * 2.4 / (z1 - bottom))
    doorway = source.crop(above, [opening])
    close_sides(doorway, sides, -WALL_BAY)
    result["doorway"] = moved(reduce(doorway, 800), **as_door)
    # L'entrée : pilastres, lanternes et fronton.
    x0, x1, z0, z1 = 540.7, 587.4, 23.5, 116.3
    entrance = source.crop(((522.5, 605.5), (WALL_ENTRANCE - 9.0, 515), (z0, 147.5)), [((x0 - 2.5, x1 + 2.5), (400, 520), (0, z1 + 1.0))])
    close_sides(entrance, [(0, x0 - 2.5, 1.0), (0, x1 + 2.5, -1.0), (2, z1 + 1.0, -1.0)], 9.0 - WALL_ENTRANCE)
    result["entrance"] = moved(reduce(entrance, 4200), x=lambda v: (v - (x0 + x1) / 2) * 1.6 / (x1 - x0),
                               y=lambda v: (v + WALL_ENTRANCE - 8.5) * 0.034, z=lambda v: (v - z0) * 2.8 / (z1 - z0))
    return result


def make_strips(source):
    """Les bandes répétées le long des murs. Origine : leur milieu ; hauteurs vraies."""
    result = {}
    for name, x0, x1, wall, z0, z1, budget in (
            ("cornice", 868.0, 940.0, WALL_PAVILION, 236.0, 263.5, 900),
            ("band", 749.5, 767.0, WALL_BAY, 129.0, 144.0, 60),
            ("plinth", 749.5, 767.0, WALL_BAY, 1.0, 22.5, 60),
            ("pilaster", 829.0, 853.5, WALL_PAVILION, 1.0, 236.0, 900)):
        piece = reduce(source.crop(((x0, x1), (wall, 500), (z0, z1))), budget)
        result[name] = moved(piece, x=lambda v: (v - (x0 + x1) / 2) * WIDE, y=lambda v: (v + wall) * WIDE, z=height)
    # Sans les restes de la cour et des ailes au pied de l'angle.
    corner = source.crop(((953.5, 990), (458.5, 492), (1.0, 263.5)),
                         [((979, 991), (458, 493), (0, 125)), ((953, 991), (481, 493), (0, 125))])
    result["corner"] = moved(reduce(corner, 3000), x=lambda v: (v - EAST_WALL) * WIDE, y=lambda v: (v + WALL_PAVILION) * WIDE, z=height)
    return result


def make_roof(source, texel):
    """Le toit à la Mansart du corps principal, à sa place dans le manoir (origine du monde)."""
    middle = (NORTH + SOUTH) / 2
    half = SOUTH - middle
    steep = 445.0
    # Du mur vers le faîte : le brisis à l'échelle, une cheminée pas trop étirée, puis le reste.
    edge = half - (WALL_PAVILION - steep) * WIDE
    south = steps([(500, half + (500 - WALL_PAVILION) * WIDE), (steep, edge), (432, edge - 1.0),
                   (355, edge - 1.0 - 77 * WIDE), (307, 0.0)])
    to_y = lambda v: -(middle + south(-v))
    to_y_back = lambda v: -(middle - south(-v))
    top = (330.0 + 60.0)
    roof = []
    inner = EAST - (EAST_WALL - 820.0) * WIDE
    # Le pavilion d'angle, copié en miroir aux quatre coins.
    corner = source.crop(((820, 1000), (307, 500), (ROOF_BASE, top)), [((700, 889), (200, 386), (0, 500))])
    corner = reduce(corner, 3800)
    east = lambda v: EAST + (v - EAST_WALL) * WIDE
    west = lambda v: WEST - (v - EAST_WALL) * WIDE
    for x, flip_x in ((east, False), (west, True)):
        for y, flip_y in ((to_y, False), (to_y_back, True)):
            roof.append(moved(corner, x=x, y=y, z=height, mirrored=flip_x != flip_y))
    # Les travées à œil-de-bœuf entre les pavillons, et une tranche sans lucarne derrière le fronton.
    bay = reduce(source.crop(((690, 752), (386, 500), (ROOF_BASE, top))), 1100)
    plain = reduce(source.crop(((743, 759), (386, 500), (ROOF_BASE, top))), 160)
    left = WEST + (EAST_WALL - 820.0) * WIDE

    def row(piece, p0, p1, start, end, number, y, flip):
        width = (end - start) / number
        for i in range(number):
            roof.append(moved(piece, x=lambda v: start + (i + (v - p0) / (p1 - p0)) * width, y=y, z=height, mirrored=flip))

    row(plain, 743, 759, left, -8.5, 1, to_y, False)
    row(bay, 690, 752, -8.5, -5.7, 1, to_y, False)
    row(plain, 743, 759, -5.7, 5.7, 6, to_y, False)
    row(bay, 690, 752, 5.7, inner, 6, to_y, False)
    row(bay, 690, 752, left, inner, 11, to_y_back, True)
    # Une doublure un peu en retrait : ni jour entre les tranches, ni trou au milieu du terrasson.
    # (Les travées sont 28 cm plus en arrière que les pavillons.)
    base, crease, crown = height(ROOF_BASE), height(326.0), height(361.0)
    w0, e0, s0, n0 = WEST + 0.75, EAST - 0.75, SOUTH - 0.75, NORTH + 0.75
    inset, far = (WALL_PAVILION - steep) * WIDE + 0.3, 4.2
    ring = [[(w0 + d, -(s0 - d), z), (e0 - d, -(s0 - d), z), (e0 - d, -(n0 + d), z), (w0 + d, -(n0 + d), z)]
            for d, z in ((0.0, base), (inset, crease - 0.1), (far, crown - 0.1))]
    quads = [ring[2]]
    for low, high in ((0, 1), (1, 2)):
        for i in range(4):
            j = (i + 1) % 4
            quads.append([ring[low][i], ring[low][j], ring[high][j], ring[high][i]])
    # À part : c'est elle seule qui fait l'ombre du toit (9 faces au lieu de 35 000).
    return joined(roof), flat_piece(quads, texel)


def make_extras(source):
    result = {}
    pediment = source.crop(((436, 689), (463, 512), (260.5, 335)))
    result["pediment"] = moved(reduce(pediment, 3500), x=lambda v: (v - 562.5) * WIDE, y=lambda v: (v + WALL_ENTRANCE) * WIDE, z=height)
    # Le petit toit en pavillon (l'escalier de service) ; origine : milieu, bas du toit.
    tower = source.crop(((1130, 1300), (150, 450), (199, 280)))
    result["tower_roof"] = moved(reduce(tower, 1500), x=lambda v: (v - 1215.0) * 0.0352, y=lambda v: (v + 299.0) * 0.0262, z=lambda v: (v - 199) * WIDE)
    return result


def slate_texel(source):
    """Un point de l'image au milieu d'une ardoise du brisis."""
    centers = (source.low + source.high) / 2
    near = np.argmin(np.abs(centers - np.array([752.0, -455.0, 300.0])).sum(axis=1))
    return tuple(source.uv[near].mean(axis=0))


def main():
    source = Source()
    pieces = make_openings(source)
    pieces.update(make_strips(source))
    pieces.update(make_extras(source))
    pieces["roof"], pieces["roof_lining"] = make_roof(source, slate_texel(source))
    objects = [export_object(name, piece, source.material) for name, piece in pieces.items()]
    for obj in bpy.context.scene.objects:
        obj.select_set(obj in objects)
    os.makedirs(os.path.dirname(OUTPUT), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=OUTPUT, export_format="GLB", use_selection=True, export_image_format="JPEG",
                              export_image_quality=88, export_animations=False)
    print("Fichier : %s (%.1f Mo)" % (os.path.relpath(OUTPUT, ROOT), os.path.getsize(OUTPUT) / 1e6))


if __name__ == "__main__":
    main()
