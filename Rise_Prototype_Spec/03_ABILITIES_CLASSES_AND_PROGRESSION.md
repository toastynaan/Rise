# 03 — Abilities, Classes and Progression

All numbers are starting values. Tune them by play.

## The idea

There are three ways to grow, and each does one job.

| System | Gives | How |
|---|---|---|
| Level-up cards | What your build **does** | Pick 1 of 3: new ability, ability rank, behaviour passive, movement skill. |
| Class | What your build **is** | Earned by what you invested in. Sets stat growth, changes ability behaviour, grants manual skills. |
| Free points | Where you **lean** | 1 point per level into Might, Vitality, Agility or Spirit. |

## XP and levels

- Every kill drops an XP orb. Orbs fly to the player inside the pickup radius (3 m).
- Target: one level about every 30–40 seconds. 15–20 levels in a 10-minute floor.
- Starting curve: XP for the next level = `6 + 5 × level`. A Crawler gives 1, a Brute 6, a mini-boss 150.
- Level-up pauses the game and shows three cards.

## Level-up cards

- Six ability slots. Five ranks per ability.
- A card is one of: a new ability (if a slot is free), a rank for an owned ability, a behaviour passive, or a movement-slot skill.
- No plain stat cards. Stats come from the class and free points.
- Offers are weighted toward schools the player already owns, so builds come together. One of the three cards is always from an owned school once the player owns any.
- Rarity (Common to Legendary) is used from M2. In M1 all cards are equal.

## M1 abilities

### Blade

| Ability | Behaviour | Ranks |
|---|---|---|
| Severing Slash | A cutting wave toward the nearest enemy. Kills slice the body. | 1: one wave, hits 4. 2: more damage. 3: passes through everything. 4: a second, crossing wave. 5: three waves in a fan. |
| Blade Orbit | Blades circle the player and cut what they touch. | 1: two blades. 2: three. 3: wider and faster. 4: four. 5: six, and they flare outward every few seconds. |
| Cleave | A heavy cut at the toughest enemy nearby. The tool for Brutes and mini-bosses. | 1: one cut. 2: more damage. 3: also hits enemies beside the target. 4: shorter cooldown. 5: a second cut on any target that survives. |

### Force

| Ability | Behaviour | Ranks |
|---|---|---|
| Psychic Bolt | A bolt at the nearest enemy. It knocks the target back into others. | 1: one bolt. 2: more damage. 3: two bolts. 4: the bolt bursts on impact. 5: four bolts. |
| Gravity Well | Opens at the densest group and drags enemies in. | 1: 3 s pull. 2: larger. 3: crushes for damage at the end. 4: shorter cooldown. 5: throws everything outward when it closes. |
| Telekinetic Grasp | Lifts the nearest enemies and hurls them at the densest group. The impact damages an area. | 1: one Crawler. 2: two. 3: three, and wall chunks if any are near. 4: Brutes too. 5: five. |

### Behaviour passives (M1 set)

| Passive | School | Effect |
|---|---|---|
| Bleeding Edge | Blade | Sliced enemies spray. Enemies in the spray take damage. |
| Aftershock | Force | Launched enemies damage the enemies they land on. |
| Momentum | Force | Each second of continuous running adds knockback, up to a cap. |
| Whetstone | Blade | Every fifth cut from any Blade ability hits twice. |

## Attributes

Four attributes. Each is visible in play.

| Attribute | Per point |
|---|---|
| Might | +4% damage. +3% knockback and throw force. |
| Vitality | +8 max health. +0.1 health per second. |
| Agility | +1.5% run speed. +2% jump height. Cooldowns recover 1.5% faster. |
| Spirit | +3% area. +3% duration. In M2, +1 summon for every 3 points. |

- Cooldown speed uses one formula: `cooldown = base / (1 + 0.015 × Agility)`. It cannot reach zero.
- The player gets **1 free point per level**. Points are banked. They are spent in the status window (Tab) at any time.
- The HUD shows a small marker when points are unspent.

## Classes

A class is earned from the build. It replaces school mastery, awakenings and pairings from the vision pack.

### Tiers

| Tier | Earned when | Gives |
|---|---|---|
| 0 — Core-Touched | Start of the run | Nothing. 1 free point per level only. |
| 1 — School class | 4 ranks invested in one school | 2 automatic attribute points per level. One behaviour change. The school's manual skill on left mouse. |
| 2 — Pair class | Already Tier 1, 4 ranks in a second school, level 8 or higher | 3 automatic points per level. One cross-school behaviour change. The second school's manual skill on right mouse. |
| 3 — Triple class | After the prototype | A rare, build-defining class. |

- A rank is one card spent on an ability of that school. A new ability counts as its first rank.
- When the player qualifies, the next level-up shows a **Class Evolution** screen before the cards.
- If the player qualifies for two classes at once, they choose one. The other stays available later.
- Automatic points start from the level the class was earned. They are not paid back for earlier levels.
- A class the player has never earned shows as "???" in the codex. Players find builds by trying them.

### M1 classes

| Class | Schools | Auto points per level | Behaviour change |
|---|---|---|---|
| Severer | Blade | Might +1, Agility +1 | Every Blade kill slices. Cutting waves go one enemy further. |
| Kineticist | Force | Might +1, Spirit +1 | Enemies killed by knockback are launched as projectiles that damage what they hit. |
| Sword Emperor | Blade + Force | Might +1, Agility +1, Spirit +1 | Blade Orbit blades are flung at enemies held in a Gravity Well and return. Thrown enemies are sliced on impact. |

### M2 classes

| Class | Schools | Auto points per level | Behaviour change |
|---|---|---|---|
| Necromancer | Necromancy | Spirit +1, Vitality +1 | Summon cap +5. Summons that die return after a short delay at half Soul cost. |
| Grave Warlord | Necromancy + Force | Spirit +1, Might +1, Vitality +1 | Gravity Well pulls enemies into the army. Telekinetic Grasp can hurl your own skeletons, which explode into bone shards and re-raise for free. |
| Deathblade | Necromancy + Blade | Spirit +1, Might +1, Agility +1 | Skeletons carry spectral blades. Their kills slice. Each Severing Slash is copied by the three nearest skeletons. |

## M2: Necromancy and Souls

| Ability | Behaviour |
|---|---|
| Raise Dead | Skeleton warriors that fight near the player. The core of the army. |
| Shadow Archer | Ranged skeletons that stay behind the line. |
| Bone Colossus | One heavy summon that crushes and blocks. |

- Army size at the end of a run: 30–50, from ranks and Spirit.
- Summons die. They are re-raised automatically for **Souls**.
- Souls drop from kills (1 per kill, capped at 50 held). Only Necromancy uses them.
- If the army is wiped and Souls are empty, the player is exposed until kills refill them. That is the school's weakness.

## Systemic rules (so players find their own builds)

Abilities do not check for specific other abilities. They react to tags and states. Any ability that fits a rule joins the combo.

| Rule | Example it creates |
|---|---|
| Anything **airborne** takes extra cut damage. | Launch with Force, slice with Blade. |
| Anything **held** in a well can be targeted by "densest group" abilities. | Gravity Well plus Telekinetic Grasp, Psychic Bolt burst, Cleave. |
| Anything **thrown** deals impact damage by its mass and speed. | Thrown Brutes hit harder than thrown Crawlers. Wall chunks hit hardest. |
| A **heavy hit** next to a marked wall breaks it. | Throw a Brute through a wall into the room behind. |
| A **slice** produces two pieces, and pieces are thrown objects. | Bleeding Edge, Aftershock and Sword Emperor all build on this. |

Each rule has a per-target cooldown and cannot trigger itself.
