"""Shapes the vista is built from: rock masses, walls with pointed windows, and
towers. All lengths are in meters. The camera stands near (0, 0, 3) and looks
along +Y, X is to its right and Z is up.

Every corner of a face has a colour that tells the shader what it is
(shaders/menu/vista.gdshader):

  red     the stuff: see STONE to GLOW
  green   a tone of its own for each stone or rock, 0 to 1
  blue    how open to the sky it is. 0 is a dark corner
  alpha   on walls: how near its top edge it is, where moss hangs down.
          On grass: how much of a path it is
"""
import math
import random

import bpy
from mathutils import Vector, noise

STONE, ROCK, GRASS, DARK, GLOW = 0.0, 0.25, 0.5, 0.75, 1.0
## How far moss hangs down from the top of a wall.
MOSS = 2.6


class Model:
    def __init__(self):
        self.verts, self.faces, self.colors, self.smooth = [], [], [], []

    def add(self, verts, faces, stuff, tone=0.5, sky=1.0, edge=0.0):
        """`stuff` and `tone` are one value or a function of the face number, `sky`
        and `edge` one value or a list with one for each point."""
        first = len(self.verts)
        self.verts.extend(Vector(v) for v in verts)
        for n, face in enumerate(faces):
            kind = stuff(n) if callable(stuff) else stuff
            own = tone(n) if callable(tone) else tone
            self.faces.append([first + c for c in face])
            self.smooth.append(kind == GRASS)
            self.colors.append([(kind, own, sky[c] if isinstance(sky, list) else sky, edge[c] if isinstance(edge, list) else edge) for c in face])

    def to_object(self, name):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.verts, [], self.faces)
        mesh.update()
        layer = mesh.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
        for polygon, colors, smooth in zip(mesh.polygons, self.colors, self.smooth):
            polygon.use_smooth = smooth
            for corner, color in zip(polygon.loop_indices, colors):
                layer.data[corner].color = color
        thing = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(thing)
        return thing


def rough(x, y, z=0.0):
    """Smooth luck from -1 to 1."""
    return noise.noise(Vector((x, y, z)))


# ------------------------------------------------------------------- Rock


def height_at(x, y, scale, bump, seed):
    """How much the grass on a hill rises or falls at a place."""
    wave = 0.16 / max(scale / 20.0, 0.4)
    return bump * (rough(x * wave, y * wave, seed) + 0.5)


def mass(model, middle, reach, top, bottom, seed, sides=72, rows=14, waist=0.86, foot=0.95, bump=0.4, path=None, point=False, crags=0.16):
    """A hill with a flat green top and steep rock all around. `waist` and `foot`
    are its width halfway down and at the bottom. `point` makes it end in a tip,
    as a floating island does. `path(x, y)` says where the grass is worn away."""
    cx, cy = middle
    rx, ry = reach
    outline = []
    for n in range(sides):
        a = math.tau * n / sides
        c, s = math.cos(a), math.sin(a)
        wide = 1.0 + 0.20 * rough(c * 1.4 + seed, s * 1.4) + 0.08 * rough(c * 5.0, s * 5.0 + seed)
        outline.append((c * rx * wide, s * ry * wide))
    verts, sky, edge = [], [], []
    steps = (0.0, 0.22, 0.44, 0.64, 0.80, 0.91, 0.97, 1.0)
    scale = max(rx, ry)
    for share in steps:
        for x, y in outline:
            px, py = cx + x * share, cy + y * share
            high = height_at(px, py, scale, bump, seed)
            # The edge bends down.
            verts.append((px, py, top + high - 0.12 * scale * 0.05 * max(share - 0.9, 0.0) * 10.0))
            sky.append(1.0)
            edge.append(path(px, py) if path else 0.0)
    for row in range(1, rows + 1):
        down = row / rows
        for n, (x, y) in enumerate(outline):
            a = math.tau * n / sides
            if point:
                width = (1.0 - down ** 1.25) ** 0.72 * (1.0 + 0.25 * rough(math.cos(a) * 3.0, math.sin(a) * 3.0 + seed, down * 2.0))
                width = max(width, 0.01)
            else:
                width = 1.0 + (waist - 1.0) * math.sin(min(down * 2.0, 1.0) * math.pi * 0.5) + (foot - waist) * max(down * 2.0 - 1.0, 0.0)
            # Pillars that run all the way down, and ledges across them.
            pillar = abs(rough(math.cos(a) * 6.5, math.sin(a) * 6.5 + seed * 2.0, 0.0))
            ledge = rough(math.cos(a) * 2.2, math.sin(a) * 2.2 + seed, down * 5.5)
            width *= 1.0 - crags * pillar * min(down * 5.0, 1.0) + crags * 0.55 * ledge * min(down * 4.0, 1.0)
            high = top + (bottom - top) * down
            if point:
                high -= (1.0 - width) * 0.10 * (top - bottom) * (0.5 + rough(a * 3.0, seed)) * down
            else:
                high += rough(math.cos(a) * 4.0, math.sin(a) * 4.0, row + seed) * (top - bottom) / rows * 0.45
            verts.append((cx + x * width, cy + y * width, high))
            sky.append(0.55 + 0.45 * (1.0 - min(pillar * 1.8, 1.0)) if row > 0 else 1.0)
            edge.append(max(1.0 - down * (top - bottom) / (MOSS * 1.4), 0.0))
    faces = []
    for level in range(len(steps) - 1 + rows):
        for n in range(sides):
            m = (n + 1) % sides
            low, high = level * sides, (level + 1) * sides
            if level == 0:
                faces.append((low + n, high + n, high + m))
            else:
                faces.append((low + n, high + n, high + m, low + m))
    grass = (len(steps) - 1) * sides
    luck = random.Random(seed)
    tones = [luck.random() for _ in faces]
    model.add(verts, faces, lambda n: GRASS if n < grass else ROCK, lambda n: tones[n], sky, edge)


def boulder(model, at, size, seed, squash=0.7):
    rings, sides, verts = 6, 9, []
    for ring in range(rings + 1):
        down = math.pi * ring / rings
        for n in range(sides):
            a = math.tau * n / sides
            out = Vector((math.sin(down) * math.cos(a), math.sin(down) * math.sin(a), math.cos(down) * squash))
            out *= size * (1.0 + 0.36 * rough(out.x * 1.3 + seed, out.y * 1.3, out.z * 1.3))
            verts.append(Vector(at) + out)
    faces = [(r * sides + n, (r + 1) * sides + n, (r + 1) * sides + (n + 1) % sides, r * sides + (n + 1) % sides) for r in range(rings) for n in range(sides)]
    luck = random.Random(seed)
    tones = [luck.random() for _ in faces]
    model.add(verts, faces, ROCK, lambda n: tones[n], [0.55 + 0.45 * min(ring / 1.0, 1.0) * (1.0 - ring / rings) for ring in range(rings + 1) for _ in range(sides)], [1.0 if ring < 2 else 0.3 if ring == 2 else 0.0 for ring in range(rings + 1) for _ in range(sides)])


# ------------------------------------------------------------------- Walls


def arch(u, middle, wide, foot, spring):
    """How high a pointed window is open at `u`, or None beside it. Two arcs meet
    in the point."""
    off = abs(u - middle)
    half = wide * 0.5
    if off >= half:
        return None
    return spring + math.sqrt(max((2.0 * half * 0.92) ** 2 - (off + half * 0.84) ** 2, 0.0))


def wall(model, start, end, foot, height, thick, windows=(), ragged=None, seed=0, step=0.5, glow=None, moss=MOSS):
    """A standing wall from `start` to `end`. `windows` are (middle, width, foot,
    spring) in meters along it and above its foot. `ragged(u)` takes some of its
    height away. With `glow` the windows are filled with light."""
    start, end = Vector(start), Vector(end)
    way = end - start
    length = way.length
    way.normalize()
    side = Vector((-way.y, way.x))
    marks = {0.0, length}
    for middle, wide, _, _ in windows:
        for share in (-0.5, -0.42, -0.3, -0.15, 0.0, 0.15, 0.3, 0.42, 0.5):
            marks.add(round(min(max(middle + wide * share, 0.0), length), 4))
    count = max(int(length / step), 1)
    marks.update(round(length * n / count, 4) for n in range(count + 1))
    marks = sorted(marks)
    top_at = lambda u: max(height - (ragged(u) if ragged else 0.0), 0.3)
    luck = random.Random(seed)

    def place(u, z, face):
        flat = start + way * u + side * (thick * 0.5 * face)
        return (flat.x, flat.y, foot + z)

    def panel(u0, u1, low0, low1, high0, high1, sky=1.0):
        """A piece of wall between two heights, on both sides."""
        if high0 - low0 < 0.02 and high1 - low1 < 0.02:
            return
        for face in (-1, 1):
            rows = [(low0, low1), (max(high0 - moss, low0), max(high1 - moss, low1)), (high0, high1)]
            verts, edge = [], []
            for a, b in rows:
                verts += [place(u0, a, face), place(u1, b, face)]
                edge += [max(1.0 - (top_at(u0) - a) / moss, 0.0), max(1.0 - (top_at(u1) - b) / moss, 0.0)]
            faces = [(0, 1, 3, 2), (2, 3, 5, 4)]
            if face == 1:
                faces = [tuple(reversed(f)) for f in faces]
            model.add(verts, faces, STONE, luck.random(), sky, edge)

    def cap(u0, u1, z0, z1, up, sky=1.0, stuff=STONE):
        """The flat side of a piece, on its top or under an arch."""
        face = [place(u0, z0, -1), place(u1, z1, -1), place(u1, z1, 1), place(u0, z0, 1)]
        model.add(face, [(0, 1, 2, 3) if up else (3, 2, 1, 0)], stuff, luck.random(), sky, 1.0 if up else 0.0)

    for u0, u1 in zip(marks, marks[1:]):
        t0, t1 = top_at(u0 + 1e-4), top_at(u1 - 1e-4)
        mid = (u0 + u1) * 0.5
        hole = next((w for w in windows if abs(mid - w[0]) < w[1] * 0.5), None)
        if hole is None:
            panel(u0, u1, 0.0, 0.0, t0, t1)
            cap(u0, u1, t0, t1, True)
            continue
        middle, wide, sill, spring = hole
        a0 = min(arch(u0, middle, wide, sill, spring) or spring, t0)
        a1 = min(arch(u1, middle, wide, sill, spring) or spring, t1)
        if sill > 0.01:
            panel(u0, u1, 0.0, 0.0, sill, sill)
            cap(u0, u1, sill, sill, True)
        if t0 - a0 > 0.05 or t1 - a1 > 0.05:
            panel(u0, u1, a0, a1, t0, t1)
            cap(u0, u1, a0, a1, False, 0.35)
            cap(u0, u1, t0, t1, True)
        if glow is not None:
            flat = [start + way * u + side * (thick * 0.1) for u in (u0, u1)]
            quad = [(flat[0].x, flat[0].y, foot + sill), (flat[1].x, flat[1].y, foot + sill), (flat[1].x, flat[1].y, foot + a1), (flat[0].x, flat[0].y, foot + a0)]
            model.add(quad, [(0, 1, 2, 3)], glow, (u0 - middle) / wide + 0.5, 1.0, [0.0, 0.0, 1.0, 1.0])
    # The two ends, and the inner sides of the windows.
    upright = [(0.0, 0.0, top_at(1e-4), -1), (length, 0.0, top_at(length - 1e-4), 1)]
    for middle, wide, sill, spring in windows:
        upright += [(middle - wide * 0.5, sill, min(spring, top_at(middle - wide * 0.5)), 1), (middle + wide * 0.5, sill, min(spring, top_at(middle + wide * 0.5)), -1)]
    for u, low, high, faces_end in upright:
        quad = [place(u, low, -1), place(u, low, 1), place(u, high, 1), place(u, high, -1)]
        model.add(quad, [(0, 1, 2, 3) if faces_end == 1 else (3, 2, 1, 0)], STONE, luck.random(), 0.6, 0.0)


def ruin_top(seed, much, rate=0.35):
    """A broken upper edge: steps of fallen stones, for `ragged`."""
    def ragged(u):
        high = (rough(u * rate, seed * 1.7) + 0.5) * much + 0.35 * much * abs(rough(u * rate * 3.1, seed))
        return max(round(high / 0.4) * 0.4, 0.0)
    return ragged


def tower(model, at, foot, radius, height, seed, sides=10, taper=0.90, top="teeth", windows=3, broken=0.0, lit=0.15):
    """A round tower. `top` is "teeth", "spire", "spikes" or "ruin"."""
    luck = random.Random(seed)
    x, y = at
    turn = luck.random()
    corner = lambda n, r: (x + math.cos(math.tau * (n + turn) / sides) * r, y + math.sin(math.tau * (n + turn) / sides) * r)
    levels = [(0.0, 1.06), (height * 0.04, 1.0), (height * 0.45, 1.0 - (1.0 - taper) * 0.45), (max(height - MOSS * 1.5, height * 0.5), taper)]
    gone = lambda n: broken * height * (0.5 + 0.5 * math.sin(math.tau * (n / sides) + seed)) * (0.7 + 0.6 * luck_of(n))
    own = [luck.random() for _ in range(sides)]
    luck_of = lambda n: own[n % sides]
    verts, edge = [], []
    for z, share in levels:
        for n in range(sides):
            verts.append((*corner(n, radius * share), foot + min(z, height - gone(n))))
            edge.append(0.0)
    for n in range(sides):
        verts.append((*corner(n, radius * taper), foot + height - gone(n)))
        edge.append(1.0)
    faces = [(level * sides + n, level * sides + (n + 1) % sides, (level + 1) * sides + (n + 1) % sides, (level + 1) * sides + n) for level in range(len(levels)) for n in range(sides)]
    tones = [luck.random() for _ in faces]
    model.add(verts, faces, STONE, lambda n: tones[n], [0.72] * sides + [1.0] * (len(verts) - sides), edge)
    _windows_on(model, luck, corner, foot, radius * 1.005, taper, height * (1.0 - broken), sides, windows, lit)
    if top == "ruin":
        middle = len(model.verts)
        rim = [(*corner(n, radius * taper), foot + height - gone(n)) for n in range(sides)]
        inner = [(*corner(n, radius * taper * 0.72), foot + height - gone(n) - 0.2) for n in range(sides)]
        pit = [(*corner(n, radius * taper * 0.70), foot + height * (1.0 - broken) - 4.0) for n in range(sides)]
        ring = [(n, (n + 1) % sides, sides + (n + 1) % sides, sides + n) for n in range(sides)]
        model.add(rim + inner + pit, ring + [tuple(c + sides for c in f) for f in ring], STONE, 0.4, [1.0] * sides + [0.5] * sides + [0.0] * sides, 1.0)
        return
    _crown(model, luck, corner, foot + height, radius * taper, sides, top)


def _crown(model, luck, corner, z, radius, sides, top):
    """A ring that stands out, and teeth or a pointed roof on it."""
    out, high = radius * 1.20, radius * 0.34
    levels = [(radius, z - high * 0.6), (out, z), (out, z + high), (out * 0.84, z + high), (out * 0.84, z)]
    verts = [(*corner(n, r), h) for r, h in levels for n in range(sides)]
    faces = [(level * sides + n, level * sides + (n + 1) % sides, (level + 1) * sides + (n + 1) % sides, (level + 1) * sides + n) for level in range(len(levels) - 1) for n in range(sides)]
    model.add(verts, faces, STONE, lambda n: 0.3 + 0.4 * ((n * 7) % 5) / 5.0, [0.5] * sides + [0.9] * sides * 4, [0.0] * sides * 2 + [0.8] * sides * 3)
    model.add([(*corner(n, out * 0.84), z + high * 0.2) for n in range(sides)], [tuple(range(sides))], STONE, 0.5, 0.6, 1.0)
    if top == "spire":
        tip = (corner(0, 0.0)[0], corner(0, 0.0)[1], z + high + radius * luck.uniform(2.8, 4.2))
        base = [(*corner(n, out * 0.96), z + high * 0.9) for n in range(sides)]
        model.add(base + [tip], [(n, (n + 1) % sides, sides) for n in range(sides)], DARK, lambda n: 0.5 + 0.1 * (n % 3), 1.0, 0.0)
        return
    if top == "spikes":
        # A crown of thin stone spikes, as on a gothic church. Some are broken off.
        for n in range(0, sides, 2):
            foot = [(*corner(n + o, r), z + high * 0.8) for o, r in ((-0.24, out), (0.24, out), (0.24, out * 0.74), (-0.24, out * 0.74))]
            tall, whole = radius * luck.uniform(1.3, 2.3), luck.random() > 0.35
            middle = [sum(p[i] for p in foot) / 4.0 for i in (0, 1)]
            share = 0.06 if whole else 0.62
            tall *= 1.0 if whole else 0.35
            tips = [(middle[0] + (p[0] - middle[0]) * share, middle[1] + (p[1] - middle[1]) * share, z + high + tall) for p in foot]
            model.add(foot + tips, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)], STONE, luck.random(), 1.0, 0.0)
        return
    for n in range(sides):
        if luck.random() < 0.18:
            continue
        a, b = corner(n + 0.18, out), corner(n + 0.72, out)
        c, d = corner(n + 0.72, out * 0.84), corner(n + 0.18, out * 0.84)
        low, up = z + high, z + high * luck.uniform(1.9, 2.3)
        box = [(*p, low) for p in (a, b, c, d)] + [(*p, up) for p in (a, b, c, d)]
        model.add(box, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)], STONE, luck.random(), 1.0, [0.4] * 4 + [1.0] * 4)


def _windows_on(model, luck, corner, foot, radius, taper, height, sides, count, lit):
    """Narrow pointed windows that lie on the sides of a tower. Few are lit."""
    for level in range(count):
        z = height * (0.25 + 0.55 * level / max(count - 1, 1))
        for n in range(sides):
            if luck.random() < 0.52:
                continue
            share = 1.0 - (1.0 - taper) * z / height
            a, b = Vector(corner(n, radius * share)), Vector(corner(n + 1, radius * share))
            # Halfway between two corners the side is nearer to the middle.
            half = (b - a) * luck.uniform(0.14, 0.18)
            middle = (a + b) * 0.5
            out = (middle - Vector(corner(0, 0.0))).normalized() * 0.06
            tall = (b - a).length * luck.uniform(0.7, 1.1)
            points = [(-1.0, 0.0), (1.0, 0.0), (1.0, 0.68), (0.55, 0.90), (0.0, 1.0), (-0.55, 0.90), (-1.0, 0.68)]
            verts = [(middle.x + out.x + half.x * u, middle.y + out.y + half.y * u, foot + z + tall * v) for u, v in points]
            model.add(verts, [tuple(range(len(points)))], GLOW if luck.random() < lit else DARK, 0.5, 0.2, [v for _, v in points])


def box(model, low, high, seed=0, edge=1.0, stuff=STONE):
    (x0, y0, z0), (x1, y1, z1) = low, high
    verts = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]
    luck = random.Random(seed)
    tones = [luck.random() for _ in range(5)]
    model.add(verts, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)], stuff, lambda n: tones[n], [0.7] * 4 + [1.0] * 4, [0.0] * 4 + [edge] * 4)
