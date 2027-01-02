"""The emblem on the cloak: an old sign of rings, hooks and a hanging blade. One
half is written down and mirrored. Places are in hundredths of a meter, x from
the middle outward and y down from the collar.
"""
import os

import numpy as np

import cloak
from drawing import Sheet, circle, curl, curve, save

SIZE = (1024, 2048)
## Half the width of a line, and how far the distances in the picture reach.
LINE = 0.0036
REACH = 0.045
TOP = 1.505


def _front():
    """Two eyes on the chest, and a blade that hangs from a ring."""
    return [
        # The collar.
        curve([(2.2, -8.6), (4.4, -8.9), (5.0, -7.2), (3.6, -6.4)]), [(3.6, -6.4), (5.9, -5.0), (5.0, -3.4)], [(2.0, -6.6), (2.9, -4.4), (2.0, -3.0)],
        # Eyes.
        circle(5.7, 4.0, 2.9), circle(5.7, 4.0, 1.25),
        [(8.5, 2.6), (10.4, 1.2), (12.6, -0.9)], [(8.9, 5.0), (11.6, 6.6), (13.2, 5.0), (12.2, 3.2)],
        [(14.6, 0.4), (14.9, 3.0), (18.4, 6.4)], [(13.9, 7.6), (16.6, 9.3)],
        # Brow and crest.
        circle(0.0, 7.9, 1.55, 180.0, 360.0), [(1.55, 7.9), (2.7, 9.6), (4.6, 8.4)], [(4.6, 8.4), (6.3, 9.8), (8.4, 9.2), (9.5, 11.4)],
        [(0.0, 11.3), (0.0, 15.6)], [(0.0, 18.4), (3.0, 18.4), (2.3, 15.6), (3.7, 14.3)],
        # The shield around the ring.
        curve([(2.3, 12.2), (5.2, 11.8), (8.0, 13.2), (10.6, 16.6), (11.4, 20.2), (9.6, 23.6), (7.0, 25.6)]), [(7.0, 25.6), (8.1, 27.3), (6.4, 28.0)],
        [(5.4, 17.3), (7.4, 16.3), (7.9, 19.2), (5.9, 21.4), (5.4, 17.3)],
        # Ring, hilt and blade.
        circle(0.0, 23.4, 3.5), circle(0.0, 23.4, 1.6),
        [(0.95, 26.9), (0.95, 41.6), (0.0, 44.0)], [(3.1, 27.8), (3.1, 43.6), (4.9, 45.6)],
        # Hooks at the sides.
        [(5.6, 29.6), (7.2, 28.6), (9.0, 31.2), (7.4, 33.4), (5.0, 32.6), (5.6, 29.6)],
        curve([(5.2, 34.8), (8.6, 34.0), (10.4, 36.0), (9.9, 38.6), (7.8, 39.6)]), circle(7.7, 37.6, 0.55),
        curve([(7.8, 39.6), (8.8, 42.0), (11.4, 42.2), (13.6, 41.0), (13.0, 44.6), (10.2, 48.2), (7.4, 49.0)]),
        curl(5.9, 47.0, 2.5, 52.0, 1.25),
        # The point.
        [(5.2, 49.9), (4.2, 54.0), (2.4, 58.6), (0.0, 62.4)], [(0.0, 46.2), (1.0, 48.0), (0.0, 49.8)], [(1.5, 53.0), (0.3, 55.4)],
    ]


def _back():
    """The same sign as the camera sees it all the time: larger and simpler, with
    a burning ring between the shoulders."""
    return [
        curve([(2.4, -7.6), (5.2, -7.8), (6.4, -5.4), (4.6, -3.8)]),
        # The ring and the flames that stand on it.
        circle(0.0, 15.0, 5.6), circle(0.0, 15.0, 3.3), circle(0.0, 15.0, 0.7),
        curve([(0.0, 1.0), (1.9, 3.6), (1.5, 6.0), (0.0, 8.0)]),
        curve([(1.6, 9.0), (4.1, 6.9), (3.9, 4.0), (6.6, 0.8)]), curve([(6.6, 0.8), (6.0, 3.8), (7.6, 6.2), (6.0, 10.0)]),
        curve([(6.6, 11.6), (9.0, 9.9), (9.4, 7.0), (12.8, 4.4)]), curve([(12.8, 4.4), (11.6, 8.0), (12.4, 11.4), (7.4, 14.6)]),
        [(14.4, 1.4), (15.0, 4.4), (18.6, 7.4)], [(14.6, 8.2), (17.2, 10.4)],
        curve([(7.4, 17.2), (10.6, 17.6), (12.6, 20.2), (11.6, 23.6), (8.6, 25.2)]), [(8.6, 25.2), (9.6, 27.2), (7.6, 28.0)],
        # The blade.
        [(1.2, 20.7), (1.2, 43.4), (0.0, 46.4)], [(3.7, 20.9), (3.7, 44.4), (5.6, 46.6)],
        [(6.2, 29.4), (8.0, 28.6), (9.8, 31.4), (8.0, 33.8), (5.6, 32.8), (6.2, 29.4)],
        curve([(5.8, 35.2), (9.4, 34.4), (11.4, 36.6), (10.8, 39.4), (8.6, 40.6)]), circle(8.4, 38.3, 0.6),
        curve([(8.6, 40.6), (9.8, 43.2), (12.6, 43.4), (15.0, 42.0), (14.2, 46.0), (11.2, 49.8), (8.2, 50.8)]),
        curl(6.6, 48.8, 2.7, 52.0, 1.25),
        [(5.9, 51.9), (4.8, 56.6), (2.8, 62.0), (0.0, 66.4)], [(0.0, 48.8), (1.15, 50.9), (0.0, 53.0)], [(1.7, 56.4), (0.3, 59.0)],
    ]


def _draw(lines):
    sheet = Sheet(SIZE, -cloak.EMBLEM_WIDE, cloak.EMBLEM_WIDE, cloak.EMBLEM_TOP, cloak.EMBLEM_LOW)
    for line in lines:
        for side in (1, -1):
            sheet.line([(x * 0.01 * side, TOP - y * 0.01) for x, y in line], LINE)
    return sheet.as_numbers(REACH)


def draw(folder):
    save(os.path.join(folder, "kindled_emblem.png"), np.concatenate([_draw(_front()), _draw(_back())], axis=1))
