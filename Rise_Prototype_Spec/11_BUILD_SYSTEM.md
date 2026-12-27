# 11 — Build System

**Date:** 26 December 2026 · **Status:** design agreed with the designer. Nothing here is built yet.

Where this disagrees with `06_CORE_SYSTEM.md` or `09_CLASS_LADDER.md`, this one wins: stats, passives, evolution ranks, class levels, experience and finds.

**Goal:** every part of a build pulls on the others. Stats tell you which evolution to take, moves tell you which stats to raise, and the class pushes both.

All numbers are starting values. They were checked with a paper model, not in the game.

## 1. The parts

| Part | What it is | Where it comes from |
|---|---|---|
| Move | An attack that fires by itself. Up to six | Level-up cards |
| School | A category of five moves: three basics, two big ones | The moves you pick |
| Class | Two main stats, passives, a special rule, merged moves | Levels 10, 25, 50, 100, 200 |
| Passive | A simple boost, always positive | The class |
| Stat | One of six numbers | The class, and points you spend |
| Trophy | A find that stacks without limit. The name is a placeholder | Chests |

## 2. The one rule for all numbers

**Bonuses of the same kind add up. Different kinds multiply each other.**

So the tenth +10% damage is worth less than the first +10% size. That pushes a build to branch out. Grades (section 4) push it to focus. The choice sits between the two.

## 3. Stats and formulas

| Stat | One point gives |
|---|---|
| Might | +1% hit damage, +0.5% knockback |
| Dexterity | +1% attack speed |
| Intelligence | +1% damage over time |
| Agility | +1 evasion, +0.2% run speed (at most +40%) |
| Vitality | +6 health, +0.05 health a second. +1 barrier for Aegis |
| Luck | +1 luck |

| Kind | Formula | Example |
|---|---|---|
| Hit damage | base × (1 + grade × bonuses) | 10 with +50% at grade B is 15 |
| Attack speed | wait ÷ (1 + grade × bonuses) | 1.6 s with +100% at grade B is 0.8 s |
| Damage over time | base × (1 + grade × bonuses) | |
| Size | every length × √(1 + bonuses) | +100% covers twice the area and is 1.4 times as wide |
| Duration | base × (1 + bonuses) | |
| Projectiles | each extra one deals 60% damage | |
| Evasion | chance = E ÷ (E + 100) | 25 dodges 20%, 100 dodges 50% |
| Armor | damage taken × 100 ÷ (100 + armor) | 100 halves damage |
| Luck | chance = (10 + L) ÷ (110 + L) | 0 is 9%, 90 is 50% |
| Experience | orb × (1 + bonuses) | |

- **Damage over time** is anything that keeps hurting: Burning, bursting wounds, pools, trails, storms and wells.
- **States that deal no damage,** such as Chilled and Frozen, last longer instead: +0.5% a point, times the grade.
- **Evasion and armor** never run dry. Each point lets you live 1% of the starting amount longer, and neither reaches 100%.
- **Luck** is the chance that a rank card gives two ranks, and that a chest shows a trophy one rarity higher.
- **Size, duration, armor and projectiles** come only from passives and trophies.
- **Summons** use Might for damage and Vitality for health.

**Limits that protect the frame rate**
- No move fires more than six times a second. Attack speed beyond that becomes hit damage.
- From the ninth extra projectile on, each one makes the others stronger and adds none to the screen.

**Points per level**
- Every class: +1 to each of its two main stats, and 1 free point.
- The first class still gives 10 points at once.
- Legendary adds +1 to all six stats every second level. Mythic adds +1 to all six every level.
- There are no all-in powers.

## 4. Grades

Each move uses Might, Dexterity and Intelligence by a grade: **A is 150%, B is 100%, C is 50%.** A dash means the move has no use for it. The grade applies to every bonus of that kind, from stats, passives and trophies alike.

- The form picked at Rare changes the grades. Later evolutions keep them.
- A merged move takes the better grade of its two parts in each stat.
- Cards and the status window show the grades.
- Schools that are not converted yet use B for everything.

Read each cell as Might, Dexterity, Intelligence.

| Move | At first | Form one | Form two | +1 projectile adds |
|---|---|---|---|---|
| **Fire** | | | | |
| Fireball | B B B | Cluster Bomb: C A C | Scorch: C C A | a fireball |
| Flame Nova | B B B | Backdraft: A C C | Second Sun: C A C | a ring, just after |
| Fire Pillar | B B B | Twin Pillars: C A C | Volcano: C C A | a pillar |
| Inferno (big) | C C A | Firestorm: C B A | Kiln: B C A | a patch of fire |
| Cinder Trail (big) | C – A | Long Road: C – A | Broad Burn: B – A | a trail beside it |
| **Frost** | | | | |
| Ice Shards | B B C | Hail: C A C | Glacial Lance: A C C | a shard |
| Frost Nova | B B B | Deep Freeze: C C A | Ice Burst: C A C | a ring, just after |
| Glacier Breaker | B B C | Fissure: A C C | Avalanche: C A C | a row |
| Blizzard (big) | C C A | Icefall: A C B | Snowdrift: C C A | a small storm |
| Ice Prison (big) | B C B | Ice Tomb: A C B | Cell Block: C A C | a prison |
| **Blood** | | | | |
| Blood Lance | B B B | Impale: A C C | Split Lance: C A C | a lance |
| Leech Swarm | C B B | Brood: C A C | Gorged: C C A | a leech |
| Crimson Pool | C C A | Deep Pool: B C A | Feeding Pool: C B A | a small pool |
| Hemorrhage (big) | B C B | Arterial: A C C | Mass Hemorrhage: C B A | a target |
| Blood Rite (big) | B C B | Deep Cut: A C C | Shared Pain: B C A | a ring, just after |
| **Blade** | | | | |
| Severing Slash | B B – | Crosscut: C A – | Heavy Edge: A C – | a wave |
| Cleave | A C – | Headsman: A C – | Reaping Arc: B B – | a second cut |
| Phantom Blades | B B – | Twin Phantoms: C A – | Hanging Swords: A C – | a sword |
| Cross Slash | B B – | Star Cut: C A – | Scissors: A C – | a cut |
| Blade Orbit | B B – | Outer Ring: A C – | Razor Wind: C A – | a blade |
| **Force** | | | | |
| Psychic Bolt | B B – | Lance: C A – | Concussion: A C – | a bolt |
| Kinetic Explosion | B B – | Double Blast: C A – | Directed Blast: A C – | a blast, just after |
| Telekinetic Grasp | B B – | Barrage: C A – | Meteor: A C – | a body |
| Debris Storm | B B – | Boulder Belt: A C – | Shrapnel: C A – | two stones |
| Gravity Well | C B A | Twin Wells: C A B | Singularity: C C A | a small well |

**Fireball gets a third form,** because it is everyone's first move. **Great Fireball (A C C):** one slow, huge fireball that hits twice as hard.

## 5. Evolving a move

| Tier | Highest rank today | New highest rank |
|---|---:|---:|
| Common | 10 | 5 |
| Uncommon | 15 | 10 |
| Rare | 20 | 15 |
| Epic | 25 | 22 |
| Legendary | 30 | 30 |
| Mythic | 35 | 40 |

- The first evolution now comes after four cards, not nine.
- **Choices carry forward.** At Legendary, a Great Fireball becomes the Little Sun. A Cluster Bomb becomes a sun that breaks into three. A Scorch becomes a sun that leaves burning floor.
- **Mixing schools needs no class.** At Epic, a move can take a form from any school you hold five cards in. Forms that only work with a Fusion's rule stay with its class.
- **Piercing Flame** (Fireball + Blade) is new: a thin flame that flies through everything in its line.
- **Merged moves** come only from classes, as in doc 09.
- **No end to levels.** Past its highest rank, each further card gives a move +2% damage.

## 6. Classes

Doc 09's ladder stays, with these changes:
- The last evolution moves from level 150 to **200**. The levels are 10, 25, 50, 100 and 200.
- A class holds one passive per rarity: 1 at Common, up to 6 at Mythic. Each evolution, take a new passive from the class's three or upgrade one you have.
- From Rare up, a class also has **one special rule**. For a two-school class it is the Fusion's rule.
- Rule-changing passives that are not listed here leave the game for now. The best ones can return as rare trophies.

### Simple passives

| Passive | Gives | Upgraded |
|---|---|---|
| Strong | +1% hit damage per level | +1.5% |
| Quick | +0.7% attack speed per level | +1% |
| Cruel | +1% damage over time per level | +1.5% |
| Vast | +0.5% size per level | +0.75% |
| Lasting | +0.5% duration per level | +0.75% |
| Slippery | +0.4 evasion per level | +0.6 |
| Hardened | +0.4 armor per level | +0.6 |
| Hearty | +4 health per level | +6 |
| Lucky | +0.4 luck per level | +0.6 |
| Swift | +15% run speed | +25% |
| Learned | +20% experience | +35% |
| Twin (Rare and up) | +1 projectile | +2 |

### Classes of the first pass

| Class | Main stats | Passives to choose from | Special rule, from Rare |
|---|---|---|---|
| **Common** | | | |
| Warrior | Might, Vitality | Strong, Hearty, Hardened | |
| Mage | Intelligence, Dexterity | Cruel, Lasting, Learned | |
| Rogue | Dexterity, Agility | Quick, Slippery, Lucky | |
| Guardian | Vitality, Intelligence | Hardened, Hearty, Lasting | |
| Berserker | Dexterity, Vitality | Quick, Hearty, Swift | |
| Summoner | Might, Luck | Strong, Lucky, Learned | |
| **One school** | | | |
| Pyromancer (Fire) | Intelligence, Dexterity | Cruel, Vast, Twin | Critical Mass |
| Ashwalker (Fire) | Intelligence, Agility | Cruel, Lasting, Swift | Backblaze |
| Cryomancer (Frost) | Intelligence, Luck | Lasting, Vast, Learned | One Block |
| Icebreaker (Frost) | Might, Agility | Strong, Swift, Hardened | Breaker |
| Blood Reaper (Blood) | Intelligence, Vitality | Cruel, Quick, Lucky | Ripe |
| Bloodrager (Blood) | Might, Vitality | Strong, Hearty, Quick | Cornered |
| Severer (Blade) | Might, Luck | Strong, Vast, Lucky | Clean Cut |
| Bladedancer (Blade) | Dexterity, Agility | Quick, Slippery, Twin | Untouched |
| Kineticist (Force) | Might, Agility | Strong, Swift, Vast | Living Shot |
| Telekinetic (Force) | Might, Intelligence | Vast, Lasting, Twin | Third Hand |
| **Two schools** | | | |
| Hellfire Mage (Fire, Blood) | Intelligence, Dexterity | Cruel, Quick, Twin | Hellfire |
| Steamcaller (Fire, Frost) | Intelligence, Vitality | Vast, Lasting, Hardened | Thermal Shock |
| Kinetic Pyre (Fire, Force) | Might, Intelligence | Vast, Strong, Twin | Kinetic Inferno |
| Infernal Swordsman (Fire, Blade) | Dexterity, Intelligence | Quick, Cruel, Twin | Searing Edge |
| Frostblood Knight (Frost, Blood) | Might, Vitality | Strong, Hearty, Hardened | Red Ice |
| Frostblade (Frost, Blade) | Dexterity, Agility | Quick, Slippery, Lasting | Cold Steel |
| Rime Adept (Frost, Force) | Might, Intelligence | Strong, Vast, Lasting | Glacial Cataclysm |
| Crimson Duelist (Blood, Blade) | Might, Dexterity | Strong, Quick, Lucky | Crimson Edge |
| Blood Puppeteer (Blood, Force) | Might, Luck | Strong, Vast, Lucky | Bloodgrip |
| Sword Emperor (Blade, Force) | Might, Dexterity | Strong, Twin, Vast | Sword Dominion |
| **Three schools, Mythic only** | | | |
| Herald of Ruin (Fire, Blood, Frost) | Intelligence, Vitality | Cruel, Vast, Twin | Ruin |

The other two-school classes and schools keep their current rules until they are converted.

## 7. Experience

- **Cost of the next level:** as today up to 45, which is 3 + 3L + 0.4L². From there it is 948 × √(L ÷ 45). There is no highest level.
- **Floors:** `xp_scale` goes to about 1.0 on floor 2 and 0.6 on floor 3, so runs still end near 45, 95 and 160.
- **Three ways to earn more:** the Learned passive, the Raider's Journal trophy, and War Drum, which adds enemies.

| Bonus from minute 10 | Level 200 arrives | Level after floor 5 |
|---|---:|---:|
| None | 35 min | 299 |
| +30% | 31 min | 354 |
| +60% | 29 min | 404 |

Floors 4 and 5 do not exist yet, so a normal run ends before level 200. Mythic has to be tried in the training arena until they do.

## 8. Trophies

A chest shows three trophies and you take one. They work by themselves, have no slots, and stack without limit. The gift on arriving at a floor stays an evolution card.

| Trophy | Rarity | Each one gives |
|---|---|---|
| Butcher's Cleaver | Common | +10% hit damage |
| Twitching Hand | Common | +8% attack speed |
| Black Bile | Common | +10% damage over time |
| Giant's Marrow | Common | +10% size |
| Greasy Guts | Common | +15 evasion |
| Cracked Buckler | Common | +15 armor |
| Lucky Tooth | Common | +8 luck |
| Raider's Journal | Common | +8% experience |
| Candle Stub | Common | +12% duration |
| War Drum | Rare | 10% more enemies |
| Powder Keg | Rare | 6% chance that a killed enemy explodes |
| Mason's Hammer | Rare | Broken walls throw twice the chunks |
| Bowling Skull | Epic | Every ten seconds a giant skull rolls through the crowd |
| Giant's Knuckle | Epic | 2% chance for a hit to deal 15 times its damage |
| Twin Idol | Legendary | +1 projectile |

What a trophy does by itself never sets off another trophy. Its damage counts as a side effect, as the game already handles it.

## 9. What the paper model says

One move at a time against a crowd of 60, with assumed starting damage for the three Fireball forms. No bosses, movement, walls or overkill. Step 8 has to confirm all of it in the game.

- With 200 points in one stat, the matching form of Fireball did about twice the damage of the other two.
- With 200 points, going all in on the right stat gave 95–99% of the best possible damage. With 400 points it gave 81–88%.
- Going all in on the wrong stat gave 24–69%.
- **Two things failed and were changed.** Without grades, Blade and Force moves were always best with an even split of Might and Dexterity. And when Intelligence raised both the damage and the length of a burn, it beat everything. Now it raises the damage only.

## 10. Build order

Each step ends with the game playable, and only the changed areas are tested again.

1. **Stats.** The formulas go in one small script of their own. `player_stats.gd` moves to the six new stats, and all 84 classes get new main stats.
2. **Grades and projectiles.** Grades for the 25 moves and their forms, what +1 projectile does for each, and grades on the cards.
3. **Evolutions.** The new ranks, Great Fireball, the three suns, mixing without a class, Piercing Flame.
4. **Experience and class levels.** The new cost, 200 for Mythic, no end to levels.
5. **Passives.** The twelve simple ones, and one special rule per class.
6. **Trophies.** The 15 above, the chest screen, and a list in the status window.
7. **Blade and Force join the runs,** with two big moves chosen for each.
8. **Balance.** Bot runs over three floors with focused, mixed and careless builds. Done with bots on 26 December 2026; the results are at the end of doc 08. It still needs a person to play it.

## 11. How it is checked

- Each formula has a test with the examples from section 3.
- Bots with a focused build beat bots with random picks, and no single stat wins for every move.
- In simulated runs no passive or trophy is taken nearly always or nearly never.
- Floors still end near levels 45, 95 and 160 without experience picks.
- 400 enemies at 120 fps, with eight extra projectiles.

## 12. Not in this pass

Floors 4 and 5, the Endless Swarm, Ascended, the altar that swaps trophies, save slots, school quests, and the other six schools.

## 13. Decided by the developer agent, for the designer to veto

- Armor leaves Vitality and comes only from passives and trophies.
- Every grade in section 4, and the main stats and passives of each class.
- Great Fireball as a third form.
- Most rule-changing passives leave the game for now.
- Five cards in a school are enough to mix it in.
- Chests give trophies, and no longer raise a move's tier.
