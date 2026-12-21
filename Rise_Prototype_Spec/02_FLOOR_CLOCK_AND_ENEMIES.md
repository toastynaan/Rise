# 02 — Floor, Raid Clock and Enemies

All numbers are starting values. Tune them by play.

## Story frame

This is the only story in the game.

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
6. Killing the guardian opens the way up. Stepping into it wins the floor.
7. At 0:00 the core is breached.

## The raid clock

The clock is always on screen. It is the adventurers' progress toward the core.

| Clock | Event |
|---|---|
| 10:00 | Spawns start. About 30 enemies alive (15 before the difficulty pass). |
| 10:00 → 3:00 | The alive limit rises to 300, slowly at first. |
| 10:00 → 0:00 | Spawn speed rises from 4 to 36 enemies per second (2.5 to 30 before the difficulty pass). This is what a strong build fights: the faster it kills, the more arrive. |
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

Enemies grow with the clock (difficulty pass, after M2):

| What | Each minute | By 0:00 |
|---|---|---|
| Health | ×1.22 | About 7 times. A Crawler starts at 8 health (was 10) and ends near 58. |
| Damage | ×1.05 | About 1.6 times. |
| Speed | ×1.015 | About 1.16 times. Lurkers end faster than a player with no Agility. |

A new ability kills a Crawler in one hit for about the first minute. After that a build keeps one-hit kills only by raising damage. Before this pass health grew 1.16 a minute and damage and speed did not grow during the raid.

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

- Health: 9,000 (6,000 before the difficulty pass, when a summon army killed it four minutes into the raid).
- **Ground slam:** a shockwave ring that travels outward. Jump over it.
- **Charge:** a straight rush with a visible line. It breaks pillars and stuns itself for 2 seconds if it hits one.
- **Call:** summons 30 Crawlers.
- At half health the slam sends two rings and the charge repeats once.
- It cannot be thrown, frozen in place or killed instantly. It takes full damage from manual skills.

## Difficulty rules

- Threat comes from numbers, enemy roles and the clock. Health scaling stays mild.
- The game never scales enemies secretly to match the player's strength.
- A first-time player should die on most early runs. A player with a working build should clear the floor with 1–3 minutes left.
