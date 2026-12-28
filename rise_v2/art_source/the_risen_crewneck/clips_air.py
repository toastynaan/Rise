"""In the air: on the way up and on the way down. Both loop."""
from curves import sway


def rise(t, pose):
    """One knee driven up, the other leg trailing, arms thrown up."""
    pose.hips(z=0.0, pitch=4, roll=2, yaw=-8 + sway(t, 1.0))
    pose.spine(pitch=-3, yaw=6)
    pose.chest(pitch=-6 + sway(t, 1.5), roll=-3, yaw=10)
    pose.neck(pitch=2)
    pose.head(pitch=-6, yaw=-8)
    pose.jaw(open=4)
    pose.foot("L", x=-0.02, y=-0.20, z=0.44, pitch=34, yaw=6, toe=-8)
    pose.foot("R", x=-0.01, y=0.36 + sway(t, 0.02), z=0.13, pitch=74, yaw=8, toe=-14)
    pose.shoulder("L", up=6, forward=-8)
    pose.arm("L", swing=-46 + sway(t, 3), spread=34, twist=0, elbow=42)
    pose.hand("L", bend=-14)
    pose.fingers("L", curl=20, fan=9, thumb=4)
    pose.shoulder("R", up=14, forward=14)
    pose.arm("R", swing=78 + sway(t, 3, 1, 0.3), spread=26, twist=16, elbow=64)
    pose.hand("R", bend=8)
    pose.fingers("R", curl=48, thumb=22)


def fall(t, pose):
    """Arms out and up for balance, legs reaching for the ground."""
    pose.hips(z=0.0, pitch=8, roll=sway(t, 2.0), yaw=6)
    pose.spine(pitch=5, roll=sway(t, 1.5, 1, 0.1))
    pose.chest(pitch=6, roll=sway(t, 2.0, 1, 0.2), yaw=-6)
    pose.neck(pitch=8)
    pose.head(pitch=2, yaw=2)
    pose.jaw(open=7 + sway(t, 1.5, 2))
    pose.foot("L", x=0.03, y=-0.16 + sway(t, 0.015), z=0.20, pitch=12, yaw=10, toe=12)
    pose.foot("R", x=0.02, y=0.24 + sway(t, 0.02, 1, 0.4), z=0.30, pitch=50, yaw=12, toe=4)
    for letter, shift in (("L", 0.0), ("R", 0.35)):
        flap = sway(t, 1.0, 2, shift)
        pose.shoulder(letter, up=20 + flap * 2)
        pose.arm(letter, swing=-8 if letter == "L" else 14, spread=76 + flap * 6, twist=-10, elbow=40 - flap * 6)
        pose.hand(letter, bend=-18 - flap * 8)
        pose.fingers(letter, curl=14, fan=13, thumb=-6)
