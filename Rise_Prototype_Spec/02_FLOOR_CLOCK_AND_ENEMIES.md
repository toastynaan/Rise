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

1. The run starts in the core room. The core offers three abilities. The player picks one.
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
| 10:00 | Spawns start. About 15 enemies alive. |
| 10:00 → 3:00 | The alive count rises steadily to 300. |
| 7:00 | First adventurer mini-boss. |
| 4:30 | Second adventurer mini-boss, stronger. |
| 2:00 | Third adventurer mini-boss. In M2 this one is a party of three. |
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
- **Breakable wall sections:** six to ten. Some open shortcuts. Some hide a chest (M2).
- **Guardian chamber:** a large round room with breakable pillars. The way up is behind the guardian.

High ground is a short breather, not a safe spot. Swarm enemies climb ledges up to 2.5 m. Climbing takes them about a second. They cannot climb full-height walls.

## Enemies

Dungeon spawns are the swarm. Adventurers are few and dangerous.

### Dungeon spawns

| Enemy | Role | Health | Speed | Damage | Notes |
|---|---|---:|---:|---:|---|
| Crawler | Swarm | 10 | 4.2 m/s | 6 per touch | The bulk of the horde. Dies in one or two hits. |
| Brute | Armored | 90 | 2.8 m/s | 18 per touch | Large. Half knockback. Cannot be thrown at Telekinetic Grasp rank 1–2. Slices only on the killing blow. |
| Lurker (M2) | Chaser | 25 | 7 m/s | 10 per touch | Fast, arrives in packs, flanks. |

Spawn health rises 8% per minute. Spawn mix: Brutes start at 7:30 and reach 8% of the horde.

Spawns appear out of the player's sight, 25–40 m away, on walkable ground.

### Adventurers

Adventurers are real characters with attacks, not swarm agents. They resist instant kills and cannot be sliced until dead.

| Enemy | Milestone | Health | Behaviour |
|---|---|---:|---|
| Knight | M1 | 1,500 | Walks the player down. Wide cleave with a visible wind-up. Short charge that breaks marked walls. |
| Archer | M2 | 600 | Keeps distance. Fires aimed volleys with a visible line. Relocates when the player closes in. |
| Mage | M2 | 800 | Drops marked circles that explode after a delay. Blinks away once. |
| Party | M2 | — | Knight, Archer and Mage together. |

Each mini-boss kill drops a large XP burst. In M2 it also drops a chest.

## Floor guardian

The **Seal Warden**: a dungeon construct bound to the seal on the way up. It does not leave its chamber.

- Health: 6,000.
- **Ground slam:** a shockwave ring that travels outward. Jump over it.
- **Charge:** a straight rush with a visible line. It breaks pillars and stuns itself for 2 seconds if it hits one.
- **Call:** summons 30 Crawlers.
- At half health the slam sends two rings and the charge repeats once.
- It cannot be thrown, frozen in place or killed instantly. It takes full damage from manual skills.

## Difficulty rules

- Threat comes from numbers, enemy roles and the clock. Health scaling stays mild.
- The game never scales enemies secretly to match the player's strength.
- A first-time player should die on most early runs. A player with a working build should clear the floor with 1–3 minutes left.
