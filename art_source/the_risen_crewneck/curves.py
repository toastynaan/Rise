"""Smooth curves through a few points. Time runs from 0 to 1 over a clip.

A curve never swings past its points, so a foot that should stay on the
ground does. Overshoot has to be written into the points.
"""
import math


def sway(t, amount, turns=1, shift=0.0):
    """A wave. It starts at zero and rises. `shift` is a share of one turn."""
    return amount * math.sin(math.tau * (t * turns + shift))


def cycle(t, points):
    """A looping curve. `points` is [(time, value), ...] with times below 1."""
    before = [(time - 1.0, value) for time, value in points]
    after = [(time + 1.0, value) for time, value in points]
    return _through(t % 1.0, before + list(points) + after)


def keys(t, points):
    """A curve that is played once and holds its first and last value."""
    return _through(min(max(t, points[0][0]), points[-1][0]), points)


def _through(t, points):
    for n in range(len(points) - 1):
        if t <= points[n + 1][0]:
            break
    (x0, y0), (x1, y1) = points[n], points[n + 1]
    width = x1 - x0
    share = (t - x0) / width
    m0, m1 = _slope(points, n) * width, _slope(points, n + 1) * width
    s2, s3 = share * share, share * share * share
    return (2 * s3 - 3 * s2 + 1) * y0 + (s3 - 2 * s2 + share) * m0 + (3 * s2 - 2 * s3) * y1 + (s3 - s2) * m1


def _slope(points, n):
    if n == 0 or n == len(points) - 1:
        return 0.0
    (xa, ya), (xb, yb), (xc, yc) = points[n - 1], points[n], points[n + 1]
    before, after = (yb - ya) / (xb - xa), (yc - yb) / (xc - xb)
    if before * after <= 0.0:
        return 0.0
    return 2.0 * before * after / (before + after)
