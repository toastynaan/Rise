# RISE — Game Design Document Pack

**Version:** 1.0 · **Date:** 20 December 2026  
**Genre:** 3D horde-survival roguelite / physics-driven action  
**Engine target:** Godot 4.8  
**Design promise:** Start as nothing. Become something terrifying.

## How to use this pack

Read the documents in this order:

1. `01_GAME_VISION.md` — the game's identity, pillars, and non-negotiable direction.
2. `02_RUN_LOOP_AND_PROGRESSION.md` — run pacing, levels, upgrades, mastery, and meta progression.
3. `03_COMBAT_PHYSICS_AND_STATS.md` — automatic attacks, physics rules, stats, damage, and status effects.
4. `04_SCHOOLS_ABILITIES_AND_AWAKENINGS.md` — the eight schools and their ability identities.
5. `05_COMBINATIONS_AND_EVOLUTIONS.md` — all 28 pairings and signature triple-school builds.
6. `06_ENEMIES_FLOORS_AND_DIFFICULTY.md` — enemy roles, floor structure, bosses, and difficulty direction.
7. `07_ART_DIRECTION_AND_UI.md` — visual language, color system, materials, UI, and asset guidance.
8. `08_PRODUCTION_ROADMAP.md` — a realistic implementation order and scope control.

The SVG files in `images/` are original visual direction boards created for this document pack. They are stylized design references, not final production assets.

## Core decisions at a glance

| Decision | Direction |
|---|---|
| Combat | Attacks are automatic; the player moves, evades, positions, and builds. |
| Run length | Target 30–40 minutes for a complete six-floor run; tune by playtesting. |
| Character levels | Target roughly 25–40 levels in a full run, not 100+. |
| Ability slots | Six equipped base abilities initially. |
| Schools | Eight: Necromancy, Force, Fire, Frost, Lightning, Void, Blade, Soul. |
| Abilities | Five foundational abilities per school in the full vision. |
| Ability ranks | Five ranks per ability, with behavior changes at key ranks. |
| Pairings | All 28 two-school pairings are designed. |
| Triple evolutions | Rare, build-defining discoveries; start with six. |
| Awakenings | Permanent run-long school evolution, not timed ultimates. |
| Difficulty | Threat comes from enemy roles, pressure, positioning, and encounter design—not only inflated health. |
| Signature identity | Physics, destruction, and cross-school interactions. |
| Between runs | Unlock options and discoveries; avoid permanent power creep that trivializes early play. |

## Scope warning

This is the **full design vision**, not a promise to build every feature before testing. The first playable milestone should use one floor, one boss, and three schools: Necromancy, Force, and Blade. Prove the core loop before expanding the content pool.

## Visual boards

![Rise moodboard](images/rise_moodboard.svg)

![School palette](images/school_palette.svg)

![UI direction](images/ui_direction.svg)
