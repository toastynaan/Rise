# 03 — Abilities, Classes and Progression

All numbers are starting values. Tune them by play.

## The idea

There are three ways to grow, and each does one job.

| System | Gives | How |
|---|---|---|
| Level-up cards | What your build **does** | Pick 1 of 3: new ability, ability upgrade, behaviour passive, movement skill. |
| Class | What your build **is** | Earned by what you invested in. Sets stat growth, changes ability behaviour, grants manual skills. |
| Free points | Where you **lean** | 1 point per level into Might, Vitality, Agility or Spirit. |

## XP and levels

- Every kill drops an XP orb. Orbs fly to the player inside the pickup radius (3 m). An orb left lying for 5 s drifts to the player at 4 m/s, slower than they run. (Added in the review pass: ranged builds kill far away, and a Force build left about 7,000 experience on the floor and finished four levels behind.)
- Target: the first level after about 20 seconds, level 4 after a minute, about level 20 at the end of a 10-minute floor.
- Curve: XP for the next level = `8 + 8 × level + 1 × level² + 0.2 × level³` (changed in the difficulty pass from `6 + 5 × level + 0.25 × level³`, which gave five levels in the first minute once the floor started with more enemies). A Crawler gives 1, a Brute 6, a Knight 150, the Seal Warden 400. The cubic part was added in M1: a late build kills twenty times as fast as an early one, and the linear curve reached level 18 in four minutes.
- Level-up pauses the game and shows three cards.

## The power curve (difficulty pass, after M2)

The first playtests of M2 were too easy: a build was overpowered inside the first floor. The rule now is:

- **An ability starts at its weakest form.** One wave that cuts one enemy. One bolt. One skeleton.
- **It grows in many small steps,** the way weapons grow in Megabonk: each ability has its own list of numbers that cards can raise, and a card raises one or two of them at random.
- **A build is strong only when it has earned it.** At the end of floor 1 an ability sits about a third of the way up its steps. The steps are sized for six floors.
- **Enemies grow as fast as the player.** See doc 02.

## Level-up cards

- Six ability slots.
- A card is one of: a new ability (if a slot is free), an upgrade to an owned ability, a behaviour passive, or a movement-slot skill.
- No plain stat cards. Stats come from the class and free points.
- Offers are weighted toward schools the player already owns, so builds come together. One of the three cards is always from an owned school once the player owns any.
- **Upgrades.** Each ability lists the numbers its cards can raise, how much one step adds, and how many steps each number has. An upgrade card rolls which numbers it raises and shows them, for example "Enemies cut 2 → 3". A number with all its steps taken is never rolled again. The number that adds bodies or targets is rolled more often than the rest.
- **Level.** An ability is level 1 when picked and gains a level for every step. It is maxed when every number is full (level 22 to 34, by ability).
- **Rarity.** An ability card is Common, Rare, Epic or Legendary and gives 1, 2, 3 or 4 steps. One step goes to one number. More steps are shared between two numbers. The chances are 72%, 20%, 6.5% and 1.5%. However many steps, it counts as one card toward a class. On a new ability's card the first step is the ability itself. Passives and movement skills have nothing to upgrade and are always Common.
- Chests offer three ability cards of a raised rarity: Rare or better from adventurers, Epic or better from the two sealed alcoves.

## Abilities

"Steps" is how many times cards can raise that number.

### Blade

| Ability | Starts as | Numbers cards raise (per step, steps) |
|---|---|---|
| Severing Slash | One cutting wave at the nearest enemy every 1.3 s. 10 damage. It cuts the first enemy it reaches. | Enemies cut +1 (6: the last step cuts everything in its path and slices breakable walls). Damage +3 (10). Waves +1 (4, in a fan). Cooldown −0.1 s (5). Wave width +15% (4). |
| Blade Orbit | One blade circling the player. 6 damage. It cuts everything between the player and itself as it sweeps round. Not offered as a first ability. | Blades +1 (5: the last step also flares the circle outward every few seconds). Damage +2 (8). Circle size +0.3 m (4). Spin speed (4). |
| Cleave | One heavy cut at the toughest enemy nearby every 3 s. 30 damage. Not offered as a first ability. | Damage +10 (10). Cooldown −0.2 s (6). Cut width +0.5 m (4). Extra cuts +1 (2). |

### Force

| Ability | Starts as | Numbers cards raise (per step, steps) |
|---|---|---|
| Psychic Bolt | One bolt at the nearest enemy every 1.2 s. 10 damage. It knocks the target back into others. | Bolts +1 (5). Damage +3 (10). Cooldown −0.08 s (5). Burst size +0.35 m (5). Knockback +2 (4). |
| Gravity Well | A 3.5 m well at the densest group every 9 s. It drags enemies in for 2.5 s and deals no damage. Not offered as a first ability. | Well size +0.6 m (6). Crush damage +15 when it closes (8). Release blast +15, throwing everything outward (5). Cooldown −0.6 s (5). Duration +0.4 s (4). |
| Telekinetic Grasp | Lifts the nearest enemy every 3.5 s and hurls it at the densest group. The landing deals 16 damage in 2 m. | Bodies thrown +1 (5). Impact damage +4 (8). Impact size +0.25 m (4). Cooldown −0.25 s (4). Grip (2: first wall chunks, then Brutes). |

### Necromancy

| Ability | Starts as | Numbers cards raise (per step, steps) |
|---|---|---|
| Raise Dead | One skeleton warrior. 40 health, 8 damage every 0.8 s. Raised again for 3 Souls. | Warriors +1 (14). Warrior damage +20% (8). Warrior health +20% (6). Strike speed +8% (5). |
| Shadow Archer | One skeleton archer that stays close and shoots up to 13 m. 9 damage every 1.3 s. Raised again for 4 Souls. | Archers +1 (7). Arrow damage +20% (8). Shooting speed +8% (5). Arrow burst +30% (4). |
| Bone Colossus | One giant. 300 health. Its slam deals 26 damage, throws enemies back and breaks breakable walls. Raised again for 20 Souls. Not offered as a first ability. | Health +30% (6). Slam damage +20% (6). Slam size +10% (4). Slam speed +10% (4). Colossi +1 (2, rolled rarely). |

### Hand-fired skills

These have one set of numbers and are not upgraded. They were made weaker in the difficulty pass, because a class arrives while enemies still die in one hit.

| Skill | Cooldown | Damage |
|---|---|---|
| Kinetic Slam | 9 s (was 6) | 45 (was 60), 5.5 m |
| Judgement Cut | 11 s (was 8) | 50 (was 70), 4.5 m |
| Command | 14 s (was 10) | Summons deal double for 4 s |
| Flash Step | 5 s (was 4) | 15 (was 25) |
| Kinetic Leap | 6 s (was 5) | 10 (was 15) |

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
| Might | +3% damage (was 4% before the difficulty pass). +3% knockback and throw force. |
| Vitality | +8 max health. +0.1 health per second. |
| Agility | +1.5% run speed. +2% jump height. Cooldowns recover 1.5% faster. |
| Spirit | +3% area. +3% duration. +4% summon damage. +3% summon health. +1 summon for every 3 points. (Summons scaled with Might until the review pass, which made Spirit the weaker pick for an army build.) |

- Cooldown speed uses one formula: `cooldown = base / (1 + 0.015 × Agility)`. It cannot reach zero.
- The player gets **1 free point per level**. Points are banked. They are spent in the status window (Tab) at any time.
- The HUD shows a small marker when points are unspent.

## Classes

A class is earned from the build. It replaces school mastery, awakenings and pairings from the vision pack.

### Tiers

| Tier | Earned when | Gives |
|---|---|---|
| 0 — Core-Touched | Start of the run | Nothing. 1 free point per level only. |
| 1 — School class | 6 cards spent on one school (was 4) | 2 automatic attribute points per level. One behaviour change. The school's manual skill on left mouse. |
| 2 — Pair class | Already Tier 1, 6 cards in a second school (was 4), level 16 or higher (was 8) | 3 automatic points per level. One cross-school behaviour change. The second school's manual skill on right mouse. |
| 3 — Triple class | After the prototype | A rare, build-defining class. |

- A card counts for its school whatever it is: a new ability, an upgrade, a passive or a movement skill.
- When the player qualifies, the next level-up shows a **Class Evolution** screen before the cards.
- If the player qualifies for two classes at once, they choose one. The other stays available later.
- Automatic points start from the level the class was earned. They are not paid back for earlier levels.
- A class the player has never earned shows as "???" in the codex. Players find builds by trying them.

### M1 classes

| Class | Schools | Auto points per level | Behaviour change |
|---|---|---|---|
| Severer | Blade | Might +1, Agility +1 | Cuts kill any normal enemy left under a quarter of its health. Cutting waves go one enemy further. (Changed in M1: every cut kill already slices, so "every Blade kill slices" gave nothing.) |
| Kineticist | Force | Might +1, Spirit +1 | Enemies killed by knockback are launched as projectiles that damage what they hit. |
| Sword Emperor | Blade + Force | Might +1, Agility +1, Spirit +1 | Blade Orbit blades fly to an open Gravity Well, cut what it holds twice as fast, and return. Every thrown or launched body slices what it lands on. |

### M2 classes

| Class | Schools | Auto points per level | Behaviour change |
|---|---|---|---|
| Necromancer | Necromancy | Spirit +1, Vitality +1 | Three more skeleton warriors (was five). Raising a fallen summon costs half the Souls. Grants Command. |
| Grave Warlord | Necromancy + Force | Spirit +1, Might +1, Vitality +1 | The army charges into any open Gravity Well. Telekinetic Grasp also hurls your own skeleton warriors (half as many as the enemies it lifts). They burst where they land for 1.5 times a thrown enemy's damage and rise again for free. |
| Deathblade | Necromancy + Blade | Spirit +1, Might +1, Agility +1 | Skeleton warriors carry spectral blades. Their kills slice. Each Severing Slash is copied by the three warriors nearest to the player. |

## M2: Necromancy and Souls

The three summon abilities are listed under Abilities above.

As built in M2:
- Army size: about 10–20 at the end of floor 1. With every step taken it is 15 warriors, 8 archers and 3 colossi. The Necromancer gives 3 more warriors, and every 3 points of Spirit one more.
- Summons added by an upgrade are raised for free, at once. Summons die. One that died is raised again for **Souls**, one at a time on the ability's cooldown.
- Souls: one for every four kills (five before the difficulty pass) and one every 3 s, capped at 50 held. Only Necromancy uses them. (Changed while building: at one Soul per kill the count never left 50, so Souls limited nothing.) (The 3 s trickle was added in the review pass. Without it a wiped army could not kill, so it earned no Souls and never came back.)
- Summon damage grows with Spirit (+4% a point), and so does summon health (+3% a point). The swarm lands one hit on a summon every 0.6 s. Summons do not use the player's passives.
- The school's weakness is area damage. A Knight's cleave and charge, the Mage's circles and a Volatile's blast all hurt summons. After a wipe the army comes back one summon at a time, and early in a run Souls run out.
- The Warden's slam and shockwave ring and the Archer's arrows hurt summons too. Every enemy area attack now goes through one helper, so none can skip the army. (Built in the review pass.)

## Systemic rules (so players find their own builds)

Abilities do not check for specific other abilities. They react to tags and states. Any ability that fits a rule joins the combo.

| Rule | Example it creates |
|---|---|
| Anything **being knocked back** takes 50% more cut damage. (Built as "staggered", because swarm enemies have no air state while alive.) | Push with Force, slice with Blade. |
| Anything **held** in a well can be targeted by "densest group" abilities. | Gravity Well plus Telekinetic Grasp, Psychic Bolt burst, Cleave. |
| Anything **thrown** deals impact damage by its mass and speed. | Thrown Brutes hit harder than thrown Crawlers. Wall chunks hit hardest. |
| A **heavy hit** next to a marked wall breaks it. | Throw a Brute through a wall into the room behind. |
| A **body** that is sliced or launched can hurt what is behind it or under it. | Bleeding Edge (sliced bodies spray), Aftershock and Kineticist (launched bodies hit where they land), Sword Emperor (those landings slice). |

No rule can trigger itself: a hit caused by a rule is marked secondary, and secondary hits cause no further effects.
