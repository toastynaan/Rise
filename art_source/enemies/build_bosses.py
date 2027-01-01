"""Builds the bodies of the bosses, one .glb each. Run it without a window:

    cd art_source/enemies
    /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python build_bosses.py
    ... --python build_bosses.py -- vharoth      only this one
"""
import importlib
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

FILES = ["boss_1_aldren", "boss_2_halvard", "boss_3_ghorrad", "boss_4_veyra", "boss_5_vharoth", "boss_6_risen"]

wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for file in FILES:
    if not wanted or any(name in file for name in wanted):
        for build in importlib.import_module(file).BOSSES:
            build().save()
