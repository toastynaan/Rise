"""Draws lines as distances. Every pixel of such a picture says how far it is
from the nearest line, in meters, so the game can draw it sharp at any size, and
let it glow.
"""
import math
import os

import bpy
import numpy as np


class Sheet:
    """A picture of `size` pixels that shows `left..right` by `top..low` meters."""

    def __init__(self, size, left, right, top, low):
        self.size = size
        across = left + (np.arange(size[0]) + 0.5) / size[0] * (right - left)
        down = top + (np.arange(size[1]) + 0.5) / size[1] * (low - top)
        self.x, self.y = np.meshgrid(across.astype(np.float32), down.astype(np.float32))
        self.far = np.full(self.x.shape, 9.0, np.float32)

    def line(self, points, half=0.0, closed=False):
        """A line through `points`. `half` is half its width: one number, or one
        for each point."""
        points = list(points) + ([points[0]] if closed else [])
        widths = half if isinstance(half, (list, tuple)) else [half] * len(points)
        reach = 0.09
        for (x0, y0), (x1, y1), w0, w1 in zip(points, points[1:], widths, widths[1:]):
            # Only the part of the picture that this piece can reach.
            rows = np.where((self.y[:, 0] > min(y0, y1) - reach) & (self.y[:, 0] < max(y0, y1) + reach))[0]
            cols = np.where((self.x[0] > min(x0, x1) - reach) & (self.x[0] < max(x0, x1) + reach))[0]
            if len(rows) == 0 or len(cols) == 0:
                continue
            part = np.s_[rows[0]:rows[-1] + 1, cols[0]:cols[-1] + 1]
            px, py = self.x[part] - x0, self.y[part] - y0
            dx, dy = x1 - x0, y1 - y0
            share = np.clip((px * dx + py * dy) / max(dx * dx + dy * dy, 1e-12), 0.0, 1.0)
            away = np.hypot(px - share * dx, py - share * dy) - (w0 + (w1 - w0) * share)
            self.far[part] = np.minimum(self.far[part], away)

    def as_numbers(self, reach):
        """From 0 (`reach` meters inside) over 0.5 (the edge) to 1 (outside)."""
        return np.clip(self.far / reach * 0.5 + 0.5, 0.0, 1.0)


def circle(x, y, radius, start=0.0, end=360.0, steps=40):
    """Degrees: 0 is to the right, 90 up."""
    return [(x + math.cos(math.radians(start + (end - start) * n / steps)) * radius, y + math.sin(math.radians(start + (end - start) * n / steps)) * radius) for n in range(steps + 1)]


def curve(points, steps=10):
    """A soft line through all points."""
    path = [points[0], *points, points[-1]]
    result = []
    for n in range(1, len(path) - 2):
        p, a, b, q = path[n - 1:n + 3]
        for k in range(steps):
            t = k / steps
            result.append(tuple(0.5 * (2 * a[i] + (b[i] - p[i]) * t + (2 * p[i] - 5 * a[i] + 4 * b[i] - q[i]) * t * t + (3 * a[i] - p[i] - 3 * b[i] + q[i]) * t ** 3) for i in (0, 1)))
    return result + [points[-1]]


def curl(x, y, radius, start, turns, steps=34, closes=0.72):
    """A line that winds into its own middle. It starts `radius` away."""
    return [(x + math.cos(math.radians(start + 360.0 * turns * n / steps)) * radius * (1.0 - closes * n / steps), y + math.sin(math.radians(start + 360.0 * turns * n / steps)) * radius * (1.0 - closes * n / steps)) for n in range(steps + 1)]


def save(path, red, green=None, blue=None):
    height, width = red.shape
    picture = np.ones((height, width, 4), np.float32)
    for n, layer in enumerate((red, green, blue)):
        picture[:, :, n] = 0.0 if layer is None else layer
    image = bpy.data.images.new("sheet", width, height, alpha=False, float_buffer=False)
    image.colorspace_settings.name = "Non-Color"
    # Blender counts rows from the bottom.
    image.pixels.foreach_set(picture[::-1].ravel())
    image.filepath_raw = path
    image.file_format = "PNG"
    image.save()
    bpy.data.images.remove(image)
    print("drawn", os.path.basename(path), width, height)
