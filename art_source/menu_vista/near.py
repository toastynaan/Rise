"""What stands close to the camera: the ledge, the old tree behind the menu, and
the ruins to both sides of the view."""
import math
import random

from mathutils import Vector

from shapes import DARK, GRASS, boulder, height_at, mass, rough, ruin_top, tower, wall


## The middle of the ledge, and how far it goes to the sides and ahead.
LEDGE, REACH = (-12.5, 12.5), (13.2, 11.5)


def _path(x, y):
    """The worn way over the ledge, from the camera to its edge."""
    middle = -6.4 + 2.4 * math.sin(y * 0.16) + 0.6 * rough(x * 0.3, y * 0.3, 4.0)
    return min(max(1.35 - abs(x - middle) / 3.4 + 0.35 * rough(x * 0.7, y * 0.7, 2.0), 0.0), 1.0)


def build_ledge(model):
    mass(model, LEDGE, REACH, 0.0, -34.0, 2, sides=140, rows=22, waist=0.82, foot=0.7, bump=0.5, path=_path, crags=0.10)
    luck = random.Random(3)
    for at, size in [((-0.9, 13.6, 0.1), 0.62), ((-1.9, 12.3, 0.1), 0.42), ((-13.6, 20.0, 0.3), 1.3), ((-9.6, 22.4, 0.2), 0.8), ((-1.4, 16.4, 0.0), 0.5), ((-4.0, 21.6, 0.0), 0.5), ((-2.6, 20.0, 0.0), 0.34)]:
        boulder(model, at, size, luck.randint(0, 99))


def build_grass(model):
    """Blades on the ledge beside the path, in tufts. Each blade is one triangle.
    Blue is 0 at its root and 1 at its tip, alpha is how dry it is."""
    luck = random.Random(8)
    for _ in range(2600):
        x, y = luck.uniform(-20.0, 3.4), luck.uniform(9.0, 27.0)
        if ((x - LEDGE[0]) / REACH[0]) ** 2 + ((y - LEDGE[1]) / REACH[1]) ** 2 > 0.92 or _path(x, y) > luck.uniform(0.0, 0.5) or rough(x * 0.35, y * 0.35, 6.0) < -0.15:
            continue
        foot, tall, dry = height_at(x, y, REACH[0], 0.5, 2) - 0.05, luck.uniform(0.18, 0.5), luck.random()
        for _ in range(5):
            a, lean = luck.uniform(0.0, math.tau), luck.uniform(0.1, 0.5) * tall
            bx, by = x + luck.uniform(-0.16, 0.16), y + luck.uniform(-0.16, 0.16)
            blade = [(bx - 0.022, by, foot), (bx + 0.022, by, foot), (bx + math.cos(a) * lean, by + math.sin(a) * lean, foot + tall * luck.uniform(0.6, 1.0))]
            model.add(blade, [(0, 1, 2)], GRASS, luck.random(), [0.0, 0.0, 1.0], dry)


def build_ruins(model):
    # Left: an arch on a rock of its own, half lost behind the tree.
    mass(model, (-17.5, 52.0), (10.0, 7.0), -3.0, -48.0, 21, sides=90, rows=16, waist=0.8, foot=0.75)
    wall(model, (-25.0, 50.0), (-10.5, 51.0), -3.2, 16.0, 2.2, [(10.6, 4.4, 0.2, 7.6), (4.0, 3.6, 5.0, 9.0)], ruin_top(3, 4.0), 31, step=0.6)
    tower(model, (-9.6, 51.4), -3.5, 1.5, 12.0, 32, sides=8, top="ruin", broken=0.2, windows=2, lit=0.0)
    # Right: a high wall with one open window to the sky.
    mass(model, (32.0, 48.0), (13.0, 9.0), -6.0, -48.0, 24, sides=90, rows=16, waist=0.82, foot=0.75)
    wall(model, (21.5, 45.0), (41.0, 44.0), -6.2, 20.5, 2.6, [(6.4, 4.6, 8.0, 13.4), (13.0, 4.0, 7.0, 12.0)], ruin_top(7, 3.0), 33, step=0.6)
    wall(model, (21.5, 45.0), (22.0, 54.0), -6.2, 15.0, 2.2, [(4.6, 3.0, 5.0, 9.0)], ruin_top(8, 4.5), 34, step=0.6)
    for at, size in [((22.0, 42.4, -6.0), 1.6), ((26.4, 41.0, -6.2), 2.0), ((19.6, 46.0, -6.4), 1.2)]:
        boulder(model, at, size, int(size * 31))
    # A tower that the mist has taken, all but its top.
    tower(model, (29.0, 78.0), -50.0, 2.1, 37.0, 35, sides=8, top="spire", windows=6, lit=0.0)
    tower(model, (-3.0, 84.0), -50.0, 1.7, 33.0, 36, sides=8, top="ruin", broken=0.05, windows=6, lit=0.0)


def _limb(model, points, seed, sides=14):
    """A bent branch through (x, y, z, radius) points, with furrows in its bark."""
    rings = []
    for (a, b) in zip(points, points[1:]):
        for step in range(5):
            share = step / 5.0
            rings.append([p + (q - p) * share for p, q in zip(a, b)])
    rings.append(list(points[-1]))
    verts = []
    for n, (x, y, z, radius) in enumerate(rings):
        before, after = Vector(rings[max(n - 1, 0)][:3]), Vector(rings[min(n + 1, len(rings) - 1)][:3])
        way = (after - before).normalized()
        side = way.cross(Vector((0.0, 1.0, 0.0))).normalized()
        front = side.cross(way)
        for k in range(sides):
            a = math.tau * k / sides
            furrow = 1.0 + 0.20 * rough(math.cos(a) * 3.0 + seed, math.sin(a) * 3.0, n * 0.16) + 0.10 * rough(math.cos(a) * 8.0, math.sin(a) * 8.0, n * 0.1)
            verts.append(Vector((x, y, z)) + (side * math.cos(a) + front * math.sin(a)) * radius * furrow)
    faces = [(r * sides + k, r * sides + (k + 1) % sides, (r + 1) * sides + (k + 1) % sides, (r + 1) * sides + k) for r in range(len(rings) - 1) for k in range(sides)]
    luck = random.Random(seed)
    tones = [luck.random() for _ in faces]
    model.add(verts, faces, DARK, lambda n: 0.4 + 0.2 * tones[n], 0.8, 0.0)


def build_tree(model):
    """The old tree at the left edge. The menu is written in front of it."""
    _limb(model, [(-9.6, 17.0, -0.6, 2.9), (-9.5, 17.0, 1.2, 1.9), (-9.2, 17.0, 4.5, 1.55), (-8.5, 16.8, 8.0, 1.4), (-7.2, 16.4, 11.4, 1.1), (-5.0, 16.0, 14.0, 0.7)], 1, 20)
    _limb(model, [(-8.7, 16.8, 7.4, 0.9), (-6.4, 15.8, 9.2, 0.55), (-3.8, 15.2, 10.0, 0.34), (-1.4, 15.0, 9.9, 0.16)], 2)
    _limb(model, [(-8.9, 16.9, 6.4, 0.8), (-11.4, 15.6, 8.6, 0.5), (-14.0, 15.0, 9.6, 0.3)], 3)
    for n, (x, y) in enumerate([(-6.6, 14.9), (-7.4, 19.6), (-12.8, 15.0), (-5.9, 17.4)]):
        _limb(model, [(-9.3 + (x + 9.3) * 0.25, 17.0 + (y - 17.0) * 0.25, 1.4, 0.8), (-9.3 + (x + 9.3) * 0.7, 17.0 + (y - 17.0) * 0.7, 0.45, 0.5), (x, y, -0.15, 0.2)], 10 + n, 10)


## Where leaves grow: x, y, z, reach. The names are the kinds of VistaLeaves.
LEAVES = {
    "crown": [(-3.2, 15.4, 10.6, 2.3), (-0.9, 15.2, 10.5, 1.6), (-5.6, 15.6, 11.6, 2.9), (-8.8, 16.0, 12.0, 3.0), (-12.0, 15.6, 11.0, 2.8), (-14.6, 15.0, 9.6, 2.4), (-1.9, 15.0, 9.3, 1.0), (-4.6, 15.0, 9.4, 1.3), (-13.2, 14.4, 7.8, 1.5), (-6.9, 15.0, 10.0, 1.7)],
    "dark": [(-13.6, 18.4, 0.9, 1.7), (-12.4, 15.0, 0.6, 1.2), (-15.2, 20.0, 1.4, 2.0), (-11.9, 20.6, 0.7, 1.3), (-0.6, 15.0, 0.0, 0.5)],
    "near": [(-7.0, 23.0, 0.3, 1.0), (-8.4, 23.6, 0.6, 1.3), (-10.4, 23.6, 0.5, 1.4), (-3.4, 20.8, 0.1, 0.42), (0.0, 12.6, -0.2, 0.5)],
    "bright": [(19.0, 37.0, -4.6, 3.0), (22.6, 36.0, -2.4, 3.4), (26.4, 37.0, -0.4, 3.6), (30.4, 38.0, 1.0, 4.0), (17.0, 39.0, -6.6, 2.4), (24.6, 33.0, -5.6, 3.0), (20.6, 32.0, -8.0, 2.6), (28.6, 33.0, -4.0, 3.4), (22.0, 46.0, 14.4, 1.1), (34.0, 44.0, 13.6, 1.4),
        (-21.0, 48.0, -2.2, 1.9), (-12.4, 48.6, -2.6, 1.5), (-15.4, 47.0, -3.0, 1.3), (-17.6, 50.4, 12.0, 1.1)],
}
