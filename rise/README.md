# Project Everfall: Godot project

Godot 4.8 project. The design authority is `../everfall_md/PROJECT_EVERFALL_GDD_v1_2_GODOT_4_8.md`.

Current state: **Milestone 7, world slice.** One short run is playable in the Forgotten Wilds: a forest path, a side area, four arena waves and a boss. Milestones 1 (movement, camera), 2 (sword, Grunt enemy), 3 (orbiting blade, ground slam), 4 (XP, level-ups, upgrades), 5 (tags, synergies, build summary) and 6 (character evolution) are done.

Everything visible is placeholder art: capsules, boxes, cones and flat ground.

## Run

Open `project.godot` in Godot 4.8 and press F5. The main scene is `scenes/regions/forgotten_wilds.tscn`. To play in the graybox test arena instead, open `scenes/arenas/graybox_arena.tscn` and press F6.

The game starts fullscreen. Quit with Cmd+Q. If it opens inside the editor's Game tab instead, turn off "Embed Game on Next Play" in that tab. To go back to a window, set **Project Settings > Display > Window > Mode** to Windowed.

## Controls and input actions

| Input | Action name | Does |
|---|---|---|
| W / S / A / D | `move_forward` / `move_back` / `move_left` / `move_right` | Move, relative to the camera |
| Mouse | (mouse motion, no action) | Look |
| Left mouse | `attack_primary` | Sword attack. Press again to continue the combo. Locks onto the nearest enemy within 4 m. |
| Right mouse | `dodge` | Dodge. Cancels an attack or the ground slam. |
| Q | `ability_primary` | Ground slam. 6 second cooldown. |
| Space | `jump` | Jump |
| Shift | `sprint` | Sprint |
| Tab | `build_summary` | Opens and closes the build summary. The game pauses while it is open. |
| Escape | `pause` | Releases the mouse. Click the window to capture it again. |

The orbiting blade needs no input. On the level-up screen, click a card, or use the arrow keys and Enter. On the end-of-run screen, Enter or Space starts a new run.

Edit bindings in **Project > Project Settings > Input Map**.

## Where things are

| Folder | Holds |
|---|---|
| `scripts/player/` | Player input, movement, facing, camera, dodge, jump, sword combo, aim assist, ability, death, and the lookup other scripts use to find the player |
| `scripts/combat/` | Pieces shared by the player and enemies: health, hurtbox, hitbox, attack timing. Also the orbiting blades. |
| `scripts/enemies/` | Enemy movement, pathfinding and the enemy brains (Grunt and Brute, Chaser, boss) |
| `scripts/feedback/` | Visual feedback only. Deleting any of these changes nothing about gameplay. |
| `scripts/progression/` | XP, levels, upgrades and their effects, synergies, XP orbs |
| `scripts/evolution/` | Build-reactive changes to the character's look |
| `scripts/ui/` | HUD pieces and the level-up, build summary and end-of-run screens |
| `scripts/world/` | Run flow and level pieces: run manager, waves, gate, triggers, shrine. Also the graybox arena's test helpers. |
| `autoload/` | `game_events.gd`, the game-wide event signals |
| `resources/` | Tunable data files: the sword's combo, the ground slam, enemy attacks, waves, every upgrade, synergy and evolution |
| `scenes/` | One folder per kind of scene |
| `tests/` | Headless tests |

## Player scene (`scenes/player/player.tscn`)

```text
Player (CharacterBody3D)          player/player_controller.gd. In group "player".
├── Input (Node)                  player/player_input.gd. The only gameplay script that reads input.
├── CollisionShape3D              capsule, radius 0.4, height 1.8. Origin is at the feet.
├── VisualRoot (Node3D)           player/player_facing.gd. Turns to face movement.
│   ├── (placeholder meshes)
│   ├── SwordHitbox (Area3D)      combat/melee_hitbox.gd. The area the sword can hit.
│   ├── SwordPivot (Node3D)       feedback/sword_swing_visual.gd. Placeholder swing.
│   │   └── WeaponSlot            evolution/evolution_slot.gd. Slot "weapon", on the blade.
│   ├── AuraSlot                  evolution/evolution_slot.gd. Slot "aura", at the feet.
│   ├── ShouldersSlot             evolution/evolution_slot.gd. Slot "shoulders".
│   └── HeadSlot                  evolution/evolution_slot.gd. Slot "head", above the head.
├── CameraPivot (Node3D)          player/camera_rig.gd. Yaw.
│   └── SpringArm3D               pitch and camera collision. Length 4.5.
│       └── Camera3D
├── Walk (Node)                   player/player_walk.gd. Walk and sprint speed, acceleration.
├── Dodge (Node)                  player/player_dodge.gd. Dodge timing and cooldown.
├── Jump (Node)                   player/player_jump.gd. Jump height and gravity.
├── Health (Node)                 combat/health_component.gd. 100 health.
├── Hurtbox (Area3D)              combat/hurtbox.gd. Where the player can be hit.
├── Combat (Node)                 player/player_combat.gd. Sword combo order and timing.
│   └── MeleeAttacker (Node)      combat/melee_attacker.gd. Runs each attack's timing.
├── Targeting (Node3D)            player/player_targeting.gd. Aim assist for the sword.
├── Ability (Node3D)              player/player_ability.gd. Ground slam and its cooldown.
│   ├── SlamHitbox (Area3D)       combat/melee_hitbox.gd. Round area, 3.5 m radius.
│   ├── MeleeAttacker (Node)      combat/melee_attacker.gd. Runs the slam's timing.
│   └── SlamVisual (Node3D)       feedback/ground_slam_visual.gd. Hop and shockwave ring.
├── AutoWeapons (Node3D)          container for automatic weapons
│   └── OrbitingBlades            scenes/weapons/orbiting_blades.tscn
├── HitFlash (Node)               feedback/hit_flash.gd. Red flash when hit.
├── Experience (Node)             progression/experience.gd. XP and level.
├── Upgrades (Node)               progression/upgrade_manager.gd. Owned upgrades and choices.
├── HealOnKill (Node)             progression/heal_on_kill.gd. Does nothing until Bloodlust.
├── SwordLifesteal (Node)         progression/heal_on_hit.gd. Does nothing until Crimson Edge.
├── SlamLifesteal (Node)          progression/heal_on_hit.gd. Does nothing until Crimson Slam.
├── BladeSurge (Node)             progression/blade_surge.gd. Does nothing until Spellblade.
├── Synergies (Node)              progression/synergy_manager.gd. Unlocks synergies.
├── Evolution (Node)              evolution/evolution_component.gd. Picks the piece for each slot.
└── Death (Node)                  player/player_death.gd. Takes control away at 0 health.
```

- The Player root never rotates. Only `VisualRoot` turns, and the sword hitbox turns with it.
- `Player` owns the velocity. `Walk`, `Dodge`, `Jump`, `Combat` and `Ability` decide what happens. `Player` applies the movement.
- `Input` turns button presses into signals. `Player` connects each one to the node that handles it. To add a button, add a signal in `player_input.gd` and one connect line in `player_controller.gd`.
- At 0 health, `Death` switches input off, cancels attacks, stops the automatic weapons and makes the player unhittable. XP orbs stop flying to a dead player. There is no death animation yet.
- Scripts outside this scene (HUD, level-up screen, XP orbs, enemies) find the player through `player/player_parts.gd`. It is the only outside script that knows the names of the nodes above. Rename a node, and that is the one file to update.
- The player cannot attack, slam or dodge in the air, and cannot jump during an attack or dodge.
- Tunable values are exported. Select a node and edit them in the Inspector.
- Set on `Player` in the Inspector: Floor Snap Length 0.3, Floor Constant Speed on, Floor Max Angle 45° (default).

## Grunt scene (`scenes/enemies/grunt.tscn`)

```text
Grunt (CharacterBody3D)           enemies/enemy_body.gd. Walks, turns, takes knockback.
├── CollisionShape3D              capsule, radius 0.4, height 1.6
├── VisualRoot (Node3D)           placeholder meshes
├── Health (Node)                 combat/health_component.gd. 40 health.
├── Hurtbox (Area3D)              combat/hurtbox.gd
├── AttackHitbox (Area3D)         combat/melee_hitbox.gd
├── MeleeAttacker (Node)          combat/melee_attacker.gd
├── Navigator (NavigationAgent3D) enemies/enemy_navigator.gd. Finds the way around walls.
├── AI (Node)                     enemies/melee_enemy_ai.gd. IDLE, CHASE, ATTACK, STAGGER, DEAD.
├── AttackTelegraph (MeshInstance3D)  feedback/attack_telegraph.gd. Ground marker during the windup.
├── HitFlash (Node)               feedback/hit_flash.gd. White flash when hit.
├── Reactions (Node)              feedback/enemy_reactions.gd. Stagger lean, death squash.
└── XpDropper (Node)              progression/xp_dropper.gd. Drops an XP orb on death.
```

The whole Grunt turns to face its target, so its hitbox and marker turn with it.

Pathfinding: in a level with a navigation mesh, `Navigator` gives the AI a direction that follows a path around walls. In a level without one, such as the graybox arena, the enemy walks in a straight line.

## Enemy types

Every enemy uses the Grunt's node tree. The types differ in size, numbers and which brain script sits on `AI`.

| Enemy | Scene | Health | Role | Brain |
|---|---|---|---|---|
| Grunt | `scenes/enemies/grunt.tscn` | 40 | Basic pressure. Staggered by every sword hit. | `melee_enemy_ai.gd` |
| Chaser | `scenes/enemies/chaser.tscn` | 18 | Fast and weak. Runs to the player's side, then turns in, so a group surrounds. | `chaser_ai.gd` |
| Brute | `scenes/enemies/brute.tscn` | 160 | Slow and heavy. A 1 second windup, 28 damage. Cannot be staggered and is barely pushed. | `melee_enemy_ai.gd` with `can_be_staggered` off |
| Warden (boss) | `scenes/bosses/warden.tscn` | 900 | Two attacks and a second phase. See below. | `boss_ai.gd` |

The boss has a second hitbox, attacker and ground marker for its shockwave (`ShockwaveHitbox`, `ShockwaveAttacker`, `ShockwaveTelegraph`).

- **Attacks:** two cleaves in front, then one shockwave all around it (5.5 m radius, 1.1 second windup). Move out of the marked circle to avoid it.
- **Phase two:** at half health it moves 30% faster, rests 40% less between attacks, and every second attack is a shockwave.

`chaser_ai.gd` and `boss_ai.gd` extend `melee_enemy_ai.gd` and replace one piece each. The functions they replace are marked "Override point" in `melee_enemy_ai.gd`.

### Add an enemy type

1. Duplicate `scenes/enemies/grunt.tscn` and rename the root.
2. Change the meshes under `VisualRoot`, the collision shapes, and `Health`.
3. Make an attack file in `resources/enemies/` and set it on `AI`.
4. Tune `AI` in the Inspector. If the enemy needs new behaviour, write a script that extends `melee_enemy_ai.gd` and put it on `AI`.
5. Add it to a wave file in `resources/waves/`, or place it in a region.

## How combat works

Every attack, for the player and for enemies, has three phases: **windup**, **active**, **recovery**. Only the active phase can hit. An enemy's windup is its telegraph.

1. Something calls `MeleeAttacker.start(step)`. For the player that is `Combat`. For the Grunt it is `AI`.
2. During the active phase, `MeleeAttacker` asks its `MeleeHitbox` for targets on every physics tick.
3. `MeleeHitbox` checks its shape against the physics world. It skips targets already hit this swing and targets behind world geometry.
4. Each new target's `Hurtbox` receives a `HitInfo` (damage, direction, knockback, stagger). The hurtbox lowers its `Health` and emits `hit_received`.
5. Other nodes react to signals: AI staggers, movement applies knockback, feedback nodes flash.

### The three layers of hybrid combat

| Layer | What | Input |
|---|---|---|
| Manual | Three-hit sword combo | Left mouse |
| Automatic | Orbiting blade. Light damage, small push, no stagger. | None |
| Ability | Ground slam. Area damage, strong knockback, stagger, cooldown. | Q |

The ground slam is an area attack built from the same pieces as the sword: a `MeleeAttackStep` for its numbers, a `MeleeAttacker` for timing and a round `MeleeHitbox`.

The orbiting blades (`combat/orbiting_blades.gd`) spin a `MeleeHitbox` per blade around the player. A blade hits an enemy once each time it passes through it, so more blades and a faster orbit both mean more hits. Set `blade_count` to add blades.

### Aim assist

When a sword attack starts, `Targeting` looks for the nearest enemy within `lock_range` (4 m) that is not behind a wall. If it finds one, the player turns to it and steps toward it, stopping about 1.4 m away. With no enemy in range, the attack goes where the player is steering. The ground slam and the blades need no aiming.

Hit feedback: a white flash is a hit, a backward lean is a stagger, a squash is a death. The player flashes red when hit and the HUD bar drops.

### Where to tune

| To change | Edit |
|---|---|
| Sword damage, timing, knockback, lunge per combo step | `resources/weapons/hollow_sword.tres` |
| Sword reach | The shape under `Player/VisualRoot/SwordHitbox` |
| Ground slam damage, timing, knockback | `resources/abilities/ground_slam.tres` |
| Ground slam cooldown | `Player/Ability` in the Inspector |
| Ground slam radius | The shape under `Player/Ability/SlamHitbox`, and `radius` on `SlamVisual` |
| Blade count, damage, speed, radius | `Player/AutoWeapons/OrbitingBlades` in the Inspector |
| Walk and sprint speed, acceleration | `Player/Walk` in the Inspector |
| Jump height, gravity | `Player/Jump` in the Inspector |
| Level-up input delay | `LevelUpScreen` in the Inspector |
| Enemy attack damage and windup length | `resources/enemies/`: `grunt_attack`, `chaser_attack`, `brute_attack`, `boss_cleave`, `boss_shockwave` |
| Enemy speed, ranges, cooldown, stagger time | The `AI` node of the enemy scene |
| Chaser flanking | `Chaser/AI`: flank distance, angles and release range |
| Boss attack order and phase two | `Warden/AI`: `shockwave_every` and the "Phase two" group |
| How much a hit pushes an enemy | `knockback_scale` on the enemy root |
| Health | The `Health` node on the Player or the enemy |
| Which enemies are in each arena wave | `resources/waves/forgotten_wilds_wave_1.tres` to `_4.tres` |
| Rest between waves, spawn points | `Encounters/WaveSpawner` in the region scene, and its `Marker3D` children |
| XP from the side-area shrine | `Encounters/CryptCamp/XpShrine` in the region scene |
| End-of-run screen delay | `RunEndScreen` in the Inspector |

If you change an enemy's `AttackHitbox` shape, resize its `AttackTelegraph` mesh to match.

## Progression and upgrades

1. A dying enemy drops an XP orb (`XpDropper`, `scenes/pickups/xp_orb.tscn`). The orb flies to the player when they come within 4.5 m.
2. `Player/Experience` adds the XP. The first level needs 4 XP, and each later level needs 3 more than the one before. A Grunt gives 2.
3. On level-up, `LevelUpScreen` pauses the game and shows three random upgrades the player can still take. The cards ignore input for the first 0.5 s, so a click meant for the fight does not pick one.
4. The pick goes to `Player/Upgrades`, which counts the stack and runs the upgrade's effects.
5. `Player/Synergies` then checks the build's tags and unlocks any synergy whose requirements are met.

An upgrade is a data file (`UpgradeDefinition`) with a list of effects. There is one kind of effect so far, `ModifyValueEffect`: it adds to or multiplies one variable on one of the player's nodes.

| Upgrade | Tag | Max | Changes |
|---|---|---|---|
| Sharpened Steel | martial | 5 | `Combat/MeleeAttacker.damage_multiplier` +0.2 |
| Quick Recovery | martial | 3 | `Combat/MeleeAttacker.recovery_multiplier` x0.8 |
| Extended Reach | martial | 3 | `VisualRoot/SwordHitbox.reach_multiplier` +0.15 |
| Iron Skin | martial | 3 | `Health.armor` +0.1 |
| Whirlwind | arcane | 3 | `AutoWeapons/OrbitingBlades.orbit_speed_degrees` x1.3 |
| Second Blade | arcane | 1 | `AutoWeapons/OrbitingBlades.blade_count` +1 |
| Bloodlust | blood | 3 | `HealOnKill.heal_amount` +4 |
| Vitality | blood | 3 | `Health.max_health` +20 |
| Keen Blades | arcane | 3 | `AutoWeapons/OrbitingBlades.damage` +2 |
| Third Blade | arcane | 1 | `AutoWeapons/OrbitingBlades.blade_count` +1. Requires Second Blade. |
| Arcane Focus | arcane | 3 | `Ability.cooldown` x0.8 |
| Crimson Slam | blood | 2 | `SlamLifesteal.heal_amount` +3 |
| Blood Pact | blood, martial | 2 | `Health.max_health` -15 and `Combat/MeleeAttacker.damage_multiplier` +0.3 |

### Rules for what is offered

- **Rarity odds.** Rarer upgrades are offered less often. The weights are `rarity_weights` on `Player/Upgrades`: Common 100, Uncommon 60, Rare 30, Epic 12, Legendary 4.
- **Max stacks.** An upgrade at its max is not offered again.
- **Prerequisites.** An upgrade with `required_upgrade_ids` is offered only after the player owns those upgrades.
- Any upgrade can be taken with any other. Nothing locks the player into one tag.

### Tags and synergies

Every upgrade has one or more tags. The build's count for a tag is the number of stacks of upgrades with that tag. Two stacks of Sharpened Steel count as Martial 2.

A synergy (`SynergyDefinition`, in `resources/synergies/`) lists the tag counts it needs and the effects it applies. It unlocks once, when the build meets every count, and stays active for the run. The HUD shows a message when one unlocks.

| Synergy | Needs | Effect |
|---|---|---|
| Crimson Edge | Martial 2, Blood 2 | Sword hits heal 2. `SwordLifesteal.heal_amount` +2 |
| Spellblade | Martial 2, Arcane 2 | Sword hits speed the blades up by 150% for 2 s. `BladeSurge.speed_bonus` +1.5 |

To add a synergy: duplicate a file in `resources/synergies/`, set a new `id`, the name, description, required tags and effect, then add the file to the `synergies` list on `Player/Synergies` in the player scene.

### Build summary

Tab opens `scenes/ui/build_summary_screen.tscn`. It lists the upgrades with their stacks, the tag counts, and every synergy. An active synergy is marked ACTIVE. A locked one shows its progress, such as `Martial 2 / 2 · Blood 1 / 2`.

Rarity colors and tag names for both screens live in `scripts/ui/build_style.gd`.

### Add an upgrade

1. In the FileSystem dock, duplicate a file in `resources/upgrades/` and rename it.
2. Open it. Set a new `id`, the name, description, rarity, tags and max stacks.
3. In its effect, set the node path (from the Player), the variable name, the operation and the amount.
4. Open `resources/upgrades/upgrade_pool.tres` and add the new file to the list.

If the upgrade needs behavior that no variable controls yet, add the variable (or a small node like `HealOnKill`) first, then point the effect at it. Write a new effect script only when changing a number cannot do the job.

Not built yet: exclusions between upgrades, synergies that need specific upgrades, and the Fire, Necromancy and Frost tags. Those tags need burn, summons and freeze, which do not exist yet.

## Character evolution

The character's look follows the build. It is looks only: an evolution never changes collision, movement or combat.

1. The player scene has `EvolutionSlot` nodes under `VisualRoot`: places where a piece can go.
2. An `EvolutionDefinition` (in `resources/evolutions/`) names a slot, a piece scene (in `scenes/evolutions/`), and what the build needs: a level and tag counts.
3. When the player levels up or takes an upgrade, `Player/Evolution` picks the best earned evolution for each slot and shows its piece. The HUD shows a message, and the build summary lists the pieces.

Before level 5 the character is in its base form. All pieces below need level 5.

| Evolution | Slot | Needs |
|---|---|---|
| Hollow Glow | aura | Nothing. The fallback for a build with no strong tag. |
| Battle Aura | aura | Martial 2 |
| Arcane Aura | aura | Arcane 2 |
| Blood Aura | aura | Blood 2 |
| Steel Pauldrons | shoulders | Martial 2 |
| Rune Crown | head | Arcane 2 |
| Bloodforged Blade | weapon | Blood 2 |

Different slots fill independently, so a mixed build looks mixed: Martial 2 with Blood 2 shows the pauldrons and the red blade together.

When two evolutions want the same slot (the aura):

1. Higher `priority` wins. The fallback has priority 0, the others 10.
2. On equal priority, the one whose tags the build has more of wins.
3. If that is equal too, the one earlier in the `evolutions` list on `Player/Evolution` wins.

To add a piece: make a scene in `scenes/evolutions/` with meshes, lights or particles and no collision. Duplicate a file in `resources/evolutions/`, set a new `id`, the name, level, tags, slot and piece scene. Add the file to the `evolutions` list on `Player/Evolution`.

To add a slot: add a `Node3D` under `VisualRoot` at the right spot, attach `evolution_slot.gd`, and set `slot_name`. `Evolution` finds it by itself.

Every piece is a placeholder made of simple shapes. A real model replaces a piece by replacing its scene file. The GDD's second stage (Ascended, around level 12) is not built; it needs only more data files with `required_level` 12 and a higher priority.

## Physics layers

| Layer | Name | Notes |
|---|---|---|
| 1 | world | Arena geometry. Blocks movement, the camera, and attacks. |
| 2 | player | Player body. Collides with `world` and `enemy`. |
| 3 | enemy | Enemy bodies. Collide with `world`, `player` and `enemy`. |
| 4 | player_hurtbox | The player's `Hurtbox`. Enemy attacks look for this layer. |
| 5 | enemy_hurtbox | Enemy `Hurtbox` nodes. Player attacks look for this layer. |
| 6 | projectile | Reserved |
| 7 | pickup | Reserved |

## Project settings that differ from defaults

- Physics engine: Jolt Physics.
- Physics interpolation: on. The camera rig turns interpolation off for itself and reads the player's interpolated position each frame.
- Autoload: `GameEvents` (`autoload/game_events.gd`). Enemies announce their death there.
- Window: fullscreen. Base size 1920x1080 with `canvas_items` stretch and `expand` aspect, so the HUD scales with the screen.

## Forgotten Wilds region (`scenes/regions/forgotten_wilds.tscn`)

The main scene, and one whole run. North is -Z. The player starts in the south and the boss is in the north.

```text
            [ Warden's glade ]     boss
                    |
               (boss gate)         opens when the waves are cleared
                    |
           [ ruined village ]      arena: four waves
                    |
[ crypt glade ]-- forest path      two Grunts on the path
  side area         |
              [ start glade ]      player start
```

| Place | What is there |
|---|---|
| Start glade | The player and a waystone. Safe. |
| Forest path | Two Grunts. |
| Crypt glade (side area, optional) | Two Chasers and a Grunt guard a shrine that gives 12 XP once. The crypt entrance is sealed; it is a landmark only. |
| Ruined village (arena) | Walking toward the centre starts four waves. Six pillars give cover. |
| Warden's glade | The boss. It notices the player from 20 m. |

The waves:

| Wave | Grunts | Chasers | Brutes |
|---|---|---|---|
| 1 | 4 | | |
| 2 | 3 | 3 | |
| 3 | 2 | 4 | 1 |
| 4 | 2 | 4 | 2 |

### Node tree

```text
ForgottenWilds (Node3D)
├── WorldEnvironment, MoonLight
├── Navigation (NavigationRegion3D)   everything enemies must walk around: Ground, walls, pillars, landmarks
├── Trees, Flora, GroundPaint         looks only. No collision.
├── Lights                            arena and boss spotlights, lantern blooms
├── WardenShrine                      looks only
├── Encounters
│   ├── PathCamp, CryptCamp           enemies placed by hand. CryptCamp also holds XpShrine (world/xp_shrine.gd).
│   ├── ArenaTrigger (Area3D)         world/player_trigger.gd
│   ├── WaveSpawner (Node3D)          world/wave_spawner.gd. Its Marker3D children are the spawn points.
│   ├── BossGate                      world/gate.gd
│   └── Warden                        the boss
├── Player
├── RunManager (Node)                 world/run_manager.gd
└── HUD, LevelUpScreen, BuildSummaryScreen, RunEndScreen
```

### How a run works

`RunManager` holds the state of the run. Nothing else decides when the run moves on.

1. **Exploring.** The objective text points the player north.
2. **Waves.** `ArenaTrigger` fires, and `RunManager` starts `WaveSpawner`. A wave ends when all its enemies are dead. The next one starts 3 seconds later. Wave enemies hunt the player from any distance.
3. **Gate.** After the last wave, `RunManager` opens `BossGate`.
4. **Boss.** The fight starts when the boss notices the player. The HUD shows the boss health bar.
5. **End.** The boss dying is victory. The player dying, at any point, is defeat. `RunEndScreen` shows the result, the time, the level and the kill count. Enter or Space reloads the scene.

The HUD's objective text and boss bar follow `RunManager`. In a scene without one, such as the graybox arena, both stay hidden.

### Change the region

- **Walls and props** are small scenes in `scenes/props/`. Edit one and every copy changes. Move, add or delete copies in the region scene.
- **After moving anything under `Navigation`,** select the `Navigation` node and press **Bake NavigationMesh** in the toolbar. Otherwise enemies path through the new wall or avoid a wall that is gone.
- **A wave** is a `.tres` file in `resources/waves/` with a list of enemy scenes and counts. To add a wave, make a new file and add it to `waves` on `WaveSpawner`.
- **A spawn point** is a `Marker3D` under `WaveSpawner`.
- **To build another region,** give it a `Navigation` region, a `Player`, a `PlayerTrigger`, a `WaveSpawner`, a `Gate`, a boss and a `RunManager` that points at those four.

## Graybox arena (`scenes/arenas/graybox_arena.tscn`)

The test level. It is no longer the main scene. The tests run here, and it is the place to try movement and combat changes. It has no navigation mesh.

- **North:** 15°, 30° and 50° slopes up to a 2 m ledge. The 50° slope is meant to block.
- **East:** stairs with 10, 20 and 40 cm steps up to a 1.2 m ledge.
- **West:** a roofed corridor for camera collision.
- **Center:** a 10 cm dais and four standing stones.
- **EnemySpawner:** keeps one Grunt alive north of the dais. A new one appears 3 seconds after the last one is removed. Test tool only.
- **RestartOnPlayerDeath:** reloads the scene 1.5 seconds after the player dies.
- **HUD:** `scenes/ui/hud.tscn`: health bar, ability cooldown, level and XP bar, and a message for synergies and evolution. The objective text and boss bar are hidden here.
- **LevelUpScreen:** `scenes/ui/level_up_screen.tscn`.
- **BuildSummaryScreen:** `scenes/ui/build_summary_screen.tscn`.

Measured result: the player climbs 10 cm steps and is blocked by 20 cm steps. Stairs taller than about 11 cm per step need ramp collision or step-up code.

## Tests

```sh
tests/run_all.sh movement combat    # only the areas you changed
tests/run_all.sh                    # everything
```

Tests run headless and print PASS or FAIL per check. They simulate input in the graybox arena. Only `region` loads the Forgotten Wilds.

| Area name | File | Covers |
|---|---|---|
| `movement` | `tests/test_movement.gd` | Walk, sprint, dodge, jump, slopes, steps, ledges, walls. |
| `camera` | `tests/test_camera.gd` | Follow, pitch limits, camera collision. |
| `combat` | `tests/test_combat.gd` | Sword hits, combo order, reach, walls, dodge cancel, attack input. |
| `enemy` | `tests/test_enemy.gd` | Grunt detection, chase, telegraph, stagger, death. Spawner and restart. |
| `enemy_types` | `tests/test_enemy_types.gd` | Chaser flanking, Brute resists stagger and knockback, boss attack order and phase two. |
| `region` | `tests/test_region.gd` | Pathfinding around a wall, the shrine, and one whole run: waves, gate, boss, victory screen. |
| `hybrid` | `tests/test_hybrid.gd` | Orbiting blade and ground slam. |
| `progression` | `tests/test_progression.gd` | Every upgrade applies, tags, synergies, XP orbs, build summary, level-up screen. |
| `evolution` | `tests/test_evolution.gd` | Base form, fallback, build pieces, slot conflicts, no added collision. |
| | `tests/test_harness.gd` | Shared helpers. Every test file extends it. |
| | `tests/run_test.gd` | Starts one test file after the game has started up. |

Keep testing light:

- Run only the areas you changed. Untouched areas do not need a rerun.
- Add a test only for a rule that would be easy to break without noticing. Do not test every detail.

When the arena loads, the tests remove `EnemySpawner`, `RestartOnPlayerDeath` and `LevelUpScreen`, and switch the orbiting blades off. A test spawns its own Grunts and turns the blades on if it needs them. A test of another scene overrides `_get_scene_path()` and `_get_nodes_to_remove()`, as `test_region.gd` does.

## Code conventions

These keep the project easy to read and easy to hand over.

- **One job per script.** The first comment in each script says what that job is and where the script goes in the scene tree.
- **Keep scripts small.** Aim for under about 200 lines. When a script grows a second job, move that job into its own node and script, as `Dodge` was split from `Player`.
- **Keep functions short.** A function does one thing, and its name says what.
- **Typed GDScript.** Give variables, parameters and return values explicit types.
- **No ternary expressions.** Use `if`/`else`.
- **Tunable numbers are `@export` variables** with a comment when the name is not enough. No unexplained numbers in the logic.
- **Public first, private after.** Private functions and variables start with `_`.
- **Nodes talk through signals and small getters.** A node does not reach into another node's private state.
- **One place reads input, one place finds the player.** Gameplay input goes through `player_input.gd`. A UI screen reads its own open and close action, because it must work while the game is paused. Scripts outside the player scene use `PlayerParts`.
- **Scripts outside an enemy scene use `get_health()` and `get_ai()`** on the enemy root, not node paths. UI finds the run with `RunManager.find_in()`.
- **A new enemy brain extends `melee_enemy_ai.gd`** and replaces an override point. Do not copy the state machine.
- **Timers that belong to gameplay must stop when the game is paused.** Use `get_tree().create_timer(seconds, false)`.
- **Gameplay does not depend on visuals.** Animation and effects read gameplay state. They never drive it.
- **Files live in the folder for their feature**, such as `scripts/player/` and `scenes/player/`.
- **Light testing.** See the Tests section. Update this README in the same change as the code.
