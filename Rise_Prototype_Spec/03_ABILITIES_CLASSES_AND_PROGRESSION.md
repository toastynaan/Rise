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
- Target: the first level after about 10 seconds, level 4 or 5 after a minute, about level 21 at the end of a 10-minute floor.
- Curve: XP for the next level = `2 + 3 × level + 0.5 × level² + 0.2 × level³`. Level 2 costs 6, level 3 costs 12, level 4 costs 21, level 10 costs 277. (Changed after the first play of the formula pass from `8 + 8 × level + 1 × level² + 0.2 × level³`: the floor now opens with few enemies, and the early levels have to be cheap enough to earn on them. Later levels cost about the same as before.) A Crawler gives 1, a Brute 6, a Knight 150, the Seal Warden 400. The cubic part was added in M1: a late build kills twenty times as fast as an early one, and the linear curve reached level 18 in four minutes.
- Level-up pauses the game and shows three cards.
- Over three floors (formula pass): about level 21 at the end of floor 1, 32 at the end of floor 2 and 44 at the end of floor 3. Tougher enemies give more experience, so the same curve carries all three.

## The power curve (difficulty pass, after M2)

The first playtests of M2 were too easy: a build was overpowered inside the first floor. The rule now is:

- **An ability starts at its weakest form.** One wave that cuts one enemy. One bolt. One skeleton.
- **It grows in many small steps,** the way weapons grow in Megabonk: each ability has its own list of numbers that cards can raise, and a card raises one or two of them at random.
- **A build is strong only when it has earned it.** At the end of floor 1 an ability sits about a third of the way up its steps. The steps are sized for six floors.
- **Enemies grow as fast as the player.** See doc 02.

## The formula (formula pass, 21 December 2026)

The difficulty pass kept pace by giving the same enemies seven times the health. A look at how Megabonk, Vampire Survivors, HoloCure, Deep Rock Galactic: Survivor, Brotato, Risk of Rain 2 and Hades do it gave a better formula. Three floors now exist to carry it.

1. **Small steps.** An ability still grows by random steps from its own list. Two tools fix bad luck: a reroll and a banish.
2. **A milestone.** At level 6 an ability takes a form: a choice of two that changes how it behaves or what it is good at.
3. **Enemies are replaced more than inflated.** Inside a floor the same enemy only doubles in health. The floor gets harder because tougher types join and the crowd thickens. A weak enemy stays weak, so the player sees their own growth.
4. **A sawtooth.** Each floor has its own enemy types, a step above the last floor's. A new floor's enemies take two or three hits from the build that was one-shotting the floor below. By the end of the floor the build has caught up. Each floor's flood is bigger than the last.
5. **A smaller stat budget.** A free attribute point comes every second level, not every level.
6. **Rarity follows depth.** Floor 1 deals mostly Common cards. Deeper floors deal rarer ones, and each new floor's core gives a high-rarity pick.

Not built from the formula: a second and third milestone, and evolution (a maxed ability turning into a second version).

## Level-up cards

- Six ability slots.
- **Three schools a run** (schools pass). With nine schools (eight before the Ki pass), a run draws on at most three. Once the player holds cards from three schools, cards from the others stop appearing. The number is one setting (`max_schools` on `Player/LevelUp`) and is the developer agent's choice.
- **The first pick** is one ability from each of three schools chosen at random (it was one from each school when there were three).
- A card is one of: a new ability (if a slot is free), an upgrade to an owned ability, a behaviour passive, or a movement-slot skill.
- No plain stat cards. Stats come from the class and free points.
- Offers are weighted toward schools the player already owns, so builds come together. One of the three cards is always from an owned school once the player owns any.
- **Upgrades.** Each ability lists the numbers its cards can raise, how much one step adds, and how many steps each number has. An upgrade card rolls which numbers it raises and shows them, for example "Enemies cut 2 → 3". A number with all its steps taken is never rolled again. The number that adds bodies or targets is rolled more often than the rest.
- **Level.** An ability is level 1 when picked and gains a level for every step. It is maxed when every number is full (level 22 to 34, by ability).
- **Rarity.** An ability card is Common, Rare, Epic or Legendary and gives 1, 2, 3 or 4 steps. One step goes to one number. More steps are shared between two numbers. However many steps, it counts as one card toward a class. On a new ability's card the first step is the ability itself. Passives and movement skills have nothing to upgrade and are always Common.
- **Rarity by floor** (formula pass; it was 72%, 20%, 6.5% and 1.5% everywhere):

| Floor | Common | Rare | Epic | Legendary |
|---|---:|---:|---:|---:|
| 1 | 86% | 12% | 2% | 0% |
| 2 | 74% | 20% | 5% | 1% |
| 3 | 62% | 26% | 9% | 3% |

- Chests offer three ability cards of a raised rarity: Rare or better from adventurers, Epic or better from the two sealed alcoves.
- **The core's gift.** On arriving at floor 2 the core offers three cards that are Epic or better. On floor 3 they are Legendary.
- **Reroll and banish** (formula pass). On a level-up, chest or core card screen the player can reroll (R: three new cards) or banish (B, then a card: that card is never offered again this run, and three new cards are dealt). A run starts with 2 rerolls and 1 banish. Each new floor gives 1 reroll.
- **Forms** (formula pass). When a card takes an ability to level 6, the player picks one of two forms for it and keeps it for the run. The card that will do this says so. The forms are listed under Abilities.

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

### The five elemental schools (schools pass, 21 December 2026)

Fire, Frost, Lightning, Void and Soul complete the eight schools of the vision pack. Each has three abilities and one or two status effects. These are a first pass: the numbers were set with the balance bot so that each school deals about what Blade and Force do on floor 1.

**Status effects.** Every hit of an elemental ability leaves its school's status on the target.

| Status | School | What it does |
|---|---|---|
| Burning | Fire | Loses health every half second. When it dies the fire jumps to two enemies beside it, at 60% strength, for 2.5 s. |
| Chilled | Frost | Walks slower, by the share the ability gives (35% for Ice Shards). At most 80%. |
| Frozen | Frost | Cannot move or attack. Takes 1.5 times the damage of every hit. Heavy enemies and bosses are Chilled by half (bosses 40%) and not Frozen. |
| Shocked | Lightning | The next hit on it, from any school, sends an arc to the nearest other enemy within 4 m. The arc deals the ability's arc damage and leaves that enemy Shocked for 3 s. |
| Corrupted | Void | Takes more damage from every hit, by the share the ability gives (15% to 20% at first). |
| Marked | Soul | When it dies the player gains one Soul and 0.15 health. |

- **Thermal Shock** is the one reaction between two schools. Fire on a Chilled or Frozen enemy, or frost on a Burning one, ends both effects in a burst: twice the hit's damage to everything within 2.6 m.
- Frozen, Shocked and Corrupted profit every school, which is what makes a second school worth taking.
- A reaction never starts another reaction.
- Bosses can burn, be Chilled (at most half their speed) and be Corrupted. Shocked and Marked do nothing to them.

#### Fire

| Ability | Starts as | Numbers cards raise (per step, steps) |
|---|---|---|
| Fireball | One fireball at the thickest group every 1.6 s. 8 damage in a 1.4 m burst. Burning: 2 a second for 3 s. | Fireballs +1 (4). Damage +3 (10). Cooldown −0.1 s (5). Burst size +0.25 m (5). Burn damage +1.5 a second (6). |
| Flame Nova | A ring of fire around the player every 2.6 s, when an enemy is within 3.2 m. 9 damage, and a strong push. Burning: 2 a second for 3 s. | Ring size +0.4 m (6). Damage +3 (10). Cooldown −0.2 s (6). Burn damage +1 a second (6). |
| Inferno | A 2.6 m patch of fire under the thickest group every 6 s. 3 damage twice a second for 4 s. Not offered as a first ability. | Fire size +0.3 m (6). Damage each tick +1 (10). Lasts +0.5 s (6). Cooldown −0.4 s (5). Fires +1 (2). |

#### Frost

| Ability | Starts as | Numbers cards raise (per step, steps) |
|---|---|---|
| Ice Shards | Two shards at the nearest enemy every 1.1 s. 8 damage each. Chilled: 35% slower for 2.5 s. | Shards +1 (5). Damage +3.5 (10). Cooldown −0.07 s (5). Enemies pierced +1 (4). Slow +5% (5). |
| Frost Nova | A ring of frost around the player every 4 s, when an enemy is within 3.2 m. 8 damage. Frozen for 2 s. Not offered as a first ability. | Ring size +0.4 m (6). Freeze time +0.25 s (6). Cooldown −0.3 s (6). Damage +6 (8). |
| Glacier Breaker | An 8 m row of ice spikes toward the thickest group every 4 s. 16 damage. It throws what it kills and freezes the rest for 2 s. | Damage +9 (10). Length +1 m (5). Width +0.15 m (5). Cooldown −0.3 s (5). Rows +1 (2). |

#### Lightning

| Ability | Starts as | Numbers cards raise (per step, steps) |
|---|---|---|
| Lightning Bolt | A bolt from the sky on the nearest enemy every 0.9 s. 12 damage in 1 m. Shocked: a 5 damage arc. | Strikes +1 (5, on random enemies). Damage +4 (10). Cooldown −0.05 s (6). Strike size +0.25 m (5). Arc damage +3 (6). |
| Chain Lightning | Strikes the nearest enemy every 1.8 s, then jumps to three more within 4.5 m. 13 damage, 15% less with each jump. | Jumps +1 (8). Damage +4 (10). Cooldown −0.12 s (6). Jump distance +0.5 m (4). |
| Thunderstorm | A 6 m storm over the thickest group every 8 s. For 4 s it strikes a random enemy beneath it every 0.4 s for 16 damage in 1.6 m. Not offered as a first ability. | Damage +5 (10). Lasts +0.5 s (6). Time between strikes −0.03 s (6). Storm size +0.6 m (5). Cooldown −0.5 s (5). |

#### Void

| Ability | Starts as | Numbers cards raise (per step, steps) |
|---|---|---|
| Void Orb | A slow orb through the thickest group every 3.2 s. It drags enemies along, deals 4 damage four times a second to what it touches, and implodes for 14 after 11 m. Corrupted: 15% more damage taken for 4 s. | Damage each tick +1.5 (10). Implosion damage +5 (8). Orb size +0.2 m (6). Cooldown −0.2 s (5). Orbs +1 (2). Extra damage taken +3% (5). |
| Spatial Collapse | Folds space under the thickest group every 7 s: enemies within 4.5 m are dragged to one point and crushed for 22. Corrupted: 20%. Not offered as a first ability. | Damage +7 (10). Size +0.4 m (6). Cooldown −0.4 s (6). Extra damage taken +4% (5). |
| Rift Prison | A 3.2 m rift under the thickest group every 8 s. For 4 s enemies inside are held there, take 3 damage twice a second and are Corrupted by 20%. Not offered as a first ability. | Lasts +0.5 s (6). Rift size +0.3 m (6). Damage each tick +1 (10). Cooldown −0.5 s (5). Extra damage taken +4% (5). |

#### Soul

| Ability | Starts as | Numbers cards raise (per step, steps) |
|---|---|---|
| Soul Drain | Drains the three nearest enemies within 9 m every 1.3 s. 10 damage each, and 0.3 health to the player for each. Marks them for 6 s. | Enemies drained +1 (6). Damage +5 (10). Cooldown −0.08 s (6). Health for each enemy +0.1 (6). Reach +1 m (4). |
| Soul Shards | Two shards at random enemies every 1.4 s. 11 damage each, and 2% more for every Soul held. Marks them. | Shards +1 (6). Damage +3.5 (10). Cooldown −0.09 s (6). Damage for each Soul held +0.5% (6). |
| Soul Devour | Every 4 s, every Marked enemy within 8 m that is under 35% health dies at once and its body is dragged to the player. Other Marked enemies take 18 damage. Heavy enemies cannot be devoured. Not offered as a first ability. | Devours below +4% (6). Reach +1 m (5). Cooldown −0.35 s (6). Damage to the rest +6 (10). |

- **Souls** are shared with Necromancy. A Soul build earns them from kills, over time and from Marked deaths, and Soul Shards grow with the Souls held. A Necromancy and Soul build must choose between spending Souls on summons and holding them for damage.
- Healing is in flat amounts, not a share of damage, so it does not grow with the build's damage.

#### Forms of the elemental abilities

| Ability | Form | What it does |
|---|---|---|
| Fireball | Cluster Bomb | Bursts 60% wider and 20% harder. 15% slower. |
| Fireball | Scorch | Enemies burn twice as hard, and half again as long. |
| Flame Nova | Second Sun | A second, wider ring follows the first. |
| Flame Nova | Backdraft | 40% harder, and throws enemies three times as far. |
| Inferno | Firestorm | Half again as much ground. 15% slower. |
| Inferno | Kiln | 80% more damage and burn. 15% smaller. |
| Ice Shards | Hail | Twice as many shards, each 40% weaker. |
| Ice Shards | Glacial Lance | Pierce 4 more enemies and hit 50% harder. 20% slower. |
| Frost Nova | Deep Freeze | Frozen 60% longer. 15% slower. |
| Frost Nova | Ice Burst | A second, wider ring follows the first. |
| Glacier Breaker | Fissure | 80% longer and 30% wider. |
| Glacier Breaker | Avalanche | Two more rows fan out. Each row 25% weaker. |
| Lightning Bolt | Forked | Twice as many strikes, each 35% weaker. |
| Lightning Bolt | Thunderclap | Strikes more than twice as wide and 30% harder. 20% slower. |
| Chain Lightning | Overload | The chain grows 10% stronger with each jump. |
| Chain Lightning | Twin Chain | A second chain starts from another enemy. Both 20% weaker. |
| Thunderstorm | Tempest | Strikes twice as often, each 30% weaker. |
| Thunderstorm | Eye of the Storm | The storm stays over the player. 20% smaller. |
| Void Orb | Event Horizon | Half again as large, and drags twice as hard. |
| Void Orb | Unstable | The implosion deals 2.2 times the damage. The touch 30% less. |
| Spatial Collapse | Twin Collapse | A second collapse opens at another group. |
| Spatial Collapse | Aftermath | After the crush, a blast throws the survivors outward. |
| Rift Prison | Maw | The rift snaps shut for 45 damage. |
| Rift Prison | Wide Rift | Half again as large, and holds 30% harder. |
| Soul Drain | Siphon | 2.5 times the health for each enemy. 10% less damage. |
| Soul Drain | Wither | Drains 3 more enemies. |
| Soul Shards | Hungry Shards | Shards fly on through 3 more enemies. |
| Soul Shards | Soul Lance | 60% harder and 80% wider bursts. 20% slower. |
| Soul Devour | Feast | Each enemy devoured gives 1 health. |
| Soul Devour | Gluttony | Reaches half again as far, and devours enemies with a quarter more health. |

### Ki, and the gaps in the other schools (Ki pass, 22 December 2026)

The designer asked for a ninth school, Ki, "that allows you to punch", and for the gaps to be filled. The vision pack does not have this school.

**Rule for borrowed ideas (the designer's, 22 December 2026).** From Diablo, Path of Exile and other games, take attacks only. Their systems (skill roles, resource meters, gems) do not fit a game where abilities fire by themselves. An earlier proposal gave Ki a meter and was dropped for this reason.

**Where an attack hits.** Each school should have something that hits near the player, something at range and something for a crowd. Lightning and Void had nothing near the player, and the bot died most with those two. Soul had nothing for a crowd. The three abilities below fill those gaps.

**Ruptured**, Ki's status: a Ruptured enemy bursts when it dies. The burst hurts everything within 2.3 m and Ruptures one more enemy within 3.2 m, at 70% strength, for 4 s. Bosses ignore it.

| Ability | School | Starts as | Numbers cards raise (per step, steps) |
|---|---|---|---|
| Flurry | Ki | A punch at the nearest enemy within 2.6 m every 0.42 s, for 7 damage. Every third punch is a heavy blow: 2.5 times the damage to everything in a strip 3.2 m long in front of the player, with knockback. For 0.2 s after it the player cannot be hurt. | Damage +2 (10). Time between punches −0.03 s (6). Heavy blow damage +30% (6). Heavy blow width +0.2 m (5). Reach +0.25 m (4). |
| Palm Strike | Ki | Every 3 s, strikes the toughest enemy within 3.6 m for 14 damage and Ruptures it for 5 s (burst 16). Not offered as a first ability. | Damage +6 (10). Burst damage +5 (8). Cooldown −0.25 s (6). Enemies struck +1 (3). |
| Spirit Fists | Ki | Two ghost fists at random enemies within 12 m every 1.5 s. 9 damage, strong knockback, and each punches through two enemies. | Fists +1 (5). Damage +3 (10). Cooldown −0.1 s (5). Enemies punched through +1 (4). |
| Electric Field | Lightning | A field 3.4 m around the player. Every 0.7 s arcs strike three random enemies inside for 8 damage, knock them back and leave them Shocked. Not offered as a first ability. | Enemies struck +1 (5). Damage +2.5 (10). Field size +0.3 m (6). Time between strikes −0.05 s (5). Arc damage +2 (6). |
| Null Field | Void | A field 3 m around the player. Every 1.1 s it deals 3 damage to every enemy inside, Corrupts it (15%) and shoves it away. Not offered as a first ability. | Damage +1.5 (10). Field size +0.3 m (6). Push +1 (5). Time between pulses −0.08 s (5). Extra damage taken +3% (5). |
| Spirit Spiral | Soul | Every 4 s, when an enemy is within 7 m, two spirits spiral outward from the player for 2.6 s. Each deals 7 damage to what it passes and Marks it. | Spirits +1 (5). Damage +2.5 (10). Cooldown −0.3 s (5). Reach +0.6 m (5). |

Electric Field is from the vision pack. Null Field and Spirit Spiral are new.

| Ability | Form | What it does |
|---|---|---|
| Flurry | Hundred Fists | Punches come 40% faster. Each deals 20% less. |
| Flurry | Iron Fist | Every second punch is a heavy blow, and it reaches 30% further. |
| Palm Strike | Open Palm | Strikes 2 more enemies. Each strike deals 20% less. |
| Palm Strike | Death Touch | A normal enemy left under 25% health dies at once. Bursts hit 50% harder. |
| Spirit Fists | Barrage | Twice as many fists. Each deals 40% less. |
| Spirit Fists | Comet Fist | 60% harder and twice as wide a burst. 20% slower. |
| Electric Field | Faraday Cage | Strikes twice as many enemies. Each strike deals 30% less. |
| Electric Field | Live Wire | Strikes hit 50% harder and arc twice as hard. The field is 15% smaller. |
| Null Field | Repulsor | Pushes twice as hard, and the field is 25% larger. |
| Null Field | Decay | More than twice the damage. Pushes half as hard. |
| Spirit Spiral | Wraith Swarm | Twice as many spirits. Each deals 35% less. |
| Spirit Spiral | Haunt | Spirits circle twice as long and hit 20% harder. |

**Status passives.** One for each of the six newer schools. Each changes how its school's status works.

| Passive | School | Effect |
|---|---|---|
| Wildfire | Fire | The fire of a burning body jumps to 4 enemies, not 2, and keeps 85% of its strength, not 60%. |
| Shatter | Frost | A Frozen enemy that dies bursts for 14 damage within 2.2 m. |
| Conductor | Lightning | A shock arc strikes two enemies, not one. |
| Unravel | Void | Corrupted enemies take a further 15% damage. |
| Soul Feast | Soul | A Marked enemy that dies gives two Souls and twice the health. |
| Pressure Points | Ki | The burst of a Ruptured body Ruptures two enemies, not one. |

**Still not built for the six newer schools:** movement skills, pairing classes and any rule on their starter classes. Necromancy still has no passive. Classes are redesigned in the next pass.

### Forms (formula pass)

Each ability offers these two at level 6. A form is worked out after the upgrade steps, so later upgrades are multiplied too.

| Ability | Form | What it does |
|---|---|---|
| Severing Slash | Crosscut | The same waves also go out behind the player. |
| | Heavy Edge | +60% damage, waves half again as wide, 25% slower. |
| Blade Orbit | Outer Ring | A second ring of as many blades, further out, turning the other way. |
| | Razor Wind | Blades spin 70% faster and cut 40% harder. |
| Cleave | Headsman | +50% damage. Kills any normal enemy it leaves under 40% health. |
| | Reaping Arc | The cut is three times as wide and hits 20% softer. |
| Psychic Bolt | Lance | A bolt flies on through the crowd and bursts three times. A wall still stops it. |
| | Concussion | Bursts 80% wider, 80% more knockback, +30% damage, 20% slower. |
| Gravity Well | Twin Wells | A second well opens at another group. |
| | Singularity | Drags twice as hard, lasts 30% longer, +20 crush damage. |
| Telekinetic Grasp | Barrage | 3 more bodies thrown, each landing 25% softer. |
| | Meteor | Landings 70% wider and 60% harder, 25% slower. |
| Raise Dead | Legion | 2 more warriors, then 30% more warriors on top of the total. |
| | Death Guard | Warriors have 70% more health and hit 30% harder. |
| Shadow Archer | Volley | Archers shoot 50% faster. |
| | Blast Arrows | Arrows burst twice as wide and hit 20% harder. |
| Bone Colossus | Twin Colossi | A second Colossus, each with 20% less health. |
| | Titan | Twice the health, +50% damage, slam 30% wider. |

### Hand-fired skills

A run has one class skill, on left mouse: the skill of the first class's school (the designer's ruling, 22 December 2026). The movement skill on Shift is separate. These have one set of numbers and are not upgraded. The first three were made weaker in the difficulty pass, because a class arrives while enemies still die in one hit. What each does is in doc 01.

| Skill | Cooldown | Damage |
|---|---|---|
| Kinetic Slam | 9 s (was 6) | 45 (was 60), 5.5 m |
| Judgement Cut | 11 s (was 8) | 50 (was 70), 4.5 m |
| Command | 14 s (was 10) | Summons deal double for 4 s |
| Meteor | 10 s | 60, 5 m. Burns for 6 a second. The ground burns for 4 a tick. |
| Absolute Zero | 12 s | 25, 9 m. Freezes for 4 s. |
| Thunder Spear | 7 s | 70 along 22 m. Arc damage 10. |
| Black Hole | 12 s | 60 crush, 7 m. Corrupts by 30%. |
| Reap | 9 s | 45, 6.5 m. Kills under 30% health. |
| Rising Dragon | 7 s | 50, 4 m |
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
| Spirit | +3% area. +3% duration. +5% summon damage and health (4% and 3% before the formula pass: the army melted on floor 3). +1 summon for every 3 points. (Summons scaled with Might until the review pass, which made Spirit the weaker pick for an army build.) |

- Cooldown speed uses one formula: `cooldown = base / (1 + 0.015 × Agility)`. It cannot reach zero.
- The player gets **1 free point every second level** (every level before the formula pass). The class's automatic points still come every level. Points are banked. They are spent in the status window (Tab) at any time.
- The HUD shows a small marker when points are unspent.

## Classes

A class is earned from the build. It replaces school mastery, awakenings and pairings from the vision pack.

### Tiers

| Tier | Earned when | Gives |
|---|---|---|
| 0 — Core-Touched | Start of the run | Nothing. 1 free point per level only. |
| 1 — School class | 6 cards spent on one school (was 4) | 2 automatic attribute points per level. One behaviour change. The school's manual skill on left mouse. |
| 2 — Pair class | Already Tier 1, 6 cards in a second school (was 4), level 16 or higher (was 8) | 3 automatic points per level. One cross-school behaviour change. It keeps the first class's manual skill and adds none (before 22 December 2026 it put the second school's skill on right mouse). |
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

### Starter classes of the newer schools (schools pass, Ki pass)

These exist so that a build in one of the six newer schools gets automatic attribute points and a manual skill like any other. They have no behaviour change and no pairing class. The class system is redesigned in the next pass.

| Class | School | Auto points per level |
|---|---|---|
| Pyromancer | Fire | Might +1, Spirit +1 |
| Cryomancer | Frost | Might +1, Spirit +1 |
| Stormcaller | Lightning | Might +1, Agility +1 |
| Riftwalker | Void | Might +1, Spirit +1 |
| Soulreaper | Soul | Might +1, Vitality +1 |
| Monk | Ki | Might +1, Agility +1 |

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
- Souls: one for every four kills (five before the difficulty pass) and one every 2 s (3 s before the formula pass), capped at 50 held. Only Necromancy uses them. (Changed while building: at one Soul per kill the count never left 50, so Souls limited nothing.) (The 3 s trickle was added in the review pass. Without it a wiped army could not kill, so it earned no Souls and never came back.)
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
