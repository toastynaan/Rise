# Rise: Godot project

Godot 4.8 project. The build authority is `../Rise_Prototype_Spec/`. The long-term vision is `../Rise_Design_Document/`.

Current state: **M2, build depth.** One dungeon floor can be played from the core room to an escape or a death: a ten-minute raid clock, a swarm that grows to 300, experience and level-up cards with rarity, nine abilities in three schools (Blade, Force, Necromancy) that start weak and grow in small upgrade steps, a summoned army, four attributes, six classes, hand-fired class skills, chests, four swarm enemy types, three adventurers (Knight, Archer, Mage) and the Seal Warden guardian. All three milestones of the prototype are built, followed by a review pass and a difficulty pass (see `05_MILESTONES.md` in the spec).

Everything visible is placeholder art: mannequins built from boxes and capsules, and flat grey walls. Every sound is synthesized by `tools/make_sounds.py`.

## Run

Open `project.godot` in Godot 4.8 and press F5. The main scene is `scenes/floors/floor_01.tscn`.

The game starts fullscreen. Quit with Cmd+Q or from the pause menu. If it opens inside the editor's Game tab instead, turn off "Embed Game on Next Play" in that tab.

To try abilities without playing a run, open `scenes/arenas/spike_arena.tscn` and press F6. It gives a ready-made build (see `SandboxSetup` in that scene). Its `level` sets how far each ability is upgraded: 6 is about the end of the first floor, 20 or more is a late build.

## How a run goes

1. You start in the core room. Walk up to the glowing core and pick one of three abilities, one from each school. That starts the clock. The core only offers abilities that can carry the first minute alone (`can_start_run` in the ability's data file).
2. Enemies come in growing numbers, and each minute they have more health, hit harder and move faster. Kills drop experience orbs. Walk over them. An orb left lying for five seconds drifts to you slowly, so kills made at range still pay.
3. Each level gives one attribute point (spend it with Tab) and a choice of three cards. An ability starts at its weakest: one wave that cuts one enemy, one bolt, one skeleton. A card for an ability you own raises one or two of its numbers and says which, for example "Enemies cut 2 → 3". A rarer card gives more steps: Rare 2, Epic 3, Legendary 4.
4. Six cards in one school earn a class: Severer (Blade), Kineticist (Force) or Necromancer (Necromancy). The class puts a skill on the left mouse button. Six cards in a second school and level 16 earn a pairing class and a second skill on the right button: Sword Emperor, Grave Warlord or Deathblade.
5. Lurker packs arrive from behind from 7:00. Volatile elites arrive from 5:00. They explode a second after they die.
6. Adventurers arrive at 7:00 (a Knight), 4:30 (an Archer and a Mage) and 2:00 (all three). Killing a whole group leaves a chest.
7. Two more chests are sealed in the north-west and south-east corners of the floor, behind breakable wall. A chest offers three cards of a higher rarity.
8. The Seal Warden waits in the north chamber. Kill it and step onto the seal behind it to escape.
9. At 0:00 the core breaks. The swarm loses every limit and the floor explodes 60 seconds later. Escaping is still possible until then.
10. The end screen lists the build and what share of the damage each ability dealt.

## Controls

| Input | Action name | Does |
|---|---|---|
| W / A / S / D | `move_forward`, `move_left`, `move_back`, `move_right` | Move, relative to the camera |
| Mouse | (mouse motion, no action) | Look |
| Space | `jump` | Jump. Also how to clear the Warden's shockwave ring. |
| Left mouse | `skill_primary` | The first class's skill: Judgement Cut (hold to aim, release to cut), Kinetic Slam, or Command (the army charges where you look) |
| Right mouse | `skill_secondary` | The second school's skill, once you hold a pairing class |
| Shift | `movement_skill` | Flash Step or Kinetic Leap, if a card gave you one |
| Tab | `status_window` | Status window: spend attribute points, read the build. Tab or Escape closes it. Keys 1 to 4 spend a point. |
| Escape | `pause` | Pause menu |
| 1 / 2 / 3 | (keys, no action) | Pick a card on a choice screen |
| F3 | `debug_overlay` | Frame rate and counts |
| G | `debug_god_mode` | The player cannot be hurt |
| `]` / `[` | `debug_more_enemies`, `debug_fewer_enemies` | Enemy target up or down by 100. Sandbox arena only. |

## How abilities work

- An ability is a data file in `resources/abilities/` (an `AbilityDefinition`) plus a small script. The data holds the numbers the ability starts with (`base_values`) and the list of numbers cards can raise (`upgrades`, one `AbilityUpgrade` each: how much a step adds, how many steps, and how often it is rolled). The script reads a number by name with `value("damage")`.
- An upgrade card rolls which numbers it raises (`UpgradeRoll`). An ability's level is 1 plus the steps it has taken. It is maxed when every upgrade is full.
- An upgrade's last step can switch something on through its `capstone`. Severing Slash's last "Enemies cut" step makes the wave cut everything and slice breakable walls.
- To add one: write a script that extends `Ability` and overrides `_activate()`, make a `.tres` for it, and add the `.tres` to `resources/abilities/ability_pool.tres`. Cards, the HUD and the status window pick it up from the pool.
- Abilities never deal damage themselves. They build a hit with `make_hit()` (which applies every bonus the player has) and pass it to `Hits`, which reaches both the swarm and bosses.
- Abilities pick targets with `Targeting`: nearest, toughest, or the middle of the thickest group.
- A rule change (a passive or a class perk) is a name in `PlayerTraits`. The script that owns the rule asks `traits.has(&"name")`. The list is in `player_traits.gd`.
- A class is a data file in `resources/classes/`: its schools, its automatic attribute points and its traits.
- Every hit carries a `source`, the id of the ability that made it. `DamageLog` (on the Player) adds up the damage each source dealt. The end screen and the balance bot print it. Use it to see which abilities are weak or too strong.

### Necromancy and the army

- Summons are not nodes. Like the swarm, they are rows in a `HordeAgents`, owned by `ArmySim` (`scenes/army/army.tscn`) and drawn by a second copy of `horde_renderer.gd`.
- `ArmyBrain` decides where each summon walks. `ArmyCombat` makes it attack and lets the swarm hurt it. A summon type is a `SummonType` file in `resources/summons/`.
- Raise Dead, Shadow Archer and Bone Colossus are one script, `raise_summons.gd`, with different data. The ability keeps its summon at a count. Summons added by an upgrade are free. Replacing a dead one costs Souls.
- Souls: one for every four kills and one every three seconds, 50 at most. Only Necromancy uses them. See `souls.gd`.
- Summon damage and health grow with Spirit, not Might.
- The army's weakness is area damage. Every boss attack and blast goes through `EnemyAttacks`, which hurts the player and the summons alike.

Rules that let builds combine:

| Rule | Where |
|---|---|
| An enemy being knocked back takes 50% more cut damage | `horde_damage.gd` |
| Abilities that aim at the thickest group aim at an open Gravity Well | `targeting.gd` |
| A thrown body hits everything where it lands. Brutes hit harder. | `telekinetic_grasp.gd`, `body_impacts.gd` |
| A heavy enough hit next to a breakable wall breaks it | `destruction.gd` |
| A side effect never causes another side effect (`HitInfo.is_secondary`) | `body_impacts.gd`, `secondary_effects.gd` |
| The army charges into an open Gravity Well (Grave Warlord) | `army_brain.gd` |
| Telekinetic Grasp hurls skeleton warriors, which come back for free (Grave Warlord) | `telekinetic_grasp.gd` |
| Skeleton warriors cut, and copy every Severing Slash (Deathblade) | `army_combat.gd`, `severing_slash.gd` |
| A Volatile's death blast hurts other enemies as well as you | `death_blasts.gd`, `hazard_circle.gd` |
| The Bone Colossus's slam breaks breakable walls | `army_combat.gd` |

## How the horde works

A swarm enemy is not a node. It is a row of numbers in `HordeAgents`. One loop moves all of them, and one draw call shows all of them. Read `04_HORDE_GORE_AND_DESTRUCTION_TECH.md` in the spec first. The short version:

- `NavGrid` lays 1.5 m cells over the floor and records each cell's height and whether it is a wall.
- `FlowField` gives every cell a direction toward the player. All enemies share it.
- `HordeGrid` sorts enemies into cells so nearby enemies are quick to find.
- `HordeSeparation` and `HordeSteering` move the enemies.
- `HordeRenderer` draws them with one MultiMesh. A shader swings the arms and legs.
- Attacks reach the swarm through `Hits`, which calls `HordeSim.damage_agent()` or `damage_circle()`. Nothing uses physics areas.
- `HordeDamage` applies each hit and reports deaths.
- `HordeSim.query_circle()` returns the enemies in a circle. The list is the caller's own copy, so it is safe to hit enemies while walking it.
- The enemy types a swarm can hold are listed in `resources/enemies/enemy_roster.tres`. A type's place in that list is its type id.
- A dying enemy is handed to `DeathDirector`, which picks a ragdoll, cheap flying pieces, or just blood.

## Where things are

| Folder | Holds |
|---|---|
| `scripts/horde/` | The swarm: data, navigation, steering, damage, drawing, spawning, elite death blasts |
| `scripts/army/` | The player's summons: data, where they walk, how they fight |
| `scripts/gore/` | Death tiers: ragdolls, cheap pieces, slicing rules, blood |
| `scripts/destruction/` | Breakable walls and their flying chunks |
| `scripts/mannequin/` | The placeholder body: its parts, seams and meshes |
| `scripts/abilities/` | The ability framework: definitions, upgrades, loadout, targeting, hits, kill side effects. `blade/`, `force/` and `necromancy/` hold one script per ability. |
| `scripts/skills/` | Hand-fired skills: the three slots, the base script, camera aiming and the five skills |
| `scripts/attacks/` | Things abilities launch: the cutting wave, the kinetic blast, the psychic bolt, the gravity well |
| `scripts/progression/` | Experience, orbs, attributes, traits, Souls, cards, upgrade rolls and rarity, level-up flow, classes |
| `scripts/run/` | One floor's run: phases and clock, pacing, adventurer waves, pack spawns, chests, core, exit |
| `scripts/enemies/` | Bosses, which are real nodes: the shared body, Knight, Archer, Mage, Seal Warden, charge, shockwave, delayed blast circles. `enemy_attacks.gd` is how all of them deal area damage. |
| `scripts/combat/` | Hit and death descriptions, health for scene nodes, and the damage log |
| `scripts/player/` | Input, running, jumping, camera, crowd push, death |
| `scripts/feedback/` | Visual feedback only. Deleting any of these changes nothing about gameplay. |
| `scripts/ui/` | HUD pieces and screens. They build their controls in code with `UiKit`. |
| `scripts/world/` | Level helpers, and the sandbox arena's setup |
| `autoload/` | `GameEvents` (game-wide signals), `Sfx` (sounds), `HitStop`, `GamePause`, `Codex` (classes found, saved between runs) |
| `resources/` | Data: `enemies/`, `summons/`, `abilities/`, `classes/`. Each of the first three has one list file: `enemy_roster.tres`, `summon_roster.tres`, `ability_pool.tres`. |
| `assets/audio/` | Generated placeholder sounds. Replace a `.wav` with a real one of the same name. |
| `shaders/` | Mannequin, blood splat and cutting wave shaders |
| `scenes/` | One folder per kind of scene |
| `tools/` | Scene builders for the floor and the sandbox arena, their shared helpers (`scene_builder.gd`), the floor's raid schedule (`floor_01_run.gd`), and the sound generator |
| `tests/` | Headless tests, the benchmark and the balance bot |

## Scenes

```text
Floor01 (scenes/floors/floor_01.tscn, generated by tools/build_floor_01.gd)
├── Sun, WorldEnvironment (run/breach_mood.gd), room lights
├── Floor, walls, platforms, ramps, blocks   StaticBody3D on the "world" layer
├── Breakable1-8, GuardianPillar1-4          scenes/props/breakable_wall.tscn
├── AlcoveDoorNW/SE, ChestNW/SE              two sealed corners. run/chest.gd. Epic cards or better.
├── SealWarden                               scenes/enemies/seal_warden.tscn. In group "guardian".
├── ExitSeal (Node3D)                        run/exit_seal.gd
├── Horde                                    scenes/horde/horde.tscn
├── Gore                                     scenes/gore/gore.tscn
├── Army                                     scenes/army/army.tscn
├── XpOrbs (MultiMeshInstance3D)             progression/xp_orbs.gd
├── Run (Node)                               run/run_director.gd. In group "run". Built by tools/floor_01_run.gd.
│   ├── Pacing (Node)                        run/raid_pacing.gd
│   ├── MiniBosses (Node)                    run/mini_boss_schedule.gd. Holds three AdventurerWave resources.
│   ├── LurkerPacks (Node)                   run/pack_spawns.gd. Enemy type 2, from behind the player.
│   └── Elites (Node)                        run/pack_spawns.gd. Enemy type 3, the Volatile.
├── Core (Node3D)                            run/core_altar.gd
├── Player                                   scenes/player/player.tscn
├── Hud                                      scenes/ui/hud.tscn
└── DebugHud                                 scenes/ui/debug_hud.tscn

SpikeArena (scenes/arenas/spike_arena.tscn, generated by tools/build_spike_arena.gd)
    The sandbox. Same Horde, Gore, Army, XpOrbs, Player, Hud and DebugHud, with no Run.
    Adds SandboxSetup (world/sandbox_setup.gd) and RestartOnPlayerDeath.

Horde (Node3D)                      horde/horde_sim.gd. In group "horde".
├── NavGrid (Node3D)                horde/nav_grid.gd
├── Renderer (MultiMeshInstance3D)  horde/horde_renderer.gd
├── Spawner (Node)                  horde/horde_spawner.gd
└── DeathBlasts (Node)              horde/death_blasts.gd. Elites explode after they die.
    Enemy types, by id: 0 Crawler, 1 Brute, 2 Lurker, 3 Volatile. Listed in resources/enemies/enemy_roster.tres.

Army (Node3D)                       army/army_sim.gd. In group "army".
└── Renderer (MultiMeshInstance3D)  horde/horde_renderer.gd
    Summon types, by id: 0 warrior, 1 archer, 2 colossus. Listed in resources/summons/summon_roster.tres.

Gore (Node3D)                       gore/death_director.gd. In group "gore".
├── Ragdolls (Node3D)               gore/ragdoll_pool.gd. Makes 25 Ragdoll nodes.
├── Gibs (Node3D)                   gore/gib_sim.gd
├── Splats (MultiMeshInstance3D)    gore/blood_splats.gd
└── Bursts (Node3D)                 gore/blood_bursts.gd

Player (CharacterBody3D)            player/player_controller.gd. In group "player". Holds the ability pool.
├── Input (Node)                    player/player_input.gd. The only gameplay script that reads input.
├── CollisionShape3D                capsule, radius 0.4, height 1.8. Origin is at the feet.
├── VisualRoot (Node3D)             player/player_facing.gd. Turns to face movement.
│   └── Body (MeshInstance3D)       mannequin/mannequin_display.gd
├── CameraPivot (Node3D)            player/camera_rig.gd. Yaw.
│   └── SpringArm3D                 pitch and camera collision. Length 6.5.
│       └── Camera3D                feedback/camera_shake.gd
├── Walk, Jump (Node)               player/player_walk.gd, player/player_jump.gd
├── CrowdPush (Node)                player/player_crowd_push.gd. Makes the swarm solid.
├── Health (Node)                   combat/health_component.gd. 100 health, 0.3 s grace after a hit.
├── Death (Node)                    player/player_death.gd
├── Stats (Node)                    progression/player_stats.gd. Might, Vitality, Agility, Spirit.
├── Traits (Node)                   progression/player_traits.gd
├── Offense (Node)                  abilities/player_offense.gd. Builds every hit.
├── Impacts (Node)                  abilities/body_impacts.gd. Landing bodies.
├── Effects (Node)                  abilities/secondary_effects.gd. Kill side effects.
├── Experience (Node)               progression/experience.gd
├── Abilities (Node3D)              abilities/ability_loadout.gd. One child node per owned ability.
├── Skills (Node)                   skills/skill_slots.gd. One child node per equipped skill.
├── DamageLog (Node)                combat/damage_log.gd. Damage dealt, by ability.
├── Souls (Node)                    progression/souls.gd. The Necromancy resource.
├── Classes (Node)                  progression/player_classes.gd
└── LevelUp (Node)                  progression/level_up_flow.gd

Knight, Archer, Mage, SealWarden (CharacterBody3D)  enemies/big_enemy.gd. In group "big_enemies". Layer "big_enemy".
├── CollisionShape3D
├── Body (MeshInstance3D)           mannequin/mannequin_display.gd
├── Health (Node)                   combat/health_component.gd. 1,500, 600, 800 and 6,000 health.
└── AI (Node)                       enemies/knight_ai.gd, archer_ai.gd, mage_ai.gd or warden_ai.gd

Hud (CanvasLayer)                   scenes/ui/hud.tscn
├── Vitals (Control)                ui/hud_vitals.gd. Health, experience, level, class, Souls and army size.
├── Clock (Control)                 ui/hud_clock.gd. Raid clock and objective.
├── Slots (Control)                 ui/hud_slots.gd. Abilities and skills with cooldowns.
├── BossBar (Control)               ui/boss_bar.gd. Up to three bosses.
├── Banner (Control)                ui/hud_banner.gd. Announcements.
├── HurtFlash (ColorRect)           ui/hurt_flash.gd
├── ChoiceScreen (CanvasLayer)      ui/choice_screen.gd. In group "choice_screen".
├── StatusWindow (CanvasLayer)      ui/status_window.gd
├── PauseMenu (CanvasLayer)         ui/pause_menu.gd
└── EndScreen (CanvasLayer)         ui/end_screen.gd
```

## Building levels for the swarm

The swarm reads the level through the nav grid, not through physics.

- Put floors and walls on the "world" physics layer (layer 1).
- Keep wall faces on multiples of 1.5 m. `tools/build_floor_01.gd` places walls by grid cell, which guarantees it.
- A wall must be more than 3 m tall. Anything up to 2.5 m tall is a ledge that enemies climb. The player can jump onto 1.5 m.
- Nothing may hang over a doorway or a breakable section. The grid reads heights from above, so a beam would read as a wall.
- The grid covers 90 m × 90 m around the origin and one storey. Change `NavGrid`'s exports for a different size.
- The two builder scripts rewrite their scenes. Edits made to those scenes in the editor are lost when they run again.
- To add an enemy or summon type, add its file to the end of `enemy_roster.tres` or `summon_roster.tres`. Every level reads those files, so nothing needs rebuilding.
- Swarm enemies spawn 22 to 40 m from the player, behind a wall when one is there (`HordeSpawner.find_spot()`).

## Tuning

| To change | Look at |
|---|---|
| How an ability starts, and what each upgrade step adds | `base_values` and `upgrades` in `resources/abilities/*.tres` |
| How often a card rolls one upgrade over another | `weight` on the upgrade |
| Class perks and automatic points | `resources/classes/*.tres` |
| What an attribute point is worth | exports on `Player/Stats` |
| How fast levels come | exports on `Player/Experience` |
| Orb pickup radius, and how soon and how fast orbs drift to the player | exports on `XpOrbs` |
| Which abilities the core may offer first | `can_start_run` in `resources/abilities/*.tres` |
| Enemy count, spawn speed, core breach | exports on `Run/Pacing` |
| How fast enemies gain health, damage and speed | `health_growth`, `damage_growth`, `speed_growth` on `Run/Pacing` |
| Clock length, collapse length | exports on `Run` |
| When adventurers, Lurker packs and elites arrive | `tools/floor_01_run.gd`, then rebuild the floor |
| Summon health, damage and attack speed | `resources/summons/*.tres` |
| Soul income and cap | exports on `Player/Souls` |
| Rarity chances and steps per rarity | constants in `card_rarity.gd` |
| Cards and level needed for a class | `cards_needed`, `level_needed` in `resources/classes/*.tres` |
| Boss attacks | exports on each boss's `AI` node |
| Enemy types | `resources/enemies/*.tres` |

`tests/run_bot.sh` plays a whole raid headless in about three minutes. It prints the level, kills, crowding and damage taken for each minute, then each ability's upgrades and its share of the damage. Use it after changing pacing or ability numbers. One run varies a lot from the next, so compare builds on several runs each.

## Tests

```sh
tests/run_all.sh              # every test file
tests/run_all.sh horde        # only the areas you changed
tests/run_bench.sh            # benchmark: 500 enemies in a window, about 25 seconds
tests/run_bench.sh 500 fullscreen
tests/run_bot.sh              # balance bot: mixed build. Also: blade, force, necro, warlord, deathblade
tests/run_bot.sh blade 3 cleave   # stop after 3 minutes, and start with Cleave
tests/run_bot.sh blade 10 "" lap  # a bot that never dodges (the default runs from crowds)
```

| File | Covers |
|---|---|
| `test_horde.gd` | Spawning, chasing, walls, climbing, damage, contact with the player |
| `test_gore.gd` | Slicing, reused ragdolls, death tiers, cleanup, breakable walls |
| `test_abilities.gd` | The six abilities, three of the hand-fired skills, and the combining rules |
| `test_progression.gd` | Experience orbs, levels, attributes, card dealing, upgrades and maxed abilities, the Blade and Force classes |
| `test_army.gd` | Raising summons, Souls, the army fighting, following and dying, Command, the two Necromancy pairings |
| `test_enemies.gd` | The Volatile's blast, the Archer, the Mage, boss attacks against the army, chests and card rarity |
| `test_ui.gd` | The status window and pause menu, driven by real key events: Tab and Escape open and close them |
| `test_run.gd` | On the real floor: core room, pacing, packs, adventurers, the Warden, escape, core breach |
| `test_bench.gd` | Not a test. Frame rate and simulation cost under load. |
| `test_bot.gd` | Not a test. Plays one raid and reports its pacing. `bot_kite.gd` is how it moves and `bot_picks.gd` how it chooses cards. |

Keep tests few. Test rules that can break without anyone noticing.

### Benchmark result (21 December 2026, MacBook Pro M3 Max)

500 enemies and an army of 48 summons, native fullscreen (3456 × 2168), with a five-ability build firing: 254 fps average, slowest 1% of frames 176 fps, horde step 2.1 ms, army step 0.6 ms. The M1 result without the army was 267 fps.

### Balance bot result (21 December 2026, after the difficulty pass)

The bot runs from crowds (`tests/bot_kite.gd`) and reads cards (`tests/bot_picks.gd`). It is still a worse dodger than a person, and it stays in the central hall, so its downs overstate how often a person would die. A down is one death. One run of each build:

| Build asked for | Level at 1:00 in | Level at 0:00 | Kills | Downs | Main abilities at 0:00 |
|---|---|---|---|---|---|
| blade | 2 | 19 | 7,993 | 36 | Cleave 11, Blade Orbit 10, Severing Slash 9 |
| force | 2 | 19 | 8,584 | 37 | Psychic Bolt 12, Gravity Well 7, Telekinetic Grasp 6 |
| necro | 4 | 19 | 7,869 | 41 | Raise Dead 22, Shadow Archer 5, Bone Colossus 3 |
| mixed | 3 | 19 | 8,463 | 41 | Telekinetic Grasp 13, Severing Slash 8 |
| warlord | 3 | 20 | 9,877 | 26 | Raise Dead 12, Bone Colossus 11, Shadow Archer 10 |
| deathblade | 4 | 20 | 8,626 | 50 | Severing Slash 13, Blade Orbit 11 |

Most downs come in the last three minutes. An ability is maxed at level 22 to 34.

## Code conventions

- One job per script. About 200 lines at most. `horde_steering.gd` is slightly over because its one loop must not be split. The two scene builders in `tools/` are long lists of placements.
- Typed GDScript. Short named functions. No ternaries. Tunables are exported.
- Every script starts with a comment that says what it is and where it attaches.
- Data lives in resources (`resources/`), not in code.
- UI screens build their controls in code and take colours and sizes from `UiKit`.
- Scripts in `scripts/horde/` are hot loops. They copy arrays into local variables and avoid function calls per enemy on purpose. Measure with `tests/run_bench.sh` before and after changing them.
- Keep this README's scene trees and test table current in the same change.
