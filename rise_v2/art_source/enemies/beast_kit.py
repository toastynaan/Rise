"""An enemy on four legs. Its front legs are the arms of the rig, so the
swarm's walk makes it trot and its blow makes it rear up.

    who = Beast("briar_wolf", hide=..., back=0.86, length=0.42)
    who.trunk(); who.legs(); who.wolf_head(...)
"""
from mathutils import Vector

from body_kit import END, MEAT, START, Body, blade, box, limb, loft, ring, spike, turned


class Beast:
    def __init__(self, name, hide="2E2C2A", under=None, back=0.86, length=0.40, wide=0.17, deep=0.21, leg=0.055, stance=0.14, claw="15110F"):
        self.body = Body(name)
        self.hide, self.under, self.claw = hide, under or hide, claw
        self.back, self.length, self.wide, self.deep, self.leg_r, self.stance = back, length, wide, deep, leg, stance
        self.neck = Vector((0, length + 0.12, back + 0.08))
        self.head = Vector((0, length + 0.38, back + 0.16))

    def paint(self, band, at):
        return self.under if at.z < self.back - self.deep * 0.55 else self.hide

    def trunk(self, waist=0.72, hump=0.0):
        body, L, b, w, d = self.body, self.length, self.back, self.wide, self.deep
        across = turned(x=-90)
        body.part("pelvis", (0, -L * 0.7, b))
        body.seam("seam_waist", (0, -L * 0.1, b))
        rear = [ring((0, -L - 0.12, b + 0.0), w * 0.45, d * 0.45, 8, across), ring((0, -L, b), w * 0.95, d * 0.92, 8, across), ring((0, -L * 0.4, b), w * waist, d * waist, 8, across), ring((0, 0.0, b), w * waist * 0.95, d * waist * 0.98, 8, across)]
        body.add("pelvis", loft(rear), lambda band, at: MEAT if band == END else self.paint(band, at))
        body.part("chest", (0, L * 0.55, b))
        body.seam("seam_neck", self.neck)
        front = [ring((0, -L * 0.12, b), w * waist * 0.9, d * waist * 0.94, 8, across), ring((0, L * 0.35, b - 0.01 + hump * 0.6), w * 1.05, d * 1.08 + hump * 0.5, 8, across), ring((0, L * 0.85, b + 0.02 + hump * 0.5), w * 1.08, d * 1.08 + hump * 0.4, 8, across), ring((0, L + 0.10, b + 0.05), w * 0.62, d * 0.68, 8, across)]
        body.add("chest", loft(front), lambda band, at: MEAT if band == START else self.paint(band, at))

    def legs(self, claws=True, bulk=1.0):
        body, L, b, r = self.body, self.length, self.back, self.leg_r * bulk
        for side, name in ((-1, "left"), (1, "right")):
            x, y = self.stance, L * 0.85
            part = "arm_" + name
            body.part(part, (x * side, y, b * 0.46))
            body.seam("seam_shoulder_" + name, (x * side, y, b - 0.04))
            path = [((x * 0.6, y, b - 0.02), r * 1.3), ((x, y, b - 0.10), r * 1.9), ((x + 0.02, y - 0.05, b * 0.5), r * 1.0), ((x + 0.02, y - 0.04, b * 0.42), r * 0.95), ((x, y + 0.03, 0.10), r * 0.75), ((x, y + 0.05, 0.04), r * 0.95)]
            body.add(part, limb(path), lambda band, at: MEAT if band == START else self.hide, mirror=side < 0)
            self._paw(part, x, y + 0.08, claws, side, r)
            y = -L * 0.95
            part = "leg_" + name
            body.part(part, (x * side, y - 0.02, b * 0.46))
            body.seam("seam_hip_" + name, (x * side, y, b - 0.04))
            path = [((x * 0.6, y, b - 0.02), r * 1.4), ((x, y + 0.02, b - 0.14), r * 2.1), ((x + 0.02, y + 0.08, b * 0.52), r * 1.15), ((x + 0.02, y - 0.02, b * 0.38), r * 0.85), ((x, y - 0.10, b * 0.24), r * 0.7), ((x, y - 0.03, 0.04), r * 0.9)]
            body.add(part, limb(path), lambda band, at: MEAT if band == START else self.hide, mirror=side < 0)
            self._paw(part, x, y + 0.02, claws, side, r)

    def _paw(self, part, x, y, claws, side, r):
        self.body.add(part, box((x, y, 0.035), (r * 2.0, r * 2.6, 0.07), top=0.8), self.hide, mirror=side < 0)
        if claws:
            for n in (-1, 0, 1):
                self.body.add(part, spike((x + n * r * 0.6, y + r * 1.2, 0.035), (x + n * r * 0.7, y + r * 2.4, 0.008), r * 0.3, 3), self.claw, mirror=side < 0)

    def tail(self, tip_back=0.45, tip_up=0.05, r=0.05, color=None):
        L, b = self.length, self.back
        path = [((0, -L - 0.05, b + 0.04), r), ((0, -L - tip_back * 0.5, b + 0.02 + tip_up * 0.3), r * 0.85), ((0, -L - tip_back, b + tip_up), r * 0.2)]
        self.body.add("pelvis", limb(path, 5), color or self.hide, flop=lambda at: min(max((-L - at.y) / tip_back, 0.0), 1.0))

    def wolf_head(self, eye, glow=1.0, muzzle=0.26, fang="A79C80", ear=0.17, mouth="1A0A0A"):
        body, n, h = self.body, self.neck, self.head
        body.part("head", h)
        body.add("head", limb([((0, n.y - 0.06, n.z - 0.02), 0.115), ((0, (n.y + h.y) * 0.5, (n.z + h.z) * 0.5 + 0.01), 0.115), ((0, h.y, h.z), 0.09)], 7), lambda band, at: MEAT if band == START else self.hide)
        across = turned(x=-96)
        skull = [ring((0, h.y - 0.08, h.z + 0.02), 0.085, 0.09, 7, across), ring((0, h.y + 0.04, h.z + 0.02), 0.115, 0.105, 7, across), ring((0, h.y + 0.14, h.z - 0.01), 0.07, 0.065, 7, across), ring((0, h.y + 0.10 + muzzle, h.z - 0.045), 0.045, 0.038, 7, across)]
        body.add("head", loft(skull), self.hide)
        jaw = [ring((0, h.y + 0.05, h.z - 0.075), 0.06, 0.03, 6, turned(x=-110)), ring((0, h.y + 0.07 + muzzle * 0.8, h.z - 0.155), 0.03, 0.018, 6, turned(x=-110))]
        body.add("head", loft(jaw), mouth)
        for x, y in ((0.035, muzzle * 0.95), (0.045, muzzle * 0.65)):
            body.add_pair("head", spike((x, h.y + 0.09 + y, h.z - 0.06), (x, h.y + 0.10 + y, h.z - 0.13), 0.013, 3), fang)
        ears = [(0.05, h.y - 0.02, h.z + 0.09), (0.115, h.y - 0.03, h.z + 0.07), (0.12, h.y - 0.09, h.z + 0.07 + ear)]
        body.add_pair("head", blade(ears, (0.095, h.y - 0.045, h.z + 0.11), 0.012), self.hide)
        body.add_pair("head", box((0.07, h.y + 0.105, h.z + 0.045), (0.04, 0.045, 0.026), turned(y=-18, z=-24)), eye, glow=glow)
