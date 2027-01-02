"""The shapes the player's dead are made of: tubes, bones, sheets of cloth, plates of
iron and blades. See dead_body.py for who wears them.

A shape is (points, faces, smooth), and a face is (point numbers, band), as in
art_source/enemies/body_kit.py, whose shapes work here too. They face +Y, Z is up.
"""
import math
import random

from mathutils import Vector

from body_kit import END, START

FRONT, BACK, RIM = 0, 1, 2
## The bands of a slab(). The edge between two points n and n + 1 is EDGE + n.
SIDE, EDGE = 0, 10

## A body that stands in a crowd is built plain: with fewer sides and fewer stops.
## Dead() sets it for the shapes that follow.
plain = False

UP = Vector((0, 0, 1))
AHEAD = Vector((0, 1, 0))


def mix(a, b, share):
    return a + (b - a) * share


def along(stops, t):
    """A value between stops: [(t, value), ...]. Values are numbers or Vectors."""
    if t <= stops[0][0]:
        return stops[0][1]
    for (low, a), (high, b) in zip(stops, stops[1:]):
        if t <= high:
            share = (t - low) / (high - low)
            return mix(a, b, share * share * (3 - 2 * share))
    return stops[-1][1]


def moved(shape, pivot, turn, shift=(0, 0, 0)):
    """Turns a shape around a place, then shifts it."""
    pivot, shift = Vector(pivot), Vector(shift)
    return ([pivot + turn @ (Vector(p) - pivot) + shift for p in shape[0]], *shape[1:])


def _frame(way, hint):
    way = way.normalized()
    up = hint - way * hint.dot(way)
    if up.length < 0.05:
        other = Vector((1, 0, 0)) if abs(way.x) < 0.8 else Vector((0, 1, 0))
        up = other - way * other.dot(way)
    up.normalize()
    return way.cross(up), up


def tube(path, sides=7, hint=UP, closed=False, smooth=True):
    """A skin around a line. `path` is [(place, radius), ...] or, for a flat one,
    [(place, radius to the side, radius toward `hint`), ...]."""
    if plain:
        sides = {3: 3, 4: 4, 5: 4, 6: 5, 7: 5, 8: 6}.get(sides, 7)
    places = [Vector(stop[0]) for stop in path]
    count = len(path)
    points = []
    for n, stop in enumerate(path):
        if closed:
            way = places[(n + 1) % count] - places[n - 1]
        else:
            way = places[min(n + 1, count - 1)] - places[max(n - 1, 0)]
        side, up = _frame(way, Vector(hint))
        rx, ry = stop[1], stop[2] if len(stop) > 2 else stop[1]
        for m in range(sides):
            a = math.tau * (m + 0.5) / sides
            points.append(places[n] + side * (math.cos(a) * rx) + up * (math.sin(a) * ry))
    faces = []
    for n in range(count if closed else count - 1):
        low, high = n * sides, ((n + 1) % count) * sides
        for m in range(sides):
            k = (m + 1) % sides
            faces.append(((low + m, low + k, high + k, high + m), n))
    if not closed:
        faces.append((tuple(reversed(range(sides))), START))
        faces.append((tuple(range((count - 1) * sides, count * sides)), END))
    return points, faces, smooth


_BONE = ((0.0, 0.72), (0.03, 1.28), (0.09, 1.42), (0.18, 0.92), (0.34, 0.64), (0.55, 0.56), (0.74, 0.70), (0.87, 1.05), (0.935, 1.42), (0.975, 1.22), (1.0, 0.70))
_PLAIN_BONE = (_BONE[1], _BONE[2], _BONE[4], _BONE[6], _BONE[8], _BONE[9])


def bone(a, b, r, ends=(1.0, 1.0), sides=7, hint=AHEAD, bow=0.0):
    """A long bone: two knuckles at each end and a thin middle. `bow` bends it."""
    a, b = Vector(a), Vector(b)
    side, up = _frame(b - a, Vector(hint))
    path = []
    for t, wide in _PLAIN_BONE if plain else _BONE:
        end = mix(ends[0], ends[1], t)
        knob = 1.0 + 0.32 * max(wide - 0.9, 0.0) * 2.0
        path.append((a.lerp(b, t) + up * (bow * math.sin(t * math.pi)), r * wide * end * knob, r * wide * end))
    return tube(path, sides, hint)


def horn(base, tip, r, bend=(0, 0, 0), sides=6, steps=4, root=1.0):
    """A thorn that may curve. `bend` moves its middle."""
    base, tip, bend = Vector(base), Vector(tip), Vector(bend)
    path = []
    for n in range(steps + 1):
        t = n / steps
        path.append((base.lerp(tip, t) + bend * (4 * t * (1 - t)), max(r * (root if n == 0 else 1.0) * (1 - t) ** 0.8, 0.0012)))
    return tube(path, sides, AHEAD if abs((tip - base).normalized().y) < 0.8 else UP)


def hoop(center, rx, ry, r, tilt=None, count=14, sides=6, lumps=0.0, seed=1, flat=1.0):
    """A closed ring of thick cloth or iron. `lumps` makes it uneven, `flat` above 1
    makes it taller than it is thick."""
    rng = random.Random(seed)
    path = []
    for n in range(count):
        a = math.tau * n / count
        place = Vector((math.cos(a) * rx, math.sin(a) * ry, 0)) * (1 + rng.uniform(-lumps, lumps) * 0.4)
        own = r * (1 + rng.uniform(-lumps, lumps))
        path.append((Vector(center) + (tilt @ place if tilt else place), own, own * flat))
    return tube(path, sides, tilt @ UP if tilt else UP, closed=True)


def sheet(place, cols, rows, thick=0.012, holes=(), closed=False, smooth=True):
    """Cloth or a plate. `place(u, v)` gives a point, u from 0 to 1 across and v from 0
    at the top to 1 at the hem. `holes` are cells (col, row) that are torn out. Every
    open edge is band RIM, so that a hem can burn."""
    across = cols if closed else cols + 1
    grid = [[Vector(place(c / cols, r / rows)) for c in range(across)] for r in range(rows + 1)]
    points, count = [], across * (rows + 1)
    for r in range(rows + 1):
        points += grid[r]
    for r in range(rows + 1):
        for c in range(across):
            left = grid[r][(c - 1) % across] if closed else grid[r][max(c - 1, 0)]
            right = grid[r][(c + 1) % across] if closed else grid[r][min(c + 1, across - 1)]
            normal = (right - left).cross(grid[max(r - 1, 0)][c] - grid[min(r + 1, rows)][c])
            normal = normal.normalized() if normal.length > 1e-9 else UP
            points.append(grid[r][c] - normal * thick)
    kept = {(c, r) for c in range(cols) for r in range(rows)} - set(holes)
    at = lambda c, r: r * across + (c % across if closed else c)
    faces = []
    for c, r in sorted(kept):
        a, b, d, e = at(c, r), at(c + 1, r), at(c + 1, r + 1), at(c, r + 1)
        faces += [((a, b, d, e), FRONT), ((a + count, e + count, d + count, b + count), BACK)]
        beside = (((c, r - 1), a, b), ((c + 1, r), b, d), ((c, r + 1), d, e), ((c - 1, r), e, a))
        for (x, y), p, q in beside:
            if closed:
                x %= cols
            if (x, y) not in kept:
                faces.append(((p, p + count, q + count, q), RIM))
    return points, faces, smooth


def torn(seed, long=0.10, teeth=True):
    """How much further a hem hangs at each column. Every second one is a long tooth."""
    rng = random.Random(seed)
    table = [rng.random() for _ in range(64)]
    def reach(n):
        if teeth:
            return long * (0.45 + 0.55 * table[n % 64]) if n % 2 else long * 0.22 * table[n % 64]
        return long * table[n % 64]
    return reach


def slab(outline, x, thick, bevel, face=1.0):
    """A blade cut from a plate. `outline` is a list of (y, z), and the plate stands in
    the plane of x. Its border is ground down over `bevel` meters to a sharp edge."""
    count = len(outline)
    flat = [Vector((y, z)) for y, z in outline]
    turn = sum(a.x * b.y - b.x * a.y for a, b in zip(flat, flat[1:] + flat[:1]))
    inner = []
    for n in range(count):
        before, here, after = flat[n - 1], flat[n], flat[(n + 1) % count]
        a, b = (here - before).normalized(), (after - here).normalized()
        inward = Vector((-a.y - b.y, a.x + b.x))
        inward = inward.normalized() if inward.length > 1e-6 else Vector((-a.y, a.x))
        inner.append(here + inward * (bevel if turn > 0 else -bevel))
    points = [Vector((x, p.x, p.y)) for p in flat]
    points += [Vector((x + thick * 0.5, p.x, p.y)) for p in inner] + [Vector((x - thick * 0.5, p.x, p.y)) for p in inner]
    faces = [(tuple(range(count, 2 * count)), SIDE), (tuple(reversed(range(2 * count, 3 * count))), SIDE)]
    for n in range(count):
        m = (n + 1) % count
        faces += [((n, m, count + m, count + n), EDGE + n), ((m, n, 2 * count + n, 2 * count + m), EDGE + n)]
    return points, faces, False


def rounded(points, faces):
    """One step of Catmull and Clark: the same shape with round forms. Faces are only
    point numbers here. Open borders stay where they are. The third thing it returns is
    which old face each new one comes from."""
    points = [Vector(p) for p in points]
    middles = [sum((points[v] for v in face), Vector()) / len(face) for face in faces]
    edges, around = {}, {}
    for f, face in enumerate(faces):
        for n, v in enumerate(face):
            edges.setdefault(frozenset((v, face[(n + 1) % len(face)])), []).append(f)
            around.setdefault(v, []).append(f)
    made, edge_number = [], {}
    for v, p in enumerate(points):
        own = [edge for edge in edges if v in edge]
        border = [edge for edge in own if len(edges[edge]) == 1]
        if not own:
            made.append(p)
        elif border:
            ends = [points[next(iter(edge - {v}))] for edge in border]
            made.append(p * 0.75 + sum(ends, Vector()) * (0.25 / len(ends)))
        else:
            count = len(own)
            f = sum((middles[n] for n in around[v]), Vector()) / len(around[v])
            r = sum(((p + points[next(iter(edge - {v}))]) * 0.5 for edge in own), Vector()) / count
            made.append((f + r * 2 + p * (count - 3)) / count)
    for edge, beside in edges.items():
        a, b = (points[v] for v in edge)
        edge_number[edge] = len(made)
        made.append((a + b + middles[beside[0]] + middles[beside[1]]) * 0.25 if len(beside) == 2 else (a + b) * 0.5)
    first = len(made)
    made += middles
    result, origins = [], []
    for f, face in enumerate(faces):
        for n, v in enumerate(face):
            after, before = edge_number[frozenset((v, face[(n + 1) % len(face)]))], edge_number[frozenset((v, face[n - 1]))]
            result.append((v, after, first + f, before))
            origins.append(f)
    return made, result, origins
