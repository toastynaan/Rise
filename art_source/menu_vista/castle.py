"""The castle on its hill, far across the valley. It stands right of the middle,
so that the menu has the left. The beam of light rises out of GATE."""
import random

from shapes import DARK, GLOW, box, mass, ruin_top, tower, wall

## Where the beam comes out, and the floors of the three terraces.
GATE = (25.0, 113.5)
LOW, MIDDLE, HIGH = -9.0, 4.0, 13.0


def build_hill(model):
    mass(model, (26.0, 112.0), (35.0, 21.0), LOW, -62.0, 3, sides=110, rows=16, waist=0.84, foot=0.92)
    mass(model, (27.0, 132.0), (33.0, 18.0), MIDDLE, -50.0, 5, sides=96, rows=14, waist=0.9)
    mass(model, (26.0, 139.0), (22.0, 13.0), HIGH, -30.0, 8, sides=80, rows=10, waist=0.9)
    # Spurs to both sides, lower than the hill.
    mass(model, (64.0, 120.0), (17.0, 13.0), -6.0, -62.0, 11, sides=80, rows=14, waist=0.8)
    mass(model, (-10.0, 128.0), (13.0, 10.0), -7.0, -62.0, 14, sides=72, rows=14, waist=0.8)


def build_gate(model):
    """The front with the three tall arches the light comes out of."""
    arches = [(6.5, 4.2, 0.0, 5.0), (17.0, 6.4, 0.0, 6.6), (27.5, 4.2, 0.0, 5.0)]
    wall(model, (8.0, 110.0), (42.0, 110.0), LOW, 13.6, 3.4, arches, ruin_top(2, 1.4), 21, step=0.9, glow=GLOW)
    for x in (8.0, 19.2, 30.8, 42.0):
        box(model, (x - 1.1, 107.4, LOW), (x + 1.1, 110.2, LOW + 12.4), int(x))
        box(model, (x - 1.5, 107.0, LOW + 12.4), (x + 1.5, 110.6, LOW + 13.6), int(x) + 1)
    wall(model, (8.0, 110.0), (8.0, 124.0), LOW, 13.0, 2.0, [(7.0, 3.4, 0.5, 5.0)], ruin_top(4, 2.0), 22, step=0.9)
    wall(model, (42.0, 110.0), (42.0, 124.0), LOW, 13.0, 2.0, [(7.0, 3.4, 0.5, 5.0)], ruin_top(6, 2.0), 23, step=0.9)
    box(model, (8.0, 110.0, LOW + 11.8), (19.0, 123.0, LOW + 12.6), 5)
    box(model, (31.0, 110.0, LOW + 11.8), (42.0, 123.0, LOW + 12.6), 6)


def build_keep(model):
    """Towers that grow taller towards the middle, with walls between them."""
    towers = [
        # x, y, foot, radius, height, top, lost share
        (18.0, 136.0, HIGH, 3.2, 33.0, "spikes", 0.0), (34.0, 138.0, HIGH, 2.6, 35.0, "spikes", 0.0), (26.5, 143.0, HIGH, 4.4, 28.0, "ruin", 0.08),
        (11.0, 133.0, MIDDLE, 2.5, 27.0, "spikes", 0.0), (43.0, 133.0, MIDDLE, 2.4, 27.0, "spikes", 0.0), (22.4, 131.0, HIGH - 4.0, 1.6, 25.0, "spikes", 0.0),
        (30.6, 131.0, HIGH - 4.0, 2.1, 21.0, "ruin", 0.10), (5.0, 126.0, MIDDLE, 2.1, 17.0, "ruin", 0.12), (49.0, 127.0, MIDDLE, 2.1, 19.0, "spikes", 0.0),
        (54.5, 122.0, MIDDLE - 4.0, 1.7, 13.0, "ruin", 0.16), (38.6, 129.0, MIDDLE, 1.4, 22.0, "spikes", 0.0), (14.5, 128.5, MIDDLE, 1.5, 19.0, "ruin", 0.10),
        (24.6, 137.0, HIGH, 1.2, 31.0, "spikes", 0.0), (40.0, 140.0, HIGH, 1.7, 22.0, "ruin", 0.10), (8.0, 129.5, MIDDLE, 1.1, 17.0, "spikes", 0.0), (46.4, 129.6, MIDDLE, 1.1, 17.0, "ruin", 0.1),
    ]
    for n, (x, y, foot, radius, height, top, lost) in enumerate(towers):
        tower(model, (x, y), foot - 1.0, radius, height, 30 + n, sides=10 if radius > 2.0 else 8, top=top, windows=4 if height > 20.0 else 3, broken=lost, lit=0.10)
    rows = [
        # from, to, foot, height, windows, lost height
        ((18.0, 134.0), (35.0, 134.0), HIGH - 2.0, 21.0, 4, 3.0), ((11.0, 131.5), (22.0, 131.5), MIDDLE, 20.0, 3, 3.4), ((31.0, 131.0), (43.0, 131.0), MIDDLE, 18.0, 3, 3.6),
        ((5.0, 126.0), (14.0, 126.5), MIDDLE, 12.5, 2, 3.0), ((40.0, 126.5), (49.0, 126.5), MIDDLE, 13.0, 2, 3.2), ((14.0, 124.5), (40.0, 124.5), MIDDLE - 2.0, 11.0, 6, 2.0),
        ((49.0, 124.0), (55.0, 121.0), MIDDLE - 3.0, 9.0, 1, 2.0),
    ]
    for n, (start, end, foot, height, count, lost) in enumerate(rows):
        long = ((end[0] - start[0]) ** 2 + (end[1] - start[1]) ** 2) ** 0.5
        bay = long / count
        low = [(bay * (k + 0.5), bay * 0.34, height * 0.10, height * 0.30) for k in range(count)]
        wall(model, start, end, foot, height * 0.55, 1.5, low, None, 50 + n, step=1.2)
        high = [(bay * (k + 0.5), bay * 0.42, height * 0.08, height * 0.24) for k in range(count)]
        wall(model, start, end, foot + height * 0.55, height * 0.45, 1.3, high, ruin_top(n + 3, lost), 60 + n, step=0.8)
        for k in range(count + 1):
            at = [start[i] + (end[i] - start[i]) * k / count for i in (0, 1)]
            box(model, (at[0] - 0.45, at[1] - 1.5, foot), (at[0] + 0.45, at[1], foot + height * 0.62), n * 9 + k)


def build_outworks(model):
    """Lonely arches and stumps on the spurs."""
    wall(model, (-16.0, 126.0), (-4.0, 126.0), -7.0, 12.0, 1.6, [(3.4, 3.2, 0.3, 5.0), (8.6, 3.2, 0.3, 5.0)], ruin_top(9, 3.4), 71, step=0.7)
    tower(model, (-4.0, 127.0), -7.5, 1.8, 15.0, 72, sides=8, top="ruin", broken=0.15, windows=2, lit=0.0)
    wall(model, (57.0, 116.0), (74.0, 118.0), -6.0, 13.0, 1.7, [(4.0, 3.6, 0.3, 5.4), (9.5, 3.6, 0.3, 5.4), (14.6, 2.6, 0.3, 4.4)], ruin_top(12, 4.0), 73, step=0.7)
    tower(model, (68.0, 124.0), -6.5, 2.2, 20.0, 74, sides=8, top="teeth", windows=3, lit=0.0)
    wall(model, (44.0, 102.0), (56.0, 106.0), LOW, 7.0, 1.5, [(6.0, 3.0, 0.2, 3.2)], ruin_top(15, 3.5), 75, step=0.7)
    luck = random.Random(6)
    for n in range(9):
        x = luck.uniform(-4.0, 54.0)
        box(model, (x, 97.0 + luck.uniform(0.0, 4.0), LOW), (x + luck.uniform(1.0, 2.6), 102.5, LOW + luck.uniform(0.8, 3.2)), n)


def build(model):
    build_hill(model)
    build_gate(model)
    build_keep(model)
    build_outworks(model)


## Water runs over the edge here: x, y, top, width.
FALLS = [(13.0, 92.5, LOW, 6.0), (39.0, 93.2, LOW, 5.0), (52.0, 98.0, LOW, 3.4), (-9.0, 118.4, -7.0, 4.0), (62.0, 107.4, -6.0, 4.4), (0.5, 97.5, LOW, 3.0)]
