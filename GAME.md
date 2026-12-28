# Rise: the game today

**Date:** 28 December 2026. This is the one page to read before any discussion about Rise. It replaces every older spec.

- How the project is built and how to change it: [`rise_v2/README.md`](rise_v2/README.md)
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

You can play a whole run: three floors, one build carried through, a win at the core.

| Part | State |
|---|---|
| **Floor 1, the forest** | Built. 240 m wide, 13 minutes. Places, ruins, boulders and mood change each run |
| **Floors 2 and 3** | Playable, but both use the old grey stone level |
| **Movement** | Built: running, sliding, clean landings, head hops, kicks off walls, extra jumps, and a different slide for five schools |
| **The Risen** | Built and animated |
| **Enemies** | Twelve types in four roles. Only the Goblin has its own body. The others, the Seal Warden and the rivals are placeholder dummies in different sizes |
| **Schools** | 11 built, with a Fusion for all 55 pairs. **Only Fire, Frost, Blood, Blade and Force appear in a run** |
| **Classes** | 85, over six rarities. The first comes at level 10 |
| **Looks of the attacks** | One painted style for all 11 schools, the 5 merged moves, the 55 Fusions and the class skills. Every hit leaves a mark in the shape of its school |
| **Finds** | 12 simple passives, 20 trophies, shrines, graves, a forge, an altar, the Heart Tree |
| **HUD and menus** | Built in the new art style |
| **Sound** | Every sound is made by a script. No music |
| **Saving** | Only the list of classes you have found. No title screen, no saved runs |

**What nobody has judged yet:** the forest, the new movement, the look of the attacks, the sounds and a full crowd of Goblins have been tested by bots, not played by the designer.

### A run, step by step

1. You arrive on a hill and pick one of three abilities. That starts the clock.
2. Enemies come: about ten at first, up to 300 late on the first floor. Kills give experience. Each level offers three cards.
3. At levels 10, 25, 50, 100 and 200 your class evolves. It brings a hand-fired skill, a movement skill, a passive, and stronger or merged abilities.
4. On the way you find places that give something once, chests with trophies, and rivals who fight you, the swarm and each other.
5. The Seal Warden guards the way down. Kill it and step on the seal. Leaving early means a weaker build on the next floor.
6. At 0:00 the floor collapses, and the swarm loses every limit.
7. The seal of floor 3 is the core. Reaching it wins.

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
| Level after each floor, with bots | About 50, 100, and 145 to 180 |
| Frame rate, 400 enemies in the forest | About 115 to 125 on the M3 Max |
| Automatic tests | 92 of 93 areas pass |

## The art style

Like Hades II, and like these three pictures. Take the ideas, never a character, a place or a composition.

| Picture | What to take from it |
|---|---|
| [Ruin with pools of light](designs/style/style_01_ruin_light_pools.png) | Flat painted shapes, patches of light with hard edges |
| [Night forests](designs/style/style_02_night_forests.png) | Nearly black trees in front of bright, coloured mist |
| [Cave with two lights](designs/style/style_03_cave_two_lights.png) | Huge simple shapes. Cold light far away, warm light where you should go |

These seven rules are the developer agent's reading of the pictures. The designer can change any of them.

1. **Big flat shapes.** No speckle, no realistic dirt.
2. **Dark in front, bright behind.** Every outline is easy to read.
3. **Two lights in every view.** Cold light is the world. Warm light is where to go.
4. **Light has edges.** It falls in patches with a clear border.
5. **Small living lights.** Butterflies, fireflies, pale flowers. Few and tiny.
6. **The player and danger are read first.** One colour means danger and nothing else.
7. **Shadows are ink.** One dark, sharp shape. No thick outline around every enemy.

**Attacks are painted by the same rules.** Each school has four flat paints: a dark ink edge, a deep tone, its own colour and a bright core. An effect is made of these in hard bands, and it goes by coming apart, never by turning see-through. A see-through glow disappears on sunny grass. The shape says which school it is before the colour does:

| School | A hit leaves | School | A hit leaves |
|---|---|---|---|
| Blade | A crossed glint of steel | Void | Petals that fold inward |
| Force | A bow of gold air and a star | Soul | Curled wisps |
| Necromancy | The marks of claws | Ki | An open brush circle |
| Fire | A burst of flame | Blood | A splash with drops |
| Frost | A star of ice | Aegis | A broken hexagon |
| Lightning | A jagged fork | | |

Limits: 60 frames a second with 400 enemies. Spell effects are the brightest thing after the player. Blood stays readable on the ground.

Colours live in the code: the interface in `rise_v2/scripts/ui/ui_kit.gd`, the schools on cards and menus in `rise_v2/scripts/progression/schools.gd`, and their paints in `rise_v2/scripts/feedback/school_paint.gd`.

| World | Cold light | Warm light | Darks |
|---|---|---|---|
| Forest | Teal and blue mist, violet far away | Gold and coral | Blue-black |
| Caves (proposed) | Pale turquoise | Burning orange rock | Charcoal |
| Crypt (proposed) | Moon-grey and green | Candle yellow | Brown-black |

## Next discussions

**First, play it.** Four questions only the designer can answer:
- Is the movement yard fun for five minutes?
- Is the run from the first hill to the river fun?
- Is rolling a boulder into a crowd worth it?
- Do the sounds fit, and can you read a full crowd of Goblins?

Then, in the order I suggest:

### 1. What is a floor for? (rules 1 and 2)
Killing the Warden opens the way down and gives nothing else. The rules ask for one clear goal and a reward with a feeling. **To decide:** what the player feels when the Warden falls, and what they gain.

### 2. Stats
- **Dexterity** helps every build, because it speeds up all attacks and the class skill.
- **Evasion** does almost nothing in a crowd. A hit gives 0.3 s of safety and a dodge gives none, so the next enemy hits at once.
- **Vitality** is close to a tax: late enemies hit for more than the 100 health you start with.
- **Too many +1 choices:** about 215 single points against about 129 cards by level 160.

**Proposed, not agreed:** points come in bundles every five levels. A dodge gives the same safety as a hit. Skill recovery moves from Dexterity to Agility. Everyone gains health by level. The status window shows real totals.

### 3. How dangerous is the air?
Enemies strike only 1.4 m high. With every movement upgrade, a player who keeps jumping took 72 damage a minute at minute 11, against 339 for one who ran in circles. **Proposed:** 3 m, with a leap you can see coming. The cost: jumping over a crowd gets harder for beginners.

### 4. The next enemies
The Goblin was step 1 of 6. Next are the Moss Troll, the Stagling and the Sporecap, then two new roles: a shield and a shooter. The design is in [`designs/enemies.md`](designs/enemies.md). **To decide:** is the list right, and does the Warden come sooner?

### 5. How long is a run, and where does it go?
Three floors exist and five were planned. Bots end floor 3 at level 145 to 180, and the Mythic class needs 200, so most runs never see one.

**The designer wanted earlier, not built:** five floors, an endless swarm after the win, a rarity above Mythic that is very hard to reach, and three save slots. Every save starts with Fire only, and quests unlock the other schools.

**To decide:** does that still hold? Which worlds come after the forest? Caves and crypt are proposals.

### 6. Which schools come next?
Necromancy, Lightning, Void, Soul, Ki and Aegis work in the training arena, but do not follow the build system yet. Nature and Earth are drafts that the designer has not reviewed: [`designs/school_nature.md`](designs/school_nature.md), [`designs/school_earth.md`](designs/school_earth.md). **To decide:** open more schools, or make the five better first?

### Smaller questions
- **Danger colour:** hot magenta `#FF2E86` is in use, but not confirmed.
- **Being hit:** the magenta border at the screen edge was too much and is off. Nothing replaced it.
- **The great chest** at the end of the hardest slide line holds only what every chest holds.
- **An extra jump** leaves a puff of orange fire, which came from the eyes he no longer has.
- **Resting class rules:** 92 steps of classes hold a special rule that runs leave out for now. Bring them back, or drop them?

## Known problems

| Problem | Where |
|---|---|
| The test `grave_tide` fails, cause unknown. It belongs to Necromancy and Force, which no run can reach today | `tests/test_grave_tide.gd` |
| Mass Hemorrhage says three enemies and bursts four | `resources/abilities/hemorrhage.tres` |
| The Raise Dead card says a warrior holds one enemy. It holds three | `resources/abilities/raise_dead.tres`, `resources/summons/warrior.tres` |
| Three effects still tear a dummy-shaped soul out of a Goblin: Last Light, Spirit Dance and Stolen Shadow | `last_light.gd`, `spirit_dance.gd`, `stolen_shadow.gd`. Hand `SoulFx.tear()` the body, as `mark_rules.gd` does |
| Jumps in the air puff dust from the ground | `scripts/risen/risen_dust.gd` |
| Head hop, wall kick and extra jump play the normal jump animation | Needs new clips in `art_source/the_risen_crewneck/` |
| Rolling boulders make no rolling sound | `scripts/forest/rolling_boulder.gd` |
| Fast packs come from behind with no warning sound | `scripts/run/pack_spawns.gd` |
| Places on the small map all look alike | `scripts/ui/hud_map_marks.gd` |
| The status window hides run speed, dodge chance and jump height | `scripts/ui/status_window.gd` |

## The old specs

They were deleted on 28 December 2026: Everfall, the vision pack, the prototype specs with the move book, and the specs of the four chats. All of them are still in git at `b7853ee`:

```sh
git ls-tree -r --name-only b7853ee | grep "\.md$"             # every old document
git show b7853ee:Rise_Prototype_Spec/10_MOVE_BOOK.md          # every move, described
```
