"""Floor 4, the Eternal Crypt: the dead, and those who wake them. The hero is a
skeleton too. These are brown and rusted and their eyes burn. His are empty.
See build_enemies.py."""
import math
import random

from mathutils import Vector

import gear
from biped_kit import Biped
from body_kit import MEAT, START, blade, box, limb, loft, ring, spike, turned

BONE, BONE_DARK, SOCKET = "8D7B5C", "5C4E3A", "120E0C"
RUST, RUST_EDGE, IRON, IRON_EDGE = "5E3E2E", "8A6148", "3C4046", "7D878D"
SHROUD, SHROUD_DARK, WOOD, LEATHER = "4A4A42", "2C2D2A", "3A2A1F", "33251D"
WAX, FLAME, SOUL, GOLD = "D8C99E", "FFB45A", "9CF07A", "9C7A3A"


def _bones(name, **kw):
    """Ribs, a spine, and arms and legs of bare bone."""
    measures = dict(skin=BONE, hip=0.86, hip_w=0.14, chest_w=0.18, depth=0.12, shoulder=1.44, hunch=0.10, reach=0.72, arm=0.030, leg=0.042, stance=0.11, head=1.62, head_r=0.125, meat=BONE_DARK)
    measures.update(kw)
    who = Biped(name, **measures)
    body, hip, top = who.body, who.hip, who.top
    body.part("pelvis", (0, 0, hip))
    body.seam("seam_waist", (0, 0, hip + 0.10))
    body.add("pelvis", loft([ring((0, 0, hip - 0.09), 0.05, 0.05), ring((0, 0, hip), who.hip_w, 0.085), ring((0, -0.01, hip + 0.08), who.hip_w * 1.05, 0.09), ring((0, -0.01, hip + 0.10), 0.05, 0.05)]), BONE)
    body.part("chest", (0, who.lean(hip + 0.35), hip + 0.35))
    body.seam("seam_neck", who.neck)
    body.add("chest", limb([((0, -0.02, hip + 0.06), 0.035), ((0, who.lean(hip + 0.25) - 0.04, hip + 0.25), 0.038), ((0, who.lean(top) - 0.05, top), 0.04)], 5), BONE_DARK)
    for n in range(4):
        z = top - 0.05 - n * 0.085
        w, y = who.chest_w * (1.0 - n * n * 0.022), who.lean(z)
        body.add("chest", loft([ring((0, y, z - 0.024), w * 0.95, who.depth * 0.98, 8, turned(x=-10)), ring((0, y, z + 0.024), w, who.depth, 8, turned(x=-10))]), BONE if n % 2 == 0 else BONE_DARK)
    body.add("chest", box((0, who.lean(top - 0.15) + who.depth * 0.98, top - 0.16), (0.05, 0.03, 0.27), turned(x=-10)), BONE)
    body.add("chest", limb([((-who.shoulder.x, who.shoulder.y, who.shoulder.z + 0.02), 0.026), ((0, who.lean(top) + 0.05, top + 0.01), 0.022), ((who.shoulder.x, who.shoulder.y, who.shoulder.z + 0.02), 0.026)], 5), BONE)
    who.arms(BONE, BONE_DARK, BONE, claws=BONE_DARK)
    who.legs(BONE, BONE_DARK, lower=BONE)
    who.begin_head(BONE_DARK)
    return who


def bonewalker():
    """A soldier of the crypt. Rust holds it together."""
    who = _bones("bonewalker")
    who.skull(BONE, eyes=SOUL)
    body, c, r = who.body, who.head, who.head_r
    body.add("head", loft([ring((0, c.y - 0.01, c.z + r * 0.3), r * 1.14, r * 1.2), ring((0, c.y - 0.02, c.z + r * 0.9), r * 0.9, r * 0.98), ring((0, c.y - 0.03, c.z + r * 1.3), r * 0.2, r * 0.2)]), RUST)
    body.add("head", box((0, c.y + r * 1.12, c.z + r * 0.2), (r * 0.22, r * 0.12, r * 0.75)), RUST)
    gear.pauldrons(who, RUST, 1.5, layers=2, only="left")
    gear.rags(who, SHROUD, long=0.36, seed=4)
    gear.sword(who, RUST, WOOD, long=0.62, edge=RUST_EDGE)
    # What is left of a round shield on its left arm.
    h = who.hand
    body.add("arm_left", blade([(-h.x - 0.07, h.y + math.cos(a) * 0.23, h.z + 0.14 + math.sin(a) * 0.23) for a in (0.2, 1.0, 1.8, 2.7, 3.5, 4.3, 5.0)], (-h.x - 0.10, h.y, h.z + 0.14), 0.03), WOOD)
    body.add("arm_left", box((-h.x - 0.12, h.y, h.z + 0.14), (0.06, 0.10, 0.10)), RUST_EDGE)
    return body


def grave_knight():
    """Buried in its armor, with its own gravestone for a sword."""
    who = Biped("grave_knight", skin=BONE, hip=0.86, hip_w=0.21, chest_w=0.30, depth=0.20, shoulder=1.48, hunch=0.10, reach=0.68, splay=0.10, arm=0.08, leg=0.10, stance=0.16, head=1.70, head_r=0.125)
    black, trim = "24262B", "5B5648"
    who.torso(black, lower="1A1B1F", belt=trim)
    who.arms(black, black, IRON, bulk=1.15)
    who.legs(black, "1A1B1F", bulk=1.1)
    who.begin_head()
    gear.great_helm(who, black, eyes=SOUL, cross=trim)
    gear.horns(who, "3A352C", out=1.9, up=1.5, r=0.24)
    gear.breastplate(who, black, trim)
    gear.pauldrons(who, black, 1.35, spikes=trim)
    gear.cape(who, "2E2A33", long=1.12, wide=1.05)
    gear.rags(who, "2E2A33", long=0.46, seed=15)
    body, h = who.body, who.hand
    # The gravestone, on a grip of iron.
    gear.begin_carried(who, 0.6)
    body.add("carried", limb([((h.x, h.y - 0.22, h.z), 0.026), ((h.x, h.y + 0.20, h.z), 0.026)], 6), IRON)
    y = h.y + 0.20
    outline = [(h.x, y, h.z - 0.17), (h.x, y, h.z + 0.17), (h.x, y + 0.72, h.z + 0.19), (h.x, y + 0.90, h.z + 0.12), (h.x, y + 0.97, h.z), (h.x, y + 0.90, h.z - 0.12), (h.x, y + 0.72, h.z - 0.19)]
    body.add("carried", blade(outline, (h.x, y + 0.45, h.z), 0.055), "77766C")
    for n, long in enumerate((0.20, 0.15, 0.18)):
        for side in (-1, 1):
            body.add("carried", box((h.x + 0.05 * side, y + 0.62 - n * 0.09, h.z), (0.012, 0.03, long)), SOUL, glow=0.5)
    return body


def grave_ghoul():
    """It was a man and it was hungry. It runs on its hands."""
    flesh, dark = "6E7362", "444A3E"
    who = Biped("grave_ghoul", skin=flesh, hip=0.72, hip_w=0.13, chest_w=0.19, depth=0.14, shoulder=1.02, hunch=0.52, reach=0.18, splay=0.10, arm=0.042, leg=0.060, stance=0.15, head=1.10, head_r=0.125)
    who.torso(lambda band, at: dark if at.y < who.lean(at.z) - 0.03 else flesh, lower=SHROUD_DARK)
    who.arms(flesh, dark, dark, claws="C2B795")
    who.legs(SHROUD_DARK, dark, lower=flesh)
    who.head.y += 0.10
    who.begin_head()
    who.face(eyes="F4F0C0", glow=0.9, jaw=0.9, brow=dark)
    body, c, r = who.body, who.head, who.head_r
    # A mouth that opens much too far.
    body.add("head", loft([ring((0, c.y + r * 0.6, c.z - r * 1.5), r * 0.5, r * 0.42), ring((0, c.y + r * 0.75, c.z - r * 0.5), r * 0.66, r * 0.5)]), "2A0B0D")
    for x in (-0.06, -0.02, 0.02, 0.06):
        body.add("head", spike((x, c.y + r * 1.2, c.z - r * 0.48), (x, c.y + r * 1.22, c.z - r * 0.95), 0.014, 3), "C2B795")
        body.add("head", spike((x * 0.8, c.y + r * 1.0, c.z - r * 1.5), (x * 0.8, c.y + r * 1.05, c.z - r * 1.1), 0.014, 3), "C2B795")
    body.add_pair("head", blade([(r * 0.8, c.y, c.z + 0.02), (r * 1.7, c.y - 0.10, c.z + 0.13), (r * 0.8, c.y - 0.03, c.z + 0.09)], (r * 1.05, c.y - 0.03, c.z + 0.075), 0.012), flesh)
    for n in range(6):
        z = 0.80 + n * 0.055
        y = who.lean(z) - who.depth * 0.85
        body.add("chest", spike((0, y + 0.03, z), (0, y - 0.07, z + 0.07), 0.032), BONE)
    gear.rags(who, SHROUD_DARK, long=0.30, seed=21)
    return body


def candlehead():
    """A mourner who carried the light so long that it grew through him."""
    who = Biped("candlehead", skin=WAX, hip=0.84, hip_w=0.19, chest_w=0.24, depth=0.18, belly=0.06, shoulder=1.36, hunch=0.12, reach=0.72, arm=0.055, leg=0.08, head=1.54, head_r=0.14, meat=WAX)
    robe = "4B2F2A"
    who.torso(robe, belt=GOLD)
    who.arms(robe, robe, WAX, bulk=1.25)
    who.legs(robe, "2B1C19")
    gear.robe(who, robe, trim="35211E", wide=1.75, bottom=0.10)
    who.begin_head()
    body, c, r = who.body, who.head, who.head_r
    # A head of melted wax, with two holes and a long mouth.
    body.add("head", loft([ring((0, c.y, c.z - 0.17), 0.17, 0.16, 9), ring((0, c.y, c.z - 0.05), 0.15, 0.15, 9), ring((0, c.y, c.z + 0.10), 0.14, 0.14, 9), ring((0, c.y, c.z + 0.15), 0.10, 0.10, 9)]), WAX)
    body.add_pair("head", box((0.055, c.y + 0.14, c.z + 0.02), (0.05, 0.05, 0.06)), FLAME, glow=0.9)
    body.add("head", box((0, c.y + 0.15, c.z - 0.09), (0.045, 0.04, 0.10)), SOCKET)
    rng = random.Random(2)
    for n in range(7):
        angle = math.tau * n / 7
        far = 0.10 if n else 0.0
        gear.candle(body, "head", (math.cos(angle) * far, c.y + math.sin(angle) * far, c.z + 0.08), rng.uniform(0.12, 0.30), 0.036, WAX, FLAME)
    for angle in (0.5, 1.6, 2.7, 4.0, 5.3):
        body.add("head", spike((math.cos(angle) * 0.15, c.y + math.sin(angle) * 0.14, c.z - 0.12), (math.cos(angle) * 0.17, c.y + math.sin(angle) * 0.16, c.z - 0.30), 0.035, 5), WAX)
    s = who.shoulder
    for side in (-1, 1):
        gear.candle(body, "chest", ((s.x - 0.03) * side, s.y, s.z + 0.05), 0.13, 0.045, WAX, FLAME)
        body.add("chest", loft([ring(((s.x - 0.03) * side, s.y, s.z + 0.01), 0.10, 0.10, 7), ring(((s.x - 0.03) * side, s.y, s.z + 0.09), 0.055, 0.055, 7)]), WAX)
    gear.begin_carried(who, 0.1)
    h = who.hand
    body.add("carried", limb([(h, 0.02), (h + Vector((0, 0.30, 0.0)), 0.018)], 5), GOLD)
    gear.candle(body, "carried", h + Vector((0, 0.30, 0.0)), 0.16, 0.04, WAX, FLAME)
    return body


def bone_caller():
    """The priest of the crypt. While it stands, the dead do not stay down."""
    who = Biped("bone_caller", skin=BONE, hip=0.92, hip_w=0.16, chest_w=0.21, depth=0.15, shoulder=1.46, hunch=0.18, reach=0.86, splay=0.10, arm=0.045, leg=0.06, head=1.62, head_r=0.12)
    robe, inner = "2B3530", "1A201D"
    who.torso(robe, belt=BONE_DARK)
    who.arms(robe, robe, BONE, bulk=1.5, claws=BONE)
    who.legs(inner, inner)
    gear.robe(who, robe, trim=inner, wide=2.1, bottom=0.04, ragged=0.14)
    who.begin_head()
    gear.hood(who, robe, eyes=SOUL, point=0.3)
    body, c, r = who.body, who.head, who.head_r
    # The skull of a stag, worn as a mask.
    y = c.y + r * 1.15
    body.add("head", loft([ring((0, y + 0.02, c.z + 0.12), 0.085, 0.05, 7, turned(x=20)), ring((0, y + 0.05, c.z + 0.02), 0.095, 0.055, 7, turned(x=20)), ring((0, y + 0.10, c.z - 0.12), 0.05, 0.04, 7, turned(x=20)), ring((0, y + 0.13, c.z - 0.24), 0.032, 0.025, 7, turned(x=20))]), "B3A27E")
    body.add_pair("head", box((0.055, y + 0.085, c.z + 0.02), (0.05, 0.05, 0.055)), SOUL, glow=1.0)
    for side in (-1, 1):
        a, b, d = Vector((0.07 * side, y - 0.02, c.z + 0.14)), Vector((0.24 * side, y - 0.10, c.z + 0.34)), Vector((0.27 * side, y - 0.02, c.z + 0.60))
        body.add("head", limb([(a, 0.024), (b, 0.020), (d, 0.004)], 5), "8D7B5C")
        body.add("head", limb([(b, 0.017), (b + Vector((0.13 * side, 0.03, 0.12)), 0.004)], 4), "8D7B5C")
        body.add("head", limb([(a.lerp(b, 0.5), 0.016), (a.lerp(b, 0.5) + Vector((0.0, 0.05, 0.17)), 0.004)], 4), "8D7B5C")
    gear.cape(who, inner, long=1.25, wide=1.15)
    for n, x in enumerate((-0.12, -0.04, 0.04, 0.12)):
        body.add("pelvis", limb([((x, 0.17, 0.98), 0.012), ((x, 0.20, 0.80 - (n % 2) * 0.06), 0.016)], 4), BONE, flop=0.4)
    top = gear.staff(who, WOOD, up=0.86, down=0.78)
    # A lantern of ribs with a caught soul in it.
    lamp = top + Vector((0, 0.16, -0.12))
    body.add("carried", limb([(top, 0.018), (top + Vector((0, 0.10, 0.08)), 0.014), (lamp + Vector((0, 0, 0.13)), 0.008)], 5), WOOD)
    body.add("carried", loft([ring(lamp + Vector((0, 0, -0.10)), 0.03, 0.03, 6), ring(lamp, 0.075, 0.075, 6), ring(lamp + Vector((0, 0, 0.10)), 0.03, 0.03, 6)]), SOUL, glow=1.0)
    for n in range(4):
        way = Vector((math.cos(n * math.pi / 2), math.sin(n * math.pi / 2), 0))
        body.add("carried", limb([(lamp + Vector((0, 0, -0.13)), 0.010), (lamp + way * 0.105, 0.012), (lamp + Vector((0, 0, 0.13)), 0.010)], 4), BONE)
    return body


def coffin_guard():
    """It rose, and it brought its coffin along."""
    who = _bones("coffin_guard", chest_w=0.20, hunch=0.14)
    who.skull(BONE, eyes=SOUL)
    body, c, r = who.body, who.head, who.head_r
    body.add("head", loft([ring((0, c.y - 0.02, c.z + r * 0.5), r * 1.1, r * 1.12), ring((0, c.y - 0.03, c.z + r * 0.95), r * 1.0, r * 1.02), ring((0, c.y - 0.03, c.z + r * 1.25), r * 0.7, r * 0.72)]), SHROUD_DARK)
    gear.rags(who, SHROUD, long=0.50, seed=14)
    gear.cape(who, SHROUD, long=0.70, wide=1.2)
    gear.club(who, BONE, long=0.52, r=0.05, studs=RUST_EDGE)
    y, z = 0.44, 0.86
    body.part("shield", (0, y, z))
    outline = [(-0.20, y, 0.06), (0.20, y, 0.06), (0.36, y, 1.12), (0.21, y, 1.62), (-0.21, y, 1.62), (-0.36, y, 1.12)]
    body.add("shield", blade(outline, (0, y, 0.90), 0.055), WOOD)
    inner = [((x * 0.80), y + 0.045, 0.90 + (h - 0.90) * 0.86) for x, _, h in outline]
    body.add("shield", blade(inner, (0, y + 0.045, 0.90), 0.045), "4B3626")
    body.add("shield", box((0, y + 0.10, 1.06), (0.055, 0.03, 0.62)), GOLD, glow=0.1)
    body.add("shield", box((0, y + 0.10, 1.18), (0.30, 0.03, 0.055)), GOLD, glow=0.1)
    for x, h in ((-0.22, 1.50), (0.22, 1.50), (-0.30, 1.12), (0.30, 1.12), (-0.17, 0.16), (0.17, 0.16)):
        body.add("shield", box((x, y + 0.06, h), (0.05, 0.05, 0.05)), RUST_EDGE)
    # Its own candles are still on the lid.
    gear.candle(body, "shield", (-0.12, y + 0.04, 1.60), 0.09, 0.028, WAX, SOUL)
    gear.candle(body, "shield", (0.07, y + 0.03, 1.60), 0.05, 0.028, WAX, SOUL)
    return body


BODIES = [bonewalker, grave_knight, grave_ghoul, candlehead, bone_caller, coffin_guard]
