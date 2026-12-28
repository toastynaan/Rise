"""Standing and running. `t` runs from 0 to 1 over the clip."""
from curves import cycle, keys, sway


def idle(t, pose):
    """Relaxed, weight on one leg. The breath moves chest, shoulders and arms
    one after another, and the fingers never quite rest."""
    _stand(pose, x=-0.028 + sway(t, 0.008), z=-0.022 + sway(t, 0.003, 2, 0.6))
    breath = sway(t, 1.0, 2)
    late = sway(t, 1.0, 2, -0.08)
    pose.spine(pitch=3 + breath * 0.5, roll=2.6, yaw=2)
    pose.chest(pitch=5 - breath * 1.6, roll=3.2 + sway(t, 0.6), yaw=3 + sway(t, 1.2))
    pose.neck(pitch=9 + late * 0.6, roll=-1.5)
    pose.head(pitch=-9 + late * 0.9, roll=-2.5 + sway(t, 1.0, 1, 0.3), yaw=-4 + sway(t, 3.0, 1, 0.1))
    pose.jaw(open=0.6 + breath * 0.5)
    for letter, shift in (("L", 0.0), ("R", 0.04)):
        lift = sway(t, 1.0, 2, -0.05 - shift)
        pose.shoulder(letter, up=-3 + lift * 1.6, forward=4)
        pose.arm(letter, swing=1 + lift * 1.2, spread=21 + lift * 0.8, twist=16, elbow=20 + sway(t, 1.4, 2, -0.15 - shift))
        pose.hand(letter, bend=6 + sway(t, 2.0, 2, -0.22 - shift), turn=4)
        _idle_fingers(pose, letter, t, shift)


def _stand(pose, x=-0.028, z=-0.022):
    """The feet stay put in every standing clip."""
    pose.hips(x=x, y=0.01, z=z, pitch=-2, roll=-4.0, yaw=-3)
    pose.foot("R", x=0.035, y=0.02, yaw=14)
    pose.foot("L", x=0.075, y=-0.055, yaw=20, knee_out=0.05)


def _idle_fingers(pose, letter, t, shift):
    drift = {name: sway(t, 4.0, 1, shift + n * 0.17) for n, name in enumerate(["index", "middle", "ring", "little"])}
    drift["index"] -= 8
    pose.fingers(letter, curl=24, fan=2, thumb=10, each=drift)


# ---------------------------------------------------------------- Running

RUN_FOOT = {
    "y": [(0.00, -0.30), (0.05, -0.09), (0.10, 0.12), (0.15, 0.33), (0.20, 0.53), (0.27, 0.68), (0.37, 0.60), (0.49, 0.16), (0.61, -0.24), (0.73, -0.50), (0.85, -0.56), (0.94, -0.44)],
    "z": [(0.00, 0.0), (0.05, 0.0), (0.10, 0.0), (0.15, 0.0), (0.20, 0.015), (0.27, 0.17), (0.37, 0.40), (0.49, 0.42), (0.61, 0.33), (0.73, 0.22), (0.85, 0.12), (0.94, 0.045)],
    "pitch": [(0.00, 2), (0.05, 4), (0.10, 14), (0.15, 34), (0.20, 60), (0.27, 88), (0.37, 100), (0.49, 72), (0.61, 30), (0.73, 4), (0.85, -10), (0.94, -6)],
    "toe": [(0.00, 6), (0.05, 4), (0.10, 14), (0.15, 32), (0.20, 44), (0.27, 4), (0.37, -10), (0.49, -6), (0.73, 8), (0.94, 14)],
}
JOG_FOOT = {
    "y": [(0.00, -0.24), (0.08, -0.05), (0.16, 0.14), (0.25, 0.35), (0.33, 0.48), (0.44, 0.40), (0.56, 0.10), (0.68, -0.18), (0.80, -0.36), (0.92, -0.35)],
    "z": [(0.00, 0.0), (0.08, 0.0), (0.16, 0.0), (0.25, 0.0), (0.33, 0.07), (0.44, 0.19), (0.56, 0.20), (0.68, 0.15), (0.80, 0.09), (0.92, 0.03)],
    "pitch": [(0.00, -10), (0.08, 0), (0.16, 10), (0.25, 38), (0.33, 62), (0.44, 66), (0.56, 42), (0.68, 14), (0.80, -8), (0.92, -16)],
    "toe": [(0.00, 10), (0.08, 0), (0.16, 10), (0.25, 34), (0.33, 14), (0.44, -6), (0.68, 4), (0.92, 14)],
}


def _step(pose, letter, t, table, x, yaw):
    pose.foot(letter, x=x, yaw=yaw, **{name: cycle(t, points) for name, points in table.items()})


def run(t, pose):
    """A hard forward run at 7.5 m/s. The left foot lands at 0, the right at
    0.5. Hips lead, chest and arms answer, head and hands come last."""
    _step(pose, "L", t, RUN_FOOT, -0.050, 3)
    _step(pose, "R", t + 0.5, RUN_FOOT, -0.050, 3)
    swing = sway(t, 1.0, 1, 0.25)
    late = sway(t, 1.0, 1, 0.21)
    drop = sway(t, 1.0, 1, 0.12)
    bounce = cycle(t * 2, [(0.0, -0.070), (0.17, -0.100), (0.40, -0.060), (0.68, 0.000), (0.88, -0.030)])
    jolt = cycle(t * 2, [(0.0, -1.0), (0.22, 3.5), (0.55, 0.0), (0.80, -2.0)])
    pose.hips(z=bounce, y=0.02, x=drop * 0.012, pitch=15 + jolt * 0.5, roll=-drop * 4.5, yaw=-swing * 12)
    pose.spine(pitch=9 + jolt * 0.5, roll=drop * 3.0, yaw=swing * 11)
    pose.chest(pitch=9 + jolt * 0.7, roll=drop * 2.5, yaw=late * 15)
    pose.neck(pitch=-3 - jolt * 0.4, yaw=-late * 6)
    pose.head(pitch=-15 - jolt * 0.9, roll=-drop * 1.5, yaw=-late * 8)
    pose.jaw(open=3 + jolt * 0.8)
    _run_arm(pose, "L", t)
    _run_arm(pose, "R", t + 0.5)


def _run_arm(pose, letter, t):
    """Behind the body when its own foot lands, and open there. In front the
    elbow closes and the hand crosses toward the middle."""
    swing = cycle(t, [(0.02, -58), (0.27, -12), (0.50, 38), (0.77, -8)])
    elbow = cycle(t, [(0.05, 46), (0.28, 78), (0.53, 98), (0.78, 74)])
    pose.shoulder(letter, up=2 + sway(t, 3, 2), forward=swing * 0.18)
    pose.arm(letter, swing=swing, spread=cycle(t, [(0.02, 24), (0.50, 15)]), twist=cycle(t, [(0.02, 8), (0.50, 34)]), elbow=elbow)
    pose.hand(letter, bend=cycle(t, [(0.12, -16), (0.36, 14), (0.62, 18), (0.86, -10)]), turn=8)
    pose.fingers(letter, curl=cycle(t, [(0.08, 24), (0.54, 58)]), fan=cycle(t, [(0.08, 7), (0.54, 0)]), thumb=22)


def jog(t, pose):
    """The same run with less in it, for a player slowed by a crowd."""
    _step(pose, "L", t, JOG_FOOT, -0.030, 6)
    _step(pose, "R", t + 0.5, JOG_FOOT, -0.030, 6)
    swing = sway(t, 1.0, 1, 0.25)
    late = sway(t, 1.0, 1, 0.20)
    drop = sway(t, 1.0, 1, 0.10)
    bounce = cycle(t * 2, [(0.0, -0.045), (0.20, -0.070), (0.50, -0.035), (0.75, -0.012)])
    jolt = cycle(t * 2, [(0.0, -0.5), (0.25, 2.0), (0.60, 0.0), (0.85, -1.0)])
    pose.hips(z=bounce, y=0.01, x=drop * 0.018, pitch=5 + jolt * 0.4, roll=-drop * 4.5, yaw=-swing * 8)
    pose.spine(pitch=5 + jolt * 0.4, roll=drop * 3.0, yaw=swing * 7)
    pose.chest(pitch=6 + jolt * 0.6, roll=drop * 2.0, yaw=late * 9)
    pose.neck(pitch=2 - jolt * 0.3, yaw=-late * 4)
    pose.head(pitch=-10 - jolt * 0.7, yaw=-late * 5)
    pose.jaw(open=1.5 + jolt * 0.4)
    for letter, time in (("L", t), ("R", t + 0.5)):
        forward = cycle(time, [(0.02, -34), (0.27, -8), (0.50, 22), (0.77, -6)])
        pose.shoulder(letter, up=0, forward=forward * 0.15)
        pose.arm(letter, swing=forward, spread=17, twist=18, elbow=cycle(time, [(0.05, 34), (0.52, 66)]))
        pose.hand(letter, bend=cycle(time, [(0.15, -10), (0.65, 12)]), turn=6)
        pose.fingers(letter, curl=cycle(time, [(0.10, 24), (0.55, 42)]), fan=3, thumb=16)


# ---------------------------------------------------------------- Fidgets


def fidget_neck(t, pose):
    """Rolls the shoulders and cracks his neck, left and then right."""
    idle(t * 0.5, pose)
    tilt = keys(t, [(0.0, -2.5), (0.16, 6), (0.30, 27), (0.36, 31), (0.46, 24), (0.62, -22), (0.70, -33), (0.76, -29), (1.0, -2.5)])
    roll = keys(t, [(0.0, 0), (0.18, 8), (0.40, -3), (0.62, 6), (0.80, -4), (1.0, 0)])
    pose.neck(pitch=9, roll=tilt * 0.4)
    pose.head(pitch=-7 + abs(tilt) * 0.12, roll=tilt * 0.6, yaw=-4 - tilt * 0.35)
    pose.jaw(open=keys(t, [(0.0, 0.6), (0.33, 0.6), (0.37, 6), (0.46, 0.6), (0.68, 0.6), (0.72, 7), (0.82, 0.6), (1.0, 0.6)]))
    pose.chest(pitch=5 - roll * 0.4, roll=3.2 - tilt * 0.10, yaw=3)
    pose.shoulder("L", up=-3 + roll * 1.4 - tilt * 0.12, forward=4 - roll * 0.7)
    pose.shoulder("R", up=-3 + roll * 1.4 + tilt * 0.12, forward=4 - roll * 0.7)


def fidget_hand(t, pose):
    """Lifts his right hand, still not used to it being bone, and closes it
    finger by finger."""
    idle(t * 0.5, pose)
    up = keys(t, [(0.0, 0), (0.05, -0.03), (0.24, 1.04), (0.30, 1.0), (0.78, 1.0), (0.97, 0.0), (1.0, 0)])
    mix = lambda low, high: low + (high - low) * up
    pose.shoulder("R", up=mix(-3, 2), forward=mix(4, 12))
    pose.arm("R", swing=mix(1, 26), spread=mix(21, 15), twist=mix(16, 30), elbow=mix(20, 108))
    pose.hand("R", bend=mix(6, 4) + keys(t, [(0.3, 0), (0.5, 10), (0.72, -6), (0.8, 0)]), turn=mix(4, -62) + keys(t, [(0.62, 0), (0.70, 16), (0.78, 0)]))
    close = lambda start: keys(t, [(start, 0), (start + 0.08, 52), (0.60, 58), (0.68, -10), (0.80, 0)])
    order = {"little": close(0.34), "ring": close(0.38), "middle": close(0.42), "index": close(0.46) - 8}
    pose.fingers("R", curl=mix(24, 14), fan=mix(2, 5), thumb=10 + close(0.50) * 0.6, each=order)
    pose.neck(pitch=mix(9, 13), roll=-1.5, yaw=mix(0, -8))
    pose.head(pitch=mix(-9, 6), roll=mix(-2.5, 5), yaw=mix(-4, -14))
    pose.chest(pitch=mix(5, 7), roll=3.2, yaw=mix(3, -2))
