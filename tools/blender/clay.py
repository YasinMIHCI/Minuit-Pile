"""De la pâte à modeler pour les scripts : des volumes qui se fondent les uns dans les autres.

On remplit une grille de distances (négatives dans la matière). Chaque ajout (boule, membre, mèche,
pli) se raccorde en douceur au reste sur une largeur k. La surface est ensuite tirée de la grille
par OpenVDB, fourni avec Blender. Sert aux sculptures (make_sculptures.py). Unité : le centimètre.
"""

from contextlib import contextmanager

import bpy
import numpy as np
import openvdb


def smooth_min(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def smooth_max(a, b, k):
    return -smooth_min(-a, -b, k)


def rotation(x=0.0, y=0.0, z=0.0):
    """Une rotation en degrés (d'abord z, puis x, puis y, comme Godot)."""
    a, b, c = np.radians((x, y, z))
    rx = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
    ry = np.array([[np.cos(b), 0, np.sin(b)], [0, 1, 0], [-np.sin(b), 0, np.cos(b)]])
    rz = np.array([[np.cos(c), -np.sin(c), 0], [np.sin(c), np.cos(c), 0], [0, 0, 1]])
    return ry @ rx @ rz


class Clay:
    def __init__(self, low, high, step):
        self.low, self.step = np.array(low, float), step
        self.shape = tuple(int(np.ceil((b - a) / step)) + 1 for a, b in zip(low, high))
        self.field = np.full(self.shape, 6.0, dtype=np.float32)
        self.frames = [(np.eye(3), np.zeros(3), 1.0)]

    @contextmanager
    def at(self, origin=(0, 0, 0), turn=(0, 0, 0), scale=1.0):
        """Ce qui est modelé dans ce bloc l'est dans ce repère."""
        r, o, s = self.frames[-1]
        self.frames.append((r @ rotation(*turn), o + r @ (np.array(origin, float) * s), s * scale))
        try:
            yield
        finally:
            self.frames.pop()

    def world(self, point):
        r, o, s = self.frames[-1]
        return o + r @ (np.array(point, float) * s)

    def _window(self, low, high, margin):
        """Les cases couvertes par une boîte du repère courant, et leurs points dans ce repère."""
        r, o, s = self.frames[-1]
        corners = np.array([[(low, high)[i][0], (low, high)[j][1], (low, high)[k][2]] for i in (0, 1) for j in (0, 1) for k in (0, 1)], float)
        corners = o + (corners * s) @ r.T
        a = np.floor((corners.min(0) - margin * s - self.low) / self.step).astype(int)
        b = np.ceil((corners.max(0) + margin * s - self.low) / self.step).astype(int) + 1
        a, b = np.clip(a, 0, self.shape), np.clip(b, 0, self.shape)
        if np.any(b - a < 1):
            return None, None
        window = tuple(slice(i, j) for i, j in zip(a, b))
        axes = [((np.arange(i, j) * self.step + l) - c).astype(np.float32) for i, j, l, c in zip(a, b, self.low, o)]
        x, y, z = axes[0][:, None, None], axes[1][None, :, None], axes[2][None, None, :]
        inverse = (r.T / s).astype(np.float32)
        return window, [inverse[i, 0] * x + inverse[i, 1] * y + inverse[i, 2] * z for i in range(3)]

    def apply(self, low, high, distance, k, mode="add"):
        scale = self.frames[-1][2]
        window, points = self._window(low, high, k + 0.4)
        if window is None:
            return
        d = distance(*points) * scale
        old = self.field[window]
        if mode == "add":
            self.field[window] = smooth_min(old, d, k * scale)
        elif mode == "cut":
            self.field[window] = smooth_max(old, -d, k * scale)
        elif mode == "keep":
            self.field[window] = smooth_max(old, d, k * scale)

    # --- Volumes -----------------------------------------------------------------------------

    def ball(self, center, radii, k=0.5, turn=(0, 0, 0), mode="add"):
        """Une boule étirée (ellipsoïde)."""
        radii = np.array(radii if np.ndim(radii) else (radii,) * 3, dtype=np.float32)
        with self.at(center, turn):
            def distance(x, y, z):
                q = np.sqrt((x / radii[0]) ** 2 + (y / radii[1]) ** 2 + (z / radii[2]) ** 2)
                g = np.sqrt((x / radii[0] ** 2) ** 2 + (y / radii[1] ** 2) ** 2 + (z / radii[2] ** 2) ** 2)
                return q * (q - 1.0) / np.maximum(g, 1e-6)
            self.apply(-radii, radii, distance, k, mode)

    def limb(self, a, b, ra, rb, k=0.5, mode="add", flat=1.0, flat_axis=None):
        """Un membre : une capsule dont le rayon change d'un bout à l'autre. flat < 1 : aplati selon flat_axis."""
        a, b = np.array(a, np.float32), np.array(b, np.float32)
        ab = b - a
        length2 = max(float(ab @ ab), 1e-9)
        r = max(ra, rb)

        def distance(x, y, z):
            px, py, pz = x - a[0], y - a[1], z - a[2]
            t = np.clip((px * ab[0] + py * ab[1] + pz * ab[2]) / length2, 0, 1)
            dx, dy, dz = px - t * ab[0], py - t * ab[1], pz - t * ab[2]
            if flat_axis is not None:
                along = dx * flat_axis[0] + dy * flat_axis[1] + dz * flat_axis[2]
                stretch = 1.0 / flat - 1.0
                d = np.sqrt(dx * dx + dy * dy + dz * dz + along * along * ((1 + stretch) ** 2 - 1))
                return (d - (ra + (rb - ra) * t)) * (0.5 + 0.5 * flat)
            return np.sqrt(dx * dx + dy * dy + dz * dz) - (ra + (rb - ra) * t)
        self.apply(np.minimum(a, b) - r, np.maximum(a, b) + r, distance, k, mode)

    def cord(self, points, radii, k=0.3, mode="add", flat=1.0, flat_axis=None):
        """Une mèche, un pli, un muscle : des membres bout à bout. radii : un nombre ou un par point."""
        n = len(points)
        radii = [radii] * n if np.ndim(radii) == 0 else list(np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(radii)), radii))
        axis = None if flat_axis is None else np.array(flat_axis, np.float32) / np.linalg.norm(flat_axis)
        # D'abord la mèche seule, puis son raccord : sinon chaque bout gonflerait le précédent.
        pad = max(radii)
        points = [np.array(p, np.float32) for p in points]
        low, high = np.min(points, 0) - pad, np.max(points, 0) + pad
        segments = [(points[i], points[i + 1], radii[i], radii[i + 1]) for i in range(n - 1)]

        def distance(x, y, z):
            best = None
            for a, b, ra, rb in segments:
                ab = b - a
                length2 = max(float(ab @ ab), 1e-9)
                px, py, pz = x - a[0], y - a[1], z - a[2]
                t = np.clip((px * ab[0] + py * ab[1] + pz * ab[2]) / length2, 0, 1)
                dx, dy, dz = px - t * ab[0], py - t * ab[1], pz - t * ab[2]
                d2 = dx * dx + dy * dy + dz * dz
                if axis is not None:
                    along = dx * axis[0] + dy * axis[1] + dz * axis[2]
                    d = (np.sqrt(d2 + along * along * (1 / flat ** 2 - 1)) - (ra + (rb - ra) * t)) * (0.5 + 0.5 * flat)
                else:
                    d = np.sqrt(d2) - (ra + (rb - ra) * t)
                best = d if best is None else np.minimum(best, d)
            return best
        self.apply(low, high, distance, k, mode)

    def block(self, center, half, radius=0.3, k=0.3, turn=(0, 0, 0), mode="add"):
        """Une boîte aux bords arrondis."""
        with self.at(center, turn):
            def distance(x, y, z):
                q = [np.abs(v) - h + radius for v, h in zip((x, y, z), half)]
                outside = np.sqrt(sum(np.maximum(v, 0) ** 2 for v in q))
                return outside + np.minimum(np.maximum(np.maximum(q[0], q[1]), q[2]), 0) - radius
            self.apply(-np.array(half, float), np.array(half, float), distance, k, mode)

    def push(self, low, high, amount):
        """Gonfle (ou creuse) la surface de amount(x, y, z) centimètres dans une boîte."""
        window, points = self._window(low, high, 0.0)
        if window is not None:
            self.field[window] -= (amount(*points) * self.frames[-1][2]).astype(np.float32)

    # --- Maillage ----------------------------------------------------------------------------

    def mesh(self, name):
        """La surface, dans les axes de Blender (z en haut), en mètres."""
        grid = openvdb.FloatGrid(6.0)
        grid.copyFromArray(np.clip(self.field, -6.0, 6.0).astype(np.float32))
        points, quads = grid.convertToQuads(isovalue=0.0)
        points = (points * self.step + self.low) * 0.01
        points = np.stack((points[:, 0], -points[:, 2], points[:, 1]), 1)
        mesh = bpy.data.meshes.new(name)
        mesh.vertices.add(len(points))
        mesh.vertices.foreach_set("co", points.astype(np.float32).ravel())
        mesh.loops.add(len(quads) * 4)
        mesh.loops.foreach_set("vertex_index", quads.astype(np.int32).ravel())
        mesh.polygons.add(len(quads))
        mesh.polygons.foreach_set("loop_start", np.arange(0, len(quads) * 4, 4, dtype=np.int32))
        mesh.update(calc_edges=True)
        mesh.validate()
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        mesh.shade_smooth()
        return obj
