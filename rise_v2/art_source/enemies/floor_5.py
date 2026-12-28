"""Floor 5, the Ember Realm: orcs who built their forts on the fire.
See build_enemies.py."""
import math
import random

from mathutils import Vector

import gear
from beast_kit import Beast
from biped_kit import Biped
from body_kit import blade, box, limb, loft, ring, spike, turned

SKIN, SKIN_DARK, SKIN_PALE = "5A4A44", "3A2F2C", "7A6358"
IRON, IRON_DARK, IRON_EDGE, HOT = "45444A", "28272C", "8E8A88", "FF8A2A"
LAVA, LAVA_PALE, BONE, LEATHER, WOOD, RED = "FF6A1C", "FFC257", "B9AA86", "38261E", "35241B", "8C2A22"


def _orc(name, **kw):
    measures = dict(skin=SKIN, hip=0.84, hip_w=0.19, chest_w=0.28, depth=0.18, belly=0.03, shoulder=1.44, hunch=0.16, reach=0.68, splay=0.10, arm=0.075, leg=0.095, stance=0.16, head=1.57, head_r=0.13)
    measures.update(kw)
    who = Biped(name, **measures)
    who.torso(lambda band, at: SKIN_PALE if at.y > who.depth * 0.8 and band < 3 else SKIN, lower=LEATHER, belt=IRON_DARK)
    who.arms(SKIN, SKIN, SKIN_DARK, bulk=1.1)
    who.legs(LEATHER, "241914", lower=SKIN)
    who.head.y += 0.06
    who.begin_head()
    who.face(eyes=LAVA_PALE, glow=0.9, jaw=1.45, brow=SKIN_DARK, nose=0.35)
    gear.tusks(who, BONE, size=0.95, apart=0.6, y=0.92)
    c, r = who.head, who.head_r
    who.body.add_pair("head", blade([(r * 0.9, c.y, c.z + 0.02), (r * 1.9, c.y - 0.08, c.z + 0.10), (r * 0.9, c.y - 0.04, c.z + 0.09)], (r * 1.15, c.y - 0.03, c.z + 0.07), 0.014), SKIN)
    return who


def ash_orc():
    """It paints itself with ash, and it laughs while it burns."""
    who = _orc("ash_orc")
    body, c = who.body, who.head
    # War paint, and a crest of red hair.
    body.add("head", box((0, c.y + 0.142, c.z + 0.055), (0.20, 0.03, 0.045)), "B5ACA0")
    body.add("chest", blade([(-0.20, 0.20, 1.34), (-0.12, 0.23, 1.37), (0.10, 0.25, 1.12), (0.02, 0.255, 1.08)], (-0.05, 0.275, 1.23), 0.01), "B5ACA0")
    for n in range(6):
        y = c.y + 0.08 - n * 0.055
        z = c.z + 0.12 - max(0, n - 2) * 0.05
        body.add("head", spike((0, y, z), (0, y - 0.08, z + 0.19 - n * 0.012), 0.032, 4), RED, flop=0.35)
    gear.pauldrons(who, IRON, 1.15, spikes=BONE, only="right")
    gear.strap(who, LEATHER)
    gear.rags(who, RED, long=0.40, seed=31)
    body.add("pelvis", box((0, 0.20, 0.92), (0.12, 0.05, 0.11)), BONE)
    gear.axe(who, IRON, WOOD, shaft=0.56, size=0.24, edge=IRON_EDGE)
    return body


def furnace_brute():
    """They built a furnace into its belly. It never stops working."""
    who = _orc("furnace_brute", hip=0.72, hip_w=0.25, chest_w=0.37, depth=0.26, belly=0.17, shoulder=1.36, hunch=0.18, reach=0.46, splay=0.13, arm=0.11, leg=0.125, stance=0.20, head=1.46, head_r=0.125)
    body = who.body
    front = who.front(1.00, 0.0)
    # The furnace door: a frame, a fire, and bars in front of it.
    body.add("chest", box(front + Vector((0, 0.015, 0)), (0.46, 0.14, 0.42)), IRON_DARK)
    body.add("chest", box(front + Vector((0, 0.055, 0)), (0.36, 0.10, 0.31)), LAVA, glow=1.0)
    for x in (-0.12, 0.0, 0.12):
        body.add("chest", box(front + Vector((x, 0.115, 0)), (0.035, 0.03, 0.36)), IRON)
    body.add("chest", box(front + Vector((0, 0.12, 0.0)), (0.42, 0.03, 0.035)), IRON)
    gear.pauldrons(who, IRON, 1.15, spikes=IRON_EDGE)
    # Chimneys on its back.
    for x, high, y in ((-0.17, 0.52, -0.16), (0.17, 0.64, -0.16), (0.0, 0.38, -0.24)):
        a, b = Vector((x, y, 1.18)), Vector((x * 1.25, y - 0.10, 1.40 + high))
        body.add("chest", limb([(a, 0.075), (b, 0.066)], 8), IRON_DARK)
        body.add("chest", loft([ring(b + Vector((0, 0, -0.05)), 0.088, 0.088), ring(b + Vector((0, 0, 0.03)), 0.092, 0.092)]), IRON)
        body.add("chest", loft([ring(b + Vector((0, 0, 0.0)), 0.06, 0.06, 6), ring(b + Vector((0, 0, 0.05)), 0.03, 0.03, 6)]), LAVA, glow=1.0)
    c, r = who.head, who.head_r
    body.add("head", loft([ring((0, c.y - 0.01, c.z + r * 0.30), r * 1.22, r * 1.24), ring((0, c.y - 0.02, c.z + r * 0.9), r * 1.0, r * 1.05), ring((0, c.y - 0.02, c.z + r * 1.25), r * 0.4, r * 0.4)]), IRON)
    body.add("head", box((0, c.y + r * 1.15, c.z - r * 0.45), (r * 1.6, 0.05, r * 0.6)), IRON)
    gear.rags(who, LEATHER, long=0.32, seed=33)
    gear.hammer(who, IRON, IRON_DARK, shaft=0.62, size=(0.30, 0.30, 0.44), bands=HOT)
    return body


def cinder_hound():
    """Its hide is slag. Where it cracks, the fire looks out."""
    who = Beast("cinder_hound", hide="211D1F", under="32262A", back=0.88, length=0.43, wide=0.18, deep=0.23, leg=0.062, claw="FF8A2A")
    who.trunk(waist=0.68, hump=0.07)
    who.legs()
    who.wolf_head(eye=LAVA_PALE, glow=1.0, muzzle=0.24, ear=0.12, mouth=LAVA, fang="F0D9A0")
    body = who.body
    rng = random.Random(5)
    # A mane and a tail of flame.
    for n in range(13):
        y = 0.56 - n * 0.055
        z = 1.08 + max(y, 0.0) * 0.10
        long = rng.uniform(0.20, 0.34) if y > 0.05 else rng.uniform(0.10, 0.18)
        x = rng.uniform(-0.06, 0.06)
        body.add("chest" if y > -0.04 else "pelvis", spike((x, y, z - 0.05), (x * 1.8, y - long * 0.9, z + long * 0.85), 0.05, 4), LAVA if n % 2 else LAVA_PALE, flop=lambda at, low=z: min(max((at.z - low) * 2.6, 0.0), 0.9), glow=0.9)
    body.add("pelvis", limb([((0, -0.52, 0.92), 0.05), ((0, -0.74, 0.94), 0.075), ((0, -1.02, 1.14), 0.006)], 5), LAVA, flop=lambda at: min(max((-0.52 - at.y) * 1.8, 0.0), 0.95), glow=0.9)
    # Cracks along the ribs and down the legs.
    for y in (0.32, 0.18, 0.04):
        body.add_pair("chest", limb([((0.13, y, 1.04), 0.012), ((0.205, y - 0.03, 0.90), 0.014), ((0.17, y - 0.01, 0.74), 0.006)], 4), LAVA, glow=0.9)
    body.add_pair("pelvis", limb([((0.12, -0.30, 1.02), 0.012), ((0.175, -0.36, 0.88), 0.012)], 4), LAVA, glow=0.9)
    return body


def slagbelly():
    """It drank from the lava. Do not stand near when it comes out again."""
    who = _orc("slagbelly", hip=0.62, hip_w=0.27, chest_w=0.31, depth=0.26, belly=0.24, shoulder=1.26, hunch=0.14, reach=0.52, splay=0.18, arm=0.085, leg=0.11, stance=0.21, head=1.40, head_r=0.12)
    body = who.body
    # The belly glows through the skin, with a net of cooled crust over it.
    front = who.front(0.92, 0.0)
    middle = Vector((0, 0.13, 0.92))
    across = turned(x=-90)
    body.add("chest", loft([ring(middle + Vector((0, 0.10, 0)), 0.36, 0.32, 9, across), ring(middle + Vector((0, 0.24, 0)), 0.30, 0.27, 9, across), ring(middle + Vector((0, 0.33, 0)), 0.16, 0.15, 9, across), ring(middle + Vector((0, 0.36, 0)), 0.04, 0.04, 9, across)]), lambda band, at: LAVA if band < 2 else LAVA_PALE, glow=0.85)
    for angle in range(0, 360, 45):
        way = turned(y=angle) @ Vector((0, 0, 1))
        a, b = middle + Vector((0, 0.13, 0)) + way * 0.34, middle + Vector((0, 0.35, 0)) + way * 0.10
        body.add("chest", limb([(a, 0.030), (a.lerp(b, 0.55) + Vector((0, 0.06, 0)), 0.024), (b, 0.012)], 4), SKIN_DARK)
    for x, y, z in ((-0.2, -0.16, 1.12), (0.12, -0.22, 0.98), (0.22, -0.14, 1.22)):
        body.add("chest", spike((x, y, z), (x * 1.3, y * 1.45, z + 0.06), 0.07, 6), LAVA, glow=0.8)
    c = who.head
    body.add("head", spike((0, c.y + 0.10, c.z - 0.11), (0, c.y + 0.16, c.z - 0.34), 0.04, 5), LAVA, glow=0.9)
    gear.rags(who, LEATHER, long=0.26, seed=35)
    return body


def ember_shaman():
    """It reads the fire. The fire says: throw me."""
    who = _orc("ember_shaman", chest_w=0.24, depth=0.16, arm=0.058, leg=0.08, hunch=0.24, head=1.54)
    body, c, r = who.body, who.head, who.head_r
    gear.robe(who, RED, trim="4A1714", wide=1.6, bottom=0.22, ragged=0.16)
    gear.cape(who, "2E2320", long=0.92, wide=1.15)
    # The skull of a ram over its face.
    y = c.y + r * 0.75
    body.add("head", loft([ring((0, y, c.z + 0.13), 0.10, 0.07, 7, turned(x=16)), ring((0, y + 0.05, c.z + 0.03), 0.115, 0.075, 7, turned(x=16)), ring((0, y + 0.12, c.z - 0.13), 0.055, 0.045, 7, turned(x=16))]), BONE)
    body.add_pair("head", box((0.065, y + 0.105, c.z + 0.035), (0.05, 0.05, 0.05)), LAVA_PALE, glow=1.0)
    for side in (-1, 1):
        path = [((0.09 * side, y - 0.03, c.z + 0.11), 0.045), ((0.24 * side, y - 0.10, c.z + 0.16), 0.042), ((0.32 * side, y - 0.03, c.z + 0.02), 0.035), ((0.27 * side, y + 0.06, c.z - 0.08), 0.022), ((0.21 * side, y + 0.09, c.z - 0.02), 0.006)]
        body.add("head", limb([(place, size) for place, size in path], 5), "7C6A4C")
    for n in range(6):
        x = -0.15 + n * 0.06
        body.add("chest", spike((x, who.front(1.34).y - abs(x) * 0.25, 1.34), (x, who.front(1.34).y + 0.03 - abs(x) * 0.25, 1.22), 0.02), BONE)
    top = gear.staff(who, WOOD, up=0.90, down=0.62)
    body.add("carried", loft([ring(top + Vector((0, 0, -0.06)), 0.05, 0.05, 7), ring(top + Vector((0, 0, 0.05)), 0.12, 0.12, 7), ring(top + Vector((0, 0, 0.08)), 0.10, 0.10, 7)]), IRON_DARK)
    for x, yy, high, color in ((0, 0, 0.42, LAVA), (0.05, 0.03, 0.28, LAVA_PALE), (-0.05, 0.02, 0.30, LAVA_PALE), (0.0, -0.05, 0.26, LAVA)):
        body.add("carried", spike(top + Vector((x, yy, 0.05)), top + Vector((x * 1.4, yy, 0.05 + high)), 0.07, 5), color, flop=lambda at, low=top.z: min(max((at.z - low) * 1.8, 0.0), 0.8), glow=1.0)
    return body


def orc_shieldwall():
    """A gate with legs. The gate has teeth."""
    who = _orc("orc_shieldwall", chest_w=0.31, arm=0.085, leg=0.10, hunch=0.20)
    body, c, r = who.body, who.head, who.head_r
    body.add("head", loft([ring((0, c.y - 0.01, c.z + r * 0.25), r * 1.2, r * 1.22), ring((0, c.y - 0.02, c.z + r * 0.9), r * 1.0, r * 1.05), ring((0, c.y - 0.02, c.z + r * 1.2), r * 0.4, r * 0.4)]), IRON)
    gear.horns(who, BONE, out=2.0, up=1.0, r=0.26, start=0.5)
    gear.pauldrons(who, IRON, 1.2, spikes=BONE)
    gear.breastplate(who, IRON_DARK)
    gear.rags(who, RED, long=0.38, seed=37)
    gear.club(who, WOOD, long=0.60, r=0.07, studs=IRON_EDGE)
    y, z = 0.54, 0.82
    body.part("shield", (0, y, z))
    for x, high in ((-0.36, 1.26), (-0.12, 1.42), (0.12, 1.42), (0.36, 1.26)):
        body.add("shield", box((x, y - abs(x) * 0.16, 0.10 + high * 0.5), (0.225, 0.07, high)), IRON_DARK if abs(x) > 0.2 else IRON)
        body.add("shield", spike((x, y - abs(x) * 0.16, 0.08 + high), (x, y - abs(x) * 0.16, 0.30 + high), 0.075), IRON)
    for height in (0.46, 1.14):
        body.add("shield", box((0, y + 0.05, height), (0.92, 0.05, 0.09)), RED)
        for x in (-0.34, -0.11, 0.11, 0.34):
            body.add("shield", spike((x, y + 0.05, height), (x, y + 0.26, height + 0.02), 0.045), IRON_EDGE)
    # A face of hot iron in the middle.
    body.add_pair("shield", box((0.12, y + 0.05, 0.90), (0.13, 0.05, 0.06), turned(y=22)), LAVA, glow=1.0)
    for n in range(5):
        body.add("shield", spike((-0.16 + n * 0.08, y + 0.05, 0.74), (-0.16 + n * 0.08, y + 0.06, 0.64), 0.034, 3), LAVA, glow=1.0)
    return body


BODIES = [ash_orc, furnace_brute, cinder_hound, slagbelly, ember_shaman, orc_shieldwall]
