# 02 — Floor, Raid Clock and Enemies

All numbers are starting values. Tune them by play.

## Story frame

**Replaced on 26 December 2026 by `12_FOREST_WORLD.md`:** the player now starts at the top, goes down, and takes the core. The story below is no longer used. The floor described in this document is still floors 2 and 3.

- You were an adventurer. You died in the dungeon when you touched its core.
- You wake in the core room. The core has bound your soul. If you stay, you become one of its minions.
- You must climb out. Each floor up is one step closer to the surface.
- Other adventurers are raiding the dungeon from the surface. They want to break the core. If they do it before you escape, you die with the dungeon.
- So both sides are against you. The dungeon's spawns try to keep you. The adventurers see a monster.

## Floor flow

1. The run starts in the core room. The core offers three abilities, one from each school. The player picks one. Only abilities that can carry the first minute alone are offered: Severing Slash, Psychic Bolt, Telekinetic Grasp and the three Necromancy abilities. (Changed in the review pass: Gravity Well as a first pick killed nothing for three minutes, and Blade Orbit and Cleave started far behind.)
2. The player leaves the core room. Spawns begin. The raid clock starts at 10:00.
3. The player fights, levels up and explores a compact open floor.
4. Adventurer mini-bosses arrive at set times and hunt the player.
5. The guardian chamber is open from the start. The guardian is tuned for a player around level 12. Going early is a risk the player chooses.
6. Killing the guardian opens the way up. Stepping into it leads to the next floor. From the last floor it is the escape.
7. At 0:00 the core is breached.

### Three floors (formula pass, 21 December 2026)

The prototype now has three floors: The Crypt, The Ossuary and The Deep Vault. They share the one graybox layout and the one raid schedule.

- The player keeps the whole build: level, attributes, abilities with their upgrades and forms, passives, class, skills, Souls, rerolls. Summons are raised again for free when the floor starts.
- Every floor starts in its core room with a full clock. On floors 2 and 3 the core offers three cards of a high rarity (doc 03) and gives a reroll. Taking one starts the raid.
- Leaving a floor early is allowed and costs levels: the next floor does not wait for the player to be ready.
- What differs from floor to floor is one data file per floor (a FloorPlan): which enemy types, how many, how fast they arrive, how strong the bosses are, how rare the cards are.

## The raid clock

The clock is always on screen. It is the adventurers' progress toward the core.

| Clock | Event |
|---|---|
| 10:00 | Spawns start. 10 enemies alive. |
| 10:00 → 3:00 | The alive limit rises to 300, slowly at first. |
| 10:00 → 0:00 | Spawn speed rises from 1.5 to 36 enemies per second. This is what a strong build fights: the faster it kills, the more arrive. |
| 8:30 | Enemies start to gain health and damage by the minute. |
| 7:00 | First adventurer mini-boss. |
| 4:30 | An Archer and a Mage together, each with 1.3 times its health. |
| 2:00 | A party: Knight, Archer and Mage, each with 1.6 times its health. |
| 0:00 | **Core breached.** |

### Core breach

- A banner announces it. The adventurers teleport out.
- Every spawn limit is removed. Enemies get faster and hit harder every 10 seconds.
- The collapse lasts 60 seconds. If the player kills the guardian and reaches the way up in that time, they escape.
- When the collapse ends the dungeon explodes. The player dies. The end screen opens on the explosion.

## Floor layout (prototype)

One handcrafted graybox floor, about 90 m × 90 m.

- **Core room:** small, safe, one exit. The run starts here.
- **Main halls:** wide, at least 6 m, so a horde can flow.
- **Three or four chambers:** open rooms 20–30 m across. Most fighting happens here.
- **Raised platforms and stairs:** a few, 1.5–2 m high. They reward the jump.
- **Breakable wall sections:** ten. Eight open shortcuts. Two seal a chest alcove, in the north-west and south-east corners of the floor.
- **Guardian chamber:** a large round room with breakable pillars. The way up is behind the guardian.

High ground is a short breather, not a safe spot. Swarm enemies climb ledges up to 2.5 m. Climbing takes them about a second. They cannot climb full-height walls.

## Enemies

Dungeon spawns are the swarm. Adventurers are few and dangerous.

### Dungeon spawns

| Enemy | Role | Health | Speed | Damage | Notes |
|---|---|---:|---:|---:|---|
| Crawler | Swarm | 10 | 4.2 m/s | 6 per touch | The bulk of the horde. Dies in one or two hits. |
| Brute | Armored | 90 | 2.8 m/s | 18 per touch | Large. Half knockback. Cannot be thrown until Telekinetic Grasp has both Grip steps. Slices only on the killing blow. |
| Lurker | Chaser | 25 | 7 m/s | 10 per touch | Fast. Arrives in packs of 6–9 every 30 seconds from 7:00, from behind the camera. Packs grow by one a minute. |
| Volatile (elite) | Elite | 220 | 3.4 m/s | 16 per touch | The one elite modifier. One arrives every 40 seconds from 5:00, more later. A second after it dies, a marked circle 4.5 m wide explodes: 30 damage to the player and summons, 120 to other enemies. Drops 25 XP. |

### Enemy tiers (formula pass)

Each floor has its own four types, a step above the last floor's. The table above is floor 1.

| Role | Floor 1 | Floor 2 | Floor 3 |
|---|---|---|---|
| Swarm | Crawler: 8 health, 6 damage | Ghoul: 110, 9 | Revenant: 300, 13 |
| Armored | Brute: 90, 18 | Ravager: 800, 26 | Juggernaut: 2,400, 38 |
| Chaser pack | Lurker: 25, 10 | Stalker: 200, 14 | Reaver: 520, 20 |
| Exploding elite | Volatile: 220, 16 | Blight: 1,600, 22 | Pyre: 4,500, 30 |
| Experience (swarm, armored, pack, elite) | 1, 6, 2, 25 | 3, 18, 6, 60 | 7, 45, 14, 140 |

Who is in the swarm, as shares at the start and end of the clock:

| Floor | Mix |
|---|---|
| 1 | Crawlers only at first. Brutes from 7:30, up to 13%. Ghouls from 2:30, up to 10%, as a look at what is coming. |
| 2 | Ghouls 70% falling to 58%. Crawlers 30% falling to 14%. A few Brutes. Ravagers from 7:30, up to 10%. Revenants from 2:30, up to 8%. |
| 3 | Revenants 50% rising to 62%. Ghouls 35% falling to 15%. A few Crawlers, Brutes and Ravagers. Juggernauts from 7:30, up to 8%. |

The old types stay in the swarm on purpose. A Crawler on floor 3 has the health it had on floor 1, and it dies to anything.

| Floor | Alive at the start → peak | Spawn speed, per second | Boss health | Boss and explosion damage |
|---|---|---|---|---|
| 1 | 10 → 300 | 1.5 → 36 | ×1 | ×1 |
| 2 | 100 → 400 | 16 → 46 | ×10 | ×1.5 |
| 3 | 150 → 480 | 20 → 56 | ×30 | ×2.2 |

**The opening is thin** (changed after the first play of the formula pass, which opened floor 1 with 30 enemies and was too crowded for a new build). Floor 1 starts with 10 enemies alive. About 16 are alive after one minute, 34 after two, 63 after three, and 300 at 3:00 left. A new build has time to earn its first levels.

**The first enemies are slow.** On floor 1 the swarm moves at three quarters of its speed when the raid starts (a Crawler walks 3.2 m/s against the player's 7.5) and reaches full speed after two and a half minutes. (Added after the second play of the formula pass: the enemies were still a little too fast at the start.)

**Then the dungeon stirs.** For the first 90 seconds of floor 1 enemies have their base numbers. After that every enemy gains health and damage by the minute, and a banner says so. On floors 2 and 3 the growing starts after 45 seconds.

| What | Each minute, once growing | By 0:00 |
|---|---|---|
| Health | ×1.10 | About 2.3 times. |
| Damage | ×1.045 | About 1.5 times. |
| Speed | ×1.012 | About 1.1 times. |

Those are floor 1's numbers. Deeper floors grow faster (balance step of doc 11, 26 December 2026), because a finished build walked through them:

| Floor | Health each minute | Damage each minute | By 0:00 |
|---|---|---|---|
| 2 | ×1.16 | ×1.12 | About 3.9 and 2.9 times. |
| 3 | ×1.32 | ×1.27 | About 13 and 9 times. |

The difficulty pass grew health ×1.22 a minute, seven times by the end of the clock. That kept pace with the player by cancelling their growth: an enemy that took one hit at the start took one hit at the end only if the player had run to stand still. The tiers do the same job in a way the player can see.

Spawns appear 22–40 m away on walkable ground that has a path to the player. A spot with a wall between it and the player is used when one is found in eight tries. Otherwise a spot in the open is used. (The line-of-sight check was added in the review pass.)

### Adventurers

Adventurers are real characters with attacks, not swarm agents. They resist instant kills and cannot be sliced until dead.

| Enemy | Milestone | Health | Behaviour |
|---|---|---:|---|
| Knight | M1 | 1,500 | Walks the player down. Wide cleave with a visible wind-up. Short charge that breaks marked walls. Both hurt summons. |
| Archer | M2 | 600 | Keeps distance. Fires volleys of three shots, each with a visible line that stops at walls. Runs when the player comes within 7 m. |
| Mage | M2 | 800 | Marks three circles that explode after 1.3 seconds: one on the player, one where the player is heading, one nearby. They pass through walls and hurt summons. Blinks away once, at half health or when the player is close. |
| Party | M2 | — | Knight, Archer and Mage together. |

Each adventurer kill drops a large XP burst. When the last adventurer of a group dies it leaves a chest.

## Floor guardian

The **Seal Warden**: a dungeon construct bound to the seal on the way up. It does not leave its chamber.

- Health: 9,000 on floor 1 (6,000 before the difficulty pass, when a summon army killed it four minutes into the raid). 90,000 on floor 2 and 270,000 on floor 3. Adventurers scale the same way.
- **Ground slam:** a shockwave ring that travels outward. Jump over it.
- **Charge:** a straight rush with a visible line. It breaks pillars and stuns itself for 2 seconds if it hits one.
- **Call:** summons 30 Crawlers.
- At half health the slam sends two rings and the charge repeats once.
- It cannot be thrown, frozen in place or killed instantly. It takes full damage from manual skills.

## Difficulty rules

- Threat comes from numbers, enemy roles and the clock. Health scaling inside a floor stays mild. The step up comes from the next floor's types.
- The game never scales enemies secretly to match the player's strength.
- A first-time player should die on most early runs. A player with a working build should clear the floor with 1–3 minutes left.
