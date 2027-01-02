"""The base dead of the player: a warrior, an archer and a rogue. Little more than bones,
so that they are quick to read in a crowd. The four with a name are in named.py.

The dead of the crypt (art_source/enemies/floor_4.py) are brown and rusted. These are
ash and black with green fire, so nobody takes one for an enemy.
"""
from mathutils import Vector

import dead_arms as arms
import dead_gear as gear
from dead_body import Dead
from dead_paint import BRONZE, CLOTH, CLOTH_GREEN, CLOTH_LIT, FIRE, IRON, IRON_EDGE, IRON_LIT, LEATHER, LEATHER_LIT
from dead_shapes import horn


def raised_warrior():
    """Bare bones, one shoulder of iron, and a long slab of a sword."""
    who = Dead("raised_warrior", chest_w=0.190, shoulder=0.248, hunch=0.085, thick=1.34, skull=1.05, hip=0.915, head=1.650, head_ahead=0.030, plain=True)
    who.spine(), who.ribs(), who.collar(), who.hips()
    who.arms(), who.fists(), who.legs(), who.feet()
    who.embers()
    who.skull(tears=True, cracks=[((3.6, -8.6, 18.0), (2.6, -8.9, 20.4), (3.6, -6.4, 22.6), (2.2, -4.0, 24.0))])
    # One shoulder, held by a strap over the ribs.
    gear.pauldron(who, (-1,), 1.42, 3, out=0.008)
    who.add_to("arm", horn(who.shoulder + Vector((0.050, 0, 0.100)), who.shoulder + Vector((0.140, -0.02, 0.225)), 0.026, (0.022, 0, -0.012)), IRON_EDGE, (-1,))
    gear.sash(who, LEATHER_LIT, side=1, wide=0.034)
    # The lower left arm is wound with leather.
    e, h = who.elbow, who.hand
    gear.wraps(who, "arm", e.lerp(h, 0.24), e.lerp(h, 0.72), 0.040, 5, LEATHER, LEATHER_LIT, (-1,), ends=(1.15, 0.95))
    gear.wraps(who, "arm", e.lerp(h, 0.48), e.lerp(h, 0.72), 0.034, 3, CLOTH, CLOTH_LIT, (1,), 9)
    gear.belt(who, LEATHER, BRONZE)
    gear.belt(who, CLOTH_LIT, BRONZE, 0.01, up=0.000, wide=1.20, deep=0.126, high=0.034)
    gear.strip(who, 0.0, 0.125, 0.19, 0.36, CLOTH, 4, hem=0.13, cols=5, narrow=0.9)
    gear.strip(who, 0.0, -0.120, 0.21, 0.34, CLOTH, 8, hem=0.14, cols=5, turn=180)
    gear.pouch(who, -0.148, 0.055, -62)
    arms.cleaver(who)
    return who


def raised_archer():
    """A hood over a frowning skull, a torn collar and tall boots."""
    who = Dead("raised_archer", chest_w=0.165, depth=0.105, shoulder=0.212, hunch=0.06, skull=1.02, thick=1.15, head=1.645, plain=True)
    who.spine(), who.ribs(), who.collar(False), who.hips()
    who.arms(), who.legs()
    who.fists()
    who.skull()
    who.embers((), (-1, 1), 0.9)
    gear.hood(who, CLOTH_GREEN, CLOTH_LIT, 3, point=0.60, open_at=56, tip=0.12)
    gear.mantle(who, CLOTH, 5, fall=0.15, cols=22, hem=0.17, holes=((4, 4), (11, 4), (16, 3), (19, 4)), lit=CLOTH_LIT)
    gear.sleeve(who, CLOTH, low=0.58, wide=1.02, hem=0.09)
    gear.scarf(who, CLOTH_GREEN, CLOTH, 0.94, 4)
    gear.bracer(who, LEATHER, LEATHER_LIT, size=0.95)
    gear.skirt(who, CLOTH, 0.17, 12, wide=1.25, cols=18, rows=3, hem=0.10, deep=0.035, loose=0.35)
    gear.trousers(who, CLOTH, low=0.53, wide=0.84, seed=3, gather=False, hem=0.07)
    gear.boots(who, LEATHER, LEATHER_LIT, high=0.29)
    gear.belt(who, LEATHER, IRON_EDGE, 1.25, wide=1.30, deep=0.140, high=0.058)
    gear.strip(who, 0.03, 0.150, 0.045, 0.25, LEATHER, 2, hem=0.02, cols=2, loose=0.5, glow=0.0)
    gear.pouch(who, 0.155, 0.060, 62, (0.105, 0.055, 0.125))
    gear.pouch(who, -0.158, 0.045, -66, (0.090, 0.050, 0.115))
    arms.long_bow(who)
    return who


def raised_rogue():
    """A black hood, and under it a skull that is only fire. Two hooked knives."""
    who = Dead("raised_rogue", chest_w=0.160, depth=0.105, shoulder=0.208, hunch=0.16, head=1.600, top=1.390, elbow=1.07, reach=0.745, skull=1.0, stance=0.125, thick=1.1, plain=True)
    who.spine(), who.ribs(5, fire=False), who.hips()
    who.arms(upper=False), who.fists(), who.legs(upper=False), who.feet()
    who.skull(tint=FIRE, dark=FIRE, eyes=False, glow=0.9)
    gear.hood(who, CLOTH, CLOTH_LIT, 6, deep=1.25, point=0.5, open_at=50, size=1.06, tip=0.05)
    gear.scarf(who, CLOTH_LIT, CLOTH, 1.0, 9, tail=0.42)
    gear.mantle(who, CLOTH, 8, fall=0.12, cols=20, rows=5, hem=0.18, lit=CLOTH_LIT, out=0.02)
    gear.sleeve(who, CLOTH_LIT, low=0.80)
    gear.bracer(who, IRON, IRON_LIT, size=0.92, fin=1.0)
    gear.skirt(who, CLOTH, 0.30, 5, wide=1.45, cols=18, rows=4, hem=0.16)
    gear.trousers(who, CLOTH_LIT, low=0.30, wide=0.86)
    gear.wraps(who, "leg", who.knee.lerp(who.ankle, 0.50), who.ankle + Vector((0, 0, 0.01)), 0.040, 4, LEATHER, LEATHER_LIT)
    gear.belt(who, LEATHER, BRONZE)
    gear.sash(who, LEATHER_LIT, side=-1)
    for side in (-1, 1):
        arms.dagger(who, side)
    return who


BODIES = [raised_warrior, raised_archer, raised_rogue]
