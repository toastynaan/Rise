"""One of the player's dead: its measures and its bones.

    who = Dead("raised_warrior", chest_w=0.20)
    who.ribs(); who.pelvis(); who.arms(); who.legs(); who.skull()
    who.save()

It is a Body (art_source/enemies/body_kit.py), so the game cuts and draws it like any
other: seven parts, six seams and "carried". Everything is in meters for a body 1.82 m
tall that faces +Y. Its right is +X. Shapes for the right side are mirrored to the left.
Below the elbow and the knee everything bends with the joint, so nothing stiff may
reach over it.
"""
import math
import os
import sys

import bmesh
from mathutils import Matrix, Vector

import dead_shapes
from body_kit import Body, blade, linear
from dead_paint import BONE, BONE_DARK, BONE_LIT, FIRE, FIRE_HOT, INK, bake
from dead_shapes import UP, along, bone, horn, rounded, sheet, tube

sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../the_risen_crewneck"))
import skull as first_skull  # noqa: E402  the same skull as the player's

SIDES = ((-1, "_left"), (1, "_right"))
## The player's skull made older and angrier: a heavy brow that comes down over the
## eyes, hollow cheeks and a broad jaw. In centimeters, see skull.py there.
SKULL = first_skull.SKULL | {
    "c0": (0, -10.7, 16.2), "n0": (0, -9.9, 14.2), "b0": (0, -9.2, 20.2), "b1": (4.6, -8.2, 20.0),
    "s0": (1.25, -10.9, 14.3), "s1": (4.0, -11.0, 16.3), "s2": (7.0, -8.9, 17.5), "s3": (7.5, -6.7, 14.6), "s4": (6.0, -8.0, 11.9), "s5": (3.3, -9.2, 11.4), "s6": (1.5, -9.9, 12.4),
    "z0": (8.5, -6.1, 12.3), "z1": (6.1, -7.5, 9.5), "z2": (8.2, -0.8, 12.6), "z4": (8.1, -5.3, 10.0), "t0": (7.5, -5.3, 18.2), "t1": (6.7, -3.8, 14.2),
}
JAW = first_skull.JAW | {"h0": (0, -10.9, -0.3), "h1": (3.3, -10.3, -0.7), "h2": (5.4, -7.8, 0.4), "h3": (7.5, -1.8, 3.2), "j2": (4.4, -7.7, 6.2)}
## Two planes that meet at more than this angle keep a hard edge, in degrees.
CREASE = 48.0


class Dead(Body):
    def __init__(self, name, hip=0.90, hip_w=0.125, top=1.42, chest_w=0.180, depth=0.112, shoulder=0.225,
                 hunch=0.06, elbow=1.09, reach=0.755, splay=0.045, knee=0.48, stance=0.105, head=1.655,
                 head_ahead=0.02, skull=1.12, thick=1.0, plain=False):
        super().__init__(name)
        self.plain = dead_shapes.plain = plain
        self.hip, self.hip_w, self.top, self.chest_w, self.depth, self.hunch = hip, hip_w, top, chest_w, depth, hunch
        self.size, self.thick, self.stance = skull, thick, stance
        self.neck = Vector((0, hunch * 1.0, top + 0.045))
        self.head = Vector((0, hunch * 1.25 + head_ahead, head))
        self.shoulder = Vector((shoulder, hunch * 0.85, top - 0.015))
        self.elbow = Vector((shoulder + splay * 0.8, hunch * 0.85 - 0.025, elbow))
        self.hand = Vector((shoulder + splay, hunch * 0.85 + 0.045, reach))
        self.socket = Vector((stance * 0.78, 0, hip - 0.035))
        self.knee = Vector((stance + 0.012, 0.03, knee))
        self.ankle = Vector((stance + 0.018, -0.012, 0.085))
        self.part("pelvis", (0, 0, hip))
        self.part("chest", (0, self.lean(hip + 0.3), hip + 0.3))
        self.part("head", self.head)
        self.seam("seam_waist", (0, 0, hip + 0.10))
        self.seam("seam_neck", self.neck)
        # Where the shader bends the wrist. See RaisedBodies.get_joints().
        self.seam("hand", self.hand)
        for side, name in SIDES:
            self.part("arm" + name, (self.elbow.x * side, self.elbow.y, self.elbow.z))
            self.part("leg" + name, (self.knee.x * side, self.knee.y, self.knee.z))
            self.seam("seam_shoulder" + name, (self.shoulder.x * side, self.shoulder.y, self.shoulder.z))
            self.seam("seam_hip" + name, (self.socket.x * side, 0, self.socket.z))

    def lean(self, z):
        """How far forward the back is at a height."""
        share = max((z - self.hip) / (self.top - self.hip), 0.0)
        return self.hunch * share ** 1.4

    def save(self, keep_blend=False):
        bake(self.meshes)
        super().save(keep_blend)

    # -------------------------------------------------------------- Adding

    def add(self, part, shape, color, flop=0.0, mirror=False, glow=0.0, soft=False):
        """`color`, `glow` and `flop` are values or functions: of (band, place) the
        first two, of the place the last. With `soft` the colour runs from corner to
        corner, without it every face has one."""
        mesh = self.meshes[part]
        paint, loose = mesh.loops.layers.float_color["paint"], mesh.loops.layers.uv["flop"]
        points, faces, smooth = shape if len(shape) > 2 else (*shape, False)
        corners = [mesh.verts.new((-p[0] if mirror else p[0], p[1], p[2])) for p in points]
        own = lambda at: Vector((-at.x if mirror else at.x, at.y, at.z))
        made = []
        for order, band in faces:
            face = mesh.faces.new([corners[n] for n in order])
            face.smooth = smooth
            middle = own(face.calc_center_median())
            shine = glow(band, middle) if callable(glow) else glow
            for loop in face.loops:
                at = own(loop.vert.co)
                loop[paint] = linear(color(band, at if soft else middle) if callable(color) else color)
                loop[loose].uv = (flop(at) if callable(flop) else flop, shine)
            made.append(face)
        bmesh.ops.recalc_face_normals(mesh, faces=made)
        if smooth:
            for edge in {edge for face in made for edge in face.edges}:
                if len(edge.link_faces) == 2 and edge.calc_face_angle(0.0) > math.radians(CREASE):
                    edge.smooth = False

    def add_to(self, limb_name, shape, color, sides=(-1, 1), **more):
        """A shape of the right arm or leg, on the sides named."""
        for side, name in SIDES:
            if side in sides:
                self.add(limb_name + name, shape, color, mirror=side < 0, **more)

    # --------------------------------------------------------------- Trunk

    def spine(self, low=None, count=8, r=0.027):
        """Vertebrae, each with a thorn that stands out at the back."""
        low = low or self.hip + 0.02
        step = (self.top + 0.03 - low) / count
        for n in range(count):
            z = low + step * (n + 0.5)
            at = Vector((0, self.lean(z) - self.depth * 0.42, z))
            tilt = Vector((0, self.lean(z + 0.05) - self.lean(z - 0.05), 0.1)).normalized()
            half = tilt * step * 0.43
            self.add("chest", tube([(at - half, r * 1.12, r), (at - half * 0.45, r * 0.72, r * 0.72), (at + half * 0.45, r * 0.72, r * 0.72), (at + half, r * 1.12, r)], 6, Vector((0, 1, 0))), BONE)
            self.add("chest", horn(at - Vector((0, r * 0.6, 0)), at - Vector((0, r * 2.5, step * 0.5)), r * 0.42, steps=2, sides=4), BONE_DARK)

    def ribs(self, rows=6, r=0.0150, step=0.058, steps=7, sides=5, fire=True, loose=2):
        """The cage, with a fire in it. The lowest `loose` pairs end in the air."""
        steps = min(steps, 5) if self.plain else steps
        wide = (0.66, 0.86, 0.97, 1.0, 0.97, 0.88, 0.76)
        for n in range(rows):
            z = self.top - 0.03 - n * step
            w, d = self.chest_w * wide[n], self.depth * (0.78 + 0.22 * min(n, 2) / 2)
            is_loose = n >= rows - loose
            last = 0.74 if is_loose else 0.955
            path = []
            for m in range(steps + 1):
                t = mix_share(0.07, last, m / steps)
                a = t * math.pi
                fall = 0.085 * t ** 1.3 - 0.045 * max(t - 0.7, 0.0) / 0.3
                own = r * (1.0 if m < steps or not is_loose else 0.35)
                path.append((Vector((w * math.sin(a) ** 0.8 + 0.008, self.lean(z) - math.cos(a) * d - 0.012, z - fall)), own * 0.72, own * 1.30))
            shape = tube(path, sides)
            self.add_pair("chest", shape, BONE if n % 2 else BONE_LIT)
        low = self.top - 0.03 - (rows - loose - 1) * step - 0.05
        front = lambda z: self.lean(z) + self.depth * 0.90
        self.add("chest", tube([(Vector((0, front(self.top) - 0.03, self.top - 0.005)), 0.034, 0.012), (Vector((0, front(self.top - 0.06) - 0.005, self.top - 0.065)), 0.022, 0.012), (Vector((0, front(low), low + 0.05)), 0.025, 0.012), (Vector((0, front(low) - 0.004, low - 0.02)), 0.007, 0.008)], 6, Vector((0, 1, 0))), BONE_LIT)
        if fire:
            self.heart(1.0)

    def heart(self, size=1.0):
        """Tongues of fire inside the cage."""
        z = self.hip + 0.19
        for n, (x, y, long, r) in enumerate(((0.0, 0.0, 0.25, 0.040), (0.045, -0.01, 0.17, 0.028), (-0.05, 0.01, 0.19, 0.030))):
            foot = Vector((x, self.lean(z) + y, z + 0.02 * n))
            self.add("chest", horn(foot, foot + Vector((-x * 0.5, self.lean(z + long) - self.lean(z), long * size)), r * size, (0.022 - 0.022 * n, 0, 0), 5, 4, 0.35), FIRE_HOT if n == 0 else FIRE, glow=0.8)

    def collar(self, blades=True):
        """Collar bones, shoulder blades and the neck."""
        s = self.shoulder
        self.add_pair("chest", bone((0.022, self.lean(self.top) + self.depth * 0.62, self.top - 0.004), (s.x - 0.01, s.y + 0.012, s.z + 0.022), 0.0125, sides=5, bow=0.012), BONE_LIT)
        if blades:
            y = self.lean(self.top - 0.1) - self.depth * 0.95
            self.add_pair("chest", blade([(s.x - 0.02, y + 0.05, self.top - 0.01), (0.055, y, self.top - 0.045), (0.075, y - 0.01, self.top - 0.19), (s.x - 0.045, y + 0.02, self.top - 0.09)], (s.x * 0.52, y - 0.012, self.top - 0.08), 0.012), BONE)
        low, high = self.neck, self.head
        for n in range(3):
            at = Vector((0, along([(0, low.y - 0.03), (1, high.y - 0.025)], n / 2), mix_share(low.z - 0.01, high.z - 0.10 * self.size, n / 2)))
            self.add("head" if n else "chest", tube([(at - UP * 0.016, 0.026, 0.024), (at - UP * 0.006, 0.018, 0.018), (at + UP * 0.006, 0.018, 0.018), (at + UP * 0.016, 0.026, 0.024)], 6, Vector((0, 1, 0))), BONE)

    def hips(self):
        """The bowl of the hips."""
        hip, w = self.hip, self.hip_w
        def wing(u, v):
            a = mix_share(-1.25, 1.15, u)
            r = mix_share(1.0, 0.62, v)
            crest = 0.055 * math.sin(u * math.pi * 0.9 + 0.25)
            return (max(math.cos(a), 0.05) * w * r + 0.012, math.sin(a) * 0.095 * r - 0.005, hip + 0.045 + crest - v * (0.105 + 0.02 * u))
        self.add_pair("pelvis", sheet(wing, 5, 2, 0.016), BONE)
        self.add("pelvis", tube([((0, -0.072, hip + 0.08), 0.045, 0.022), ((0, -0.082, hip), 0.034, 0.020), ((0, -0.06, hip - 0.085), 0.008, 0.008)], 6, Vector((0, 1, 0))), BONE_DARK)

    # --------------------------------------------------------------- Limbs

    def arms(self, sides=(-1, 1), upper=True, lower=True, r=0.0215):
        s, e, h, r = self.shoulder, self.elbow, self.hand, r * self.thick
        wrist = h + Vector((0, -0.012, 0.085))
        if upper:
            self.add_to("arm", bone(s, e + Vector((0, 0, 0.005)), r, (1.25, 1.0)), BONE, sides)
        if lower:
            self.add_to("arm", bone(e + Vector((0.012, -0.004, -0.012)), wrist + Vector((0.012, 0, 0)), r * 0.68, (1.15, 0.95), 6, bow=-0.008), BONE_LIT, sides)
            self.add_to("arm", bone(e + Vector((-0.012, -0.012, 0.010)), wrist + Vector((-0.012, 0, 0.004)), r * 0.60, (1.5, 0.75), 6, bow=0.008), BONE, sides)

    def fists(self, sides=(-1, 1), r=0.0092, size=1.0, color=BONE_LIT):
        """Hands that are closed around something that points ahead."""
        h = self.hand
        wrist = h + Vector((0.004, -0.010, 0.082 * size))
        r *= size
        self.add_to("arm", tube([(wrist + Vector((0, 0, 0.012)), 0.019 * size, 0.026 * size), (wrist - Vector((-0.008, 0, 0.018 * size)), 0.017 * size, 0.032 * size)], 6, Vector((0, 1, 0))), BONE, sides)
        for n, y in enumerate((-0.036, -0.012, 0.012, 0.035)):
            y *= size
            knuckle, bend = h + Vector((0.032 * size, y, 0.020 * size)), h + Vector((0.020 * size, y + 0.003, -0.032 * size))
            inner, tip = h + Vector((-0.021 * size, y + 0.002, -0.027 * size)), h + Vector((-0.027 * size, y, 0.007 * size))
            self.add_to("arm", tube([(wrist + Vector((0.008, y * 0.5, -0.012)), r * 0.8), (wrist.lerp(knuckle, 0.5) + Vector((0.006, 0, 0)), r * 0.7), (knuckle, r * 1.35), (knuckle.lerp(bend, 0.5), r * 0.85), (bend, r * 1.2), (bend.lerp(inner, 0.5), r * 0.8), (inner, r * 1.05), (tip, r * 0.5)][::2 if self.plain else 1], 5, Vector((0, 1, 0))), color, sides)
        self.add_to("arm", tube([(wrist + Vector((-0.012, 0.018, -0.005)), r), (h + Vector((-0.030, 0.040, 0.030)) * size, r * 1.25), (h + Vector((-0.016, 0.052, 0.004)) * size, r * 0.9), (h + Vector((0.010, 0.050, -0.012)) * size, r * 0.5)], 5), color, sides)

    def claws(self, side, long=0.10, r=0.0095, color=BONE_LIT, spread=1.0, curl=0.35, size=1.0):
        """An open hand. `long` is the length of a finger."""
        h = self.hand
        wrist = h + Vector((0, -0.010, 0.085))
        self.add_to("arm", tube([(wrist + Vector((0, 0, 0.012)), 0.020 * size, 0.028 * size), (wrist - Vector((0, 0, 0.022)), 0.018 * size, 0.034 * size)], 6, Vector((0, 1, 0))), BONE, (side,))
        for n, y in enumerate((-0.040, -0.013, 0.014, 0.040)):
            out = Vector((0.1, y * 9.0 * spread, -1)).normalized()
            root = wrist + Vector((0.004, y * 0.55 * size, -0.018))
            knuckle = root + out * 0.062 * size
            reach = long * (1.0 - 0.13 * abs(n - 1.6))
            a = knuckle + (out + Vector((-0.10, 0, 0))).normalized() * reach * 0.46
            b = a + (out + Vector((-curl, 0, 0))).normalized() * reach * 0.34
            c = b + (out + Vector((-curl * 2.4, 0, 0))).normalized() * reach * 0.36
            self.add_to("arm", tube([(root, r * 0.9), (root.lerp(knuckle, 0.5), r * 0.7), (knuckle, r * 1.4), (knuckle.lerp(a, 0.5), r * 0.8), (a, r * 1.25), (a.lerp(b, 0.5), r * 0.75), (b, r * 1.05), (c, r * 0.16)], 5, Vector((0, 1, 0))), color, (side,))
        base = wrist + Vector((-0.008, 0.024 * size, -0.006))
        a = base + Vector((-0.25, 0.75, -0.62)).normalized() * long * 0.55
        b = a + Vector((-0.45, 0.45, -0.8)).normalized() * long * 0.42
        self.add_to("arm", tube([(base, r), (base.lerp(a, 0.5), r * 0.8), (a, r * 1.3), (a.lerp(b, 0.5), r * 0.8), (b, r * 0.16)], 5), color, (side,))

    def legs(self, sides=(-1, 1), upper=True, lower=True, r=0.027):
        a, k, f, r = self.socket, self.knee, self.ankle, r * self.thick
        if upper:
            self.add_to("leg", bone(a + Vector((0.012, 0, 0.0)), k + Vector((0, -0.004, 0.014)), r, (1.0, 1.1), bow=0.012), BONE, sides)
            self.add_to("leg", tube([(k + Vector((0, 0.022, 0.030)), r * 0.35, r * 0.25), (k + Vector((0, 0.030, 0.010)), r * 0.8, r * 0.42), (k + Vector((0, 0.022, -0.022)), r * 0.35, r * 0.3)], 6, Vector((0, 1, 0))), BONE_LIT, sides)
        if lower:
            self.add_to("leg", bone(k + Vector((-0.006, 0, -0.016)), f + Vector((-0.006, 0, 0)), r * 0.84, (1.15, 0.85), bow=0.010), BONE_LIT, sides)
            self.add_to("leg", bone(k + Vector((0.022, -0.012, -0.045)), f + Vector((0.020, -0.006, 0.0)), r * 0.42, (1.0, 1.2), 5, bow=-0.010), BONE, sides)

    def embers(self, elbows=(-1, 1), knees=(-1, 1), size=1.0):
        """Hard flames that lick back out of the joints."""
        for limb, joint, sides in (("arm", self.elbow, elbows), ("leg", self.knee, knees)):
            for n, (x, y, z, long) in enumerate(((0.10, -0.75, 0.75, 0.125), (0.75, -0.55, 0.45, 0.085), (-0.55, -0.60, 0.25, 0.070))):
                way = Vector((x, y, z)).normalized()
                root = joint + way * 0.012
                self.add_to(limb, horn(root, root + way * long * size, 0.019 * size, UP * 0.012, 4, 2), FIRE if n else FIRE_HOT, sides, glow=0.85, flop=0.1)

    def feet(self, sides=(-1, 1), size=1.0, toes=4):
        """Bare feet: a heel, and toes that grip the ground."""
        f = self.ankle
        r = 0.011 * size
        self.add_to("leg", tube([(f + Vector((0, -0.055 * size, -0.058)), 0.018 * size, 0.022 * size), (f + Vector((0, -0.020, -0.040)), 0.026 * size, 0.030 * size), (f + Vector((0, 0.035 * size, -0.030)), 0.032 * size, 0.022 * size)], 6), BONE, sides)
        for n in range(toes):
            x = (n / max(toes - 1, 1) - 0.42) * 0.075 * size
            root = f + Vector((x * 0.6, 0.030 * size, -0.030))
            knuckle = f + Vector((x * 1.1, (0.105 - 0.010 * n) * size, -0.050))
            tip = f + Vector((x * 1.35, (0.165 - 0.014 * n) * size, -0.078))
            self.add_to("leg", tube([(root, r), (root.lerp(knuckle, 0.5), r * 0.78), (knuckle, r * 1.35), (knuckle.lerp(tip, 0.5) + UP * 0.006, r * 0.8), (tip, r * 0.5)], 5), BONE_LIT, sides)

    # --------------------------------------------------------------- Skull

    def skull(self, jaw=0.0, tint=BONE_LIT, dark=BONE_DARK, eyes=True, tears=False, teeth_burn=False, glow=0.0, tilt=0.0, cracks=(), long=0.0):
        """A bare skull that frowns. `jaw` opens the mouth, in degrees. With `tears`
        fire streams back out of the eyes. `cracks` are lines on it, in its own
        centimeters. `long` draws the back of the head out."""
        k = 0.0106 * self.size
        nod = Matrix.Rotation(math.radians(-tilt), 3, "X")
        def at(p):
            behind = long * max(p[1] + 5.0, 0.0) * min(max((p[2] - 9.0) / 8.0, 0.0), 1.0)
            return self.head + nod @ Vector((p[0] * k * (1 - 0.008 * behind), -(p[1] + behind) * k, (p[2] - 12.5 + behind * 0.22) * k))
        hinge = Vector((0, 0.0, 10.4))
        drop = Matrix.Rotation(math.radians(jaw), 3, "X")
        open_up = lambda p: at(hinge + drop @ (Vector(p) - hinge))
        for points, bone_faces, ink_faces, place in ((SKULL, first_skull.BONE_FACES, first_skull.INK_FACES, at), (JAW, first_skull.JAW_BONE, first_skull.JAW_INK, open_up)):
            self.add("head", _both_halves(points, bone_faces, ink_faces, place), lambda band, p: INK if band else (tint if p.z > self.head.z - 0.02 else mix_hex(tint, dark, 0.35)), glow=glow)
        # What is behind the holes is night.
        self.add("head", tube([(at((0, -1.5, 5.2)), 2.4 * k, 3.2 * k), (at((0, -2.0, 9.0)), 4.4 * k, 5.4 * k), (at((0, -2.0, 14.0)), 6.2 * k, 6.3 * k), (at((0, 0, 18.0)), 5.0 * k, 5.0 * k)], 8, Vector((0, 1, 0))), INK)
        self.add_pair("head", tube([(at((4.6, -3.0, 11.6)), 2.6 * k, 3.4 * k), (at((4.8, -3.6, 14.4)), 3.3 * k, 3.7 * k), (at((4.4, -3.0, 17.0)), 2.4 * k, 3.0 * k)], 6, Vector((0, 1, 0))), INK)
        self._teeth(at, open_up, k, teeth_burn or jaw > 8.0)
        if eyes:
            eye = [(2.0, -8.6, 13.2), (3.9, -9.0, 14.7), (6.2, -7.5, 15.9), (5.3, -7.8, 13.9), (3.6, -8.6, 13.0)]
            self.add_pair("head", blade([at(p) for p in eye], at((4.2, -8.9, 14.2)), 0.3 * k), FIRE_HOT, glow=1.0)
        if tears:
            for n, (x, z, out, back, up) in enumerate(((5.8, 15.4, 3.4, 15.5, 4.2), (6.0, 14.3, 3.0, 10.5, 0.8))):
                self.add_pair("head", horn(at((x, -8.1, z)), at((x + out, -8.1 + back, z + up)), (0.95 - 0.2 * n) * k, (2.9 * k, 0, 0), 4, 5), FIRE if n else FIRE_HOT, flop=0.25, glow=0.85)
        for line in cracks:
            self.add("head", tube([(at(p), (0.34 if 0 < n < len(line) - 1 else 0.06) * k) for n, p in enumerate(line)], 4), INK)
        return at

    def _teeth(self, at, open_up, k, burn):
        for side in (1, -1):
            for x in first_skull.TEETH:
                if x == 0.0 and side < 0:
                    continue
                y = -10.42 + max(x - 0.1, 0.0) ** 2 * 0.135
                for low, high, place in ((6.2, 7.9, at), (4.5, 6.0, open_up)):
                    line = [(x * side, y, low), (x * side, y + 0.02, high)]
                    if self.plain:
                        corners = [place((x * side + out, y - 0.45, z)) for out, z in ((-0.20, low), (0.20, low), (0.0, high))]
                        self.add("head", (corners, [((0, 1, 2), 0)], False), INK)
                        continue
                    self.add("head", tube([(place(line[0]), 0.13 * k), (place(line[1]), 0.05 * k)], 3, Vector((0, 1, 0))), INK)
        if burn:
            self.add("head", tube([(at((0, -6.4, 7.4)), 3.4 * k, 2.2 * k), (open_up((0, -6.4, 4.6)), 3.2 * k, 2.2 * k)], 6, Vector((0, 1, 0))), FIRE, glow=0.9)


def mix_share(a, b, t):
    return a + (b - a) * t


def mix_hex(a, b, t):
    return "".join(f"{round(int(a[n:n + 2], 16) * (1 - t) + int(b[n:n + 2], 16) * t):02X}" for n in (0, 2, 4))


def _both_halves(points, bone_faces, ink_faces, place):
    """One half of a skull and its mirror image as one skin, made round. Band 1 is ink."""
    spots, number, made, bands = [], {}, [], []
    for side in (1, -1):
        for name, p in points.items():
            key = name if p[0] == 0 else (name, side)
            if key not in number:
                number[key] = len(spots)
                spots.append(Vector((p[0] * side, p[1], p[2])))
    for band, faces in enumerate((bone_faces, ink_faces)):
        for face in faces:
            for side in (1, -1):
                order = [number[name if points[name][0] == 0 else (name, side)] for name in face.split()]
                made.append(order[::side])
                bands.append(band)
    spots, quads, origins = rounded(spots, made)
    return [place(p) for p in spots], [(quad, bands[f]) for quad, f in zip(quads, origins)], True
