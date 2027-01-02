# Rise: the Godot project

Godot 4.8, typed GDScript. **What the game is, where it stands and what comes next is in [`GAME.md`](GAME.md).** This page is for building it.

- [Run it](#run-it)
- [Controls](#controls)
- [Where things are](#where-things-are)
- [How it fits together](#how-it-fits-together)
- [Adding things](#adding-things)
- [Rules that are easy to break](#rules-that-are-easy-to-break)
- [Levels](#levels)
- [Tuning](#tuning)
- [Tests](#tests)
- [Conventions](#conventions)

Every script starts with a comment that says what it does, how to call it and where it attaches. That comment is the reference. This page only says which script to open.

## Run it

Open `project.godot` in Godot 4.8 and press F5. The game starts fullscreen in the main menu. "Begin Ascent" leads to the forest. Quit with "Exit" there, from the pause menu or with Cmd+Q. If it opens inside the editor's Game tab, turn off "Embed Game on Next Play" there.

| Scene | What it is for | How to open it |
|---|---|---|
| `scenes/menu/main_menu.tscn` | **Main menu:** continue or begin a run, choose the character, practice yard, codex, settings | F5, or Escape, then "Main menu" |
| `scenes/floors/forest.tscn` | A real run | "Begin Ascent", or F6 in the editor |
| `scenes/arenas/practice_yard.tscn` | **Practice yard:** one move at a time on standing targets, with keys for move, tier, form, targets, night and slow motion. Nothing here reaches a real run | "Practice Yard" in the main menu, or Escape, then "Practice yard" |
| `scenes/arenas/spike_arena.tscn` | **Training arena:** any move, class, Fusion, passive, trophy and crowd. Press T | Escape, then "Training arena" |
| `scenes/arenas/movement_yard.tscn` | **Movement yard:** only movement. R goes back to the top, L gives a level, T opens the upgrades | F6 in the editor |

From a terminal, straight to the same forest again (each run prints its seed), and as another character:

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path . -- floor=1 seed=42
/Applications/Godot.app/Contents/MacOS/Godot --path . -- floor=1 hero=the_snowbound
/Applications/Godot.app/Contents/MacOS/Godot --path . res://scenes/arenas/movement_yard.tscn
```

## Controls

| Input | Does |
|---|---|
| W A S D, mouse | Move and look |
| Space | Jump. Again in the air: hop off a head, kick off a wall, or use an extra jump |
| C or right mouse, held | Slide. It gains speed downhill and loses it on the flat |
| Shift | Movement skill, from the first class on |
| Left mouse | Class skill, the only attack by hand |
| Tab | Status window. Keys 1 to 6 spend a point |
| 1 to 9, R, B | On a card screen: pick, reroll, banish |
| Escape | Pause |
| In the main menu | Arrows, W and S or the mouse select, E or Enter chooses. On a page: A and D change the tab, Escape goes back |
| F3, G | Debug: frame rate and counts, cannot be hurt |
| `]` `[` | Debug: 100 more or fewer enemies, in the training arena |

`scripts/player/player_input.gd` is the only gameplay script that reads input.

## Where things are

| Folder | Holds |
|---|---|
| `scripts/player/` | Running, jumping, sliding, tech (landings, corners, head hops, wall kicks), camera. `slides/`: what each school does to a slide |
| `scripts/risen/` | The hero's body: which clip plays, and every small movement on top |
| `scripts/characters/` | The characters to choose from: `Hero` and `HeroRoster`, with one file each in `resources/characters/`. What another character has of its own: `kindled/` is the burning head, the cloak and the colours of the Kindled, `snowbound/` the sheet and the snowboard of the Snowbound. The rest of the body is `scripts/risen/` |
| `scripts/menu/` | The main menu. `Vista` is the view behind it, `MenuPage` the base of the character screen, the codex and the settings. `MenuLook` has its colours |
| `scripts/horde/` | The swarm: data, paths, steering, damage, statuses, drawing, spawning, voices |
| `scripts/enemies/` | Real nodes: the rivals (Knight, Archer, Mage), how they deal damage, and what enemies leave on the ground. `FloorCast`: who lives on a floor. `bosses/`: the six bosses |
| `scripts/adventurers/` | Parties of rivals: when they come, where they go, whom they fight |
| `scripts/army/` | The player's summons |
| `scripts/mannequin/` | Bodies: the placeholder dummy, `BodyKind` for enemies with a body of their own, and `BodyOverlay` to lay a look over them |
| `scripts/gore/`, `scripts/destruction/` | Ragdolls, slicing, blood. Breakable walls and chunks |
| `schools/` | **One folder for each move, with all its parts.** Start with [schools/README.md](schools/README.md). Only the Fireball is there so far. The others are still in the folders below |
| `scripts/abilities/` | The ability framework, one folder per school and per Fusion, `common/` and `merged/` |
| `scripts/attacks/` | What abilities launch: waves, bolts, zones, beams |
| `scripts/skills/` | Skills fired by hand, and movement skills |
| `scripts/classes/` | Passives and class steps that need a script |
| `scripts/blood/`, `fire/`, `frost/`, `lightning/`, `void/`, `soul/`, `ki/`, `aegis/`, `coldsteel/`, `steam/` | What all moves of one school or Fusion share |
| `scripts/progression/` | Experience, stats, grades, cards, rarity, class ladder, Fusions, movement growth |
| `scripts/trophies/` | What chests give, and one script for each trophy that does something by itself |
| `scripts/run/` | One floor's run: clock, pacing, packs, chests, exit, floor plans, what is carried on. `SavedRun`: the run on disk for "Continue Run" |
| `scripts/forest/`, `scripts/places/` | The forest and its shuffle. Shrines, graves, forge, gates, keys, the world map |
| `scripts/combat/` | Hits, statuses, health, the damage log |
| `scripts/feedback/`, `scripts/ui/` | Visual feedback only, see [How attacks are painted](#how-attacks-are-painted). HUD and menus, built in code with `UiKit` |
| `scripts/worlds/` | The worlds of floors 2 to 6, built from a seed. See [Levels](#levels) |
| `scripts/world/` | Sloping ground, the movement yard, the practice yard (`practice_yard.gd` has its keys), the training arena |
| `autoload/` | `GameEvents`, `Sfx`, `HitStop`, `GamePause`, `Codex` (classes found, saved), `Heroes` (the chosen character, saved), `Settings` (loudness, mouse, screen, saved), `Ascent` (which floor, and the build carried down), `Descent` (the fade between floors) |
| `resources/` | All data: abilities, classes, enemies and their `bodies/`, floors, forest, fusions, player, summons, trophies |
| `tools/` | Scene builders, the forest's layout, and the sound generators |
| `art_source/` | Blender sources, built by Python scripts. Godot ignores this folder |
| `designs/` | What is planned and not built yet, and the style pictures. Godot ignores this folder |
| `tests/` | Tests, benchmark, balance bot, picture tools |

## How it fits together

### The scenes

The floors, the yards, the arena and the hero's body are **made by the scripts in `tools/`**. Edits made to them in the editor are lost at the next build.

```text
Forest (tools/build_forest.gd)
├── Deal                 forest/forest_dealer.gd. First: decides what stands where, from the seed
├── WorldMap, WorldPaths what there is to find, and where rivals walk
├── Ground, River, Air, Weather, Trees, Rocks, Props, Cliffs
├── Growth, Bushes       grass and flowers around the camera, bushes at trees and rocks
├── Bridge-84, Bridge90  forest/stone_bridge.gd
├── Landmark, SealWarden, ExitSeal       the goal, in the north
├── places, gates, chests, Boulder1-10, Ruin1-5, GreatRock1-8, WeakWall1-4
├── Horde, Gore, Army, XpOrbs            the same in every level
├── Run                  run/run_director.gd, with Pacing, Parties, LurkerPacks, Elites
├── Core                 the arrival circle
└── Player, Hud, DebugHud

Player (scenes/player/player.tscn)
├── Input, Walk, Jump, Slide, CrowdPush, Health, Death
├── Tech                 player_tech.tscn: Landing, Corners, Steps, AirMoves, Footing,
│                        Bash, SchoolSlides, SlideLook, Signs, Hum
├── VisualRoot/Body      the Risen, or the chosen character: Heroes swaps it before the player starts
├── CameraPivot/Arm      the arm keeps the camera out of walls
├── Stats, Traits, Offense, Impacts, Effects, StatusTraits, DamageLog
├── <School>Rules, Blood, Barrier        one node per school with rules of its own
├── Experience, LevelUp, Classes, Fusions, Passives, Trophies, Rewards, Souls
└── Abilities, Skills    one child per move the player owns
```

### How the player moves

`PlayerController` asks Walk, Slide or a skill for the velocity, moves the body once, and then repairs what the move has spoiled:

- `GroundGrip` keeps a slide on the ground over the edges between the 1.5 m pieces it is made of. It lets go where the ground really falls away.
- `PlayerSteps` steps onto things up to 0.5 m high, the same as the swarm. The body moves at once, and the model follows softly.
- `PlayerCorners` slips past trunks and corners. Only a square hit stops the player.
- `CarryBack` brings the player back from water or a pit in an arc. Never set their position for that: a jump of the view feels like a bug.

Whatever moves or tilts the player or his model belongs in `_physics_process`. The engine smooths between two ticks, and a change from `_process` makes it shake. The camera is the exception: it follows in `_process`, the same at every frame rate.

### The swarm

A swarm enemy is not a node. It is a row of numbers in `HordeAgents`. One loop moves all of them, and one draw call per kind of body shows them.

- `NavGrid` lays 1.5 m cells over the floor, with heights and walls. `FlowField` points every cell at the player. `HordeGrid` finds neighbours.
- `HordeSteering` and `HordeSeparation` move the enemies. `HordeRenderer` draws them, and a shader moves their limbs.
- `HordeDamage` applies hits. `DeathDirector` turns a death into a ragdoll (25 at most), cheap pieces or blood.
- `HordeTricks` runs what a type does besides walking and striking: leap, blink, throw, shoot, raise the dead. `HordeShots` does the ones that reach far. `HordeShields` stops hits on the front.
- Bosses and rivals are the exception. They are scene nodes that extend `BigEnemy`.
- `RunDirector` puts the floor's boss in the place of the node "SealWarden" when a run starts.

### A hit

1. An ability's cooldown runs out and it finds a target with `Targeting`.
2. It builds a `HitInfo` with `make_hit()`, which adds every bonus the player has. `make_lasting_hit()` is for damage over time.
3. It passes the hit to `Hits`, which reaches the swarm and bosses alike. No physics areas are used.
4. The hit carries its `source`, so `DamageLog` knows what each move dealt, and a status if the ability has one.

### How attacks are painted

A shader works out one number for each point, its *heat*, and `paint()` in `shaders/paint.gdshaderinc` turns it into flat bands: ink, deep, middle, core. Fading takes heat away. `SchoolPaint` holds the four paints of each school.

| To show | Call |
|---|---|
| The mark of a hit | Nothing. `HordeDamage` and `BigEnemy` call `ImpactFx` for every hit |
| That mark without a hit | `ImpactFx.pop(self, place, school, size)` |
| A straight cut, or a sweep | `SlashFlash.along(...)`, `BladeArc.spawn(...)`. Both take a school |
| A wave over the ground | `SchoolPaint.ring(school)` and `SchoolPaint.start_ring(...)` |
| Cracks or a scar in the ground | `GroundMarks.crack(...)`, `GroundMarks.scar(...)` |
| What a shot leaves behind it | `ShotTrail.make(...)`, or `make_batch()` for many shots |
| Wind with snow in it, along the ground | `SnowWind`, and `SnowCloud` for its body |
| Something that glows | `ForceLook.glow(power, school)`, not a glowing `StandardMaterial3D` |
| A soul, cracks or an outline on an enemy | `BodyOverlay`. It has the shape of that enemy's body |

### A build

| Part | Script | Data |
|---|---|---|
| Stats and formulas | `PlayerStats`, `StatFormulas` | exports on `Player/Stats` |
| Grades | `AbilityGrades` | `grades` in the ability's file |
| Ranks and tiers | `AbilityTier`, `UpgradeRoll`, `CardDealer` | `resources/abilities/` |
| Class ladder | `EvolutionRules`, `PlayerClasses`, `EvolutionFlow`, `ClassPowers` | `resources/classes/` |
| Passives | `PlayerPassives` | `resources/classes/simple_passives.tres` |
| Fusions and mixed forms | `Fusions` | `resources/fusions/` |
| Trophies | `PlayerTrophies`, `TrophyDealer` | `resources/trophies/trophies.tres` |
| Movement | `MovementGrowth`, `MovementFeel` | `resources/player/movement_feel.tres` |
| Which schools appear in a run | `LevelUp` | `open_schools` |

### The schools

The first script of each row explains the school's rules in its opening comment.

| School | Leaves on enemies | Start reading at |
|---|---|---|
| Blade | Openings on tough enemies | `classes/blade/blade_rules.gd` |
| Gravity | Thrown bodies | `horde/force_throws.gd`, `horde/throw_rules.gd` |
| Fire | Burning. It jumps on when the enemy dies | `fire/burn_rules.gd` |
| Water, as ice | Chilled, Frozen, and Brittle on tough enemies | `frost/ice_rules.gd` |
| Blood | Wounds. The tenth bursts them all | `blood/wounds.gd` |
| Necromancy | Nothing. It raises summons for Souls | `army/army_sim.gd` |
| Lightning | Shocked. The next hit arcs on | `lightning/shock_rules.gd` |
| Void | Corrupted, and moved elsewhere | `void/rift_rules.gd`, `void/portals.gd` |
| Soul | Marked, then Fading and open to execution | `soul/mark_rules.gd` |
| Ki | Ruptured. It bursts on death | `ki/rupture_rules.gd` |
| Aegis | Nothing. It gives the player a barrier | `aegis/aegis_barrier.gd` |

A Fusion's rule is in `scripts/abilities/<fusion>/<fusion>_rule.gd`, for most of them.

## Adding things

**An ability.** New moves get a folder of their own in `schools/`. [schools/README.md](schools/README.md) says how. Try it first as data on a script in `scripts/abilities/common/`. Otherwise extend `Ability` and override `_activate()`. Make a `.tres` with `base_values` (starting numbers), `upgrades` (what cards raise), `milestones` (tier steps and forms) and `grades`. Add it to `resources/abilities/ability_pool.tres`. Cards and menus find it there.

**A Fusion.** It passes four questions: Can you describe it in one sentence? Does it change how the player moves or what they wait for? Could neither school do it alone? Does it have a limit?

**A passive or a trophy.** Most are one bonus in a data file. A trophy that does something by itself extends `TrophyPower`. A rule change is a name in `PlayerTraits`, and the script that owns the rule asks `traits.has(&"name")`.

**An enemy type.** Make its `EnemyType` file and add it **to the end** of `resources/enemies/enemy_roster.tres`. Every level reads that file. A floor uses it once its cast names it, in `resources/enemies/casts/`. `trick`, `shield_health` and `remains` in the file give it something of its own to do.

**An enemy's body.**
1. Add a function to `art_source/enemies/floor_1.py` to `floor_6.py`. `biped_kit.py`, `beast_kit.py` and `gear.py` have the tools. Model it 1.82 m tall. `body_scale` sets its real size.
2. Run Blender without a window. `--factory-startup` keeps it away from an open Blender:
   `/Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python build_enemies.py -- moss_troll`
3. Make a `BodyKind` in `resources/enemies/bodies/` and name it in the enemy's `body`. It holds the walk, the blow, how easily it comes apart (`toughness`) and how far it flies (`flight`).
4. Take pictures with `tests/run_looks.sh`, and measure with the benchmark.

**A boss.**
1. Copy `art_source/enemies/boss_1_aldren.py`, and build it with `build_bosses.py -- name`. `boss_kit.py` has the joints.
2. Make its `BossLook` in `resources/enemies/bosses/`. It holds the poses, in degrees for each joint.
3. Extend `BossBrain` in `scripts/enemies/bosses/`. A move is a function that waits in between. The opening comment of `boss_brain.gd` shows one, and the rules that every move keeps.
4. Copy a boss's scene, and name it as `guardian` in the floor's cast.
5. Run the tests `bosses` (floors 1 to 3), `bosses_deep` (4 to 6) and `boss_rules`. The first two play every move of every boss once. Then look at them with `sheet=moves`: a test does not see a mark that is drawn upside down.

**The Risen.** Each file in `art_source/the_risen_crewneck/` makes one part of him or one group of clips. Change the numbers, then run `build_all.py` the same way as above. **Inside an open Blender it empties the scene first.** After adding or renaming a clip, also run `godot --headless -s tools/build_risen.gd`. A clip whose name ends in `-loop` loops.

**The Kindled.** The character with the burning head moves with the clips and the skeleton of the Risen, and has a model of its own in `art_source/the_kindled/`.
1. Build it in a background Blender, which takes a few seconds: `/Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python art_source/the_kindled/build_all.py`. Add `-- model` if no drawing has changed, or `-- drawings` for the emblem and the torn borders only.
2. Run `godot --headless -s tools/build_risen.gd` after a change to the clips or the nodes. It writes the scenes of both characters.
3. Take pictures with `TEST=looks_kindled tests/run_gallery.sh out=/some/dir sheet=turn`. The opening comment of `tests/test_looks_kindled.gd` lists the options.

The fire, the eyes, the emblem and the light have the colour of the Fire school, from `schools/fire/shared/flame.gdshaderinc`. Change it there and the Kindled follows. A Fusion that burns in another colour changes them during a run: see `FlameTone`.

**The Snowbound.** The ghost with the snowboard works the same way, in `art_source/the_snowbound/`, with the same arguments for `build_all.py` and the same `tools/build_risen.gd`. `sheet.py` has the shape of the sheet and `sheet_paint.py` its torn border. `board_paint.py` draws the board. Pictures: `TEST=looks_kindled tests/run_gallery.sh out=/some/dir body=the_snowbound sheet=turn`.

**A character to choose.** Give it a body with the skeleton of the Risen, as above. Copy a file in `resources/characters/`, and add it to `hero_roster.tres`. The character screen, the HUD portrait, the gift and the saved choice follow from that file. `TEST=looks_hero tests/run_gallery.sh out=/some/dir hero=<id>` shows it standing, running, sliding and jumping in the game.

**The view behind the main menu.** `art_source/menu_vista/` builds the castle, the ruins, the islands and the tree with one command, in about a second: see the opening comment of its `build_all.py`. Colours, mist, leaves and the beam are in `scripts/menu/` and `shaders/menu/`. Pictures: `TEST=looks_menu tests/run_gallery.sh out=/some/dir pages=main,character`.

**A sound.** Add it to `tools/make_sounds.py`, or to `tools/make_enemy_sounds.py` for enemies and bosses. `movement_sounds()` stays last, because it sets its own seed. A real `.wav` with the same name in `assets/audio/` replaces a made one.

**A floor.** Add its scene to `FLOORS` and its `FloorPlan` to `_PLANS` in `autoload/ascent.gd`. Enemies are painted for dark floors. A floor in daylight sets the global shader parameter `body_day` to 1, as `ForestWeather` does, and back to 0 when it is left.

## Rules that are easy to break

Nothing warns you about most of these.

**Hits**
- A side effect (`HitInfo.is_secondary`) never causes another side effect.
- One attack is one `HitInfo` for all its targets. World Cut and Open Vein count by it.
- A new Blade cut calls `report_cut()` and one of `SearingEdgeRule.leave()`, `leave_walls()` or `leave_arc()`.
- Whoever listens to hits must not hit anybody at once. Note it, and act in the next tick. Take the listener out when the rule ends.
- An enemy's index changes. To remember one, keep its number from `HordeAgents.serials`.
- Take souls only through `MarkRules`, so that the limits hold.

**Enemies**
- Attacks of bosses go through `EnemyAttacks`. The barrier, dodging and several Fusions depend on it.
- A new enemy attack asks `RiftCell.blocks()`.
- Keep type ids and file names. Tests use them: the Goblin is still `crawler.tres`.

**The player**
- New kinds of `PlayerStats.Bonus` go at the end. Saved files store their numbers.
- Whatever a run earns must be in `player_snapshot.gd`, or it is lost on the next floor.
- `Jump.jumped` also fires in the air. Ask `is_on_floor()` if it matters.
- During `WorldStop` every child of `Player` stops, unless it is in `_PLAYER_KEEPS`. "Tech" and "Slide" are missing there. No run can reach it today.

**Looks**
- Never add a flash of light of your own. `LightningFx.flash()` has the shared limit, so that the screen never strobes.
- `UiKit.DANGER` means "this can kill you" and nothing else.
- Do not fade a spell with alpha. It turns into the colour of the grass, and red turns orange. Take heat away in the shader.
- Instance colours of a `MultiMesh`, and the `COLOR` of a particle, reach the shader in linear light, not as you typed them.
- Keep fire low or away from the player. It must not stand between them and the camera.
- A shot never keeps its height over the ground, or it rides up hills. `BoltShot` flies in a straight line (`aim_at()`) and bursts on what it touches.
- What a projectile sheds belongs to the world, not to the projectile. A trail that is its child turns with it like a stick. See `FireShed`.

## Levels

The swarm reads a level through the nav grid, not through physics.

- Floors and walls are on physics layer 1, "world".
- Wall faces sit on multiples of 1.5 m. A wall is more than 3 m tall. Up to 2.5 m is a ledge that enemies climb.
- Nothing hangs over a doorway. The grid reads heights from above, so a beam looks like a wall.
- **Slopes:** the ground's collision and `NavGrid.ground` come from the same `GroundHeights`. In the forest no more than 0.6 m up for each meter.
- Things that lie flat need `GroundTilt.lay(self)`. Things that fly level need `nav.glide(place, above)`.
- When something breaks and opens a path, tell the grid: `nav.queue_resample()`.
- On a large map set `flow_reach` and `straggler_range` on the Horde.

**The worlds below the forest** (floors 2 to 6). A world is built from a seed while the floor loads. Its scene is one node with a script. The design is in [`designs/worlds.md`](designs/worlds.md).

| Script in `scripts/worlds/` | What it is |
|---|---|
| `world_floor.gd` | Base of every world: planning, placing, free ground, helpers. **Start here** |
| `world_piece.gd` | Base of everything that can stand in a world. A piece does not know the plan, so a generator can deal it later |
| `world_shape.gd` | The ground while it is planned: hills, ramps, pits, the map of the paths |
| `world_mason.gd`, `break_piece.gd` | Walls, houses, towers and arches that break, and fall when what they rest on breaks |
| `smash_field.gd` | Hundreds of small things that break at a touch, in one draw call |
| `world_hazard.gd` | What fills the pits: water, lava or nothing |
| `world_mood.gd`, `world_weather.gd`, `world_look.gd` | Colours, sky, haze and materials |
| `world_run.gd` | Clock, rivals and packs |
| `<world>/` | One folder for each world: its plan, its pieces, its own mechanics |

- All luck comes from `dice`. The same seed gives the same world. Never call `randf()` while building.
- Nodes that hang over ground where enemies walk (ceilings, roofs, bridges of light) must not be on physics layer 1, or NavGrid takes them for walls. It reads heights from 60 m above the ground.
- Pits go down to -4.5 m. NavGrid takes all below -1 m as deep water.
- To see one: `godot --path . -- floor=3 seed=42`, or the numbers in the pause menu.
- To check one: `tests/check_worlds.sh 3`, all of them: `tests/check_worlds.sh`. The way through all six: `tests/run_all.sh descent`. On a busy machine a check can run out of time.
- Pictures: `tests/run_floor_views.sh floor=3 out=/some/dir seed=42`. The file lists its options.
- Two worlds must not use the same `class_name`. Put the world's name in front of a common word: `AstralVaultPiece`.
- Floor 6: `shift=low_gravity`, `slow_time` or `star_fall` shows one of its rules alone.

**The forest.** Hills, paths and trees are built ahead. Everything else is dealt out at the start of a run, so a new forest costs no loading time.

| To change | Look at |
|---|---|
| Hills and swells | `tools/forest_hills.gd`. A slide gains speed on more than about 9 degrees and loses it on less, so open land never lies flat. The builder names every place that stands too high or too low beside its neighbours |
| Ramps on the slopes | `tools/forest_ramps.gd` |
| Where things can stand | `tools/forest_layout.gd` |
| Slide lines and their gaps | `tools/forest_lines.gd`. `GAPS` holds the jump distances: 5, 9 and 12 m |
| What breaks | `tools/forest_breakables.gd` |
| Who arrives when | `tools/forest_run.gd` |
| Bushes and ferns | `tools/forest_undergrowth.gd` |
| Colours, sun and haze | the three files in `resources/forest/moods/`. `scripts/forest/forest_mood.gd` holds the defaults |
| Which flowers grow, and how many | `PLANTS` in `scripts/forest/forest_growth.gd` |
| The dealing | `scripts/forest/forest_dealer.gd` |

Then rebuild with `godot --headless -s tools/build_forest.gd`, and run `tests/run_all.sh forest forest_deal slide_lines`. After landing from one gap, 18 m/s is about 16.4, so never put two 12 m gaps in a row on flat ground.

## Tuning

**Movement feel** is one file, `resources/player/movement_feel.tres`. Change these first:

| Number | Now | What it does |
|---|---|---|
| `friction` | 2.4 | How soon a slide on flat ground ends |
| `landing_loss` | 0.15 | How much of the speed above running each landing takes |
| `clean_landing_push` | 2.0 | What a well-timed landing gives, in m/s |
| `coyote_time`, `buffer_time` | 0.13, 0.15 | How late or early a jump may be pressed, in seconds |
| `foot_turn_rate`, `foot_brake` | 9, 40 | How sharply the player turns and stops on foot after a slide |
| `step_height` | 0.5 | What is stepped onto without a stop, in meters. Keep it equal to the swarm's |

**The rest**

| To change | Look at |
|---|---|
| A move's numbers, forms and grades | `resources/abilities/*.tres` |
| What passives and trophies give | `simple_passives.tres`, `trophies.tres` |
| What a stat point is worth | exports on `Player/Stats` |
| How fast levels come | exports on `Player/Experience` |
| Rerolls, banishes, points, schools in a run | exports on `Player/LevelUp` |
| Class levels, ceilings, strong builds | `scripts/progression/evolution_rules.gd` |
| Swarm size, growth, boss strength, card rarity | `resources/floors/floor_N.tres` |
| Who is in the swarm and when, packs, elites, the boss | `resources/enemies/casts/floor_N.tres` |
| Clock and collapse | exports on `Run` and `Run/Pacing` |
| Enemies and summons | `resources/enemies/*.tres`, `resources/summons/*.tres` |
| Bosses' attacks | exports on each boss's `AI` node |
| Statuses | constants in the school's first script, see [The schools](#the-schools) |

## Tests

```sh
tests/run_all.sh movement horde        # only the areas you changed
JOBS=8 tests/run_all.sh                # all of them, eight at a time
tests/run_bench.sh 400 window "" forest   # frame rate, in a window
tests/run_move_probe.sh 1 3            # counts what is not smooth on floors 1 and 3: stops, lost ground, camera jumps
tests/run_bot.sh hellfire              # a bot plays one floor and reports
tests/run_bot.sh blade 10 "" kite 6    # the same over all six floors
tests/run_shots.sh out=/some/dir abilities=cleave:2 crowd=150   # pictures of a build
tests/run_looks.sh out=/some/dir enemies=crawler sheet=poses    # pictures of a body
tests/run_views.sh out=/some/dir seed=42 mood=golden_morning    # the forest from nine fixed places
tests/run_looks.sh out=/some/dir sheet=bosses boss=all          # the bosses in their poses
tests/run_looks.sh out=/some/dir sheet=fights floor=5 move=_breath at=1,2   # a boss in the middle of a move
tests/run_looks.sh out=/some/dir sheet=moves floor=5 half=2     # every move of a boss on one sheet
tests/run_looks.sh out=/some/dir sheet=moves crowd=60 floors=1,2,3   # the swarm of these floors
tests/run_gallery.sh out=/some/dir moves=cleave:3 skills=mage:3  # eight moments of each attack
```

A test's name is its file: `movement` is `tests/test_movement.gd`, and its opening comment says what it covers. Every school and every Fusion has one of its own. `grave_tide` fails at the moment.

| Area | Tests |
|---|---|
| Movement | `movement` `air_moves` `growth` `slide` `school_slides` `school_blows` |
| Forest | `forest` `forest_deal` `forest_breaks` `slide_lines` |
| Swarm and bodies | `horde` `bodies` `gore` `enemies` `bosses` `bosses_deep` `boss_rules` `army` |
| Build | `progression` `class_ladder` `class_skills` `abilities` `schools` |
| Run and screens | `run` `ui` `menu` `menu_run` `risen` `kindled` |

- Keep tests few. Test rules that can break without anyone noticing.
- The bot dodges worse than a person. Compare builds with it, over several runs each. Do not read it as difficulty.
- Measure before and after any change in `scripts/horde/`.

## Conventions

- One job per script, about 200 lines at most. A person should be able to pick it up and go on.
- Typed GDScript, short named functions, no ternaries, exported tunables.
- Data lives in `resources/`, not in code.
- Scripts in `scripts/horde/` are hot loops. They avoid calls per enemy on purpose.
- Work that runs beside other work gets its own git worktree and branch.
- Change this page and `GAME.md` in the same commit as what they describe.
