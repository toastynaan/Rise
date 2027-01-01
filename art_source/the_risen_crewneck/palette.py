"""Colours of the Risen, as sRGB hex. Every face of the model takes one.

The fourth number of a face colour says what the face is made of. The Godot
shader (shaders/the_risen.gdshader) reads it to choose how shiny it is.
"""

CLOTH, RUBBER, BONE, METAL = 0.0, 0.33, 0.66, 1.0

COLORS = {
    "bone": ("D3C8B8", BONE),
    "bone_dark": ("93877D", BONE),
    "bone_ink": ("1B151B", CLOTH),
    "sweater": ("322D2E", CLOTH),
    "sweater_rib": ("242021", CLOTH),
    "sweater_inside": ("110F10", CLOTH),
    "trousers": ("66503F", CLOTH),
    "trousers_dark": ("4C3B30", CLOTH),
    "shirt": ("D6CFCB", CLOTH),
    "sneaker": ("E9E4DD", RUBBER),
    "sneaker_seam": ("BDB4AC", RUBBER),
    "sole": ("D9D1C7", RUBBER),
    "outsole": ("3B3538", RUBBER),
    "silver": ("C6CAD4", METAL),
}


def rgba(name, shade=1.0):
    """The colour as four numbers from 0 to 1, still in sRGB."""
    code, stuff = COLORS[name]
    parts = [min(int(code[n:n + 2], 16) / 255.0 * shade, 1.0) for n in (0, 2, 4)]
    return (*parts, stuff)
