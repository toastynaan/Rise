"""Puts the rendered frames of an explosion and a splash into one texture array.

    python3 tools/make_effects.py /folder/with/the/frames

The frames come from art_source/effects/render_gas.py and render_splash.py. The result is
assets/textures/effects.png: 24 tiles on top of each other, twelve for each sheet, in the
order of SHEETS. shaders/psx/sprites.gdshaderinc reads it. Needs numpy and pillow.

Red is heat (gas) or light (liquid), green is lit smoke or wet gleam, alpha is cover.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

SIZE = 128
FRAMES = 12
# name: the part of the picture that is used, as left, top, right, bottom shares
SHEETS = {"blast": (0.0, 0.0, 1.0, 1.0), "splash": (0.0, 0.0, 1.0, 1.0)}
OUT = Path(__file__).resolve().parent.parent / "assets" / "textures" / "effects.png"


def read(path):
    image = Image.open(path)
    raw = np.asarray(image.convert("RGBA"), dtype=np.float64) / 255.0
    raw[..., :3] *= raw[..., 3:]
    return raw


def calm(raw):
    """Takes out single pixels that the renderer got wrong."""
    layers = [Image.fromarray((np.clip(raw[..., n], 0.0, 1.0) * 255.0).astype(np.uint8)) for n in range(4)]
    return np.stack([np.asarray(layer.filter(ImageFilter.MedianFilter(3)), dtype=np.float64) / 255.0 for layer in layers], axis=-1)


def fade_border(tile):
    """Smoke that left the picture would end in a straight line."""
    far = np.abs(np.linspace(-1.0, 1.0, SIZE))
    edge = np.clip((1.0 - np.maximum(far[:, None], far[None, :])) / 0.24, 0.0, 1.0)
    return tile * (edge * edge * (3.0 - 2.0 * edge))[..., None]


def cut(raw, part):
    high, wide = raw.shape[:2]
    left, top, right, bottom = part
    raw = raw[int(top * high):int(bottom * high), int(left * wide):int(right * wide)]
    layers = [Image.fromarray(raw[..., n].astype(np.float32)).resize((SIZE, SIZE), Image.BOX) for n in range(4)]
    return np.stack([np.asarray(layer) for layer in layers], axis=-1)


def main():
    folder = Path(sys.argv[1])
    rows = []
    for name, part in SHEETS.items():
        frames = [read(folder / ("%s_%02d.png" % (name, n))) for n in range(FRAMES)]
        if name == "blast":
            tiles = [fade_border(cut(calm(frame), part)) for frame in frames]
        else:
            tiles = [cut(frame, part) for frame in frames]
        sheet = np.concatenate(tiles)
        for channel in (0, 1):
            lit = sheet[..., channel][sheet[..., 3] > 0.05]
            sheet[..., channel] /= max(np.percentile(lit, 98.5), 0.05)
        rows.append(sheet)
    done = (np.clip(np.concatenate(rows), 0.0, 1.0) * 255.0).round().astype(np.uint8)
    # Nothing at all touches the border of a tile, or a card would show its edge.
    for n in range(len(SHEETS) * FRAMES):
        done[n * SIZE, :, 3] = done[(n + 1) * SIZE - 1, :, 3] = 0
    done[:, 0, 3] = done[:, -1, 3] = 0
    Image.fromarray(done, "RGBA").save(OUT, optimize=True)
    print("wrote", OUT, done.shape)


main()
