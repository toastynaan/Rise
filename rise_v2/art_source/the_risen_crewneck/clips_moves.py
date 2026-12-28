"""Whole-body stances for sliding, dashing and riding. All of them loop."""
from curves import sway


def slide(t, pose):
    """Sitting back on one leg, the other foot in front, one hand on the
    ground behind him. He shakes with the ground."""
    shake = sway(t, 1.0, 3) * 0.6 + sway(t, 1.0, 5, 0.2) * 0.4
    pose.hips(x=-0.02, y=0.16, z=-0.760 + shake * 0.005, pitch=-32 + shake, roll=-7, yaw=-16)
    pose.spine(pitch=7, roll=2, yaw=7)
    pose.chest(pitch=11 - shake * 1.2, roll=5, yaw=10)
    pose.neck(pitch=12)
    pose.head(pitch=3 + shake * 1.5, roll=3, yaw=4)
    pose.jaw(open=3 + shake)
    pose.foot("L", x=0.00, y=-0.60, z=0.035 + shake * 0.006, pitch=-24, yaw=8, toe=10)
    pose.foot("R", x=0.05, y=-0.20, z=0.0, pitch=4, yaw=24, toe=4, knee_out=0.35)
    pose.shoulder("L", up=10, forward=12)
    pose.arm("L", swing=62 + shake * 3, spread=30, twist=6, elbow=38 - shake * 4)
    pose.hand("L", bend=-12 + shake * 5)
    pose.fingers("L", curl=16, fan=9, thumb=0)
    pose.shoulder("R", up=2, forward=-14)
    pose.arm("R", swing=-34 + shake * 2, spread=30, twist=-8, elbow=14)
    pose.hand("R", bend=-46, turn=-12)
    pose.fingers("R", curl=8, fan=12, thumb=-4)


def dash(t, pose):
    """Thrown forward like an arrow, arms swept back."""
    flutter = sway(t, 1.0, 2)
    pose.hips(y=0.05, z=-0.10, pitch=30, roll=3, yaw=-12)
    pose.spine(pitch=11, yaw=8)
    pose.chest(pitch=11 + flutter * 0.8, roll=-2, yaw=10)
    pose.neck(pitch=-12)
    pose.head(pitch=-28 + flutter, yaw=-6)
    pose.jaw(open=5)
    pose.foot("L", x=-0.03, y=-0.34, z=0.30, pitch=26, toe=6)
    pose.foot("R", x=-0.02, y=0.72 + flutter * 0.01, z=0.20, pitch=82, toe=-16)
    pose.shoulder("L", up=0, forward=-16)
    pose.arm("L", swing=-66 + flutter * 3, spread=26, twist=-10, elbow=16)
    pose.hand("L", bend=16 + flutter * 5)
    pose.fingers("L", curl=20, fan=8)
    pose.shoulder("R", up=0, forward=-12)
    pose.arm("R", swing=-52 + flutter * 3, spread=30, twist=-10, elbow=20)
    pose.hand("R", bend=14 - flutter * 5)
    pose.fingers("R", curl=24, fan=8)


def surf(t, pose):
    """Side-on with bent knees, on a shield, a wolf or a sheet of ice."""
    lean = sway(t, 1.0)
    late = sway(t, 1.0, 1, -0.12)
    pose.hips(y=0.03, z=-0.23 + sway(t, 0.012, 2), pitch=10, roll=lean * 3, yaw=-52)
    pose.spine(pitch=9, roll=-lean * 2.5, yaw=9)
    pose.chest(pitch=9, roll=-lean * 3, yaw=16)
    pose.neck(pitch=-2, yaw=12)
    pose.head(pitch=-8, roll=-lean * 1.5, yaw=20)
    pose.jaw(open=2)
    pose.foot("L", x=-0.07, y=-0.32, yaw=-34, knee_out=0.08)
    pose.foot("R", x=-0.05, y=0.30, yaw=62, knee_out=0.15)
    pose.shoulder("L", up=10)
    pose.arm("L", swing=28 + late * 5, spread=66 + late * 9, twist=0, elbow=30 - late * 6)
    pose.hand("L", bend=-14 - late * 6)
    pose.fingers("L", curl=14, fan=11, thumb=-4)
    pose.shoulder("R", up=10)
    pose.arm("R", swing=-24 + late * 4, spread=62 - late * 9, twist=0, elbow=36 + late * 6)
    pose.hand("R", bend=-10 + late * 6)
    pose.fingers("R", curl=18, fan=10, thumb=-2)
