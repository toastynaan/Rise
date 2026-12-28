# 15. Level design

**Date:** 28 December 2026 · **Status:** to build. This is the spec for the level design chat.

Read first: `13_DESIGN_PRINCIPLES.md`, `14_ART_STYLE.md`, `12_FOREST_WORLD.md`. The rule numbers below are from doc 13.

## The goal

Bring the forest to a finished standard, so that it becomes the model for every world after it.

**The feeling:** "I want to see what is over there, and getting there is fun."

Movement is what the player does in Rise. Attacks fire by themselves. So a level is first of all something to move through.

## What stays

- The size (240 m), the river, the ten hills, arrival in the south and the way down in the north.
- What each place gives (doc 12, section 3) and what opens each gate (section 4).
- Trees that fall and crush, and enemies that drown.
- No race against rivals. They are fights with loot, not competitors.

## What to build

### 1. The look
Follow doc 14. Today the forest has one colour of mist, plain moonlight and a finely speckled ground.
- Flat, clean ground, rock and leaves in place of the speckle.
- Dark trees in front of coloured mist.
- Warm light at the Warden's grove and at places worth visiting. Cold everywhere else.
- Patches of moonlight with hard edges on open ground.

### 2. Ground made for moving (rule 7)
Slides, jumps and chains need places to happen. What the player can do today, on level ground:

| Speed | A jump covers |
|---|---:|
| 7.5 m/s, running | 5 m |
| 13 m/s, a good slide | 9 m |
| 18 m/s, down the first hill | 12 m |

A jump is 1.6 m high.

- **Slide lines:** at least five runs of two or more slopes that can be chained. The worn brown ground already marks steep slopes. Use it to point along the line.
- **Ramps and lips** that throw a fast player into the air towards something worth reaching.
- **The river is 10.4 m wide,** so a player at full slide speed can jump it. Give them two good spots to do it. Everyone else uses a crossing.
- **Ledges and gaps** at 5, 9 and 12 m, so that speed opens shortcuts.
- **Never a dead stop.** No slide line ends in a wall or in thick trees.
- Leave room for an extra jump and higher jumps. They will come with the movement chat.

### 3. Every place has a purpose (rule 4)
- Each kind of place can be told by its outline from 60 m, without its light beam.
- Between places, no walk of more than about 15 seconds without something: a slide line, a chest, a view, a fight in a good spot.
- Cut whatever has no answer to "why would a player go here?"

### 4. The secret guide (rules 1 and 5)
- **The way down shows from everywhere** in open ground: a tall landmark in warm light, behind the Warden.
- From the arrival hill, the player sees that landmark and at least one place on the way to it.
- Paths, gaps in the trees, slopes and light all lean towards what matters.

### 5. A different forest each run (rule 3)
Hills, river and landmark stay. What stands on them changes.
- Shrines, graves, forge, altar, Heart Tree, chests and entry points are dealt out at the start of a run over fixed, hand-checked spots. Have about twice as many spots as places.
- The four rock rooms swap what is inside them and which school opens them.
- The mood changes: two or three sets of mist and light within doc 14.
- **Fair every time:** at least one shrine and one chest are near the first path, and the key chain can always be finished.
- The same seed gives the same forest, so that a bug can be found again.

Trees, paths and the swarm's map are built ahead of time today (`tools/build_forest.gd`, fixed seed). Choose the simplest way that keeps loading quick, and write down why.

## Order of work

1. The look, on one part of the map: from the arrival hill to the river. Show the designer pictures before going on.
2. The landmark and the guiding light.
3. Slide lines, ramps and ledges.
4. Outlines of the places.
5. The shuffle.

## Files

| This chat may change | Leave alone |
|---|---|
| `tools/build_forest.gd`, `forest_layout.gd`, `forest_hills.gd` | `scripts/player/`, `scripts/risen/` |
| `scenes/floors/forest.tscn` (only through the build tool) | `scripts/ui/` and `scenes/ui/` |
| `scripts/forest/`, `scripts/places/` | `scripts/horde/`, `scripts/enemies/`, `scripts/mannequin/` |
| `resources/forest/` | `scripts/progression/`, `scripts/abilities/` |
| Forest shaders: ground, grass, leaves, bark, rock, river, light beam | `rise_v2/README.md`: put notes at the end of this file instead |

`tools/scene_builder.gd` is shared with the other floors. Override its settings in the forest's own tool.

If the work needs a change in the right-hand column, write it under "Notes" below. Do not make it.

**Work in a separate copy of the project (a git worktree) on its own branch.** Other chats are changing the main folder at the same time.

## Done when

- Three runs in a row feel like three different forests.
- A new player with the small map hidden drifts to the Warden's grove.
- Moving from the arrival hill to the river is fun with no enemies on the map. The designer decides.
- 400 enemies still run at 60 fps or better.
- `tests/run_all.sh forest slide run` passes. Run others only if their area changed.

## Later, not in this chat

Worlds 2 and 3. The caves in doc 14 are the proposal for world 2. The forest has to be right first.

## Notes

Empty. The level design chat writes here what it decided, what it simplified, and what it needs from others.
