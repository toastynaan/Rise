"""The two clips that are his alone. All others are the Risen's.

  slide-loop   riding the snowboard, in the place of the Risen's slide
  show-loop    standing with the board beside him, for the character screen
"""
from clips_ground import _idle_fingers, _stand
from curves import sway

## The top of the board, where the soles stand.
DECK = 0.036


def ride(t, pose):
    """Side-on, left foot ahead, deep in the knees. The front arm points the way
    and the back arm balances. He shakes with the ground."""
    shake = sway(t, 1.0, 3) * 0.6 + sway(t, 1.0, 5, 0.2) * 0.4
    lean = sway(t, 1.0)
    pose.hips(x=0.0, y=0.05, z=-0.300 + shake * 0.006, pitch=16 + shake * 0.6, roll=3, yaw=-64)
    pose.spine(pitch=12, roll=-3, yaw=10)
    pose.chest(pitch=10 - shake, roll=-4 + lean * 1.5, yaw=16)
    pose.neck(pitch=-4, yaw=14)
    pose.head(pitch=-10 + shake, roll=-2, yaw=22)
    pose.foot("L", x=-0.150, y=-0.215, z=DECK, yaw=-62, knee_out=0.06)
    pose.foot("R", x=-0.100, y=0.330, z=DECK, yaw=78, knee_out=0.10)
    pose.shoulder("L", up=8)
    pose.arm("L", swing=20 + lean * 4, spread=70 + shake * 2, twist=0, elbow=24 - shake * 3)
    pose.hand("L", bend=-10 + shake * 3)
    pose.fingers("L", curl=18, fan=9, thumb=0)
    pose.shoulder("R", up=12)
    pose.arm("R", swing=-30 - lean * 4, spread=66 - shake * 2, twist=0, elbow=44 + shake * 3)
    pose.hand("R", bend=-8 - shake * 3)
    pose.fingers("R", curl=22, fan=9, thumb=0)


def show(t, pose):
    """Relaxed, one hand on the edge of the board that stands at his left."""
    breath = sway(t, 1.0, 2)
    late = sway(t, 1.0, 2, -0.08)
    _stand(pose, x=-0.020 + sway(t, 0.005), z=-0.020 + sway(t, 0.003, 2, 0.6))
    pose.spine(pitch=2 + breath * 0.5, roll=2.0, yaw=1)
    pose.chest(pitch=3 - breath * 1.6, roll=2.6 + sway(t, 0.5), yaw=1 + sway(t, 1.0))
    pose.neck(pitch=6 + late * 0.6, roll=-1.5)
    pose.head(pitch=-7 + late * 0.9, roll=-3.0 + sway(t, 1.2, 1, 0.3), yaw=-2 + sway(t, 3.5, 1, 0.1))
    lift = sway(t, 1.0, 2, -0.05)
    pose.shoulder("R", up=-3 + lift * 1.6, forward=4)
    pose.arm("R", swing=1 + lift * 1.2, spread=19 + lift * 0.8, twist=16, elbow=18 + sway(t, 1.4, 2, -0.15))
    pose.hand("R", bend=6, turn=4)
    _idle_fingers(pose, "R", t, 0.04)
    pose.shoulder("L", up=0, forward=8)
    pose.arm("L", swing=14 + lift * 0.4, spread=34, twist=4, elbow=34)
    pose.hand("L", bend=8, turn=10)
    pose.fingers("L", curl=46, fan=2, thumb=26)
