# Enemies: the design

The list was proposed on 28 December 2026. **Built so far: the Goblin.** Everything else here is still to build, and every number is a starting value. The principles and the art style are in `../GAME.md`.

**The feeling:** "I know what that is, I know what it wants, and it is a joy to break."

## The list

| Role | What it makes the player do | 1. Forest | 2. Caves | 3. Crypt |
|---|---|---|---|---|
| Swarm | Plow through it | **Goblin (built)** | Orc Raider | Skeleton |
| Heavy | Go around it | Moss Troll | Ogre | Grave Knight |
| Fast pack | Turn and fight | Stagling | Pale Runner | Ghoul |
| Exploder | Pick where it dies | Sporecap | Powder Orc | Candlehead |
| Shield (new) | Hit it fast or from behind | Goblin Doorman | Orc Shieldwall | Coffin Guard |
| Shooter (new) | Keep moving | Goblin Slinger | Crystal Spitter | Bone Archer |

The first four rows replace today's types one for one, in the order of the roster: type 1 Brute becomes the Moss Troll, and so on up to type 11 Pyre, which becomes the Candlehead. **Keep the type ids and file names,** because many tests use them. The new roles go at the end of the roster.

Watch the name Ghoul. Today it is type 4, which becomes the Orc Raider. The Ghoul of this list is type 10.

## The forest

| Enemy | Outline | How it moves | How it dies | Sound |
|---|---|---|---|---|
| **Moss Troll** | A walking hill, long arms, mushrooms on its back | Heavy, swaying steps | Topples. Mushrooms and moss fly off | A deep step, a groan |
| **Stagling** | Thin runner in a deer skull with antlers | Low and fast, in a pack | Tumbles on at full speed. The skull rolls away | Antlers knocking, before it is seen |
| **Sporecap** | Swollen body under a wide mushroom cap | Waddles, swells as it is hurt | Glows, then bursts into spores | A rising hiss |
| **Goblin Doorman** | A house door with two feet and two ears | Slow, door first | The door breaks, then the goblin runs at you with nothing | Knocking on wood |
| **Goblin Slinger** | A goblin with a long sling whirling above its head | Stops at a distance and throws | Like a goblin | The whirl of the sling |

**Stagling.** Packs come from behind with no warning today. The pack should be heard from its direction about 1.5 seconds before it arrives, so that a death feels fair.

**Sporecap.** Its blast hurts other enemies four times as much as the player. Show that: the crowd around it should fly.

**Goblin Doorman.** The door is a real thing, not a number to guess.
- It stops hits that land on its front, and covers the goblins behind it from shots.
- It has its own health, about 60. Then it breaks into chunks, as weak walls do.
- A slide at 10 m/s or more knocks it away at once.
- Hits from the side, from behind, from above and on the ground around it go past the door.
- Health 20 without the door, speed 2.6 m/s. From minute 4, up to 5% of the swarm.
- `ArmorSides.side_of()` already works out which side a hit lands on.

**Goblin Slinger.** It punishes standing still, never moving.
- It stops about 14 m away and lobs a stone that takes a second to land, where the player stood when it was thrown. A mark on the ground shows the place.
- Damage 8. No more than three stones in the air at once, however many Slingers there are.
- Health 10, speed 4 m/s. From minute 3, up to 6% of the swarm.

## The Seal Warden

Its three attacks (slam, charge, call), their timing and its health stay as they are.

- **Look:** an old stone knight, overgrown with roots, with the seal burning in its chest. It is the one warm light in the grove.
- **Damage shows.** Stone breaks off as its health falls. At half health, when it is enraged today, the chest cracks open and the light grows.
- **Each attack can be read from its body** before the mark on the ground is read.
- **Its call** brings Goblins.
- **Its death is the reward of the floor.** It falls in pieces, slowly enough to enjoy, and the light goes from its chest to the way down. What the player gains is still open.

## The rivals

Knight, Archer and Mage are fights with personality and loot. There is no race against them.

- **Living people,** against a hero who is a skeleton: colour, cloth and faces, where the swarm is dull and dark.
- **Told apart by outline.** The Knight is wide with a tall shield or blade, the Archer thin with a long bow, the Mage tall with a wide hat or cloak.
- **One accent colour for each party.**
- **Small habits:** a way to arrive, to notice the player, to be badly hurt, and to run. Two or three variants of each.

## Rules for every body

1. **Outline first.** In black on mist, at the distance the player sees it, each one can still be named.
2. **It comes apart.** Slicing, ragdolls and lost limbs use seven parts (pelvis, chest, head, two arms, two legs) and six joints. New bodies keep them, in their own sizes. Things they carry fly off as extra pieces.
3. **It shows its state.** Burning, frozen, bleeding, shocked and marked stay readable on every body (`shaders/mannequin.gdshader`).
4. **Flesh bleeds red. Stone chips. Mushrooms puff.**
5. **Dull and dark, with one bright detail.** The hero and danger come first.
6. **Small movements.** Each has its own walk, a wind-up before it hurts, and a reaction to being hit.

How to make a body is in `../rise_v2/README.md`, under "Adding things".

## Order

1. ~~The Goblin.~~ Done.
2. Moss Troll, Stagling, Sporecap.
3. Doorman and Slinger.
4. Orc Raider, because the forest already mixes in a few of type 4 from 2:30.
5. The Seal Warden.
6. Knight, Archer and Mage.
7. The rest of floors 2 and 3.

**Done when** the designer can name all six forest enemies from their black outlines, each makes the player do what the list says, and 400 mixed enemies in the forest still run at 60 frames a second.
