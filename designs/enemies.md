# Enemies and bosses

All six floors have their own swarm and their own boss since 28 December 2026. **Bots have tested them. The designer has not judged them yet,** and every number is a starting value. The rivals (Knight, Archer, Mage) are still placeholder dummies.

**The feeling:** "I know what that is, I know what it wants, and it is a joy to break."

## The swarm

Every floor has the same six roles, so a player always knows how to read a crowd. What each role does changes from floor to floor.

| Role | What it makes the player do | 1. Verdant Wilds | 2. Forgotten Kingdom | 3. Hollow Depths | 4. Eternal Crypt | 5. Ember Realm | 6. Astral Sanctum |
|---|---|---|---|---|---|---|---|
| Swarm | Plow through it | Goblin | Oathless Footman | Kobold Digger | Bonewalker | Ash Orc | Star Zealot |
| Heavy | Go around it | Moss Troll | Stone Sentinel | Crystalback | Grave Knight | Furnace Brute | Rune Colossus |
| Fast pack | Turn and fight | Briar Wolf | Gallows Cutthroat | Cave Weaver | Grave Ghoul | Cinder Hound | Blade Wraith |
| Exploder | Pick where it dies | Sporecap | Powder Bearer | Shardhusk | Candlehead | Slagbelly | Dying Star |
| Shield | Hit it from behind, or hard | Goblin Doorman | Pavise Guard | Kobold Carter | Coffin Guard | Orc Shieldwall | Mirror Squire |
| Shooter | Keep moving | Goblin Slinger | Crossbowman | Kobold Geomancer | Bone Caller | Ember Shaman | Astromancer |

A few enemies of the floor above still turn up, so that the player sees how far they have come.

### What each floor adds

1. **Verdant Wilds.** Stones thrown where you stand. Wolves that crouch and then leap in a line.
2. **Forgotten Kingdom.** Crossbow bolts along a line that is marked first. Walls of shields with archers behind them.
3. **Hollow Depths.** The ground attacks: crystal comes up under you. Weavers drop from above.
4. **Eternal Crypt.** The Bone Caller stands back and raises more dead until you reach it.
5. **Ember Realm.** Fire that stays. A Slagbelly leaves a pool of lava, a Shaman leaves burning ground.
6. **Astral Sanctum.** Wraiths vanish and stand beside you. A Dying Star pulls you in before it bursts.

### The rules of the tricks

- Every one is marked on the ground before it hurts, and shown by the body.
- However many shooters there are, at most four stones and two bolts are on their way at once.
- **A shield is a real thing.** It takes what lands on its front. It has its own health, then it breaks, and its owner runs at you faster. Hits from the side, from behind and from above go past it.

## The bosses

They are read like a Souls boss: a raised arm, a mark, the blow, and then a moment that is yours. Each has five or six moves and a second half that starts at 50% health. What is low can be jumped. What is wide can be walked out of.

| Floor | Boss | The fight | Second half |
|---|---|---|---|
| 1 | **Aldren, the Rootbound.** A stone knight whose arm has become a root | The teacher. Slow swings, a ring to jump, a charge that a wall stops | Antlers break out of his helmet. Three swings, and roots come up under you |
| 2 | **Halvard, King Beneath the Throne.** He crawls with his throne chained to his back | Low, quick and mean. Bolts of his dead guard cross the hall | The chains break. He stands up, and the throne is a hammer |
| 3 | **Ghorrad, the Vein Eater.** A beast that eats crystal | An animal. Claws, a stampede, and it dives below you | The crystal bursts out of its back and rains down. It dives twice |
| 4 | **Saint Veyra.** A tall saint who carries a bell on a chain | Listen: each toll is a ring to jump, never in the same rhythm | Her candles burn green. She draws you in, and then she tolls |
| 5 | **Vharoth, the Ashen Wyrm** | It owns the ground. What it breathes on keeps burning | It burns through its own skin, flies twice, and the sky falls |
| 6 | **The First Risen.** He got up as you did, and took the core | An honest swordsman: three cuts, a step behind you, a long thrust | He remembers. He fights with a move of each of the other five |

Someone who learned the first five fights knows the last one.

**When one falls,** it goes to its knees and time slows. Everything it had in the air or on the ground is gone at once. It comes apart, the swarm around it is thrown down, and its light flies to the way out.

**A second blow is never faster than a person can answer.** Every follow-up has its own mark, at least 0.6 seconds long.

The moves are described at the top of each boss's script in `../rise_v2/scripts/enemies/bosses/`.

**Still open:** what the player gains when a boss falls. See `../GAME.md`, "What is a floor for?".

## The rivals: still to build

Knight, Archer and Mage are fights with personality and loot. There is no race against them.

- **Living people,** against a hero who is a skeleton: colour, cloth and faces, where the swarm is dull and dark.
- **Told apart by outline.** The Knight is wide with a tall shield or blade, the Archer thin with a long bow, the Mage tall with a wide hat or cloak.
- **One accent colour for each party.**
- **Small habits:** a way to arrive, to notice the player, to be badly hurt, and to run. Two or three variants of each.

## Rules for every body

1. **Outline first.** In black on mist, at the distance the player sees it, each one can still be named.
2. **It comes apart.** Slicing, ragdolls and lost limbs use seven parts (pelvis, chest, head, two arms, two legs) and six joints. Things they carry fly off as extra pieces. Bosses have more joints and fall apart into those.
3. **It shows its state.** Burning, frozen, bleeding, shocked and marked stay readable on every body.
4. **It bleeds what it is made of.** Flesh is red. Stone, bone, crystal, embers and stars have their own colour. On the floor it is dark dust, never brighter than the enemies.
5. **Dull and dark, with one bright detail.** The hero and danger come first.
6. **Small movements.** Each has its own walk, a wind-up before it hurts, and a reaction to being hit.

How to make a body or a boss is in `../rise_v2/README.md`, under "Adding things".

## To judge in play

- Can you name all six roles on a floor you have not seen before?
- Are the shields a decision, or only a delay?
- Is each boss hard for the right reason? The numbers to change are on its `AI` node.
- Is the First Risen's second half a reward for having learned the others?
