# 06 — Core System

**Version:** 1.0 · **Date:** 22 December 2026 · **Status:** design agreed in outline, nothing here is built yet

**Changed on 23 December 2026:** `09_CLASS_LADDER.md` replaces the rules here for class tiers, passives, Fusion unlocks and pacing.

This document defines how schools, abilities, classes, attributes, Fusions and items work together. Where it disagrees with docs 00 to 05, this one wins. Those docs still describe what the build does today.

All numbers are starting values. Tune them by play.

## Who decided what

**Decided by the designer:**
- Schools give the ingredients, abilities give the attacks, classes bring them together.
- Thirteen schools. Ki stays.
- Two schools combine into a Fusion, which changes mechanics and is never only a damage bonus.
- Six tiers: Common, Uncommon, Rare, Epic, Legendary, Mythic.
- Six attributes. Three class passives. One hand-fired skill and one movement skill, both from the class.
- Class tiers are earned through level and mastery, never rolled.
- The first class is single-school and is usually Common. Fusion classes start at level 25.
- Five floors, about an hour for a full run, and an endless swarm to end it.
- The game has items, as Megabonk does.
- No mana. Dungeon chests cost gold, which kills drop. (Recommended by the developer agent, noted at the designer's request.)

**Proposed by the developer agent:** everything else, including every number, the Fusion rules and the item list.

**Still open:** see the last section.

## 1. The rules every system follows

1. **No button and no meter.** Everything fires by itself except the class skill, the movement skill and the jump. There is no mana.
2. **Start weak, grow in small steps.** The player feels godlike only near the last floor.
3. **Change behaviour before numbers.** A new tier, passive or Fusion must do something the player can see.
4. **React to states, not to names.** An effect asks "is this enemy Burning?", never "did Fireball hit it?". Any ability that fits joins the combo.
5. **No effect triggers itself.** Damage caused by a side effect causes no further side effects, except the weakening chains that already exist (Burning and Ruptured).

## 2. What each system does

| System | Answers | Grows by |
|---|---|---|
| School | Where does the power come from? | Mastery |
| Ability | What does the player do in combat? | Rank and tier |
| Fusion | What do two schools make together? | Unlocked by mastery |
| Class | Who is the player? | Tier, through level and mastery |
| Attribute | What is the player good at? | Points each level |
| Item | What odd thing happened this run? | Finding more of them |

Three words that must not be mixed up:

| Word | Means | Applies to |
|---|---|---|
| **Tier** (rarity) | What it does, and how far it can go | Abilities, classes, items |
| **Rank** | How developed it is: its numbers | Abilities |
| **Mastery** | How many cards were spent in a school | Schools |

Schools have no tier. Class passives take the tier of their class.

## 3. Schools

A run uses at most three schools. Every card taken from a school adds 1 mastery to it.

| School | Identity | Its own mechanic | Damage type | State |
|---|---|---|---|---|
| Blade | Severance | Cuts, slices, executes | Physical | Built |
| Force | Manipulation | Pushes, lifts and throws | Physical | Built |
| Necromancy | Dominion | An army, raised with Souls | Summon | Built |
| Fire | Destruction | Burning: spreads when its victim dies | Magical | Built |
| Frost | Control | Chilled and Frozen | Magical | Built |
| Lightning | Overload | Shocked: the next hit arcs to another enemy | Magical | Built |
| Void | Spatial dominion | Corrupted. Relocates and compresses enemies | Magical | Built |
| Soul | Essence | Marked: feeds Souls. Executes | Magical | Built |
| Ki | Inner power | Ruptured: bodies burst. Fists | Physical | Built |
| Blood | Sacrifice | Bleeding: wounds build up, then burst. Spilled blood on the floor. Heals. Spends health | Magical | New |
| Aegis | Protection | A barrier that refills by itself and strikes back | Fortitude | New |
| Nature | Growth | Poisoned: stacks with every hit. Roots | Magical | New |
| Earth | Creation | Spikes, quakes, stone constructs | Physical | New, last |

**Keeping schools apart**
- **Damage over time:** Burning spreads, Poisoned stacks, Bleeding waits to be detonated.
- **Healing:** Blood owns it. Soul keeps Souls and executions, and its healing shrinks when Blood arrives.
- **Gravity:** Force throws things. Void moves and crushes them.
- **Nature starts with poison and roots only.** Regeneration and beasts come later, if at all.
- **Blood spends health by itself,** and never takes the player below 30%.
- **Earth comes last.** A wall made by the player must reroute the whole swarm.

## 4. Abilities

Six slots for automatic abilities. Summons are automatic abilities. Passive cards take no slot. The hand-fired and movement skills come only from the class, so movement skill cards are removed.

### Rank

- A new ability is rank 1.
- **Each upgrade card gives one rank** and raises one number, shown on the card. This replaces the 1 to 4 steps of today's cards.
- Each tier has a highest rank.

### Tier

| Tier | What it adds | Highest rank |
|---|---|---:|
| Common | The base attack | 10 |
| Uncommon | A secondary effect | 15 |
| Rare | The player picks one of two forms (the forms already built) | 20 |
| Epic | A Fusion transformation, or a single-school one | 25 |
| Legendary | The build-defining version | 30 |
| Mythic | Something unique, for selected abilities only | 35 |

**How a tier goes up**
- At its highest rank, an ability is offered a tier-up card at the next level-up.
- An adventurer's chest or a core gift can raise a tier early.
- On deeper floors a new ability can be offered at a higher tier, so a late pick is still worth taking.

Six abilities at rank 35 need about 210 ranks. A run has about 150 levels, so the player can never have everything.

**Example: Fireball**

| Tier | Fireball |
|---|---|
| Common | One fireball that bursts |
| Uncommon | The burst throws embers that burn enemies around it |
| Rare | Cluster Bomb or Scorch |
| Epic | Hellfire Fireball (with Blood), or leaves burning ground |
| Legendary | A miniature sun |
| Mythic | A solar event |

## 5. Fusions

A Fusion unlocks at **8 mastery in both schools**. It then gives three things (its class also brings a new hand-fired skill):

1. **A rule** that works at once, for every ability of both schools.
2. **One new ability** in the card pool.
3. **Transformations** for up to three abilities, offered when they reach Epic.

A class of that Fusion makes its cards appear twice as often. Rare discoveries can give a special version.

There are 78 possible pairs. All are designed in full, in `schools/`, and built in waves. The table shows a few. All 78 are listed in `07_SCHOOL_CATALOG.md`. The test every Fusion must pass is in `07_SCHOOL_CATALOG.md`.

| Schools | Fusion | Rule | Needs a new school |
|---|---|---|---|
| Fire + Blood | **Hellfire** | Bleeding enemies drip blood. Fire races along it and detonates the Bleeding it reaches. | Yes |
| Fire + Frost | Thermal Shock | Opposite effects end in a burst that leaves steam. Enemies in it lose the player. (The burst is built, for everyone. It becomes this Fusion.) | No |
| Fire + Necromancy | Infernal Legion | Enemies that die Burning rise, run at the crowd and explode. | No |
| Fire + Force | Kinetic Inferno | Wells and throws carry fire along with the bodies. | No |
| Fire + Void | Riftfire | Fire that enters one rift leaves another. | No |
| Frost + Lightning | Absolute Storm | Arcs from a Frozen enemy freeze what they reach. | No |
| Blade + Lightning | Storm Edge | Every cut on a Shocked enemy repeats along the arc. | No |
| Blade + Force | Sword Dominion | Thrown bodies slice what they land on. (Built as Sword Emperor.) | No |
| Necromancy + Force | Grave Tide | The army charges into wells and can be thrown. (Built as Grave Warlord.) | No |
| Necromancy + Blade | Deathblade | Skeletons copy the player's cuts. (Built.) | No |
| Necromancy + Soul | Death Dominion | Souls fly into the army and turn skeletons into wraiths. | No |
| Blood + Soul | Soul Reaver | Healing above full health becomes Souls. Souls pay when the player cannot spare health. | Yes |
| Necromancy + Blood | Bloodbound | The army shares the player's wounds. Summons are raised with health when Souls run out. | Yes |
| Blood + Blade | Crimson Edge | The blood from a killing cut becomes needles that wound the next enemies. | Yes |
| Blood + Force | Bloodgrip | Force yanks Bleeding enemies into each other. | Yes |
| Nature + Blood | Plague | Enemies both Bleeding and Poisoned become carriers and infect those they touch. | Yes |
| Nature + Frost | Eternal Winter | Roots freeze what they hold, and the ice spreads. | Yes |
| Aegis + Fire | Divine Flame | The barrier heats up as it is hit, and erupts when it breaks. | Yes |
| Earth + Force | Seismic | Thrown bodies crack the ground where they land. | Yes |

**Example: Hellfire**

| Piece | What it does |
|---|---|
| Fireball → Hellfire Fireball | The burst splashes lines of blood outward, ready to be lit |
| Flame Nova → Bloodflame Nova | Enemies it kills spill burning blood |
| Inferno → Crimson Inferno | The burning ground drains life to the player |
| New ability: Blood Sun | A sphere draws blood from the crowd below, then falls as burning rain |

## 6. Classes

A class has three passives, an attribute profile, one hand-fired skill, one movement skill, a list of abilities that suit it, a tier and a next step.

### Tiers

| Level | Tier | Mastery needed | What the player gets |
|---:|---|---|---|
| 10 | Common | 5 in one school | First class. Core passive, hand-fired skill, movement skill |
| 25 | Uncommon | 8 in each of two schools, or 14 in one | A Fusion class, or the next step of a single-school class. Synergy passive |
| 50 | Rare | 30 in the class's schools | Specialization passive |
| 75 | Epic | 50 | New class name. One passive changes how it works |
| 100 | Legendary | 70 | The hand-fired skill transforms |
| 125 | Mythic | 90 | New class name. A rule no other class has |

- **The first class is usually Common.** A player with 8 of their first 10 cards in one school is offered an Uncommon one.
- The player chooses from every class they qualify for.
- A missed evolution is not lost. It is offered at the next level-up after the mastery is reached.
- Tiers are taken in order, one per level-up.
- A run has one primary class. It evolves and is not swapped for an unrelated one.
- A Fusion class may replace the first class's hand-fired skill. The player still has only one.

### The three passives

| Passive | Job | Hellfire Mage |
|---|---|---|
| Core | Defines the class | Cursed Flame: fire hits add Bleeding |
| Synergy | Joins the schools | Blood Combustion: a Bleeding enemy that dies releases burning blood |
| Specialization | Sets the playstyle | Sanguine Fuel: detonated blood heals the player |

A passive should never be only "+10% damage". Passive cards found during a run are separate and do not count toward the three.

### Archetypes

Warrior, Mage, Assassin, Summoner, Reaper, Battlemage, Guardian, Berserker, Archer, Druid.

An archetype is a label and an attribute profile. It has no rules of its own. There is no plan to fill every school and archetype pair.

### Example line

| Tier | Class |
|---|---|
| Common | Pyromancer |
| Uncommon, Rare | Hellfire Mage |
| Epic, Legendary | Crimson Warlock |
| Mythic | Sovereign of the Burning Blood |

One Fusion line therefore needs three new classes, not six.

## 7. Attributes

| Attribute | Each point gives | Limit |
|---|---|---|
| Might | +2% physical damage, +1% knockback | |
| Intelligence | +2% magical damage | |
| Agility | +0.5% attack speed, +0.2% run speed, +0.1% chance to evade | Run speed +40%, evade 25% |
| Vitality | +6 health, +0.05 health a second | |
| Wisdom | +2% summon damage and health, +0.5% duration, class and movement skills recover 0.5% faster, one more summon every 25 points | Duration +100%, 10 summons |
| Fortitude | Armor, stronger barriers, less pushing by the crowd | Damage taken is multiplied by 200 / (200 + Fortitude) |

- **Area comes only from ability ranks and items.** An attribute that raised area would cover the screen by level 100.
- Spirit is removed. Wisdom and Intelligence replace it.
- Percentages are added to the base value. They never compound.

**Points per level**

| Class tier | Fixed | Free | Total |
|---|---:|---:|---:|
| No class | 0 | 1 every second level | 0.5 |
| Common | 2 | 0 | 2 |
| Uncommon | 2 | 1 | 3 |
| Rare | 2 | 2 | 4 |
| Epic | 3 | 2 | 5 |
| Legendary | 3 | 3 | 6 |
| Mythic | 4 | 3 | 7 |

A player who takes every tier on time has about 660 points at level 150. That is about five times what today's build reaches.

## 8. Items

Megabonk's items are found in chests, stack, and change a run in ways the player did not plan. Rise keeps that and gives it a source that fits the story: **the gear of dead adventurers and the dungeon's own relics.**

### Rules

- Items work by themselves. There is no item button and no equipment slot.
- The player can hold any number. Copies stack by adding, unless the item says "one only".
- Items have four tiers: Common, Rare, Epic, Legendary. They have no ranks.
- An item is never tied to one ability. Some favour a state, such as Burning.
- Item effects count as side effects, so items cannot set each other off.
- Items give no mastery. They bend a build, and schools still define it.

### Where they come from

| Source | Gives |
|---|---|
| Dungeon chest | One item, at once, with no screen. Costs gold, and each one opened raises the price |
| Elite | A small chance of an item |
| Adventurer's chest | Free. Pick one of three: Rare or better items, or a tier-up for an ability |
| Sealed alcove | Free. Pick one of three Epic or better items |

Gold drops from kills and flies to the player like experience. It buys only chests in the first version. Chests give the player a reason to cross the floor instead of circling one room.

### First item list

**Common**

| Item | Effect for each copy |
|---|---|
| Whetted Fang | +6% chance of a critical hit (double damage) |
| Worn Boots | +4% run speed |
| Ration Tin | +20 health, and heals 20 when found |
| Torn Spellbook | +5% attack speed |
| Lodestone | +25% pickup radius |
| Grave Dust | +10% damage to enemies above 90% health |
| Coin Purse | +12% gold |
| Cracked Buckler | +8 armor |

**Rare**

| Item | Effect for each copy |
|---|---|
| Rat King's Tail | 10% chance on hit to add a poison that stacks |
| Powder Keg | 6% chance for a killed enemy to explode |
| Heavy Boots | Landing from a jump deals damage around the player, more from higher up |
| Butcher's Hook | Sliced enemies have a 5% chance to drop meat that heals 5 |
| Mason's Hammer | Broken walls throw twice the chunks, and chunks hit 50% harder |
| Hourglass Shard | States last 12% longer |
| Thorned Mail | Enemies that touch the player take damage, more with Fortitude |

**Epic**

| Item | Effect for each copy |
|---|---|
| Echo Bell | 8% chance for an ability to fire twice |
| Prism of States | +8% damage for each different state on the target |
| Raider's Banner | +25% damage to adventurers, elites and guardians |
| Bone Whistle | Every 40 kills a skeleton rises for 15 seconds, in any build |
| Glass Heart | +30% damage, −15% health |
| Captain's Signet | The class skill recovers 15% faster and launches enemies |

**Legendary**

| Item | Effect |
|---|---|
| Core Fragment | One only. Every 60 seconds a pulse kills every normal swarm enemy within 12 m |
| Borrowed Life | One only. Death instead restores half health, throws everything back, and uses up the item |
| Giant's Knuckle | 2% chance for a hit to deal 15 times its damage. Copies add 1% |
| Crown of the Swarm | +1% damage for every 10 enemies within 15 m |
| Stopped Clock | One only. When health falls under 25%, the swarm freezes for 4 seconds. Once a minute |
| Pact of Ash | One only. The player cannot regenerate. Every kill heals 1 |

**Cut from Megabonk's model:** a merchant, shrines and items unlocked between runs. Consider them once chests and gold work.

## 9. The run

| | Target |
|---|---|
| Floors | 5, of 10 minutes each |
| Levels | About 30 a floor, or one every 20 seconds |
| Level at the end of each floor | 30, 60, 90, 120, 150 |
| Length | 50 minutes of play, plus about 12 minutes of choosing cards |

Level 125 lands early on floor 5, so there is time to play a Mythic class. There is no level cap. Today's experience curve is too steep for this and must be refitted.

Early deaths must stay quick: restarting takes one press.

### The end: the Last Swarm

1. Killing the floor 5 guardian **wins the run**. The win is saved at that moment and the raid clock stops.
2. The Last Swarm begins at once. Normal limits are removed and every enemy type can appear.
3. The number alive stays near 500 for the frame rate. Enemies gain 25% health and 10% damage every 30 seconds without end.
4. Levels, cards and items keep coming.
5. The player can step onto the seal at any time to escape, or fight until they die. Dying here is still a win.
6. The end screen shows time survived and kills in the Last Swarm.

If the clock reaches 0:00 on floor 5 before the guardian dies, the core is breached as on any floor.

## 10. Build order

1. **Foundation.** Six attributes, rank and tier, mastery, class tiers, the experience curve. Uses only the schools already built.
2. **First slice.** The Blood school, the Hellfire Fusion and the full line from Pyromancer to Sovereign. Played on the three existing floors.
3. **Items.** Gold, chests and about twelve items from the list.
4. **Play it and judge.** Go on only if the slice is fun.
5. **Floors 4 and 5, and the Last Swarm.**
6. **More Fusions,** starting with pairs whose schools exist.
7. **Aegis, then Nature, then Earth,** each with its Fusions.
8. **Balance.**

Three floors end near level 90, so Legendary and Mythic tiers need a sandbox setting until floors 4 and 5 exist.

## 11. Still open

- Most schools and Fusions in `schools/` are drafts the designer has not reviewed.
- Whether three schools can ever make a triple Fusion. Not planned.
- Enemies, guardians and layouts for floors 4 and 5.
