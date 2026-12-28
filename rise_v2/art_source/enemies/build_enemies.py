"""Builds the bodies of the swarm, one .glb each. Run it without a window:

    cd art_source/enemies
    /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python build_enemies.py
    ... --python build_enemies.py -- crystalback ghoul      only these

The Goblin has its own file, goblin.py. After this, let Godot import them.
"""
import importlib
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

FLOORS = ["floor_1", "floor_2", "floor_3", "floor_4", "floor_5", "floor_6"]

wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for floor in FLOORS:
    if not os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)), floor + ".py")):
        continue
    for build in importlib.import_module(floor).BODIES:
        if not wanted or build.__name__ in wanted:
            build().save(keep_blend=False)
