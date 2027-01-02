"""Colours of the Snowbound, as sRGB hex, and what each thing is made of. They are
the seven colours of the reference picture: white, three blues, ink and plum.

The fourth number of a vertex colour says what the surface is. The shader
(shaders/snowbound/snowbound_body.gdshader) reads it.
"""

CLOTH, LEATHER, SHEET, BOARD = 0.0, 0.33, 0.66, 1.0

COLORS = {
    "jacket": ("1B1D31", CLOTH),
    "trousers": ("20233A", CLOTH),
    "trousers_low": ("2C304E", CLOTH),
    "glove": ("2B2C45", LEATHER),
    "glove_cuff": ("4A4D6E", LEATHER),
    "boot": ("565A7C", LEATHER),
    "boot_dark": ("343652", LEATHER),
    "boot_toe": ("6F7498", LEATHER),
    "sole": ("23243A", LEATHER),
    "lace": ("A9B4D6", LEATHER),
    "strap": ("15172B", LEATHER),
    "buckle": ("8FA9D8", LEATHER),
    "board": ("FFFFFF", BOARD),
    "board_edge": ("B9D6FA", LEATHER),
}
## The sheet is white on the head and takes the colour of ice on the way down.
SHEET_TONES = [(0.40, "5F8CD3"), (0.66, "7BA6E4"), (0.95, "A3C5F2"), (1.30, "CBE0FA"), (1.60, "E6F1FF"), (1.95, "F4F9FF")]


def _rgb(code):
    return tuple(int(code[n:n + 2], 16) / 255.0 for n in (0, 2, 4))


def rgba(name):
    code, stuff = COLORS[name]
    return (*_rgb(code), stuff)


def mix(one, other, share):
    share = min(max(share, 0.0), 1.0)
    a, b = rgba(one), rgba(other)
    return (*(x + (y - x) * share for x, y in zip(a[:3], b[:3])), a[3])


def sheet_tone(height):
    low = SHEET_TONES[0]
    for high in SHEET_TONES:
        if height <= high[0]:
            share = 0.0 if high[0] == low[0] else (height - low[0]) / (high[0] - low[0])
            return (*(x + (y - x) * share for x, y in zip(_rgb(low[1]), _rgb(high[1]))), SHEET)
        low = high
    return (*_rgb(low[1]), SHEET)
