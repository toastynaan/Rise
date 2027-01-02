"""What the player's dead hold. Everything points ahead (+Y) from the right hand, with
its edge down, and the arm lifts it. The edge burns.

What is added to "carried" follows the right hand, or the left one for a bow. A weapon
for each hand goes into the arms themselves, so both move.
"""
import math

from mathutils import Matrix, Vector

from body_kit import box, turned
from dead_body import mix_share
from dead_paint import BONE, BRONZE, CLOTH_LIT, FIRE, FIRE_HOT, IRON, IRON_EDGE, IRON_LIT, LEATHER, LEATHER_LIT
from dead_shapes import EDGE, along, horn, sheet, slab, tube

AHEAD = Vector((0, 1, 0))
SIDEWAYS = Vector((1, 0, 0))


class Hold:
    """Adds shapes around a hand. `tilt` turns them, in degrees: above 0 is up."""

    def __init__(self, who, tilt=0.0, arm=None):
        self.who, self.arm, self.hand = who, arm, who.hand
        self.turn = Matrix.Rotation(math.radians(tilt), 3, "X")
        if arm is None and "carried" not in who.meshes:
            who.part("carried", who.hand + self.turn @ Vector((0, 0.35, 0)))

    def add(self, shape, color, **more):
        shape = ([self.hand + self.turn @ Vector(p) for p in shape[0]], *shape[1:])
        if self.arm is None:
            self.who.add("carried", shape, color, **more)
        else:
            self.who.add_to("arm", shape, color, (self.arm,), **more)

    def grip(self, back, ahead, r=0.015, color=LEATHER_LIT, other=LEATHER, turns=7):
        """A handle wound with leather."""
        for n in range(turns):
            a, b = mix_share(-back, ahead, n / turns), mix_share(-back, ahead, (n + 1) / turns)
            self.add(tube([((0, a, 0), r * 0.84), ((0, mix_share(a, b, 0.3), 0), r * 1.08), ((0, mix_share(a, b, 0.7), 0), r * 1.08), ((0, b, 0), r * 0.84)], 7), color if n % 2 else other)

    def ball(self, at, r, color, sides=8):
        at = Vector(at)
        self.add(tube([(at + AHEAD * (r * y), r * wide) for y, wide in ((-1.0, 0.25), (-0.72, 0.72), (0.0, 1.0), (0.72, 0.72), (1.0, 0.25))], sides), color)

    def blade(self, outline, thick, bevel, burns, flat=IRON_LIT, edge=IRON_EDGE, hot=FIRE, glow=0.8):
        """`burns(y, z)` says where the border is on fire."""
        lit = lambda band, at: band >= EDGE and burns(*(self.turn.inverted() @ (at - self.hand)).yz)
        self.add(slab(outline, 0.0, thick, bevel), lambda band, at: hot if lit(band, at) else (edge if band >= EDGE else flat), glow=lambda band, at: glow if lit(band, at) else 0.0)

    def crack(self, line, thick, r=0.0032, color=FIRE_HOT, glow=0.8):
        """A burning line on both sides of a blade."""
        for side in (1, -1):
            self.add(tube([(Vector((side * thick * 0.5, y, z)), r if 0 < n < len(line) - 1 else r * 0.3) for n, (y, z) in enumerate(line)], 4, SIDEWAYS), color, glow=glow)


def cleaver(who, long=0.74, wide=0.135, tilt=0.0, arm=None):
    """A long slab of black iron with a slanted end, chipped and burning at the edge."""
    hold = Hold(who, tilt, arm)
    hold.grip(0.10, 0.085, 0.0155)
    hold.add(tube([((0, -0.095, 0), 0.016), ((0, -0.110, 0), 0.027), ((0, -0.135, 0), 0.024), ((0, -0.150, 0), 0.010)], 6, smooth=False), IRON_EDGE)
    y, top = 0.085, 0.034
    outline = [(y, top * 0.8), (y + 0.03, top), (y + long * 0.52, top * 1.35), (y + long, top * 1.9), (y + long * 0.915, -wide * 0.98)]
    for at, deep in ((0.70, 0.022), (0.43, 0.015), (0.20, 0.020)):
        low = -wide * mix_share(0.62, 0.95, at)
        outline += [(y + long * at + 0.028, low), (y + long * at + 0.004, low + deep), (y + long * at - 0.018, low * 0.985)]
    outline += [(y + 0.045, -wide * 0.58), (y, -top * 0.8)]
    hold.blade(outline, 0.022, 0.017, lambda a, b: b < -top * 1.05)
    hold.crack([(y + long * 0.97, 0.03), (y + long * 0.86, -0.004), (y + long * 0.80, 0.018), (y + long * 0.66, -0.022), (y + long * 0.60, -0.010)], 0.023)
    for n in range(3):
        hold.add(tube([((0, y - 0.006 + n * 0.026, 0.045), 0.006, 0.016), ((0, y + 0.012 + n * 0.026, -0.060), 0.006, 0.016)], 5, SIDEWAYS, smooth=False), LEATHER if n % 2 else LEATHER_LIT)
    return hold


def great_sword(who, long=1.16, wide=0.082, tilt=0.0):
    """As broad as a board and nearly blunt at the end: a headsman's sword."""
    hold = Hold(who, tilt)
    hold.grip(0.27, 0.085, 0.0165, turns=11)
    hold.ball((0, -0.305, 0), 0.036, IRON_EDGE)
    hold.add(tube([((0, 0.100, -0.185), 0.015), ((0, 0.100, -0.17), 0.011), ((0, 0.100, 0), 0.019), ((0, 0.100, 0.17), 0.011), ((0, 0.100, 0.185), 0.015)], 7, AHEAD), IRON_LIT)
    for z in (-0.198, 0.198):
        hold.ball((0, 0.100, z), 0.024, IRON_EDGE, 7)
    y = 0.115
    outline = [(y, wide * 0.92), (y + long * 0.34, wide * 0.90), (y + long * 0.35, wide * 0.72), (y + long * 0.37, wide * 0.90), (y + long * 0.965, wide * 0.98), (y + long, wide * 0.45), (y + long * 0.985, -wide * 0.75), (y + long * 0.955, -wide), (y + long * 0.69, -wide * 0.95), (y + long * 0.672, -wide * 0.72), (y + long * 0.65, -wide * 0.95), (y + long * 0.25, -wide * 0.92), (y, -wide * 0.92)]
    hold.blade(outline, 0.026, 0.016, lambda a, b: b < -wide * 0.5 or a > y + long * 0.96, flat=IRON_LIT)
    hold.add(slab([(y - 0.002, 0.016), (y + long * 0.56, 0.010), (y + long * 0.60, 0.0), (y + long * 0.56, -0.010), (y - 0.002, -0.016)], 0.0, 0.034, 0.005), IRON)
    # Runes that burn down the middle.
    for n in range(5):
        a = y + 0.07 + n * 0.115
        hold.crack([(a, 0.010), (a + 0.035, -0.004), (a + 0.022, 0.006), (a + 0.062, -0.010)], 0.036, 0.0036)
    return hold


def broken_blade(who, long=0.92, wide=0.19, tilt=0.0):
    """The barbarian's: half of something far bigger, held by what is left of its tang."""
    hold = Hold(who, tilt)
    hold.grip(0.15, 0.10, 0.023, LEATHER, LEATHER_LIT, 7)
    hold.add(horn((0, -0.15, 0), (0, -0.25, 0.02), 0.032, steps=2, sides=5), IRON_EDGE)
    y = 0.10
    outline = [(y, 0.040), (y + 0.05, 0.062), (y + long * 0.40, 0.070), (y + long * 0.43, 0.046), (y + long * 0.47, 0.072), (y + long * 0.80, 0.078), (y + long * 0.86, 0.040), (y + long * 1.0, 0.058), (y + long * 0.93, -0.030), (y + long * 0.97, -wide * 0.62), (y + long * 0.84, -wide * 1.02), (y + long * 0.64, -wide * 0.96), (y + long * 0.615, -wide * 0.72), (y + long * 0.58, -wide * 0.93), (y + long * 0.35, -wide * 0.78), (y + long * 0.325, -wide * 0.55), (y + long * 0.29, -wide * 0.74), (y + 0.10, -wide * 0.58), (y + 0.05, -wide * 0.34), (y, -0.040)]
    hold.blade(outline, 0.034, 0.024, lambda a, b: b < -0.055 or a > y + long * 0.9, flat=IRON_LIT)
    hold.crack([(y + long * 0.44, 0.06), (y + long * 0.47, 0.005), (y + long * 0.40, -0.030), (y + long * 0.45, -0.075)], 0.035, 0.0048)
    hold.crack([(y + long * 0.93, -0.02), (y + long * 0.80, -0.012), (y + long * 0.74, -0.060), (y + long * 0.62, -0.050), (y + long * 0.56, -0.095)], 0.035, 0.0048)
    for n in range(3):
        hold.add(tube([((0, y + n * 0.030, 0.064), 0.010, 0.020), ((0, y + 0.014 + n * 0.030, -0.085), 0.010, 0.020)], 5, SIDEWAYS, smooth=False), LEATHER_LIT if n % 2 else LEATHER)
    return hold


def scimitar(who, side, long=0.74, curve=0.15):
    """A curved sword for one hand. It is part of the arm."""
    hold = Hold(who, -10.0, side)
    hold.grip(0.085, 0.060, 0.0145, turns=5)
    hold.add(tube([((0, -0.085, 0), 0.015), ((0, -0.105, 0.004), 0.024), ((0, -0.135, 0.010), 0.008)], 6, smooth=False), IRON_EDGE)
    # A guard of thorns.
    for out, up, ahead in ((0.0, 0.105, 0.05), (0.0, -0.095, 0.045), (0.05, 0.03, 0.03), (-0.05, 0.03, 0.03)):
        hold.add(horn((0, 0.066, 0), (out, 0.066 + ahead, up), 0.015, steps=2, sides=4), IRON_EDGE)
    y, steps = 0.07, 9
    high, low = [], []
    for n in range(steps + 1):
        t = n / steps
        middle = curve * (t ** 2.1) - 0.075 * math.sin(t * math.pi * 0.9)
        half = along([(0, 0.020), (0.15, 0.022), (0.62, 0.031), (0.85, 0.022), (1, 0.001)], t)
        high.append((y + long * t, middle + half * 0.8))
        low.append((y + long * (t - 0.01), middle - half))
    # Teeth behind the guard.
    high[1:2] = [(y + long * 0.07, high[1][1] + 0.000), (y + long * 0.10, high[1][1] + 0.022), (y + long * 0.13, high[1][1] - 0.004)]
    outline = high[:-1] + [(y + long * 1.02, curve + 0.004)] + low[:-1][::-1]
    hold.blade(outline, 0.015, 0.011, lambda a, b: b < curve * max((a - y) / long, 0.0) ** 2.1 - 0.075 * math.sin(min(max((a - y) / long, 0.0), 1.0) * math.pi * 0.9), flat=IRON_LIT)


def dagger(who, side, long=0.34):
    """A short hooked knife, for one hand."""
    hold = Hold(who, 0.0, side)
    hold.grip(0.070, 0.055, 0.0135, turns=4)
    hold.ball((0, -0.085, 0), 0.019, IRON_EDGE, 6)
    hold.add(tube([((0, 0.062, -0.060), 0.005), ((0, 0.060, 0), 0.013), ((0, 0.062, 0.060), 0.005)], 5, AHEAD), IRON_EDGE)
    y, w = 0.068, 0.030
    outline = [(y, w * 0.8), (y + long * 0.45, w * 1.0), (y + long * 0.80, w * 1.7), (y + long, w * 3.0), (y + long * 0.78, w * 0.1), (y + long * 0.45, -w * 1.05), (y, -w * 0.9)]
    hold.blade(outline, 0.014, 0.010, lambda a, b: b < (a - y) * 0.22, flat=IRON)


def long_bow(who):
    """A bow of black wood in pieces, wound with cloth, in the left hand. The string has
    a point in the middle, which the archer pulls (raised_body.gdshader)."""
    h = Vector((-who.hand.x, who.hand.y, who.hand.z))
    who.part("carried", h)
    add = lambda shape, color, **more: who.add("carried", ([h + Vector(p) for p in shape[0]], *shape[1:]), color, **more)
    add(tube([((0, 0.0, -0.085), 0.020), ((0, 0.004, 0), 0.016), ((0, 0.0, 0.085), 0.020)], 7, AHEAD), LEATHER_LIT)
    line = [(0.0, 0.075, 0.022, 0.030), (0.050, 0.205, 0.022, 0.036), (0.062, 0.235, 0.020, 0.032), (0.010, 0.420, 0.018, 0.031), (-0.012, 0.455, 0.016, 0.026), (-0.070, 0.585, 0.014, 0.022)]
    for way in (-1, 1):
        for n, ((ya, za, xa, wa), (yb, zb, xb, wb)) in enumerate(zip(line, line[1:])):
            add(tube([((0, ya, za * way), xa * 0.92, wa * 0.92), ((0, mix_share(ya, yb, 0.5), mix_share(za, zb, 0.5) * way), (xa + xb) * 0.52, (wa + wb) * 0.52), ((0, yb, zb * way), xb * 0.94, wb * 0.94)], 6, AHEAD, smooth=False), IRON if n % 2 == 0 else IRON_LIT)
        # Bands of cloth, and a horn at the end.
        for ya, za, r in ((0.024, 0.130, 0.030), (0.036, 0.160, 0.031), (0.040, 0.315, 0.029), (0.030, 0.345, 0.028)):
            add(tube([((0, ya - 0.006, (za - 0.013) * way), r * 0.82, r * 1.12), ((0, ya, (za + 0.013) * way), r * 0.82, r * 1.12)], 7, AHEAD), CLOTH_LIT)
        add(horn((0, -0.060, 0.565 * way), (0, 0.045, 0.690 * way), 0.020, (0, -0.040, 0), 5, 4), BONE)
        add(horn((0, 0.066, 0.222 * way), (0, 0.165, 0.290 * way), 0.019, steps=2, sides=5), BONE)
        add(tube([((0, -0.072, 0.592 * way), 0.0055), ((0, -0.072, 0.0), 0.0055)], 4, AHEAD), FIRE_HOT, glow=1.0)


def book(who, side=-1, size=1.0):
    """An open book on the left hand. Its pages look ahead here, and up once the arm is
    held out. The writing burns."""
    hand = who.hand + Vector((0, 0.030, -0.045))
    wide, high = 0.175 * size, 0.27 * size
    add = lambda shape, color, **more: who.add_to("arm", ([hand + Vector(p) for p in shape[0]], *shape[1:]), color, (side,), **more)
    for way in (-1, 1):
        def leaf(up, grow):
            def place(u, v):
                x = u * (wide + grow)
                rise = 0.030 * math.sin(min(u * 1.25, 1.0) * math.pi * 0.62) + u * 0.030
                return (way * x, up + rise, (0.5 - v) * (high + grow * 2))
            return place
        add(sheet(leaf(0.000, 0.014), 4, 1, 0.012), LEATHER_LIT)
        add(sheet(leaf(0.030, 0.0), 5, 1, 0.026), lambda band, at: "A8B8A6" if band == 0 else "59665C")
        for n in range(7):
            z = (0.40 - n * 0.125) * high
            last = 0.84 if n % 3 else 0.62
            add(sheet(lambda u, v, z=z, last=last: Vector(leaf(0.0335, 0.0)(mix_share(0.16, last, u), 0.5)) + Vector((0, 0, z + (0.5 - v) * 0.011 * size)), 3, 1, 0.002), FIRE if n % 2 else FIRE_HOT, glow=0.75)
    for way, z in ((-1, 0.5), (1, 0.5), (-1, -0.5), (1, -0.5)):
        add(box((way * (wide + 0.004), 0.050, z * (high + 0.01)), (0.040, 0.014, 0.040), turned(y=45)), BRONZE)


def candle(who, side=1, tilt=-30.0, long=0.15):
    """A candle with a green flame, on a small plate."""
    hold = Hold(who, tilt, side)
    hold.add(tube([((0, -0.020, 0), 0.012), ((0, 0.050, 0), 0.012), ((0, 0.058, 0), 0.050), ((0, 0.066, 0), 0.056), ((0, 0.072, 0), 0.050)], 10), BRONZE)
    hold.add(tube([((0, 0.070, 0), 0.027), ((0, 0.070 + long * 0.8, 0), 0.023), ((0, 0.070 + long, 0.002), 0.019)], 8), "A9B8A4")
    for a, drop in ((0.5, 0.075), (2.4, 0.045), (4.3, 0.095)):
        out = Vector((math.cos(a) * 0.024, 0, math.sin(a) * 0.024))
        hold.add(tube([(out + AHEAD * (0.068 + long), 0.006), (out * 1.06 + AHEAD * (0.070 + long - drop * 0.7), 0.006), (out * 1.06 + AHEAD * (0.070 + long - drop), 0.009)], 5), "93A48F")
    y = 0.072 + long
    hold.add(tube([((0, y, 0), 0.010), ((0, y + 0.030, 0), 0.026), ((0.003, y + 0.070, 0.003), 0.019), ((0.0, y + 0.145, -0.004), 0.001)], 7), FIRE, glow=0.95)
    hold.add(tube([((0, y + 0.010, 0.0), 0.014), ((0, y + 0.034, 0.0), 0.030), ((0, y + 0.050, 0), 0.006)], 7), FIRE_HOT, glow=1.0)
    for out, long_ in ((0.030, 0.10), (-0.026, 0.075)):
        hold.add(horn((out * 0.4, y + 0.02, 0), (out, y + long_, out * 0.4), 0.012, steps=3, sides=4), FIRE_HOT, glow=0.9)
