# Rise: the game today

**Date:** 28 December 2026. This is the one page to read before any discussion about Rise. It replaces every older spec.

- How the project is built and how to change it: [`README.md`](README.md)
- Designs that are not built yet: [`designs/`](designs/)

Keep this page true. When something is decided or built, change it here in the same commit.

## The game

Rise is a third-person horde survivor in the spirit of Megabonk. You are the Risen, a skeleton in a black crewneck, sent to the top of a dungeon. You go down floor by floor and take its core.

Your attacks fire by themselves. Your hands do the moving, plus one class skill on the left mouse button. You start weak, pick upgrades in small steps, and are godlike only near the end. What sets Rise apart is what a hit leaves behind: blood, severed limbs, thrown bodies and a broken world.

## The principles

The rules are the designer's. The checks were added by the developer agent. Hold every idea against them, and name the rule an idea breaks. **When two rules pull against each other, rule 8 wins.**

| # | Rule | Check |
|---|---|---|
| 1 | **A clear goal, made very obvious** | Can a new player say what they are trying to do within the first minute? |
| 2 | **A reward for reaching it that is worth it.** Decide what the player feels on arrival | What is the feeling, in one word, and what on screen gives it? |
| 3 | **Every level stays fresh.** Procedural generation helps | What is different on the tenth run? |
| 4 | **Every area has a purpose** | Why would a player go here? No answer: cut it or give it one |
| 5 | **Be a secret guide.** The level leads quietly to what matters | With map and markers hidden, does the player still drift the right way? |
| 6 | **Micro animations and attention to detail** | What small reaction does the player see, hear or feel? |
| 7 | **Movement and momentum on purpose.** Extremely important here | Does this keep the player moving or stop them? Did we choose that? |
| 8 | **Game feel is everything** | Is it fun with no reward attached? |

### What the designer has also decided

- **Power:** start weak and grow in many small steps. Enemies grow too, so there is always a challenge.
- **Builds:** schools and classes are the core. A good build must always be reachable, and must have moments that amaze.
- **Other games:** take attacks from Diablo and Path of Exile, never their systems. No meters, skill roles or gems. Learn from Megabonk and Risk of Rain 2 how things connect, and never copy them.
- **Movement:** growth comes from choices and lasts the run. Tech comes from skill and fades back to normal speed. A fast player can still be caught and killed.
- **Payoff:** destruction, blood, dismemberment, ragdolls and physics are what make it satisfying.
- **Enemies** can be goblins, orcs, skeletons or our own. They fit their floor only a little.
- **Rivals** are fights with loot. There is no race against them.
- **Story** stays light. A dungeon or a god gives you a chance, and you go down to take the core. The rest is parked.
- **The Risen's look is fixed:** crewneck, cargo trousers, white high-tops, silver chain, bare skull, dark empty eyes. No hood, no eye fire.

## Where the game is today

You can play a whole run: six floors, one build carried through, a win at the core.

| Part | State |
|---|---|
| **Floor 1, the forest** | Built. 240 m wide, 13 minutes. A warm, sunny wood of hills and valleys, up to 29 m high: you arrive on a 23 m hill, and one long hillside runs down to the river. 12 slide lines, and ramps on the open slopes. Places, ruins, boulders and the time of day change each run |
| **Floors 2 to 6** | A first pass of each, built from a seed: see [The six floors](#the-six-floors). 240 m wide, 9 minutes each. Bots have played them, nobody else has |
| **Movement** | Built: running, sliding, clean landings, head hops, kicks off walls, extra jumps, and a different slide for five schools. Smoothed on 28 December: slides hold the ground, ledges up to 0.5 m are stepped onto, and the camera jumps far less |
| **The Risen** | Built and animated |
| **The Kindled** | A second character, built on 2027-01-01 from the designer's picture: a black figure in a torn cloak whose head burns. Fire, eyes and emblem have the colour of the Fire school, and turn with Hellfire, Soulflame and Divine Flame. Moves like the Risen. +20% Fire damage, +10% damage over time and a Fire move in the first choice are a proposal. So is the name |
| **The Snowbound** | A third character, built on 2027-01-01 from the designer's picture: a ghost in a torn sheet that fades from white to ice blue, with winter boots and a snowboard. The board hangs on his back and flips under his feet in every slide. +20% Water damage and +10% area are from the picture, a Water move in the first choice and the name are a proposal |
| **Main menu** | Built on 2027-01-01 from the designer's picture, with nobody in the view: a ruined castle over a misty valley, with a beam of violet light. Continue Run, Begin Ascent, Character, Practice Yard, Codex, Settings, Exit |
| **Character screen** | Built on 2027-01-01. Choose one of three characters, and read its gift, moves, Fusions and numbers. The "Current Rank 2 / 5" of the picture is left out: nothing in the game has ranks for characters yet |
| **Enemies** | 36 types in six roles, for six floors, each with its own body. The training arena has a button for each floor's crowd: press T |
| **Bosses** | Six, one for each floor, each with five or six moves and a second half. The rivals are still placeholder dummies |
| **Schools** | 11 built, with a Fusion for all 55 pairs. **Only Fire, Water (once called Frost), Blood, Blade and Gravity (once called Force) appear in a run** |
| **Classes** | 85, over six rarities. The first comes at level 10 |
| **Looks of the attacks** | One painted style for all 11 schools, the 5 merged moves, the 55 Fusions and the class skills. Every hit leaves a mark in the shape of its school. **The Fireball is the first move of a new round:** a comet of cracked, glowing plates that is shot at the nearest enemy, as fast and straight as a bullet, and bursts on whatever it touches. The rest of Fire follows, one move at a time |
| **Finds** | 12 simple passives, 20 trophies, shrines, graves, a forge, an altar, the Heart Tree |
| **HUD and menus** | Built in the new art style |
| **Sound** | Every sound is made by a script. No music |
| **Saving** | The list of classes you have found, the chosen character, the settings, and one run. A run is saved on the way down to each floor, and goes on at the start of that floor. Death, a win or a new run ends it |

**What nobody has judged yet:** floors 2 to 6, the forest, the new movement, the look of the attacks, the sounds, the new enemies and the six bosses have been tested by bots, not played by the designer.

### The six floors

The names, the identities and the way the floors connect are the designer's, and they are fixed. One dungeon: each floor ends in the place where the next one starts. Each adds something to play instead of only more health and damage. The full design is in [`designs/worlds.md`](designs/worlds.md).

| # | Floor | What it adds to play | The way down |
|---|---|---|---|
| 1 | **The Verdant Wilds** | Moving and fighting in the open | The gate of an old city |
| 2 | **The Forgotten Kingdom** | Break into buildings. Gold light in a crack means a hidden room. Street traps hit the swarm as hard as you | A stair under the palace |
| 3 | **The Hollow Depths** | High ground the swarm must walk round to. Crystals that explode in chains or throw you up, hanging stones, a mine cart | Two bronze doors |
| 4 | **The Eternal Crypt** | The dead get up again near a soul lantern until you break it. Cursed treasure wakes the graves | A cracked vault door |
| 5 | **The Ember Realm** | Lava tides, geysers and thin crust, all of them weapons too | A gateway full of stars |
| 6 | **The Astral Sanctum** | The rules change for a while: low gravity, slow time, falling stars | The core |

The big shape of a floor stays the same. Which buildings and places stand where, the light and the loose things change with the seed. A real generator comes later and can reuse every piece.

### A run, step by step

1. You choose a character in the main menu and begin. You arrive on a hill and pick one of three abilities. That starts the clock.
2. Enemies come: about ten at first, up to 300 late on the first floor. Kills give experience. Each level offers three cards.
3. At levels 10, 25, 50, 100 and 200 your class evolves. It brings a hand-fired skill, a movement skill, a passive, and stronger or merged abilities.
4. On the way you find places that give something once, chests with trophies, and rivals who fight you, the swarm and each other.
5. The floor's boss guards the way down. Kill it and step on the seal. Leaving early means a weaker build on the next floor.
6. At 0:00 the floor collapses, and the swarm loses every limit.
7. The next floor starts on the other side of the gate you left through. The end of floor 6 is the core. Reaching it wins.

### How a build works

- **Six stats:** Might, Dexterity, Intelligence, Agility, Vitality, Luck. Each move uses the first three by grade: A 150%, B 100%, C 50%.
- **One rule of numbers:** bonuses of the same kind add up, different kinds multiply.
- **Moves** rise by rank inside a tier, and by tier from Common to Mythic. At Rare a move takes one of two or three forms.
- **Three schools at most** in one run. Two schools make a Fusion, which changes how you play and is never only more damage.
- **Trophies** stack without limit.

### Numbers worth knowing

| What | Now |
|---|---|
| Running speed | 7.5 m/s, 12 at most with upgrades |
| Jump length | 5.3 m running, 8.9 m from a slide, 12.3 m at 18 m/s |
| Movement upgrades | Up to 3 extra jumps and double jump height |
| Level after each floor, with bots | About 50, 85, 143, 247, 434 and 740 after floors 1 to 6, two builds, before the forest got its hills. Far too high from floor 4 on, not tuned yet |
| Frame rate, 400 enemies | Floors 1 to 6: about 106, 119, 163, 89, 137 and 110 on the M3 Max, measured while other programs were busy |
| Automatic tests | 93 of 94 areas pass |

## The art style

Like Hades II, and like these three pictures. Take the ideas, never a character, a place or a composition.

| Picture | What to take from it |
|---|---|
| [Ruin with pools of light](designs/style/style_01_ruin_light_pools.png) | Flat painted shapes, patches of light with hard edges |
| [Night forests](designs/style/style_02_night_forests.png) | Nearly black trees in front of bright, coloured mist |
| [Cave with two lights](designs/style/style_03_cave_two_lights.png) | Huge simple shapes. Cold light far away, warm light where you should go |

**The first floor is warm and inviting.** The designer chose four more pictures for it. The dark look above is for the floors below.

| Picture | What to take from it |
|---|---|
| [Wood with a bridge](designs/style/style_04_warm_wood_bridge.jpg) | Late sun, stone bridge, wooden lanterns, tan rocks with moss on top |
| [Lime glade](designs/style/style_05_lime_glade.jpg) | Bright greens, cyan sky, white clouds, trees made of leaves you can see |
| [Golden ruin](designs/style/style_06_golden_ruin.jpg) | Pale masonry with ivy, fields of flowers, orange mushrooms |
| [Stepping stones](designs/style/style_07_stepping_stones.jpg) | Pale paths with flat stones, soft mint haze far away |

These seven rules are the developer agent's reading of the pictures. The designer can change any of them.

1. **Big flat shapes.** No speckle, no realistic dirt.
2. **Dark in front, bright behind.** Every outline is easy to read.
3. **Two lights in every view.** Cold light is the world. Warm light is where to go.
4. **Light has edges.** It falls in patches with a clear border.
5. **Small living lights.** Butterflies, fireflies, pale flowers. Few and tiny.
6. **The player and danger are read first.** One colour means danger and nothing else.
7. **Shadows are ink.** One dark, sharp shape. No thick outline around every enemy.

In the forest, rules 2 and 3 change. By day the player and the enemies are the dark shapes, and the world behind them is bright. Gold still shows where to go. When the floor collapses, the day turns to ember and dusk.

**Attacks are painted by the same rules.** Each school has four flat paints: a dark ink edge, a deep tone, its own colour and a bright core. An effect is made of these in hard bands, and it goes by coming apart, never by turning see-through. A see-through glow disappears on sunny grass. The shape says which school it is before the colour does:

| School | A hit leaves | School | A hit leaves |
|---|---|---|---|
| Blade | A crossed glint of steel | Void | Petals that fold inward |
| Gravity | A bow of blue air and a star | Soul | Curled wisps |
| Necromancy | The marks of claws | Ki | An open brush circle |
| Fire | A burst of flame | Blood | A splash with drops |
| Water | Round drops. As ice, a star | Aegis | A broken hexagon |
| Lightning | A jagged fork | | |

Limits: 60 frames a second with 400 enemies. Spell effects are the brightest thing after the player. Blood stays readable on the ground.

Colours live in the code: the interface in `scripts/ui/ui_kit.gd`, the schools on cards and menus in `scripts/progression/schools.gd`, and their paints in `scripts/feedback/school_paint.gd`.

| World | Cold light | Warm light | Darks |
|---|---|---|---|
| 1. Forest (day) | Cyan sky, mint haze | Sun, gold seal, lanterns | Deep leaf green, warm brown |
| 2. Kingdom (late day) | Blue sky, teal haze and roofs | Low golden sun on pale sandstone | Olive green, brown |
| 3. Depths | Turquoise or indigo distance | Amber lamps, burning orange opening | Blue-black rock |
| 4. Crypt | Moon-grey, green mist | Candle yellow, fire behind the door | Brown-black |
| 5. Ember | Violet-grey ground. The violet gateway is the only cold light | Lava orange | Black basalt, dark red sky |
| 6. Sanctum | Violet and indigo night, cyan magic | White-gold stone, the core | Deep violet |

The colours of floors 2 to 6 are the developer agent's first pass.

## Next discussions

**First, play it.** Five questions only the designer can answer:
- Is the movement yard fun for five minutes?
- Is the run from the first hill to the river fun?
- Is rolling a boulder into a crowd worth it?
- Do the sounds fit, and can you read a full crowd?
- Is each boss a fight you want to try again?

And one for each new floor. Open it with the numbers in the pause menu, which also give you a build that fits:
- Does its new idea make you play differently, or do you ignore it?
- Do you want to go where the light and the paths lead?

Then, in the order I suggest:

### 1. What is a floor for? (rules 1 and 2)
Killing the boss opens the way down and gives nothing else. Its fall is a moment now: time slows, it comes apart, the swarm around it is thrown down, and its light flies to the way out. The rules ask for one clear goal and a reward with a feeling. **To decide:** what the player feels when the boss falls, and what they gain.

### 2. Stats
- **Dexterity** helps every build, because it speeds up all attacks and the class skill.
- **Evasion** does almost nothing in a crowd. A hit gives 0.3 s of safety and a dodge gives none, so the next enemy hits at once.
- **Vitality** is close to a tax: late enemies hit for more than the 100 health you start with.
- **Too many +1 choices:** about 215 single points against about 129 cards by level 160.

**Proposed, not agreed:** points come in bundles every five levels. A dodge gives the same safety as a hit. Skill recovery moves from Dexterity to Agility. Everyone gains health by level. The status window shows real totals.

### 3. How dangerous is the air?
Enemies strike only 1.4 m high. With every movement upgrade, a player who keeps jumping took 72 damage a minute at minute 11, against 339 for one who ran in circles. **Proposed:** 3 m, with a leap you can see coming. The cost: jumping over a crowd gets harder for beginners.

### 4. The next enemies
All six floors have their swarm and their boss, in a first version: [`designs/enemies.md`](designs/enemies.md). **To decide, after playing:** which ones to change, and what the rivals look like. They are the last ones without a body.

### 5. How long is a run?
There are six floors now. Floor 1 has 13 minutes and the others 9 each, so a run that uses every clock takes 58 minutes. The Mythic class needs level 200.

**The designer wanted earlier, not built:** an endless swarm after the win, a rarity above Mythic that is very hard to reach, and three save slots. Every save starts with Fire only, and quests unlock the other schools.

**To decide:** is close to an hour right for one run? Does the older list still hold?

### 6. Which schools come next?
Void, Soul, Ki and Aegis work in the training arena, but do not follow the build system yet. Lightning has six new moves since 2027-01-01 and Necromancy eight, in green and black, four of them with a summon that has a name. The designer has not judged them yet: [`schools/lightning/README.md`](schools/lightning/README.md), [`schools/necromancy/README.md`](schools/necromancy/README.md). Nature and Earth are drafts that the designer has not reviewed: [`designs/school_nature.md`](designs/school_nature.md), [`designs/school_earth.md`](designs/school_earth.md). The eight attacks of a new Void are decided, but not built: [`designs/school_void.md`](designs/school_void.md). **To decide:** open more schools, or make the five better first?

### Smaller questions
- **Ranks for characters:** the picture of the character screen has "Current Rank 2 / 5". Should a character grow over many runs, and by what?
- **Danger colour:** hot magenta `#FF2E86` is in use, but not confirmed.
- **Being hit:** the magenta border at the screen edge was too much and is off. Nothing replaced it.
- **The great chest** at the end of the hardest slide line holds only what every chest holds.
- **An extra jump** leaves a puff of orange fire, which came from the eyes he no longer has.
- **Resting class rules:** 92 steps of classes hold a special rule that runs leave out for now. Bring them back, or drop them?

## Known problems

| Problem | Where |
|---|---|
| A 1 m bump right in front of the start circle slows a slide from 16 to 10 m/s | `tools/forest_hills.gd` |
| The camera still jumps closer now and then on floor 6, about 29 times a minute in fast slides. It was 112 | `scripts/player/camera_arm.gd` |
| Slides still lose the ground for a moment 3 to 19 times a minute, most of all on floors 1 and 3. It was 18 to 88 | `scripts/player/ground_grip.gd`, measured with `tests/run_move_probe.sh` |
| The test `grave_tide` fails, cause unknown. It belongs to Necromancy and Gravity, which no run can reach today | `tests/test_grave_tide.gd` |
| The test `rebound` fails one check, "an image plays the ball on to the player", cause unknown. It belongs to Ki, which no run can reach today | `tests/test_rebound.gd` |
| Three effects still tear a dummy-shaped soul out of a Goblin: Last Light, Spirit Dance and Stolen Shadow | `last_light.gd`, `spirit_dance.gd`, `stolen_shadow.gd`. Hand `SoulFx.tear()` the body, as `mark_rules.gd` does |
| Jumps in the air puff dust from the ground | `scripts/risen/risen_dust.gd` |
| Head hop, wall kick and extra jump play the normal jump animation | Needs new clips in `art_source/the_risen_crewneck/` |
| Rolling boulders make no rolling sound | `scripts/forest/rolling_boulder.gd` |
| Places on the small map all look alike | `scripts/ui/hud_map_marks.gd` |
| The status window hides run speed, dodge chance and jump height | `scripts/ui/status_window.gd` |

## The old specs

They were deleted on 28 December 2026: Everfall, the vision pack, the prototype specs with the move book, and the specs of the four chats. All of them are still in git at `b7853ee`:

```sh
git ls-tree -r --name-only b7853ee | grep "\.md$"             # every old document
git show b7853ee:Rise_Prototype_Spec/10_MOVE_BOOK.md          # every move, described
```
