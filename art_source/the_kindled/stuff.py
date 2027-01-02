"""Colours of the Kindled, as sRGB hex, and what each thing is made of.

Flames, eyes and the emblem have no colour here. They take the colour of Fire
in the game. See scripts/characters/kindled/.

The fourth number of a vertex colour says what the surface is. The shader
(shaders/the_kindled.gdshader) reads it.
"""

SKIN, WRAP, MANTLE, ROBE = 0.0, 0.33, 0.66, 1.0

COLORS = {
    "skin": ("0B0910", SKIN),
    "trousers": ("15141F", SKIN),
    "wrap": ("8BA2BE", WRAP),
    "wrap_dark": ("5F7594", WRAP),
    "mantle": ("25263F", MANTLE),
    "mantle_edge": ("43548F", MANTLE),
    "robe": ("1F2038", ROBE),
    "robe_edge": ("3A4A82", ROBE),
}


def rgba(name):
    code, stuff = COLORS[name]
    return (*(int(code[n:n + 2], 16) / 255.0 for n in (0, 2, 4)), stuff)


def mix(one, other, share):
    """A colour between two of the same stuff. `share` 0 is the first."""
    share = min(max(share, 0.0), 1.0)
    a, b = rgba(one), rgba(other)
    return (*(x + (y - x) * share for x, y in zip(a[:3], b[:3])), a[3])
