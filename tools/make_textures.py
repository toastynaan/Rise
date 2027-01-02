#!/usr/bin/env python3
"""Makes assets/textures/surfaces.png: every surface texture of the game.

The way PlayStation artists worked: a photo, its relief painted in as light and
shade, shrunk to 256 x 256 and cut down to 32 colours. The photos are public
domain (CC0) from ambientCG.com and are not in the repository. To build again:

    1. Download "<name>_1K-JPG.zip" from ambientcg.com for every name in LAYERS.
    2. Put the _Color, _Displacement and _AmbientOcclusion pictures in one folder.
    3. python3 tools/make_textures.py that_folder     (needs numpy and pillow)

Each tile holds no colour of its own, only how much lighter, darker, warmer or
colder each pixel is than the average. The shaders multiply it with the colours
of the floor's mood, so that every floor can use every tile. A pixel p stands
for the factor (2p)^2, and 0.5 changes nothing. See shaders/psx/surface.gdshaderinc,
which has the same order of layers.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

SIZE = 256
COLORS = 32
OUT = Path(__file__).resolve().parent.parent / "assets/textures/surfaces.png"

# name in the shader, photo, share of the photo used, contrast, colour kept,
# relief, and how dark it is in the gaps
LAYERS = [
    ("GRASS", "Grass004", 0.5, 0.8, 0.45, 0.7, 0.5),
    ("DIRT", "Ground103", 0.8, 1.05, 0.6, 1.0, 0.3),
    ("EARTH", "Ground106", 0.8, 0.85, 0.6, 1.0, 0.4),
    ("ROCK", "Rock030", 0.9, 1.1, 0.5, 1.3, 0.5),
    ("BARK", "Bark012", 0.8, 1.3, 0.5, 1.2, 0.7),
    ("BRICK", "Bricks108A", 1.0, 1.0, 0.7, 1.2, 0.85),
    ("FLAGS", "Tiles130", 1.0, 1.1, 0.7, 1.0, 0.8),
    ("PLANKS", "Planks023A", 1.0, 1.4, 0.7, 1.2, 0.7),
    ("CLOTH", "Fabric066", 0.5, 0.7, 0.2, 0.6, 0.2),
    ("LEATHER", "Leather033C", 0.5, 0.75, 0.5, 0.5, 0.2),
    ("METAL", "Metal064", 0.7, 0.55, 0.25, 0.6, 0.0),
    ("MOSS", "Moss002", 0.6, 1.2, 0.4, 0.8, 0.5),
    ("SLATE", "RoofingTiles003", 1.0, 1.0, 0.5, 1.0, 0.6),
    ("SNOW", "Snow006", 1.0, 1.3, 0.3, 1.2, 0.2),
    ("BASALT", "Rock035", 1.0, 0.6, 0.4, 1.0, 0.3),
    ("RUBBLE", "Ground110", 0.9, 0.65, 0.5, 0.8, 0.4),
    ("PLASTER", "Rock020", 1.0, 0.8, 0.4, 1.0, 0.3),
]


def read(path, share):
    picture = Image.open(path).convert("RGB")
    if picture.height * 2 == picture.width:
        # A photo of half the height is laid twice.
        tall = Image.new("RGB", (picture.width, picture.width))
        tall.paste(picture, (0, 0))
        tall.paste(picture, (0, picture.height))
        picture = tall
    side = int(picture.width * share)
    return picture.crop((0, 0, side, side))


def shrink(picture):
    return np.asarray(picture.resize((SIZE, SIZE), Image.LANCZOS), dtype=np.float64) / 255.0


def close_seam(tile, width=28):
    """A cut-out part of a photo does not repeat. Its edges are blended over."""
    for _ in range(2):
        rolled = np.roll(tile, SIZE // 2, axis=0)
        fade = np.clip(np.abs(np.arange(SIZE) - SIZE // 2) / width, 0.0, 1.0)[:, None, None]
        tile = (rolled * fade + tile * (1.0 - fade)).transpose(1, 0, 2)
    return tile


def make(folder, photo, share, contrast, hue, relief, gaps):
    light = shrink(read(folder / f"{photo}_Color.jpg", share)) ** 2.2
    high = shrink(read(folder / f"{photo}_Displacement.jpg", share)).mean(axis=2)
    # Light from the upper left, as if it was painted on.
    slope = (np.roll(high, 1, 0) - np.roll(high, -1, 0)) + (np.roll(high, 1, 1) - np.roll(high, -1, 1))
    slope = np.clip(slope / (np.abs(slope).std() * 4.0 + 1e-6), -1.0, 1.0)
    light = light * (1.0 - 0.34 * relief * slope)[:, :, None]
    low, top = np.percentile(high, 3), np.percentile(high, 45)
    light = light * (1.0 - gaps * (1.0 - np.clip((high - low) / (top - low + 1e-6), 0.0, 1.0)))[:, :, None]
    shade = folder / f"{photo}_AmbientOcclusion.jpg"
    if shade.exists():
        light = light * (0.45 + 0.55 * shrink(read(shade, share)))
    if share < 1.0:
        light = close_seam(light)
    gray = light.mean(axis=2, keepdims=True)
    light = gray + (light - gray) * hue
    # The large stains of a photo show as a grid once a tile repeats.
    factor = light / light.reshape(-1, 3).mean(axis=0)
    wide = np.asarray(Image.fromarray((np.tile(factor.mean(axis=2), (3, 3)) * 80).clip(0, 255).astype(np.uint8)).resize((12, 12), Image.BOX).resize((SIZE * 3, SIZE * 3), Image.BICUBIC), dtype=np.float64) / 80.0
    wide = np.clip(wide, 0.25, 4.0)
    factor = factor / (wide[SIZE:SIZE * 2, SIZE:SIZE * 2, None] ** 0.6)
    factor = np.clip(factor, 0.02, 4.0) ** contrast
    factor /= factor.mean()
    tile = Image.fromarray((np.sqrt(np.clip(factor, 0.0, 4.0)) * 127.5).round().astype(np.uint8))
    return tile.quantize(COLORS, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")


def main():
    folder = Path(sys.argv[1])
    sheet = Image.new("RGB", (SIZE, SIZE * len(LAYERS)))
    for number, (name, *facts) in enumerate(LAYERS):
        sheet.paste(make(folder, *facts), (0, number * SIZE))
        print(number, name)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT)


if __name__ == "__main__":
    main()
