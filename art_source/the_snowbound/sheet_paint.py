"""What is drawn on the sheet, around and down:

  red     where it is torn away, as the distance to its hem
  green   the blue planes of shadow in the folds
  blue    the thin lines beside them
"""
import math
import os
import random

import numpy as np

from drawing import Sheet, save
from parts import soft

SIZE = (2048, 1024)
## Meters once around, about. Only for the shape of the tears.
AROUND = 2.2
REACH = 0.05
SHADE_REACH = 0.03
LINE_REACH = 0.02

## Angle and height of the hem, in meters. Long at both sides, high in front so
## that the trousers show, and a little shorter behind the legs.
HEM = [
    (-180, 0.74), (-162, 0.64), (-142, 0.56), (-122, 0.53), (-106, 0.62), (-92, 0.76), (-78, 0.66), (-60, 0.56), (-42, 0.68), (-24, 0.86), (-6, 0.97),
    (10, 0.94), (26, 0.82), (44, 0.68), (60, 0.54), (78, 0.66), (92, 0.76), (106, 0.60), (122, 0.50), (142, 0.55), (162, 0.66), (180, 0.74),
]
## Long tears: angle, how far up they go, half their width in degrees. The two at
## the sides let the arms out.
TEARS = [
    (-89, 0.27, 5.0), (89, 0.27, 5.0), (-130, 0.20, 3.2), (-52, 0.16, 2.6), (-15, 0.13, 3.0), (17, 0.17, 2.6), (52, 0.14, 2.4), (128, 0.17, 3.0),
    (154, 0.24, 2.6), (-164, 0.27, 3.0), (-110, 0.12, 2.6), (110, 0.14, 2.6), (34, 0.10, 2.2),
]
HOLES = [(140, 0.86, 0.030, 0.070), (-145, 0.94, 0.034, 0.064), (70, 0.82, 0.020, 0.060)]
TOOTH = 0.062


def hem(angle):
    angle = (angle + 180.0) % 360.0 - 180.0
    for (a, low), (b, high) in zip(HEM, HEM[1:]):
        if angle <= b:
            return low + (high - low) * soft(0.0, 1.0, (angle - a) / (b - a))
    return HEM[-1][1]


def _torn_edge(seed):
    """The hem as one line: long points like icicles, with notches between them."""
    luck = random.Random(seed)
    points, angle = [], -180.0
    while angle < 179.0:
        points.append((angle, hem(angle) - TOOTH * luck.uniform(0.2, 1.35)))
        angle += luck.uniform(2.4, 5.0)
        points.append((angle, hem(angle) + TOOTH * luck.uniform(0.2, 0.9)))
        angle += luck.uniform(1.0, 3.6)
    points = [p for p in points if p[0] < 178.0]
    for middle, high, half in TEARS:
        points = [p for p in points if abs(p[0] - middle) > half]
        points += [(middle - half, hem(middle) - TOOTH * 0.6), (middle + half * luck.uniform(-0.3, 0.3), hem(middle) + high), (middle + half, hem(middle) - TOOTH * 0.4)]
    points.sort()
    first = points[0]
    return [(points[-1][0] - 360.0, points[-1][1]), *points, (first[0] + 360.0, first[1])]


def _hole(luck, angle, z, wide, high):
    a = wide / AROUND * 360.0
    return [
        (angle + a * luck.uniform(-0.3, 0.3), z + high * 0.5), (angle + a * 0.3, z + high * 0.05), (angle + a * 0.5, z - high * luck.uniform(0.3, 0.5)),
        (angle - a * 0.1, z - high * 0.40), (angle - a * 0.5, z - high * luck.uniform(0.2, 0.45)), (angle - a * 0.25, z),
    ]


def _cut(top, low):
    """Above 0 is cloth, below is air."""
    meters = lambda points: [(a / 360.0 * AROUND, z) for a, z in points]
    edge = meters(_torn_edge(21))
    sheet = Sheet(SIZE, -0.5 * AROUND, 0.5 * AROUND, top, low)
    for turn in (-AROUND, 0.0, AROUND):
        sheet.line([(x + turn, y) for x, y in edge])
    line = np.interp(sheet.x[0], [p[0] for p in edge], [p[1] for p in edge])
    is_cloth = sheet.y > line[None, :]
    luck = random.Random(5)
    for hole in HOLES:
        points = meters(_hole(luck, *hole))
        sheet.line(points, closed=True)
        is_cloth &= ~inside(sheet.x, sheet.y, points)
    far = np.clip(sheet.far, 0.0, REACH) * np.where(is_cloth, 1.0, -1.0)
    # The picture begins at the front, at 0 degrees, and not behind.
    return np.roll(far / REACH * 0.5 + 0.5, SIZE[0] // 2, axis=1)


def inside(x, y, points):
    """Which points of a picture lie in a shape."""
    result = np.zeros(x.shape, bool)
    for (x0, y0), (x1, y1) in zip(points, points[1:] + points[:1]):
        crosses = (y0 > y) != (y1 > y)
        result ^= crosses & (x < (x1 - x0) * (y - y0) / (y1 - y0 + 1e-9) + x0)
    return result


def _folds(top, low):
    """Shadows begin as a point under the shoulders and open toward the hem, with
    a hard line on one side. Both are in meters."""
    luck = random.Random(33)
    shade = Sheet(SIZE, 0.0, AROUND, top, low)
    lines = Sheet(SIZE, 0.0, AROUND, top, low)
    angle = 4.0
    while angle < 360.0:
        start = luck.uniform(1.18, 1.50)
        end = luck.uniform(0.42, 0.74)
        broad = luck.uniform(0.010, 0.030)
        drift, bow = luck.uniform(-5.0, 5.0), luck.uniform(-3.0, 3.0)
        path, widths, thin = [], [], []
        for n in range(15):
            share = n / 14
            a = angle + drift * share + bow * math.sin(share * math.pi)
            path.append((a / 360.0 * AROUND, start + (end - start) * share))
            widths.append(broad * share ** 0.9 * (1.0 - 0.35 * soft(0.75, 1.0, share)) - 0.001)
            thin.append(0.0022 * math.sin(math.pi * share ** 0.6) - 0.0006)
        beside = luck.choice((-1.0, 1.0))
        for turn in (0.0, -AROUND, AROUND):
            shade.line([(x + turn, y) for x, y in path], widths)
            lines.line([(x + turn + beside * (w + 0.002), y) for (x, y), w in zip(path, widths)], thin)
        angle += luck.uniform(13.0, 25.0)
    clipped = lambda far, reach: np.clip(far / reach * 0.5 + 0.5, 0.0, 1.0)
    return clipped(shade.far, SHADE_REACH), clipped(lines.far, LINE_REACH)


def draw(folder):
    import sheet
    shade, lines = _folds(sheet.TOP, sheet.LOW)
    save(os.path.join(folder, "snowbound_sheet.png"), _cut(sheet.TOP, sheet.LOW), shade, lines)
