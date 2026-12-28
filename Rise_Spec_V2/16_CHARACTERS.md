# 16. Characters

**Date:** 28 December 2026 · **Status:** to build. This is the spec for the characters chat: swarm enemies, the Seal Warden and the rival adventurers. The player's own body, the Risen, belongs to another chat.

Read first: `README.md`, `13_DESIGN_PRINCIPLES.md` and `14_ART_STYLE.md` in this folder, then `../Rise_Prototype_Spec/04_HORDE_GORE_AND_DESTRUCTION_TECH.md`. The rule numbers below are from doc 13.

The designer asked for goblins, orcs, skeletons and creatures of our own, which fit their floor only a little. The enemy list was proposed on 28 December 2026. Every number here is a starting value.

## The goal

**The feeling:** "I know what that is, I know what it wants, and it is a joy to break."

Today all twelve swarm enemies, the Warden and the rivals are one placeholder body in different sizes and colours. The swarm all walks straight at the player. None of the swarm makes a sound of its own.

## The whole list

| Role | What it makes the player do | 1. Forest | 2. Caves | 3. Crypt |
|---|---|---|---|---|
| Swarm | Plow through it | Goblin | Orc Raider | Skeleton |
| Heavy | Go around it | Moss Troll | Ogre | Grave Knight |
| Fast pack | Turn and fight | Stagling | Pale Runner | Ghoul |
| Exploder | Pick where it dies | Sporecap | Powder Orc | Candlehead |
| Shield (new) | Hit it fast or from behind | Goblin Doorman | Orc Shieldwall | Coffin Guard |
| Shooter (new) | Keep moving | Goblin Slinger | Crystal Spitter | Bone Archer |

The first four roles replace today's types one for one, in the order of the roster: type 0 Crawler becomes the Goblin, and so on up to type 11 Pyre, which becomes the Candlehead. **Keep the type ids and file names,** because many tests use them. Change what the player sees. The new roles go at the end of the roster.

Watch the name Ghoul: today it is type 4. In the new list type 4 is the Orc Raider and the Ghoul is type 10.

## The forest six

| Enemy | Today's type | Outline | How it moves | How it dies | Sound |
|---|---|---|---|---|---|
| **Goblin** | Crawler | Small, hunched, ears wider than its shoulders, a stolen knife | Scurries, arms flailing | Flies far. Comes apart easily. | Chatter that grows with the crowd |
| **Moss Troll** | Brute | A walking hill, long arms, mushrooms on its back | Heavy, swaying steps | Topples. Mushrooms and moss fly off. | A deep step, a groan |
| **Stagling** | Lurker | Thin runner in a deer skull with antlers | Low and fast, in a pack | Tumbles on at full speed. The skull rolls away. | Antlers knocking, before it is seen |
| **Sporecap** | Volatile | Swollen body under a wide mushroom cap | Waddles, swells as it is hurt | Glows, then bursts into spores | A rising hiss |
| **Goblin Doorman** | New | A house door with two feet and two ears | Slow, door first | The door breaks in pieces, then the goblin runs at you with nothing | Knocking on wood |
| **Goblin Slinger** | New | A goblin with a long sling whirling above its head | Stops at a distance and throws | Like a goblin | The whirl of the sling |

### What the two new ones do

**Goblin Doorman.** The door is a real thing, not a number the player has to guess.
- It stops hits that land on its front. Goblins behind it are safe from shots along that line.
- The door has its own health, about 60. Then it breaks into chunks, as weak walls do.
- A slide at 10 m/s or more knocks the door out of its hands at once.
- Hits from the side, from behind, from above and on the ground around it go past the door.
- Health 20 without the door, speed 2.6 m/s. From minute 4, up to 5% of the swarm.
- `ArmorSides.side_of()` already works out which side a hit lands on.

**Goblin Slinger.** It punishes standing still, never moving.
- It stops about 14 m away and lobs a stone that takes a second to land.
- A mark on the ground shows where it lands: where the player stood when it was thrown.
- Damage 8. No more than three stones in the air at once, however many Slingers there are.
- Health 10, speed 4 m/s. From minute 3, up to 6% of the swarm.

### Changes to the others

- **Stagling packs come from behind with no warning today.** Give the pack a sound from its direction about 1.5 seconds before it arrives. A death must feel fair.
- **The Sporecap's blast hurts other enemies four times as much as the player.** Let the player see that: the crowd around it should fly.

## The Seal Warden

Today's placeholder is 2.8 times a Goblin's size, with three attacks: slam, charge and call.

- **Look (proposed):** an old stone knight, overgrown with roots, with the seal burning in its chest. It is the one warm light in the grove (doc 14, rule 3).
- **Damage shows.** Stone breaks off as its health falls. At half health the chest cracks open and the light grows. That is when it is enraged today.
- **Each attack can be read from its body** before the mark on the ground is read.
- **Its call** brings Goblins.
- **Its death is the reward of the floor (rule 2).** It falls in pieces, slowly enough to enjoy, and the light goes from its chest to the way down. What the player gains is for a later spec.

Keep its attacks, timing and health as they are.

## The rivals

Knight, Archer and Mage. They are fights with personality and loot. There is no race against them.

- **Living people,** against a hero who is a skeleton. Colour, cloth and faces, where the swarm is dull and dark.
- **Told apart by outline:** the Knight is wide with a tall shield or blade, the Archer thin with a long bow, the Mage tall with a wide hat or cloak.
- **One accent colour for each party,** so that the player sees who belongs together.
- **Small habits (rule 6):** a way to arrive, to notice the player, to be badly hurt, and to run. Two or three variants of each, so that Maren and Tolk are not the same knight.

## Rules for every body

1. **Outline first.** Black on mist, at the distance the player sees it, each one can still be named.
2. **It comes apart.** Slicing, ragdolls and lost limbs all use seven parts (pelvis, chest, head, two arms, two legs) and six joints. New bodies keep the same seven and six, in their own sizes and shapes. Things they carry (door, skull, cap) fly off as extra pieces.
3. **It shows its state.** Burning, frozen, bleeding, shocked and marked must still be readable on every body. All of that is in `shaders/mannequin.gdshader`.
4. **Flesh bleeds red. Stone chips. Mushrooms puff.**
5. **Dull and dark, one bright detail.** The hero and danger come first (doc 14, rule 6).
6. **Only the hero has burning eyes.** Enemy skeletons are rusty and empty-eyed, so that nobody mistakes one for the player.
7. **Small movements (rule 6):** each has its own walk, a wind-up before it hurts, and a reaction to being hit.

## How it is drawn today, and what must change

- `HordeRenderer` draws every swarm enemy as one batch of one mesh. Six shapes need one batch for each type. The summon army uses a second copy of the same script.
- `MannequinSpec` is the only description of the body. The mesh, the ragdoll, the flying pieces and the cuts all read it. Make it one description for each kind of body, with today's body as the default.
- About 35 scripts, many of them ability effects, draw the old body on purpose. They keep working with the default.
- `HordeSteering` moves everyone in one loop. The two new roles add a check for their own kind only, so that the others cost nothing more.
- **Models:** built by Python scripts in `art_source/enemies/`, exported to `assets/characters/enemies/`. Run Blender without a window: `/Applications/Blender.app/Contents/MacOS/Blender --background --python <file>`. Never use or close the designer's open Blender window.
- **Sounds:** add them to `tools/make_sounds.py`, in the style of the others. A crowd shares a few sounds. It never plays one for each enemy.

## Order of work

1. **The Goblin, from start to finish:** body, walk, hit, slice, ragdoll, sound. It proves the way of working. Show the designer pictures and wait for a yes.
2. The other three that replace a type: Moss Troll, Stagling, Sporecap.
3. The Doorman and the Slinger.
4. The Orc Raider, because the forest already mixes in a few of type 4 from 2:30.
5. The Seal Warden.
6. The Knight, Archer and Mage.

The rest of floors 2 and 3 comes later. Until then those types keep the old body and the old name.

After steps 2 and 3, show the designer one sheet with every finished outline in black, side by side at their real sizes.

## Files

| This chat may change | Leave alone |
|---|---|
| `scripts/horde/`, `scripts/mannequin/`, `scripts/gore/` | `scripts/player/`, `scripts/risen/`, `art_source/the_risen*/` |
| `scripts/enemies/`, `scenes/enemies/`, `resources/enemies/` | `scripts/ui/`, `scenes/ui/` |
| `scripts/adventurers/`: looks and habits only | `scripts/forest/`, `scripts/places/`, `scripts/destruction/`, `tools/build_forest.gd`, `scenes/floors/`. The Doorman's door may use `WallChunk` as it is |
| `resources/floors/`: who is in the swarm | `scripts/progression/`, `scripts/abilities/`, `scripts/classes/` |
| `scripts/run/pack_spawns.gd`: the warning | `tools/forest_run.gd`: it needs the forest rebuilt, which only the level chat does |
| `shaders/mannequin.gdshader`, new enemy shaders, `art_source/enemies/`, `assets/characters/enemies/`, `tools/make_sounds.py`, new sounds | `rise_v2/README.md`: put notes at the end of this file instead |

If the work needs a change in the right-hand column, write it under "Notes" below. Do not make it.

`scripts/mannequin/mannequin_display.gd` also has a small change from the player's chat. Keep changes there small.

**Work in a separate copy of the project (a git worktree) on its own branch.** Other chats are changing the main folder at the same time.

## Done when

- The designer can name all six forest enemies from the black outlines.
- Each of the six makes the player do what the list says.
- Every one can be sliced, thrown, burned and frozen, and looks right doing it.
- 400 enemies of mixed types in the forest still run at 60 fps or better: `tests/run_bench.sh 400 window "" forest`.
- `tests/run_all.sh enemies horde gore bodies` passes. Run others only if their area changed.

## Still open

- The danger colour (doc 14). Marks on the ground are red today, the same as blood.
- What the Warden gives the player when it falls.

## Notes

### Done so far

- Step 1, the Goblin. Waiting for the designer's yes.

### Decided

- **One file per kind of body.** `resources/enemies/bodies/<name>.tres` (`BodyKind`) holds the model, the walk, the blow, how easily it comes apart and how far it flies. `EnemyType.body` points to it. An enemy without one still looks like the old mannequin.
- **Models come from Python files** in `art_source/enemies/`. `body_kit.py` has the shared tools. Run Blender with `--background --factory-startup`, otherwise it loads the add-on that talks to an open Blender.
- **Every body is modelled at 1.82 m** and gets its real size from `body_scale`. The Goblin is 1.82 m, the same size as the enemy it replaced. The designer decided that on 28 December 2026. Effects that lie over a body still fit that way.
- **The Goblin comes apart sooner** than the others (`toughness` 0.4) and flies further (`flight` 1.3). Its knife flies off on its own.
- **The paint is dull on purpose.** The Goblin's steel is darker than the hero's skull, so the hero stays the brightest body in a crowd.
- **Voices** are in `scripts/horde/horde_voices.gd`. A crowd chatters more often than one alone.

### Measured

- `tests/run_bench.sh 400 window "" forest`, old and new in turn on a busy computer: 125 and 125 fps before, 115 and 118 after. The horde step stays at 1.9 to 2.0 ms. All 400 are Goblins or mannequins there, so measure again with every new body.

### Simplified

- The raised arm is for the eye only. When and how hard a Goblin hurts is the same as before.
- `HordeVoices` has its own sound players, because `autoload/` belongs to nobody's list.

### Needed from other chats

- Effects that lie the old mannequin over a body (`FadingView` in `scripts/soul/`, `RuptureView` in `scripts/ki/`, `BrandView` in `scripts/aegis/`, and several in `scripts/abilities/`) still show the mannequin's shape on a Goblin. `BodyKind.of(type)` and `MannequinMesh.build(parts, origin, kind)` give the right one.

### For the designer

- Rule 6 says only the hero has burning eyes. The hero's eyes are dark since 2026-12-28, so the rule is out of date.

