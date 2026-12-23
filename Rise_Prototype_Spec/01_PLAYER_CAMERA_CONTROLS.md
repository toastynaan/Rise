# 01 — Player, Camera and Controls

All numbers are starting values. Tune them by play.

## Camera

- Third-person orbit camera behind the character. The mouse turns it.
- A spring arm pulls the camera in when a wall blocks the view.
- Arm length 6 m. The camera sits a little higher and further back than a duel camera, so the crowd around the player is visible.
- Pitch is limited to 70° down and 30° up.
- Camera shake is small for normal hits and stronger for slams and wall breaks.

## Movement

| Value | Start |
|---|---|
| Run speed | 7.5 m/s |
| Ground acceleration | 70 m/s² |
| Air acceleration | 35 m/s² (strong air control) |
| Jump height | 1.6 m |
| Gravity | 28 m/s² |
| Coyote time | 0.1 s |
| Jump buffer | 0.12 s |

- Movement is relative to the camera. The character turns to face where it moves.
- There is no sprint and no base dodge.
- Jump height and run speed grow with Agility (doc 03).
- Enemies are solid. A crowd pushes the player and slows them, so being surrounded is dangerous. The player can jump over a thin line of enemies.

## Inputs

| Input | Action name | Does |
|---|---|---|
| W / A / S / D | `move_forward`, `move_left`, `move_back`, `move_right` | Move |
| Mouse | — | Look |
| Space | `jump` | Jump |
| Left mouse | `skill_primary` | The class skill. Nothing until the first class. |
| Shift | `movement_skill` | Movement-slot skill. Nothing until one is picked. |
| Tab | `status_window` | Status window: class, attributes, free points, abilities. Pauses the game. |
| Escape | `pause` | Releases the mouse. |

Controller support is added after M2. Keep every gameplay input behind an action name so it only needs new bindings.

## Manual class skills

- Each school has one manual skill. It is aimed with the camera and runs on a cooldown. It costs nothing else.
- A Tier 1 class puts its school's skill on left mouse.
- A run has one manual skill (the designer's ruling, 22 December 2026). A Tier 2 class keeps the first class's skill and adds none. Before this, a Tier 2 class put a second skill on right mouse.
- Manual skills are the strongest single hits in a build. They are the tool for mini-bosses, the guardian and breakable walls.

| School | Skill | Behaviour | Cooldown |
|---|---|---|---|
| Force | Kinetic Slam | On the ground, the character leaps. In the air, it dives. The landing launches everything nearby and breaks marked walls. A higher fall gives a larger blast. | 6 s |
| Blade | Judgement Cut | Hold to mark a zone where the camera looks. Release for a set of simultaneous cuts. It slices every normal enemy in the zone and cuts through marked walls. | 8 s |
| Necromancy | Command | Orders the whole army to charge the point the camera looks at, up to 24 m away. Summons deal double damage for 4 seconds. | 10 s |
| Fire | Meteor | A meteor falls on the point the camera looks at after 0.7 s. It launches and burns everything within 5 m, breaks marked walls and leaves the ground on fire for 4 s. | 10 s |
| Frost | Absolute Zero | Freezes everything within 9 m of the player for 4 s. Heavy enemies and bosses are slowed. | 12 s |
| Lightning | Thunder Spear | A spear of lightning the way the camera faces. It hits everything in a line 22 m long, knocks it along the line and leaves it Shocked. | 7 s |
| Void | Black Hole | Opens on the point the camera looks at. For 2.5 s it drags in everything within 7 m, then crushes it and leaves the survivors Corrupted. | 12 s |
| Soul | Reap | One scythe sweep 6.5 m around the player. It cuts, kills normal enemies under 30% health and Marks the rest. | 9 s |
| Ki | Rising Dragon | The player dashes 6 m the way the camera faces and cannot be hurt. The dash ends in an uppercut that launches everything within 4 m and breaks marked walls. | 7 s |

The first three cooldowns are the M1 numbers. Doc 03 has the current ones.

## Movement-slot skills

One slot. Skills are offered as level-up cards. Picking a second one replaces the first.

| School | Skill | Behaviour | Cooldown |
|---|---|---|---|
| Blade | Flash Step | A short dash that cannot be hit. It cuts enemies it passes through. | 4 s |
| Force | Kinetic Leap | Launches the character up and forward. The take-off knocks nearby enemies away. | 5 s |

## Health and death

- 100 health at the start.
- Swarm enemies hurt by touch, with a short cooldown per enemy.
- No health regeneration at the start. Vitality adds it.
- After any hit the player cannot be hurt for 0.3 seconds, and the swarm lands one hit at a time, not one per enemy. Added in M1: a surrounded player was losing all their health in a single instant.
- At 0 health the run ends. The end screen shows time survived, level, class, kills and abilities.
