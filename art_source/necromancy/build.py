"""Builds everything of the Necromancy school that is a model, one .glb each:

    cd art_source/necromancy
    /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python build.py
    ... --python build.py -- raised_rogue skull      only these

raised.py has the three summons, bones.py what the attacks throw and raise. The
shapes come from art_source/enemies/body_kit.py. After this, let Godot import them.
"""
import os
import sys

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.normpath(os.path.join(HERE, "../enemies"))]

import body_kit  # noqa: E402

body_kit.GAME_FOLDER = os.path.normpath(os.path.join(HERE, "../../assets/characters/raised"))

import bones  # noqa: E402
import raised  # noqa: E402

wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for build in raised.BODIES:
    if not wanted or build.__name__ in wanted:
        build().save(keep_blend=False)
for build in bones.PROPS:
    if not wanted or build.__name__ in wanted:
        build()
