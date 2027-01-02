"""What is drawn on the cloth of the cloak, around and down:

  red     where the mantle is torn away, as the distance to its hem
  green   the same for the robe
  blue    the ink lines of the folds
"""
import math
import os
import random

import numpy as np

import cloak
from drawing import Sheet, save
from parts import soft

SIZE = (2048, 1024)
## Meters once around, about. Only for the shape of the tears.
AROUND = 2.1
REACH = 0.05

## Angle and height of the hem, in meters. It is short over the arms, so that the
## hands are free, and longest behind.
MANTLE_HEM = [
    (-180, 0.56), (-158, 0.60), (-138, 0.72), (-118, 0.84), (-98, 0.95), (-80, 1.06), (-64, 1.17), (-48, 1.15), (-36, 1.00), (-22, 0.84), (-8, 0.75),
    (6, 0.71), (20, 0.81), (34, 0.98), (47, 1.16), (62, 1.19), (78, 1.08), (94, 0.96), (114, 0.85), (134, 0.71), (156, 0.58), (180, 0.56),
]
ROBE_HEM = [(-180, 0.38), (-140, 0.41), (-96, 0.52), (-60, 0.46), (-20, 0.42), (10, 0.47), (50, 0.43), (92, 0.54), (135, 0.42), (180, 0.38)]
## Long tears: angle, how far up they go, half their width in degrees.
MANTLE_TEARS = [(-142, 0.16, 3.0), (-96, 0.10, 3.5), (-22, 0.13, 2.6), (17, 0.10, 2.4), (92, 0.13, 3.5), (128, 0.15, 3.0), (168, 0.13, 2.2), (-166, 0.19, 2.6)]
ROBE_TEARS = [(-94, 0.30, 5.0), (-34, 0.14, 4.0), (8, 0.25, 5.0), (52, 0.15, 4.0), (90, 0.31, 5.0), (150, 0.16, 5.0), (-150, 0.18, 5.0)]
## Holes: angle, height, and how wide and high they are in meters.
MANTLE_HOLES = [(150, 0.84, 0.030, 0.060), (-128, 1.00, 0.026, 0.050), (-176, 0.80, 0.020, 0.044)]
ROBE_HOLES = [(-20, 0.62, 0.060, 0.095), (27, 0.64, 0.050, 0.080), (62, 0.60, 0.040, 0.06), (160, 0.58, 0.045, 0.08), (-130, 0.60, 0.045, 0.07)]


def _read(table, angle):
    angle = (angle + 180.0) % 360.0 - 180.0
    for (a, low), (b, high) in zip(table, table[1:]):
        if angle <= b:
            return low + (high - low) * soft(0.0, 1.0, (angle - a) / (b - a))
    return table[-1][1]


def mantle_hem(angle):
    return _read(MANTLE_HEM, angle)


def robe_hem(angle):
    return _read(ROBE_HEM, angle)


def _torn_edge(hem, tears, seed, tooth):
    """The hem as one jagged line: points that hang down, notches between them,
    and a few long tears."""
    luck = random.Random(seed)
    points, angle = [], -180.0
    while angle < 180.0:
        points.append((angle, hem(angle) - tooth * luck.uniform(0.35, 1.0)))
        angle += luck.uniform(1.1, 4.2)
        points.append((angle, hem(angle) + tooth * luck.uniform(0.1, 0.75)))
        # Some notches are flat for a bit.
        if luck.random() < 0.4:
            angle += luck.uniform(0.8, 2.4)
            points.append((angle, hem(angle) + tooth * luck.uniform(0.0, 0.5)))
        angle += luck.uniform(0.7, 3.0)
    points = [p for p in points if p[0] < 179.0]
    for middle, high, half in tears:
        points = [p for p in points if abs(p[0] - middle) > half]
        points += [(middle - half, hem(middle) - tooth * 0.5), (middle + half * luck.uniform(-0.4, 0.4), hem(middle) + high), (middle + half, hem(middle) - tooth * 0.3)]
    points.sort()
    first = points[0]
    return [(points[-1][0] - 360.0, points[-1][1]), *points, (first[0] + 360.0, first[1])]


def _hole(luck, angle, z, wide, high):
    """A ragged triangle that points up."""
    a = wide / AROUND * 360.0
    return [
        (angle + a * luck.uniform(-0.3, 0.3), z + high * 0.5), (angle + a * 0.22, z + high * 0.05), (angle + a * 0.5, z - high * luck.uniform(0.3, 0.5)),
        (angle + a * 0.12, z - high * 0.3), (angle - a * 0.1, z - high * 0.52), (angle - a * 0.5, z - high * luck.uniform(0.2, 0.45)), (angle - a * 0.2, z),
    ]


def _cut(hem, tears, holes, top, low, seed, tooth):
    """Above 0 is cloth, below is air."""
    meters = lambda points: [(a / 360.0 * AROUND, z) for a, z in points]
    edge = meters(_torn_edge(hem, tears, seed, tooth))
    sheet = Sheet(SIZE, -0.5 * AROUND, 0.5 * AROUND, top, low)
    for turn in (-AROUND, 0.0, AROUND):
        sheet.line([(x + turn, y) for x, y in edge])
    line = np.interp(sheet.x[0], [p[0] for p in edge], [p[1] for p in edge])
    is_cloth = sheet.y > line[None, :]
    luck = random.Random(seed + 1)
    for hole in holes:
        points = meters(_hole(luck, *hole))
        for turn in (-AROUND, 0.0, AROUND):
            moved = [(x + turn, y) for x, y in points]
            sheet.line(moved, closed=True)
            is_cloth &= ~_inside(sheet, moved)
    far = np.clip(sheet.far, 0.0, REACH) * np.where(is_cloth, 1.0, -1.0)
    # The picture begins at the front, at 0 degrees, and not behind.
    return np.roll(far / REACH * 0.5 + 0.5, SIZE[0] // 2, axis=1)


def _inside(sheet, points):
    result = np.zeros(sheet.x.shape, bool)
    for (x0, y0), (x1, y1) in zip(points, points[1:] + points[:1]):
        crosses = (y0 > sheet.y) != (y1 > sheet.y)
        result ^= crosses & (sheet.x < (x1 - x0) * (sheet.y - y0) / (y1 - y0 + 1e-9) + x0)
    return result


def _folds():
    """Ink lines that run down the cloth, thick in the middle and pointed at both
    ends, with a few short ones beside them."""
    luck = random.Random(12)
    sheet = Sheet(SIZE, 0.0, 360.0 / 360.0 * AROUND, 0.0, 1.0)
    angle = 0.0
    while angle < 360.0:
        angle += luck.uniform(6.0, 13.0)
        start = luck.uniform(0.10, 0.42)
        _stroke(sheet, luck, angle, start, min(start + luck.uniform(0.22, 0.62), 0.98), luck.uniform(0.0016, 0.0034))
        if luck.random() < 0.6:
            begin = start + luck.uniform(0.05, 0.30)
            _stroke(sheet, luck, angle + luck.uniform(1.4, 3.2), begin, begin + luck.uniform(0.07, 0.18), 0.0013)
    return np.clip(sheet.far / 0.02 * 0.5 + 0.5, 0.0, 1.0)


def _stroke(sheet, luck, angle, start, end, half):
    drift, bow, count = luck.uniform(-3.5, 3.5), luck.uniform(-2.5, 2.5), 14
    points, widths = [], []
    for n in range(count + 1):
        share = n / count
        a = angle + drift * share + bow * math.sin(share * math.pi)
        points.append((a / 360.0 * AROUND, start + (end - start) * share))
        widths.append(half * math.sin(math.pi * share ** 0.7) - 0.0006)
    for turn in (0.0, -AROUND):
        sheet.line([(x + turn, y) for x, y in points], widths)


def draw(folder):
    mantle = _cut(mantle_hem, MANTLE_TEARS, MANTLE_HOLES, cloak.MANTLE_TOP, cloak.MANTLE_LOW, 4, 0.045)
    robe = _cut(robe_hem, ROBE_TEARS, ROBE_HOLES, cloak.ROBE_TOP, cloak.ROBE_LOW, 9, 0.050)
    save(os.path.join(folder, "kindled_cloth.png"), mantle, robe, _folds())
