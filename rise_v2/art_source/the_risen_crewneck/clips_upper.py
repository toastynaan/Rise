"""Gestures of the upper body. The game plays them on top of any legs, so
only the spine, the arms and the head matter. The legs simply stand."""
from clips_ground import _stand
from curves import keys, sway


def _hit(t, rest, back, out, settle=None):
    """The shape of a strike: a short pull back, a snap, a drift, a return."""
    drift = out * 0.94 + rest * 0.06 if settle is None else settle
    return keys(t, [(0.0, rest), (0.14, back), (0.30, out), (0.56, drift), (1.0, rest)])


def _cast(t, pose, letter):
    """An open palm thrown forward, as in the concept."""
    side = 1 if letter == "L" else -1
    other = "R" if letter == "L" else "L"
    _stand(pose)
    pose.spine(pitch=_hit(t, 3, -2, 8), yaw=side * _hit(t, 0, 8, -14))
    pose.chest(pitch=_hit(t, 5, 0, 8), roll=side * _hit(t, 0, -4, 5), yaw=side * _hit(t, 0, 13, -24))
    pose.neck(pitch=_hit(t, 6, 6, 2), yaw=side * _hit(t, 0, -9, 16))
    pose.head(pitch=_hit(t, -8, -4, -10), yaw=side * _hit(t, 0, -11, 20))
    pose.jaw(open=_hit(t, 1, 1, 9, 5))
    pose.shoulder(letter, up=_hit(t, 0, 6, 5), forward=_hit(t, 4, -14, 24))
    pose.arm(letter, swing=_hit(t, 12, 8, 92), spread=_hit(t, 14, 30, 6), twist=_hit(t, 14, 22, 8), across=_hit(t, 0, -8, 2), elbow=_hit(t, 40, 112, 6, 12))
    pose.hand(letter, bend=_hit(t, 6, 30, -58, -46), turn=_hit(t, 4, 6, 52))
    pose.fingers(letter, curl=_hit(t, 26, 58, 2, 8), fan=_hit(t, 2, 0, 15, 11), thumb=_hit(t, 12, 30, -14, -8))
    pose.shoulder(other, up=_hit(t, 0, 3, 5), forward=_hit(t, 4, 10, -14))
    pose.arm(other, swing=_hit(t, 4, 22, -34), spread=_hit(t, 14, 16, 26), twist=12, elbow=_hit(t, 30, 50, 62))
    pose.hand(other, bend=_hit(t, 6, 0, 12))
    pose.fingers(other, curl=_hit(t, 26, 30, 52), thumb=20)


def cast_right(t, pose):
    _cast(t, pose, "R")


def cast_left(t, pose):
    _cast(t, pose, "L")


def cast_slash(t, pose):
    """A flat cut with the edge of the right hand, from left to right."""
    _stand(pose)
    turn = keys(t, [(0.0, 0), (0.16, 30), (0.36, -30), (0.56, -34), (1.0, 0)])
    pose.spine(pitch=_hit(t, 3, 6, 5), yaw=turn * 0.45)
    pose.chest(pitch=_hit(t, 5, 8, 4), roll=turn * 0.16, yaw=turn * 0.75)
    pose.neck(pitch=5, yaw=-turn * 0.45)
    pose.head(pitch=-9, roll=turn * 0.15, yaw=-turn * 0.60)
    pose.jaw(open=_hit(t, 1, 1, 7, 4))
    pose.shoulder("R", up=_hit(t, 0, 6, 8), forward=keys(t, [(0.0, 4), (0.16, 24), (0.36, -12), (0.56, -14), (1.0, 4)]))
    pose.arm(
        "R",
        swing=keys(t, [(0.0, 12), (0.16, 82), (0.30, 88), (0.56, 78), (1.0, 12)]),
        spread=keys(t, [(0.0, 14), (0.16, 8), (0.56, 12), (1.0, 14)]),
        twist=keys(t, [(0.0, 14), (0.16, 46), (0.36, 10), (1.0, 14)]),
        across=keys(t, [(0.0, 0), (0.16, 34), (0.36, -52), (0.56, -62), (1.0, 0)]),
        elbow=keys(t, [(0.0, 40), (0.16, 92), (0.32, 10), (0.56, 16), (1.0, 40)]),
    )
    pose.hand("R", bend=keys(t, [(0.0, 6), (0.16, 26), (0.34, -24), (0.56, -14), (1.0, 6)]), turn=_hit(t, 4, 10, -20))
    pose.fingers("R", curl=_hit(t, 26, 20, 4, 10), fan=_hit(t, 2, 0, 8, 6), thumb=6)
    pose.shoulder("L", up=0, forward=_hit(t, 4, 0, 12))
    pose.arm("L", swing=keys(t, [(0.0, 4), (0.16, -26), (0.36, 24), (0.56, 26), (1.0, 4)]), spread=_hit(t, 14, 24, 30), twist=16, elbow=_hit(t, 30, 44, 74))
    pose.hand("L", bend=8)
    pose.fingers("L", curl=_hit(t, 26, 30, 46), thumb=18)


def cast_both(t, pose):
    """For the skills on the mouse button: everything is pulled in, then
    thrown out with both hands."""
    _stand(pose)
    shape = lambda rest, back, out, late: keys(t, [(0.0, rest), (0.20, back), (0.27, back * 1.04), (0.40, out), (0.66, late), (1.0, rest)])
    pose.spine(pitch=shape(3, 13, -7, -4))
    pose.chest(pitch=shape(5, 17, -13, -9))
    pose.neck(pitch=shape(6, 14, -4, -2))
    pose.head(pitch=shape(-8, 10, -12, -9))
    pose.jaw(open=shape(1, 1, 18, 12))
    for letter in ("L", "R"):
        pose.shoulder(letter, up=shape(0, 8, 12, 9), forward=shape(4, 20, -4, 0))
        pose.arm(letter, swing=shape(12, 48, 82, 74), spread=shape(14, 8, 40, 38), twist=shape(14, 40, -6, 0), across=shape(0, 22, -16, -14), elbow=shape(40, 122, 14, 24))
        pose.hand(letter, bend=shape(6, 34, -52, -38), turn=shape(4, 20, 40, 34))
        pose.fingers(letter, curl=shape(26, 66, 0, 8), fan=shape(2, 0, 16, 12), thumb=shape(12, 34, -16, -8))


def hurt(t, pose):
    """The blow lands in the chest. The head follows late, the jaw rattles."""
    _stand(pose)
    snap = keys(t, [(0.0, 0), (0.16, 1.0), (0.42, 0.45), (0.62, -0.12), (1.0, 0)])
    late = keys(t, [(0.0, 0), (0.08, 0.1), (0.28, 1.0), (0.55, 0.35), (0.78, -0.15), (1.0, 0)])
    pose.spine(pitch=3 - snap * 10, yaw=snap * 7)
    pose.chest(pitch=5 - snap * 14, roll=snap * 5, yaw=snap * 11)
    pose.neck(pitch=6 + snap * 8)
    pose.head(pitch=-8 + snap * 16 - late * 26, roll=late * 9, yaw=-late * 12)
    pose.jaw(open=1 + late * 15 + sway(t, 3, 4) * snap)
    for letter, much in (("L", 1.0), ("R", 0.75)):
        pose.shoulder(letter, up=snap * 14, forward=4 + snap * 10)
        pose.arm(letter, swing=6 + snap * 26 * much, spread=14 + snap * 30 * much, twist=12, elbow=34 + snap * 34)
        pose.hand(letter, bend=6 - late * 30)
        pose.fingers(letter, curl=26 - snap * 20, fan=snap * 14, thumb=12 - snap * 16)
