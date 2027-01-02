"""The picture on the snowboard: a night sky over ice mountains, and a splash of
ice that climbs from the tail. Painted in flat shapes, from far to near.

Across it is as wide as the widest place of the board, and the nose is on top.
"""
import os
import random

import bpy
import numpy as np

import board
from sheet_paint import inside

SIZE = (320, 1600)
HIGH = board.LENGTH
WIDE = board.TIP * 2.0
NIGHT, DUSK = "141731", "2A3566"
SNOW, ICE, SHADE, DEEP, INK = "E3F0FF", "9CC6F7", "4F7FCB", "2E4583", "0F1126"


def _rgb(code):
    return np.array([int(code[n:n + 2], 16) / 255.0 for n in (0, 2, 4)], np.float32)


class Canvas:
    """Measured in meters from the left border and from the nose down."""

    def __init__(self):
        across = (np.arange(SIZE[0]) + 0.5) / SIZE[0] * WIDE
        down = (np.arange(SIZE[1]) + 0.5) / SIZE[1] * HIGH
        self.x, self.y = np.meshgrid(across.astype(np.float32), down.astype(np.float32))
        share = np.clip((self.y - 0.1) / 0.75, 0.0, 1.0)[:, :, None]
        self.color = _rgb(NIGHT) * (1.0 - share) + _rgb(DUSK) * share

    def fill(self, points, code):
        self.color[inside(self.x, self.y, points)] = _rgb(code)


def _peak(canvas, luck, x, top, half, foot, tones):
    """One mountain: a dark side, a lit side and a cap of snow."""
    lit, dark, snow = tones
    left, right = x - half * luck.uniform(0.9, 1.1), x + half * luck.uniform(0.9, 1.1)
    bend = x + half * luck.uniform(-0.15, 0.10)
    canvas.fill([(x, top), (right, foot), (left, foot)], dark)
    canvas.fill([(x, top), (bend, top + (foot - top) * 0.45), (bend - half * 0.25, foot), (left, foot)], lit)
    deep = (foot - top) * luck.uniform(0.30, 0.42)
    spread = half * deep / (foot - top)
    canvas.fill([
        (x, top), (x + spread, top + deep), (x + spread * 0.55, top + deep * 0.72), (x + spread * 0.2, top + deep * 1.15), (x - spread * 0.15, top + deep * 0.70),
        (x - spread * 0.55, top + deep * 1.10), (x - spread, top + deep)], snow)


def _shards(canvas, luck, foot, count, reach, code):
    """Long splinters that all point up the board, a little apart."""
    for n in range(count):
        x = WIDE * (n + luck.uniform(0.1, 0.9)) / count
        half = luck.uniform(0.012, 0.030)
        high = reach * luck.uniform(0.45, 1.0)
        lean = (x / WIDE - 0.5) * 0.10 + luck.uniform(-0.02, 0.02)
        canvas.fill([(x - half, foot), (x + lean, foot - high), (x + half, foot)], code)


def draw(folder):
    luck = random.Random(14)
    canvas = Canvas()
    for n in range(26):
        x, y, r = luck.uniform(0.03, WIDE - 0.03), luck.uniform(0.06, 0.52), luck.choice((0.0018, 0.0026, 0.0042))
        canvas.fill([(x, y - r * 1.6), (x + r, y), (x, y + r * 1.6), (x - r, y)], SNOW)
    for x, top, half in ((0.03, 0.56, 0.13), (0.28, 0.52, 0.14), (0.16, 0.60, 0.13)):
        _peak(canvas, luck, x, top, half, 0.86, (DEEP, "24356C", SHADE))
    for x, top, half in ((0.10, 0.50, 0.15), (0.235, 0.63, 0.13)):
        _peak(canvas, luck, x, top, half, 0.94, (SHADE, DEEP, SNOW))
    _peak(canvas, luck, 0.045, 0.73, 0.11, 0.98, (ICE, SHADE, SNOW))
    canvas.fill([(0.0, 0.93), (0.07, 0.89), (0.13, 0.95), (0.21, 0.90), (WIDE, 0.96), (WIDE, HIGH), (0.0, HIGH)], NIGHT)
    canvas.fill([(0.0, 1.00), (0.10, 0.965), (0.19, 1.01), (WIDE, 0.985), (WIDE, 1.03), (0.17, 1.045), (0.08, 1.005), (0.0, 1.04)], DEEP)
    _shards(canvas, luck, HIGH, 9, 0.44, DEEP)
    _shards(canvas, luck, HIGH, 8, 0.34, SHADE)
    _shards(canvas, luck, HIGH, 8, 0.25, ICE)
    _shards(canvas, luck, HIGH, 7, 0.15, SNOW)
    _save(os.path.join(folder, "snowbound_board.png"), canvas.color)


def _save(path, color):
    height, width = color.shape[:2]
    picture = np.ones((height, width, 4), np.float32)
    picture[:, :, :3] = color
    image = bpy.data.images.new("board", width, height, alpha=False, float_buffer=False)
    # Blender counts rows from the bottom.
    image.pixels.foreach_set(picture[::-1].ravel())
    image.filepath_raw = path
    image.file_format = "PNG"
    image.save()
    bpy.data.images.remove(image)
    print("drawn", os.path.basename(path), width, height)
