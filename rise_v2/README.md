# Rise: Godot project

Godot 4.8 project. The build authority is `../Rise_Prototype_Spec/`. The long-term vision is `../Rise_Design_Document/`.

Current state: **M2, build depth, plus the formula pass.** A run climbs three floors, each from a core room to the seal that leads up: a ten-minute raid clock, a swarm that grows to 300, experience and level-up cards with rarity, nine abilities in three schools (Blade, Force, Necromancy) that start weak and grow in small upgrade steps, a summoned army, four attributes, six classes, hand-fired class skills, chests, four swarm enemy types, three adventurers (Knight, Archer, Mage) and the Seal Warden guardian. All three milestones of the prototype are built, followed by a review pass and a difficulty pass (see `05_MILESTONES.md` in the spec).

Everything visible is placeholder art: mannequins built from boxes and capsules, and flat grey walls. Every sound is synthesized by `tools/make_sounds.py`.

## Run

Open `project.godot` in Godot 4.8 and press F5. The main scene is `scenes/floors/floor_01.tscn`.

The game starts fullscreen. Quit with Cmd+Q or from the pause menu. If it opens inside the editor's Game tab instead, turn off "Embed Game on Next Play" in that tab.

To try abilities without playing a run, open `scenes/arenas/spike_arena.tscn` and press F6. It gives a ready-made build (see `SandboxSetup` in that scene). Its `level` sets how far each ability is upgraded: 6 is where an ability takes a form, 20 or more is a late build. Its `form` (0 or 1) picks which of the two forms each ability takes.

## How a run goes

A run climbs three floors. They share one graybox layout for now.

1. You start in the core room. Walk up to the glowing core and pick one of three abilities, one from each school. That starts the clock. The core only offers abilities that can carry the first minute alone (`can_start_run` in the ability's data file).
2. The floor opens with about ten enemies, and the first levels are cheap, so a new build has time to grow. After 90 seconds a banner says the dungeon stirs: from then on every enemy gains health and damage by the minute. The crowd thickens the whole time, and tougher types join. Kills drop experience orbs. Walk over them. An orb left lying for five seconds drifts to you slowly, so kills made at range still pay.
3. Each level gives a choice of three cards, and every second level gives one attribute point (spend it with Tab). An ability starts at its weakest: one wave that cuts one enemy, one bolt, one skeleton. A card for an ability you own raises one or two of its numbers and says which, for example "Enemies cut 2 → 3". A rarer card gives more steps: Rare 2, Epic 3, Legendary 4.
4. On the card screen, R deals three new cards (a reroll) and B then a card removes that card from the run (a banish). You start with two rerolls and one banish.
5. When an ability reaches level 6 it takes a form: you pick one of two, and keep it. Severing Slash becomes Crosscut (waves also go out behind you) or Heavy Edge (bigger, harder, slower).
6. Six cards in one school earn a class: Severer (Blade), Kineticist (Force) or Necromancer (Necromancy). The class puts a skill on the left mouse button. Six cards in a second school and level 16 earn a pairing class and a second skill on the right button: Sword Emperor, Grave Warlord or Deathblade.
7. Fast packs arrive from behind from 7:00. Exploding elites arrive from 5:00. They explode a second after they die.
8. Adventurers arrive at 7:00 (a Knight), 4:30 (an Archer and a Mage) and 2:00 (all three). Killing a whole group leaves a chest.
9. Two more chests are sealed in the north-west and south-east corners of the floor, behind breakable wall. A chest offers three cards of a higher rarity.
10. The Seal Warden waits in the north chamber. Kill it and step onto the seal behind it to climb to the next floor. You keep your whole build. Leaving early means arriving with fewer levels.
11. The next floor starts in its own core room. Its core offers three cards of a high rarity and gives one reroll. This floor's own enemies are a step above the last floor's, so it opens ahead of you. The last floor's enemies still appear, and now they die easily.
12. At 0:00 the core breaks. The swarm loses every limit and the floor explodes 60 seconds later. The way up is still open until then.
13. Stepping onto the seal of floor 3 is the escape. The end screen lists the floor reached, the build and what share of the damage each ability dealt.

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
| R / B | (keys, no action) | On a card screen: reroll the three cards, or banish one (B, then pick it) |
| F3 | `debug_overlay` | Frame rate and counts |
| G | `debug_god_mode` | The player cannot be hurt |
| `]` / `[` | `debug_more_enemies`, `debug_fewer_enemies` | Enemy target up or down by 100. Sandbox arena only. |

## How abilities work

- An ability is a data file in `resources/abilities/` (an `AbilityDefinition`) plus a small script. The data holds the numbers the ability starts with (`base_values`) and the list of numbers cards can raise (`upgrades`, one `AbilityUpgrade` each: how much a step adds, how many steps, and how often it is rolled). The script reads a number by name with `value("damage")`.
- An upgrade card rolls which numbers it raises (`UpgradeRoll`). An ability's level is 1 plus the steps it has taken. It is maxed when every upgrade is full.
- An upgrade's last step can switch something on through its `capstone`. Severing Slash's last "Enemies cut" step makes the wave cut everything and slice breakable walls.
- A form is an `AbilityMilestone` in the ability's `milestones` list. Forms with the same `level` are offered against each other when the ability reaches that level. A form adds to numbers, multiplies them, or sets a switch that the ability's script reads (`add`, `scale`, `assign`). It is worked out after the upgrade steps, so later upgrades are multiplied too. Every ability has one pair at level 6. A second pair only needs two more entries with a higher `level`.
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
- Souls: one for every four kills and one every two seconds, 50 at most. Only Necromancy uses them. See `souls.gd`.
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
| `scripts/run/` | One floor's run: phases and clock, pacing, adventurer waves, pack spawns, chests, core, exit. Also what differs between floors (`floor_plan.gd`, `spawn_share.gd`) and what is carried between them (`player_snapshot.gd`). |
| `scripts/enemies/` | Bosses, which are real nodes: the shared body, Knight, Archer, Mage, Seal Warden, charge, shockwave, delayed blast circles. `enemy_attacks.gd` is how all of them deal area damage. |
| `scripts/combat/` | Hit and death descriptions, health for scene nodes, and the damage log |
| `scripts/player/` | Input, running, jumping, camera, crowd push, death |
| `scripts/feedback/` | Visual feedback only. Deleting any of these changes nothing about gameplay. |
| `scripts/ui/` | HUD pieces and screens. They build their controls in code with `UiKit`. |
| `scripts/world/` | Level helpers, and the sandbox arena's setup |
| `autoload/` | `GameEvents` (game-wide signals), `Sfx` (sounds), `HitStop`, `GamePause`, `Codex` (classes found, saved between runs), `Ascent` (which floor the run is on, that floor's plan, and the build carried to the next) |
| `resources/` | Data: `enemies/`, `summons/`, `abilities/`, `classes/`, `floors/`. Each of the first three has one list file: `enemy_roster.tres`, `summon_roster.tres`, `ability_pool.tres`. `floors/` has one `FloorPlan` per floor. |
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
│   ├── Pacing (Node)                        run/raid_pacing.gd. Reads the floor's plan from Ascent.
│   ├── MiniBosses (Node)                    run/mini_boss_schedule.gd. Holds three AdventurerWave resources.
│   ├── LurkerPacks (Node)                   run/pack_spawns.gd. The floor's fast pack enemy, from behind the player.
│   └── Elites (Node)                        run/pack_spawns.gd. The floor's exploding elite.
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
| An ability's forms, and the level that offers them | `milestones` in `resources/abilities/*.tres` |
| Rerolls and banishes at the start, and how often a free attribute point comes | exports on `Player/LevelUp` |
| Class perks and automatic points | `resources/classes/*.tres` |
| What an attribute point is worth | exports on `Player/Stats` |
| How fast levels come | exports on `Player/Experience` |
| Orb pickup radius, and how soon and how fast orbs drift to the player | exports on `XpOrbs` |
| Which abilities the core may offer first | `can_start_run` in `resources/abilities/*.tres` |
| Enemy count and spawn speed on a floor | `resources/floors/floor_N.tres` |
| Which enemy types a floor's swarm holds, and when each joins | `spawns` in the floor's file. One `SpawnShare` per type. |
| How fast enemies gain health, damage and speed inside a floor, and how long before that starts | `health_growth`, `damage_growth`, `speed_growth`, `growth_delay` in the floor's file |
| How thin a floor's opening is | `start_count`, `start_rate` and `ramp_curve` in the floor's file |
| How slow enemies are when a floor opens, and for how long | `opening_speed`, `opening_time` in the floor's file |
| How strong a floor's bosses are | `boss_health`, `boss_damage` in the floor's file |
| How rare a floor's cards are, and what its core gives on arrival | `rarity_chances`, `core_gift`, `rerolls_gained` in the floor's file |
| How many floors, and which scene each one is | `FLOORS` and `_PLANS` in `autoload/ascent.gd` |
| What is carried from floor to floor | `scripts/run/player_snapshot.gd` |
| The core breach | exports on `Run/Pacing` |
| Clock length, collapse length | exports on `Run` |
| When adventurers, packs and elites arrive, and which pack and elite type each floor uses | `tools/floor_01_run.gd`, then rebuild the floor |
| Summon health, damage and attack speed | `resources/summons/*.tres` |
| Soul income and cap | exports on `Player/Souls` |
| Steps per rarity | `STEPS` in `card_rarity.gd` |
| Cards and level needed for a class | `cards_needed`, `level_needed` in `resources/classes/*.tres` |
| Boss attacks | exports on each boss's `AI` node |
| Enemy types | `resources/enemies/*.tres`. The roster's order is in `enemy_roster.gd`. |

`tests/run_bot.sh` plays a whole raid headless in about three minutes, or all three floors with one build in about five. It prints the level, kills, crowding and damage taken for each minute, then each ability's upgrades and its share of the damage. Use it after changing pacing or ability numbers. One run varies a lot from the next, so compare builds on several runs each.

## Tests

```sh
tests/run_all.sh              # every test file
tests/run_all.sh horde        # only the areas you changed
tests/run_bench.sh            # benchmark: 500 enemies in a window, about 25 seconds
tests/run_bench.sh 500 fullscreen
tests/run_bot.sh              # balance bot: mixed build. Also: blade, force, necro, warlord, deathblade
tests/run_bot.sh blade 3 cleave   # stop after 3 minutes, and start with Cleave
tests/run_bot.sh blade 10 "" lap  # a bot that never dodges (the default runs from crowds)
tests/run_bot.sh blade 10 "" kite 3   # climb all three floors with one build
```

| File | Covers |
|---|---|
| `test_horde.gd` | Spawning, chasing, walls, climbing, damage, contact with the player |
| `test_gore.gd` | Slicing, reused ragdolls, death tiers, cleanup, breakable walls |
| `test_abilities.gd` | The six abilities, three of the hand-fired skills, and the combining rules |
| `test_progression.gd` | Experience orbs, levels, attributes, card dealing, upgrades and maxed abilities, forms, banishing, the Blade and Force classes |
| `test_army.gd` | Raising summons, Souls, the army fighting, following and dying, Command, the two Necromancy pairings |
| `test_enemies.gd` | The Volatile's blast, the Archer, the Mage, boss attacks against the army, chests and card rarity |
| `test_ui.gd` | The status window and pause menu, driven by real key events: Tab and Escape open and close them |
| `test_run.gd` | On the real floor: core room, pacing and the swarm's mix, packs, adventurers, the Warden, core breach, the climb to floor 2 with the build carried, the escape from the last floor |
| `test_bench.gd` | Not a test. Frame rate and simulation cost under load. |
| `test_bot.gd` | Not a test. Plays one raid, or a climb of several floors, and reports its pacing. `bot_kite.gd` is how it moves and `bot_picks.gd` how it chooses cards. |

Keep tests few. Test rules that can break without anyone noticing.

### Benchmark result (21 December 2026, MacBook Pro M3 Max)

500 enemies and an army of 49 summons, native fullscreen (3456 × 2168), with a five-ability build firing: 255 fps average, slowest 1% of frames 173 fps, horde step 2.0 ms, army step 0.6 ms. The M1 result without the army was 267 fps.

### Balance bot result (21 December 2026, after the formula pass)

The bot runs from crowds (`tests/bot_kite.gd`), reads cards and spends points (`tests/bot_picks.gd`). It is still a worse dodger than a person, and it stays in the central hall, so its downs overstate how often a person would die. A down is one death. It plays each floor's whole clock, does not fight the Warden, and picks a form at random. One climb of all three floors per build:

| Build asked for | Level at the end of floor 1, 2, 3 | Downs on floor 1, 2, 3 | Abilities at the end |
|---|---|---|---|
| blade | 21, 33, 45 | 27, 31, 23 | Severing Slash 30 (Crosscut), Cleave 23 (Reaping Arc), Blade Orbit 22 (Outer Ring) |
| force | 22, 33, 45 | 28, 30, 26 | Psychic Bolt 30 (Concussion), Telekinetic Grasp 24 (Barrage), Gravity Well 23 (Twin Wells) |
| necro | 21, 32, 43 | 14, 46, 61 | Raise Dead 34 (Legion), Shadow Archer 25 (Blast Arrows), Bone Colossus 23 (Twin Colossi) |
| mixed | 20, 31, 44 | 33, 55, 36 | Severing Slash 18, Telekinetic Grasp 18, Blade Orbit 17, Psychic Bolt 13, Cleave 9 |
| warlord | 21, 32, 43 | 31, 23, 20 | Psychic Bolt 19, Shadow Archer 18, Telekinetic Grasp 16, Raise Dead 14, Gravity Well 8 |
| deathblade | 20, 32, 44 | 45, 70, 52 | Blade Orbit 19, Severing Slash 16, Bone Colossus 16, Shadow Archer 13, Raise Dead 10 |

One run varies a lot from the next, so read the table for its shape. Blade and Force die about as often on each floor. Necromancy builds are swarmed on floors 2 and 3, because enemies only hunt the player. An ability is maxed at level 22 to 34.

## Code conventions

- One job per script. About 200 lines at most. `horde_steering.gd` is slightly over because its one loop must not be split. `tests/test_bot.gd` is over too: it is a tool, not game code. The two scene builders in `tools/` are long lists of placements.
- Typed GDScript. Short named functions. No ternaries. Tunables are exported.
- Every script starts with a comment that says what it is and where it attaches.
- Data lives in resources (`resources/`), not in code.
- UI screens build their controls in code and take colours and sizes from `UiKit`.
- Scripts in `scripts/horde/` are hot loops. They copy arrays into local variables and avoid function calls per enemy on purpose. Measure with `tests/run_bench.sh` before and after changing them.
- Keep this README's scene trees and test table current in the same change.
