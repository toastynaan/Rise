"""One pose of the Risen, written in plain words instead of bone numbers.

All angles are in degrees and seen from the character:
  pitch   +  leans forward        yaw  +  turns to its left
  roll    +  leans to its left
  arm     swing + forward, spread + away from the body, twist + inward,
          across + in front of the chest, elbow + bends
  foot    y - is ahead, z is height above the ground, pitch + lifts the heel

The clips (clips_*.py) fill in a Pose for each moment. `write()` puts it on
the rig.
"""
import math

from mathutils import Matrix, Quaternion, Vector

import hands
import layout

X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
HEEL = Vector((layout.ANKLE.x, layout.ANKLE.y + 0.07, 0.0))
TIP = Vector((layout.BALL.x, layout.BALL.y - 0.02, 0.0))
## How far the arms stand off the body in the drawn model.
REST_SPREAD = math.degrees(math.atan2(layout.ELBOW.x - layout.SHOULDER.x, layout.SHOULDER.z - layout.ELBOW.z))
FAN = {"index": 1.0, "middle": 0.3, "ring": -0.4, "little": -1.1}


def _turn(degrees, axis):
    return Matrix.Rotation(math.radians(degrees), 3, axis)


class Pose:
    def __init__(self):
        self.turns = {}
        self.moves = {}

    def _set(self, bone, pitch=0, roll=0, yaw=0):
        self.turns[bone] = _turn(yaw, Z) @ _turn(roll, Y) @ _turn(pitch, X)

    def hips(self, x=0.0, y=0.0, z=0.0, **turn):
        self.moves["hips"] = Vector((x, y, z))
        self._set("hips", **turn)

    def spine(self, **turn):
        self._set("spine", **turn)

    def chest(self, **turn):
        self._set("chest", **turn)

    def neck(self, **turn):
        self._set("neck", **turn)

    def head(self, **turn):
        self._set("head", **turn)

    def jaw(self, open=0):
        self._set("jaw", pitch=-open)

    def shoulder(self, letter, up=0, forward=0):
        side = _side(letter)
        self.turns["shoulder." + letter] = _turn(-side * forward, Z) @ _turn(-side * up, Y)

    def arm(self, letter, swing=0, spread=12, twist=0, across=0, elbow=15):
        side = _side(letter)
        down = _mirrored((layout.ELBOW - layout.SHOULDER).normalized(), side)
        lower = _mirrored((layout.WRIST - layout.ELBOW).normalized(), side)
        self.turns["upper_arm." + letter] = (
            _turn(-side * across, Z) @ _turn(-swing, X) @ _turn(side * (REST_SPREAD - spread), Y) @ _turn(side * twist, down)
        )
        self.turns["forearm." + letter] = _turn(elbow, lower.cross(-Y).normalized())

    def hand(self, letter, bend=0, turn=0, tilt=0):
        """`bend` + goes toward the palm, `turn` rolls the hand, thumb inward,
        and `tilt` + goes toward the thumb."""
        side = _side(letter)
        down, thumb, palm = (_mirrored(v, side) for v in hands.hand_frame())
        self.turns["hand." + letter] = _turn(side * turn, down) @ _turn(tilt, down.cross(thumb)) @ _turn(bend, down.cross(palm))

    def fingers(self, letter, curl=25, fan=0, thumb=None, each=None):
        """`curl` closes the hand: 0 is flat, 80 a fist. `each` adds to single
        fingers, for example {"index": -20}."""
        side = _side(letter)
        down, across, palm = (_mirrored(v, side) for v in hands.hand_frame())
        for finger, share in FAN.items():
            bend = curl + (each or {}).get(finger, 0)
            self.turns["%s_1.%s" % (finger, letter)] = _turn(fan * share, down.cross(across)) @ _turn(bend, down.cross(palm))
            self.turns["%s_2.%s" % (finger, letter)] = _turn(bend * 1.25, down.cross(palm))
        bend = curl * 0.55 if thumb is None else thumb
        inward = (down * 0.7 + across * 0.7).cross(palm - across * 0.8).normalized()
        self.turns["thumb_1." + letter] = _turn(bend * 0.7, inward)
        self.turns["thumb_2." + letter] = _turn(bend, inward)

    def foot(self, letter, x=0.0, y=0.0, z=0.0, pitch=0, yaw=0, roll=0, toe=0, knee_out=0.0, knee_drop=0.0):
        """Places the sole. A lifted heel turns about the toes, and lifted
        toes turn about the heel, so z = 0 always touches the ground.
        `knee_out` and `knee_drop` move the point the knee looks at."""
        side = _side(letter)
        pivot = _mirrored(TIP if pitch > 0 else HEEL, side)
        turn = _turn(side * yaw, Z) @ _turn(side * roll, Y) @ _turn(pitch, X)
        ankle = _mirrored(layout.ANKLE, side)
        self.moves["ctrl_foot." + letter] = pivot + turn @ (ankle - pivot) + Vector((x * side, y, z)) - ankle
        self.turns["ctrl_foot." + letter] = turn
        self.turns["toe." + letter] = _turn(-toe, X)
        ahead = _turn(side * yaw, Z) @ Vector((0, -1, 0))
        self.moves["ctrl_knee." + letter] = Vector((side * (x + knee_out), y * 0.4, -knee_drop)) + (ahead - Vector((0, -1, 0))) * 0.6

    def write(self, rig, frame, last_turns):
        """Sets the pose and a key for every bone in it."""
        for name, turn in self.turns.items():
            bone = rig.pose.bones[name]
            rest = bone.bone.matrix_local.to_3x3()
            value = (rest.inverted() @ turn @ rest).to_quaternion()
            before = last_turns.get(name)
            if before is not None and before.dot(value) < 0.0:
                value = Quaternion((-value.w, -value.x, -value.y, -value.z))
            last_turns[name] = value
            bone.rotation_quaternion = value
            bone.keyframe_insert("rotation_quaternion", frame=frame, group=name)
        for name, move in self.moves.items():
            bone = rig.pose.bones[name]
            bone.location = bone.bone.matrix_local.to_3x3().inverted() @ move
            bone.keyframe_insert("location", frame=frame, group=name)


def _side(letter):
    return 1 if letter == "L" else -1


def _mirrored(vector, side):
    return Vector((vector.x * side, vector.y, vector.z))
