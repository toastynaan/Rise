"""Everything of bone below the sleeves and the trousers: hands and ankles."""
from mathutils import Matrix, Vector

import layout
from mesh_kit import frame_of, rod
from palette import rgba

SIZE = 1.12
## Across the palm, from the index to the little finger, in meters.
FINGERS = {
    "index": (0.024, 0.066, (0.040, 0.027, 0.023), 0.0088),
    "middle": (0.008, 0.068, (0.044, 0.030, 0.024), 0.0090),
    "ring": (-0.008, 0.064, (0.041, 0.028, 0.023), 0.0085),
    "little": (-0.022, 0.058, (0.032, 0.022, 0.020), 0.0076),
}
## How far a finger bends at rest, in radians at each joint.
REST_CURL = (0.16, 0.22, 0.20)


def hand_frame():
    """The hand's own directions: down the fingers, toward the thumb, and out
    of the palm."""
    down = (layout.WRIST - layout.ELBOW).normalized()
    _, thumb = frame_of(down, Vector((0, -1, 0)))
    palm = down.cross(thumb).normalized()
    if palm.x > 0:
        palm = -palm
    return down, thumb, palm


def finger_joints():
    """For each finger: knuckle, middle joint, end joint and tip."""
    down, thumb, palm = hand_frame()
    joints = {}
    for name, (offset, reach, lengths, _) in FINGERS.items():
        place = layout.WRIST + (down * reach + thumb * offset * 1.12) * SIZE
        places, angle = [place], 0.0
        for length, bend in zip(lengths, REST_CURL):
            angle += bend
            way = Matrix.Rotation(angle, 3, down.cross(palm)) @ (down + thumb * offset * 2.2).normalized()
            place = place + way * length * SIZE
            places.append(place)
        joints[name] = places
    base = layout.WRIST + (down * 0.022 + thumb * 0.024 + palm * 0.006) * SIZE
    knuckle = base + (down * 0.62 + thumb * 0.66 + palm * 0.32).normalized() * 0.040 * SIZE
    middle = knuckle + (down * 0.80 + thumb * 0.42 + palm * 0.34).normalized() * 0.034 * SIZE
    tip = middle + (down * 0.92 + thumb * 0.16 + palm * 0.36).normalized() * 0.028 * SIZE
    joints["thumb"] = [base, knuckle, middle, tip]
    return joints


def build(model):
    for side in (1, -1):
        _add_forearm(model, side)
        _add_hand(model, side)
        _add_ankle(model, side)


def _add_rod(model, start, end, radius, bone, side, color="bone", shade=1.0, **options):
    verts, faces = rod(start, end, radius, **options)
    model.add(verts, faces, rgba(color, shade), {bone: 1.0}, side)


def _add_forearm(model, side):
    down, thumb, _ = hand_frame()
    top = layout.ELBOW.lerp(layout.WRIST, 0.45)
    for offset, radius in ((0.013, 0.0125), (-0.013, 0.0105)):
        _add_rod(model, top + thumb * offset, layout.WRIST + thumb * offset * 1.05 - down * 0.004, radius, "forearm.S", side, "bone", 0.94, waist=0.74)


def _add_hand(model, side):
    down, thumb, palm = hand_frame()
    joints = finger_joints()
    # The small bones of the wrist, as one lump.
    _add_rod(model, layout.WRIST - down * 0.006, layout.WRIST + down * 0.030 * SIZE, 0.0225 * SIZE, "hand.S", side, "bone", 0.88, waist=0.95, sides=6)
    for name, places in joints.items():
        if name == "thumb":
            _add_rod(model, places[0], places[1], 0.0105 * SIZE, "thumb_1.S", side)
            _add_rod(model, places[1], places[2], 0.0096 * SIZE, "thumb_2.S", side)
            _add_rod(model, places[2], places[3], 0.0084 * SIZE, "thumb_2.S", side, ends=(1.0, 0.55))
            continue
        offset, _, _, radius = FINGERS[name]
        root = layout.WRIST + (down * 0.022 + thumb * offset * 0.72) * SIZE
        _add_rod(model, root, places[0], radius * SIZE, "hand.S", side, "bone", 0.97, waist=0.62)
        _add_rod(model, places[0], places[1], radius * SIZE, name + "_1.S", side)
        _add_rod(model, places[1], places[2], radius * 0.92 * SIZE, name + "_2.S", side)
        _add_rod(model, places[2], places[3], radius * 0.82 * SIZE, name + "_2.S", side, ends=(1.0, 0.5))


def _add_ankle(model, side):
    top = layout.KNEE.lerp(layout.ANKLE, 0.42)
    _add_rod(model, top + Vector((-0.008, -0.006, 0)), layout.ANKLE + Vector((-0.010, 0, -0.01)), 0.0235, "shin.S", side, "bone_dark", 1.12, waist=0.74, sides=6)
    _add_rod(model, top + Vector((0.022, 0.012, 0)), layout.ANKLE + Vector((0.020, 0.010, -0.01)), 0.0125, "shin.S", side, "bone_dark", 0.95, waist=0.7)
