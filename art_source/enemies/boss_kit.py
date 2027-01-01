"""Boss bodies: the same shapes as the swarm, on joints that can turn.

The swarm is bent by a shader. A boss is one node tree in the game: every joint
is a piece of its own that hangs on another one, and BossRig
(scripts/enemies/bosses/boss_rig.gd) turns the joints. So a boss file

    who = Giant("aldren", skin=..., chest_w=0.3)     a body on two legs
    rig = Rig("vharoth")                              anything else
    rig.joint("jaw", (0, 0.9, 1.4), on="head")
    rig.add("jaw", shape, colour, glow=0.5)

Give every shape in the place where it is when the boss stands up straight with
its arms down. How it really stands is a pose, see resources/enemies/bosses/.

Same rules as body_kit.py: Z up, faces +Y, its right is +X, 1.8 m tall for a
body of scale 1. A boss may have 4000 triangles: there is one of it.
"""
import os

import bmesh
import bpy
from mathutils import Vector

from biped_kit import Biped
from body_kit import GAME_FOLDER, START, Body, box, limb, loft, ring, turned

BOSS_FOLDER = os.path.join(GAME_FOLDER, "bosses")


class Rig(Body):
    """A body whose parts hang on each other."""

    def __init__(self, name):
        super().__init__(name)
        self.parents = {}
        self.pivots = {}

    def part(self, name, center):
        """For the shapes of Biped, which name a middle and not a joint."""
        if name not in self.meshes:
            super().part(name, self.pivots.get(name, center))

    def joint(self, name, place, on=None):
        """A piece that turns around `place` and moves along with `on`."""
        super().part(name, place)
        self.parents[name] = on

    def pair(self, name, place, on, mirrored_on=None):
        """name_right and name_left. `on` without a side is shared by both."""
        x, y, z = place
        self.joint(name + "_right", (x, y, z), on if mirrored_on is None else mirrored_on + "_right")
        self.joint(name + "_left", (-x, y, z), on if mirrored_on is None else mirrored_on + "_left")

    def add_both(self, name, shape, color, glow=0.0):
        """One shape for the right joint, and its mirror image for the left."""
        self.add(name + "_right", shape, color, glow=glow)
        self.add(name + "_left", shape, color, mirror=True, glow=glow)

    def save(self, keep_blend=False):
        for group in (bpy.data.objects, bpy.data.meshes, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
            for one in list(group):
                group.remove(one)
        paint = bpy.data.materials.new("paint")
        things, total = {}, 0
        for name, mesh in self.meshes.items():
            data = None
            if mesh.faces:
                bmesh.ops.triangulate(mesh, faces=mesh.faces)
                bmesh.ops.translate(mesh, vec=-self.centers[name], verts=mesh.verts)
                data = bpy.data.meshes.new(name)
                mesh.to_mesh(data)
                data.color_attributes.active_color_index = 0
                data.color_attributes.render_color_index = 0
                data.materials.append(paint)
                total += len(data.polygons)
            things[name] = bpy.data.objects.new(name, data)
            bpy.context.scene.collection.objects.link(things[name])
        for name, thing in things.items():
            on = self.parents.get(name)
            thing.location = self.centers[name] - (self.centers[on] if on else Vector())
            if on:
                thing.parent = things[on]
        os.makedirs(BOSS_FOLDER, exist_ok=True)
        path = os.path.join(BOSS_FOLDER, self.name + ".glb")
        bpy.ops.export_scene.gltf(
            filepath=path, export_format="GLB", use_selection=False, export_yup=True, export_normals=True,
            export_tangents=False, export_texcoords=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False,
            export_animations=False, export_skins=False, export_morph=False)
        print(f"{self.name}: {total} triangles, {len(things)} joints, saved {path}")


class Giant(Biped):
    """A boss on two legs. The gear of the swarm fits it."""

    def __init__(self, name, dark="17120F", **measures):
        super().__init__(name, meat=dark, **measures)
        rig = self.body = Rig(name)
        s, e, h = self.shoulder, self.elbow, self.hand
        rig.pivots = {"pelvis": Vector((0, 0, self.hip)), "chest": Vector((0, 0, self.hip + 0.08)), "head": self.neck}
        rig.parents = {"pelvis": None, "chest": "pelvis", "head": "chest"}
        rig.pivots.update({"arm_right": s, "arm_left": Vector((-s.x, s.y, s.z)), "fore_right": e, "fore_left": Vector((-e.x, e.y, e.z))})
        hip = Vector((self.stance * 0.9, 0, self.hip - 0.06))
        k = self.knee
        rig.pivots.update({"leg_right": hip, "leg_left": Vector((-hip.x, 0, hip.z)), "shin_right": k, "shin_left": Vector((-k.x, k.y, k.z))})
        for side in ("right", "left"):
            rig.parents.update({"arm_" + side: "chest", "fore_" + side: "arm_" + side, "leg_" + side: "pelvis", "shin_" + side: "leg_" + side})
        self.grip = Vector((h.x, h.y + 0.01, h.z))

    def arm(self, side, name, upper, lower, hand, bulk=1.0, claws=None):
        rig, r, s, e, h = self.body, self.arm_r, self.shoulder, self.elbow, self.hand
        rig.part("arm_" + name, s)
        rig.part("fore_" + name, e)
        flip = side < 0
        rig.add("arm_" + name, limb([((s.x * 0.72, s.y, s.z), r * 1.1), ((s.x, s.y, s.z), r * 1.5), ((e.x, e.y, e.z), r * 0.95)]), upper, mirror=flip)
        rig.add("fore_" + name, limb([((e.x, e.y, e.z + 0.035), r * 0.95), ((e.x, e.y, e.z - 0.05), r * 1.12 * bulk), ((h.x, h.y - 0.01, h.z + 0.1), r * 1.0 * bulk), ((h.x, h.y, h.z + 0.035), r * 0.8 * bulk)]), lower, mirror=flip)
        size = r * 1.6 * bulk
        rig.add("fore_" + name, box((h.x, h.y + 0.01, h.z), (size, size * 1.3, size * 1.3), turned(x=12)), hand, mirror=flip)
        if claws:
            for y in (-0.5, 0.1, 0.7):
                foot = Vector((h.x, h.y + y * size, h.z - size * 0.5))
                rig.add("fore_" + name, limb([(foot, size * 0.2), (foot + Vector((0, size * 0.35, -size * 0.9)), size * 0.17), (foot + Vector((0, size * 0.3, -size * 1.8)), size * 0.03)], 4), claws, mirror=flip)

    def legs(self, upper, boot, lower=None, bulk=1.0):
        rig, hip, r, k = self.body, self.hip, self.leg_r, self.knee
        for side, name in ((-1, "left"), (1, "right")):
            flip = side < 0
            rig.part("leg_" + name, k)
            rig.part("shin_" + name, k)
            rig.add("leg_" + name, limb([((self.stance * 0.8, 0, hip - 0.02), r * 1.0), ((self.stance, 0.01, hip - 0.16), r * 1.25), ((k.x, k.y, k.z), r * 0.9)]), upper, mirror=flip)
            rig.add("shin_" + name, limb([((k.x, k.y, k.z + 0.05), r * 0.95), ((k.x, k.y, k.z - 0.05), r * 1.05 * bulk), ((k.x, 0.0, 0.17), r * 0.8 * bulk), ((k.x, -0.01, 0.05), r * 0.88 * bulk)]), lower or boot, mirror=flip)
            wide = r * 1.0 * bulk
            foot = [ring((k.x, -0.09, 0.05), wide * 0.8, 0.045, 6, turned(x=-90)), ring((k.x, 0.03, 0.065), wide, 0.062, 6, turned(x=-90)), ring((k.x + 0.012, 0.2, 0.035), wide * 0.85, 0.034, 6, turned(x=-90))]
            rig.add("shin_" + name, loft(foot), boot, mirror=flip)

    def hold(self, name="weapon", side="right"):
        """A joint in the hand for what it fights with."""
        x = self.grip.x if side == "right" else -self.grip.x
        self.body.joint(name, (x, self.grip.y, self.grip.z), "fore_" + side)
        return Vector((x, self.grip.y, self.grip.z))
