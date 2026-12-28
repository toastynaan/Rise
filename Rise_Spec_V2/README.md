# Rise: specs, version 2

**Date:** 28 December 2026. Start here.

This folder wins over everything older: `../Rise_Prototype_Spec/` (docs 00 to 12) and `../Rise_Design_Document/` (the vision). Numbers carry on from the old folder, so "doc 12" is there and "doc 15" is here.

## The game

Rise is a roguelike in third person, in the spirit of Megabonk, with destruction, slicing and blood. A skeleton gets a second chance from the dungeon and is put on its first floor. He goes down, floor by floor, to the core at the bottom.

- **The player's hands do the moving:** running, jumping, sliding, and one dash. Attacks fire by themselves, apart from one class skill.
- **The player's choices make the build:** schools, moves, classes, stats and finds.
- **Other adventurers are fights with personality and loot.** There is no race against them.
- **The story is loose on purpose.** Do not build rules on it.
- **Game feel is everything.**

## The specs

| Doc | For |
|---|---|
| [13 Design principles](13_DESIGN_PRINCIPLES.md) | Everyone. The designer's eight rules |
| [14 Art style](14_ART_STYLE.md) | Everyone who makes something the player sees |
| [15 Level design](15_LEVEL_DESIGN.md) | The level chat |
| [16 Characters](16_CHARACTERS.md) | The characters chat |
| [17 Movement](17_MOVEMENT.md) | The movement chat |

**Not written yet:** UI and feedback. The goal of a floor and its reward.

## What still holds in the old folder

| Doc | Trust it? | Watch out for |
|---|---|---|
| 00 Readme | Partly | The decisions table is old in places: there are six stats now, not four, and art has started |
| 01 Player, camera, controls | Partly | Base numbers hold. Sliding is missing, and jump height does not grow with Agility. Doc 17 wins |
| 02 Floor, clock, enemies | Partly | The clock, the collapse, the Warden's and the adventurers' attacks, and the enemy numbers hold. The forest's clock is 13 minutes, not 10. The story and the floor plan of floor 1 do not. Names and looks: doc 16 wins |
| 03 Abilities, classes, progression | No | Replaced by 09, 10 and 11. Kept as history |
| 04 Horde, gore, destruction | Yes | The limit for flying chunks is 160 in the code, not 80 |
| 05 Milestones | No | History |
| 06 Core system | Partly | Its rules and the Fusions hold. Stats, passives, tiers and items: 09 and 11 win |
| 07 School catalog, `schools/` | Partly | The moves and Fusions hold. Passives come from classes now, not from schools: 09 and 11 win. Nature and Earth are not built |
| 08 Build waves | Yes | A diary of what was built and simplified |
| 09 Class ladder | Yes | Where 11 disagrees, 11 wins |
| 10 Move book | Yes | It says three schools are in runs. It is five: Fire, Frost, Blood, Blade and Force |
| 11 Build system | Yes | It is built, whatever its first lines say. Doc 17 changes Agility, Swift and shrines, and adds trophies |
| 12 The forest | Yes | Doc 15 changes how it looks and shuffles its places. Nobody races for the core |

If two docs disagree and this table does not help, the code is what is true today. Write the question in your spec's notes.

## Rules for every chat

1. **Work in your own copy** of the project (a git worktree), on your own branch. Commit there. Do not touch `main` and do not push.
2. **Change only the files your spec lists.** Need something else? Write it in your spec's notes.
3. **Stop where your spec says to show the designer.** Wait for a yes.
4. **Do not edit `rise_v2/README.md`.** Write what changed in your spec's notes. It is updated once, after the merge.
5. **Small scripts with one job,** readable for a person who continues the work.
6. **Test only what you changed.** Few new tests.
7. **A new copy has never been opened in Godot.** In `rise_v2/`, run `/Applications/Godot.app/Contents/MacOS/Godot --headless --import` once before anything else.

## Bringing it together

The hero and the UI are being made in the main folder. They go onto `main` first. Then one branch at a time, with that spec's tests after each:

1. Characters
2. Movement
3. Level design, last, because the forest scene is built anew by its tool

Then the designer plays it, and after that three to five other people.
