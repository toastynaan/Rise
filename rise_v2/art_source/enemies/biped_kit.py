"""An enemy on two legs, from a few measures, and the gear it can wear.

    who = Biped("oathless_footman", skin=..., chest_w=0.25, hunch=0.08)
    who.torso(CLOTH); who.arms(SLEEVE, SKIN); who.legs(TROUSERS, BOOT)
    gear.kettle_helm(who, STEEL)
    who.body.save(keep_blend=False)

Everything is in meters for a body 1.82 m tall that faces +Y. Its right is +X.
`who.hand`, `who.head`, `who.neck` and `who.shoulder` are places to put things.
"""
from mathutils import Vector

from body_kit import END, MEAT, START, Body, box, limb, loft, ring, spike, turned


class Biped:
    def __init__(self, name, skin="54483A", hip=0.86, hip_w=0.17, chest_w=0.24, depth=0.155, belly=0.0,
                 shoulder=1.45, hunch=0.05, reach=0.74, splay=0.06, arm=0.055, leg=0.08, stance=0.13,
                 head=1.66, head_r=0.125, meat=MEAT):
        self.body = Body(name)
        self.skin, self.meat = skin, meat
        self.hip, self.hip_w, self.chest_w, self.depth, self.belly = hip, hip_w, chest_w, depth, belly
        self.top, self.hunch, self.arm_r, self.leg_r, self.stance = shoulder, hunch, arm, leg, stance
        self.head_r = head_r
        self.neck = Vector((0, hunch * 1.05, shoulder + 0.03))
        self.head = Vector((0, hunch * 1.35 + 0.015, head))
        self.shoulder = Vector((chest_w + arm * 0.5, hunch * 0.9, shoulder - 0.05))
        self.hand = Vector((chest_w + arm * 0.5 + splay, hunch * 0.9 + 0.06, reach))
        self.elbow = Vector((chest_w + arm * 0.5 + splay * 0.8, hunch * 0.9 - 0.03, (shoulder + reach) * 0.5 - 0.02))
        self.knee = Vector((stance + 0.015, 0.04, hip * 0.5))

    def lean(self, z):
        """How far forward the back is at a height."""
        share = max((z - self.hip) / (self.top - self.hip), 0.0)
        return self.hunch * share ** 1.4

    def front(self, z, out=0.012):
        """A place on the middle of the chest or the belly."""
        share = max(min((z - self.hip) / (self.top - self.hip), 1.0), 0.0)
        return Vector((0, self.lean(z) + self.depth * 0.93 + self.belly * max(1.0 - abs(share - 0.3) * 2.2, 0.0) + out, z))

    # ---------------------------------------------------------------- Body

    def torso(self, cloth, lower=None, belt=None, sides=8):
        """The pelvis and the chest. `lower` is the colour of the hips."""
        body, hip, w, d = self.body, self.hip, self.chest_w, self.depth
        body.part("pelvis", (0, 0, hip))
        body.seam("seam_waist", (0, 0, hip + 0.10))
        low = [ring((0, 0, hip - 0.13), self.hip_w * 0.62, d * 0.62, sides), ring((0, 0, hip - 0.03), self.hip_w, d * 0.92, sides), ring((0, 0, hip + 0.11), self.hip_w * 0.88, d * 0.86, sides)]
        under = lower or cloth
        body.add("pelvis", loft(low), lambda band, at: self.meat if band == END else (under(band, at) if callable(under) else under))
        if belt:
            y = self.belly * 0.4
            body.add("pelvis", loft([ring((0, y, hip + 0.045), self.hip_w * 1.08, d * 1.02 + y, sides), ring((0, y, hip + 0.105), self.hip_w * 1.05, d * 1.0 + y, sides)]), belt)
        height = self.top - hip
        body.part("chest", (0, self.lean(hip + height * 0.55), hip + height * 0.55))
        body.seam("seam_neck", self.neck)
        rings = []
        for share, wide, deep in ((0.10, 0.70, 0.80), (0.32, 0.78, 0.92), (0.62, 0.98, 1.06), (0.86, 1.06, 0.98), (1.0, 0.66, 0.66), (1.06, 0.34, 0.42)):
            z = hip + height * share
            fat = self.belly * max(1.0 - abs(share - 0.3) * 2.2, 0.0)
            rings.append(ring((0, self.lean(z) + fat * 0.45, z), w * wide + fat * 0.75, d * deep + fat * 0.6, sides))
        body.add("chest", loft(rings), lambda band, at: self.meat if band in (START, END) else (cloth(band, at) if callable(cloth) else cloth))

    def arms(self, upper, lower=None, hand=None, bulk=1.0, claws=None):
        for side, name in ((-1, "left"), (1, "right")):
            self.arm(side, name, upper, lower or upper, hand or self.skin, bulk, claws)

    def arm(self, side, name, upper, lower, hand, bulk=1.0, claws=None):
        body, r, s, e, h = self.body, self.arm_r, self.shoulder, self.elbow, self.hand
        part = "arm_" + name
        body.part(part, (e.x * side, e.y, e.z))
        body.seam("seam_shoulder_" + name, (s.x * side, s.y, s.z))
        path = [((s.x * 0.55, s.y, s.z), r * 1.1), ((s.x, s.y, s.z), r * 1.45), ((e.x, e.y, e.z + 0.05), r * 0.92),
                ((e.x, e.y, e.z - 0.03), r * 1.0 * bulk), ((h.x, h.y - 0.02, h.z + 0.12), r * 1.05 * bulk), ((h.x, h.y, h.z + 0.04), r * 0.8 * bulk)]
        body.add(part, limb(path), lambda band, at: self.meat if band == START else (upper if band < 2 else lower), mirror=side < 0)
        size = r * 1.55 * bulk
        body.add(part, box((h.x, h.y + 0.01, h.z), (size, size * 1.35, size * 1.35), turned(x=12)), hand, mirror=side < 0)
        if claws:
            for y in (-0.5, 0.1, 0.7):
                foot = Vector((h.x, h.y + 0.01 + y * size, h.z - size * 0.5))
                body.add(part, spike(foot, foot + Vector((0, size * 0.5, -size * 1.7)), size * 0.26), claws, mirror=side < 0)

    def legs(self, upper, boot, lower=None, bulk=1.0):
        body, hip, r, k = self.body, self.hip, self.leg_r, self.knee
        for side, name in ((-1, "left"), (1, "right")):
            part = "leg_" + name
            body.part(part, (k.x * side, k.y, k.z))
            body.seam("seam_hip_" + name, (self.stance * 0.8 * side, 0, hip - 0.05))
            path = [((self.stance * 0.65, 0, hip - 0.04), r * 0.9), ((self.stance * 0.95, 0.01, hip - 0.16), r * 1.2), ((k.x, k.y, k.z + 0.04), r * 0.85),
                    ((k.x, k.y, k.z - 0.04), r * 0.92 * bulk), ((k.x, 0.0, 0.17), r * 0.78 * bulk), ((k.x, -0.01, 0.05), r * 0.85 * bulk)]
            body.add(part, limb(path), lambda band, at: self.meat if band == START else (upper if band < 2 else (lower or boot)), mirror=side < 0)
            wide = r * 0.95 * bulk
            foot = [ring((k.x, -0.08, 0.05), wide * 0.8, 0.045, 6, turned(x=-90)), ring((k.x, 0.03, 0.06), wide, 0.058, 6, turned(x=-90)), ring((k.x + 0.012, 0.19, 0.035), wide * 0.85, 0.034, 6, turned(x=-90))]
            body.add(part, loft(foot), boot, mirror=side < 0)

    # ---------------------------------------------------------------- Head

    def begin_head(self, neck=None):
        """Starts the head and joins it to the chest."""
        self.body.part("head", self.head)
        low, high, r = self.neck, self.head, self.head_r
        self.body.add("head", loft([ring((0, low.y, low.z - 0.05), r * 0.55, r * 0.55, 6), ring((0, high.y - 0.02, high.z - r * 0.4), r * 0.62, r * 0.62, 6)]),
                      lambda band, at: self.meat if band == START else (neck or self.skin))

    def face(self, eyes=None, glow=0.0, jaw=1.0, skin=None, brow=None, nose=0.0):
        """A plain head with brows and eyes. Call begin_head() first."""
        c, r, skin = self.head, self.head_r, skin or self.skin
        rings = [ring((0, c.y + r * 0.25, c.z - r * 1.05), r * 0.5 * jaw, r * 0.5), ring((0, c.y + r * 0.12, c.z - r * 0.55), r * 0.86 * jaw, r * 0.92),
                 ring((0, c.y, c.z + r * 0.1), r, r * 1.05), ring((0, c.y - r * 0.1, c.z + r * 0.75), r * 0.82, r * 0.9), ring((0, c.y - r * 0.15, c.z + r * 1.1), r * 0.35, r * 0.4)]
        self.body.add("head", loft(rings), skin)
        self.body.add_pair("head", box((r * 0.42, c.y + r * 0.96, c.z + r * 0.36), (r * 0.72, r * 0.34, r * 0.24), turned(y=-14, z=-14)), brow or skin)
        if nose:
            self.body.add("head", spike((0, c.y + r * 0.9, c.z + r * 0.25), (0, c.y + r * (1.0 + nose), c.z - r * 0.25), r * 0.24), brow or skin)
        if eyes:
            self.eyes(eyes, glow, c.z + r * 0.12)

    def eyes(self, color, glow=1.0, z=None, apart=0.42, size=0.26, y=None):
        c, r = self.head, self.head_r
        self.body.add_pair("head", box((r * apart, y or c.y + r * 1.0, z or c.z + r * 0.12), (r * size * 1.3, r * 0.2, r * size), turned(y=-12, z=-14)), color, glow=glow)

    def skull(self, bone, socket="120E0C", eyes=None, glow=1.0, jaw=True, teeth=True):
        """A bare skull. Call begin_head() first."""
        c, r = self.head, self.head_r
        cap = [ring((0, c.y + r * 0.1, c.z - r * 0.45), r * 0.66, r * 0.8), ring((0, c.y, c.z + r * 0.05), r * 0.98, r * 1.05), ring((0, c.y - r * 0.08, c.z + r * 0.62), r * 0.92, r * 1.02), ring((0, c.y - r * 0.12, c.z + r * 1.05), r * 0.4, r * 0.48)]
        self.body.add("head", loft(cap), bone)
        self.body.add_pair("head", box((r * 0.4, c.y + r * 0.95, c.z + r * 0.1), (r * 0.5, r * 0.3, r * 0.46), turned(y=-10, z=-14)), socket)
        self.body.add("head", spike((0, c.y + r * 1.04, c.z - r * 0.28), (0, c.y + r * 1.02, c.z + r * 0.02), r * 0.14, 3), socket)
        if eyes:
            self.body.add_pair("head", box((r * 0.4, c.y + r * 1.1, c.z + r * 0.1), (r * 0.2, r * 0.12, r * 0.2)), eyes, glow=glow)
        self.body.add("head", box((0, c.y + r * 0.72, c.z - r * 0.55), (r * 0.8, r * 0.5, r * 0.3), top=1.15), bone)
        if teeth:
            self.body.add("head", box((0, c.y + r * 0.99, c.z - r * 0.62), (r * 0.66, r * 0.05, r * 0.1)), socket)
        if jaw:
            self.body.add("head", box((0, c.y + r * 0.62, c.z - r * 0.88), (r * 0.86, r * 0.75, r * 0.24), turned(x=-10), top=1.1), bone)
