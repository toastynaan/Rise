"""Builds everything of the Necromancy school that is a model, one .glb each:

    cd art_source/necromancy
    /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python build.py
    ... --python build.py -- raised_rogue skull      only these
    ... --python build.py -- out=/some/dir knight    into another folder, to look at first

raised.py has the three base summons, named.py the four with a name, and bones.py what
the attacks throw and raise. After this, let Godot import them.
"""
import os
import sys

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.normpath(os.path.join(HERE, "../enemies"))]

import body_kit  # noqa: E402

wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
folders = [word[4:] for word in wanted if word.startswith("out=")]
wanted = [word for word in wanted if not word.startswith("out=")]
body_kit.GAME_FOLDER = folders[0] if folders else os.path.normpath(os.path.join(HERE, "../../assets/characters/raised"))

import bones  # noqa: E402
import named  # noqa: E402
import raised  # noqa: E402

for build in raised.BODIES + named.BODIES:
    if not wanted or build.__name__ in wanted:
        build().save(keep_blend=False)
for build in bones.PROPS:
    if not wanted or build.__name__ in wanted:
        build()
