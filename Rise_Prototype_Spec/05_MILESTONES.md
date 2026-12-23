# 05 — Milestones

Three milestones. Each one answers a question. Do not start the next until the current one passes.

## M0 — Tech spike

**Question:** can Godot put 500 enemies on screen with good ragdolls, slicing, blood and breaking walls?

Build:
- New project `rise_v2/`.
- Third-person player: run, jump, mouse-look camera, health, death and restart.
- Horde: agent store, nav grid, flow field, spatial grid, steering, climbing, contact damage, crowd push, batched renderer, spawner.
- Two enemy types: Crawler and Brute, as primitive mannequins.
- Three test attacks that stand in for M1 abilities: an automatic cutting wave, an automatic kinetic blast, and Kinetic Slam on left mouse.
- Death director with all three tiers. Seam slicing. Blood bursts and splats.
- Breakable wall sections with chunks that hurt enemies.
- A test arena with walls, pillars, a raised platform and breakable sections.
- Debug HUD: frame rate, simulation time, enemy and ragdoll counts. Keys to raise and lower the enemy count.
- A benchmark that runs 500 enemies and reports frame rate.

Not in M0: XP, levels, cards, classes, the clock, mini-bosses, the guardian, sound.

Exit criteria:
- 500 enemies at 60 fps or better on the dev machine.
- The simulation stays within 4 ms per tick at 500.
- Enemies flow around walls, climb the platform and surround the player.
- A cut kill visibly splits a body. A blast visibly launches bodies.
- A slam breaks a wall and the horde comes through the gap.
- The designer plays it and says the kills feel good.

## M1 — Core loop

**Question:** is one 10-minute floor fun, and does the player go from weak to powerful?

Build:
- The graybox dungeon floor from doc 02: core room, halls, chambers, platforms, guardian chamber.
- The raid clock, spawn ramp and core breach.
- XP orbs, levels, level-up cards.
- Ability framework: data-driven abilities, six slots, shared targeting. (Five fixed ranks until the difficulty pass replaced them with upgrade steps.)
- Blade: Severing Slash, Blade Orbit, Cleave. Force: Psychic Bolt, Gravity Well, Telekinetic Grasp.
- Four behaviour passives. Two movement-slot skills.
- Attributes, free points, the status window.
- Classes: Severer, Kineticist, Sword Emperor. Class Evolution screen. Kinetic Slam and Judgement Cut.
- The systemic rules in doc 03.
- The Knight mini-boss and the Seal Warden.
- HUD: health, XP, clock, ability cooldowns, class. End-of-run screen.
- First pass of sound and hit-stop.

Exit criteria:
- A full run from the core room to a win or a death works with no dead ends.
- A player levels 15–20 times in 10 minutes.
- Two different builds play differently: a Blade build and a Force build.
- Sword Emperor is reachable in one run and feels like a step up.
- The last three minutes are tense. The player can still die.
- The designer wants to play again.

Status (21 December 2026): built. Checked by tests, the benchmark and the balance bot (see `rise_v2/README.md`). The bot reaches level 20–21 with Blade, Force and mixed builds, and reaches Sword Emperor by level 9–10. The last two criteria need the designer's playtest.

Not in M1 as built: the second Knight is not stronger than the first, and spawns have no line-of-sight check.

## M2 — Build depth

**Question:** do builds stay interesting over many runs?

Build:
- Necromancy: Raise Dead, Shadow Archer, Bone Colossus. Souls. An army of 30–50.
- Summons as agents in the horde simulation, on the player's side.
- Classes: Necromancer, Grave Warlord, Deathblade. The Command skill.
- Enemies: Lurker, Archer, Mage, the adventurer party.
- Chests behind breakable walls and from mini-bosses. One elite modifier.
- Card rarity.
- Codex of discovered classes.

Exit criteria:
- 300 enemies and 50 summons hold 60 fps.
- Three schools give at least five builds that feel different.
- A Necromancy build feels like commanding an army and has a clear weakness.

Status (21 December 2026): built. Checked by tests, the benchmark and the balance bot (see `rise_v2/README.md`).
- 500 enemies and 50 summons run at 252 fps on the M3 Max.
- The bot finished six builds (Blade, Force, Blade + Force, and three with Necromancy) within 23 to 35 downs of each other. Whether they feel different needs the designer's playtest.
- A full Necromancy build holds 30–42 summons. Whether it feels like commanding an army needs the designer's playtest.

The codex was already built in M1.

## Review pass after M2

A pass over everything built, with no new content. What it changed:

- **Bugs fixed:** an area cut with Bleeding Edge hit only the first enemy it killed and skipped the rest (Cleave, Judgement Cut, Flash Step, Severing Slash and Deathblade warriors). Reused ragdolls did not come apart when cut. An adventurer wave was lost if it found no spawn spot. A held Judgement Cut stuck if a level-up opened. Boss experience lost a few points. The status window could not be closed with Tab.
- **Balance:** see the notes marked "review pass" in docs 02 and 03. Gravity Well's cooldown is 7 s (5 s at rank 4) and its crush and release hit harder. Bleeding Edge's spray deals 3.5, down from 6. Skeleton warriors have 40 health, up from 30.
- **Measuring:** every hit names the ability that made it. The end screen and the balance bot show each ability's share of the damage.
- **Bot results after the pass:** all six builds reach level 21. Before it the Force build stopped at 17.

## After the prototype

In rough order: real art for the player, Crawler and the crypt; controller support; floor two; the remaining schools; relics; the Sanctuary and meta progression.

## Code standards (every milestone)

- One job per script. About 200 lines at most.
- Typed GDScript. Short named functions. No ternaries. Tunables are exported.
- Every script starts with a comment that says what it is and where it attaches.
- Data lives in resources, not in code.
- Few tests. Test rules that break silently. Run only the tests for the area that changed.
- The project README is kept current in the same change.

## Difficulty pass after M2 (21 December 2026)

Playtest verdict on M2: the direction is right and the game is too easy. A build was overpowered inside the first floor. Power like that belongs near the last floor, with enemies that keep up.

What changed:
- **Abilities start at their weakest form and grow in small steps.** The five fixed ranks are gone. Each ability has its own numbers that cards raise, one or two per card, as weapons do in Megabonk. See doc 03.
- **Enemies grow in health, damage and speed** each minute, and the floor starts with twice as many. See doc 02.
- **Levels are slower at the start,** classes need six cards (was four), and the second class needs level 16 (was 8).
- **Might gives 3% damage a point** (was 4%). Hand-fired skills hit less hard and less often.
- **Summons:** one skeleton at the start (was four). Spirit also raises summon health.
- **The Seal Warden has 9,000 health** (was 6,000).

Before and after:

| | Before | After |
|---|---|---|
| Severing Slash when picked | Cuts 4 enemies, 12 damage, every 1.1 s | Cuts 1 enemy, 10 damage, every 1.3 s |
| Raise Dead when picked | 4 warriors | 1 warrior |
| Cards to max one ability | 4 | 21 to 33 |
| Level at the end of the clock (bot) | 19–21 | 19–20 |
| A build's main abilities at the end (bot) | Most at rank 3–5 of 5 | Level 8–13 of 22–34 |

With the new numbers the balance bot is level 2–4 after one minute and makes 40–130 kills in that minute. The bot now runs from crowds the way a person does.

Not settled by the bot: how hard this is for a person. The bot dies 26 to 50 times a raid, most of them in the last three minutes, and it is a worse dodger than a person. Play decides the numbers in doc 02's table.

Not built in that pass: floors 2 to 6. One floor cannot show the late, powerful end of the curve. The sandbox arena can: set `level` on its SandboxSetup node (6 is about the end of floor 1, 20 or more is a late build).

## Formula pass (21 December 2026)

Research into seven other games showed two places where the difficulty pass went against what works: it inflated the same enemies, and it handed out stats for free on top of a card. The formula is in doc 03. This pass built it, uncommitted, to be tried.

What changed:
- **Three floors.** The Crypt, The Ossuary and The Deep Vault, on the one graybox layout. The build is carried up through the exit seal. See doc 02.
- **Enemy tiers.** Eight new swarm types, four for each new floor. Health inside a floor grows ×2, down from ×7.
- **Forms.** Two per ability at level 6, eighteen in all. See doc 03.
- **Reroll and banish** on the card screen.
- **A free attribute point every second level.**
- **Rarity by floor,** and a high-rarity pick from each new floor's core.
- **Summons:** +5% damage and health per Spirit point (were 4% and 3%), warriors are raised again faster (0.4 s, was 0.6 s), and a Soul trickles in every 2 s (was 3 s). On floor 3 a wiped army could not come back.

Bot results, one climb of all three floors per build. The bot plays each floor's whole clock and does not fight the Warden. One run varies a lot from the next.

| Build asked for | Level at the end of floor 1, 2, 3 | Downs on floor 1, 2, 3 | Abilities at the end |
|---|---|---|---|
| blade | 21, 33, 45 | 27, 31, 23 | Severing Slash 30 (Crosscut), Cleave 23 (Reaping Arc), Blade Orbit 22 (Outer Ring) |
| force | 22, 33, 45 | 28, 30, 26 | Psychic Bolt 30 (Concussion), Telekinetic Grasp 24 (Barrage), Gravity Well 23 (Twin Wells) |
| necro | 21, 32, 43 | 14, 46, 61 | Raise Dead 34 (Legion), Shadow Archer 25 (Blast Arrows), Bone Colossus 23 (Twin Colossi) |
| mixed | 20, 31, 44 | 33, 55, 36 | Severing Slash 18, Telekinetic Grasp 18, Blade Orbit 17, Psychic Bolt 13, Cleave 9 |
| warlord | 21, 32, 43 | 31, 23, 20 | Psychic Bolt 19, Shadow Archer 18, Telekinetic Grasp 16, Raise Dead 14, Gravity Well 8 |
| deathblade | 20, 32, 44 | 45, 70, 52 | Blade Orbit 19, Severing Slash 16, Bone Colossus 16, Shadow Archer 13, Raise Dead 10 |

What the bot shows:
- **Levels:** about 21, 32 and 44 at the end of the three floors.
- **Abilities:** a focused build maxes its main abilities during floor 3. A spread build ends with five or six half-grown ones.
- **Damage dealt:** about 450 a second on floor 1, 5,500 on floor 2 and 19,000 on floor 3, averaged over the floor. The player grows about forty times over, and the enemies' health absorbs it.
- **Pressure:** a Blade or Force build dies about as often on each floor. That is the intended shape: stronger, and still challenged.
- **Necromancy is the hardest on floors 2 and 3.** Its army holds (10 to 33 alive on floor 3), but enemies only hunt the player, and the bot is swarmed late in the floor. Before the summon changes above, one army was wiped on floor 3 and never came back.
- **The first minutes of a new floor are calm.** The swarm starts thin again. Its enemies take two or three hits from the build that arrives.
- **Tests and benchmark:** all eight test files pass. 500 enemies and 49 summons run at 255 fps, unchanged.

Not settled by the bot: how hard any of this is for a person. Play decides.

Not built:
- A second and third milestone per ability, and evolution of a maxed ability.
- Different layouts or schedules for floors 2 and 3.
- Floors 4 to 6. With three floors, a focused build maxes its main abilities during floor 3.

## Schools pass (21 December 2026)

The designer set the order of work: all the schools first, then classes and attributes, then balance. This pass is the first step.

What changed (details in doc 03):
- **Five new schools:** Fire, Frost, Lightning, Void and Soul, with three abilities each and two forms per ability. The game now has 24 abilities in eight schools.
- **Six status effects:** Burning, Chilled, Frozen, Shocked, Corrupted and Marked, and one reaction between schools (Thermal Shock).
- **Three schools a run.** The core's first offer is three random schools.
- **Starter classes** for the five schools, with attribute points only.
- **Souls** are shared by Necromancy and Soul.
- **Shared scripts:** bolts, rings, ground zones and wells are each one script used by several abilities. Psychic Bolt and Gravity Well moved onto them unchanged.

Bot results, one climb of all three floors per build, after a first tuning pass. Blade and Force, for comparison, deal about 450, 5,500 and 19,000 a second on the three floors.

| Build | Level at the end of floor 1, 2, 3 | Damage a second on floor 1, 2, 3 | Downs on floor 1, 2, 3 |
|---|---|---|---|
| fire | 22, 34, 46 | 545, 6,600, 22,100 | 36, 46, 60 |
| frost | 22, 32, 44 | 550, 5,000, 20,200 | 47, 42, 50 |
| lightning | 23, 34, 46 | 590, 6,700, 21,200 | 21, 133, 75 |
| void | 23, 34, 46 | 540, 6,400, 21,700 | 67, 63, 78 |
| soul | 21, 33, 42 | 420, 5,700, 14,200 | 25, 36, 43 |
| firefrost | 22, 33, 45 | 550, 5,300, 20,100 | 29, 13, 49 |
| stormblade | 21, 32, 41 | 400, 4,900, 12,700 | 53, 75, 99 |
| soulnecro | 21, 30, 41 | 400, 3,400, 13,600 | 36, 49, 71 |

What the bot shows:
- **Damage is level with Blade and Force** for Fire, Frost, Lightning and Void. Soul deals about three quarters as much and dies least: it heals.
- **Lightning and Void die often on floors 2 and 3.** Neither pushes enemies away or slows them.
- **Fire with Frost works as a pair.** Thermal Shock is half of that build's damage, and its total is level with a one-school build.
- **Two-school builds without a reaction** (stormblade, soulnecro) deal about two thirds as much, like the older mixed builds.
- The fire, void and paired rows are one run each, from before the last tuning of Frost, Lightning and Soul. One run varies a lot from the next.

Not built in this pass:
- Hand-fired skills, passives, rules for the starter classes and pairing classes for the five new schools.
- Two more abilities per school (the vision pack lists five).
- Status effects on summons, and enemies that use them.
- New sounds: the new abilities reuse the bolt, blast and well sounds.

## Ki pass (22 December 2026)

Still the first step of the designer's order (schools, then classes and attributes, then balance). The designer asked for a ninth school, Ki, and for the gaps in the other schools to be filled.

Two rulings from the designer in this pass:
- **A run has one hand-fired skill.** A pairing class no longer adds a second on right mouse. The `skill_secondary` input is gone.
- **Borrow attacks, not systems.** Skill roles, resource meters and gem systems from action RPGs do not fit a game where abilities fire by themselves. Ki has no meter.

What changed (details in docs 01 and 03):
- **Ki, the ninth school:** Flurry, Palm Strike and Spirit Fists, the Ruptured status, the Monk class and its skill Rising Dragon.
- **Three abilities that fill a gap:** Electric Field (Lightning, near the player), Null Field (Void, near the player), Spirit Spiral (Soul, for a crowd).
- **A class skill for every school:** Meteor, Absolute Zero, Thunder Spear, Black Hole, Reap, Rising Dragon. The starter classes now give them.
- **Six status passives:** Wildfire, Shatter, Conductor, Unravel, Soul Feast, Pressure Points.
- The game now has 30 automatic abilities, 10 passives, 9 class skills and 2 movement skills in nine schools.

Bot results, one climb of all three floors per build unless noted. Fire and Force are unchanged schools, run in the same batch for comparison.

| Build | Damage a second on floor 1, 2, 3 | Downs on floor 1, 2, 3 | Biggest damage source on floor 3 |
|---|---|---|---|
| ki (two runs) | 486, 5,000, 20,800 and 452, 5,900, 20,900 | 26, 63, 95 and 30, 75, 77 | Spirit Fists 65%, Rupture bursts 20%, Flurry 11% |
| lightning | 511, 5,300, 20,100 | 44, 125, 161 | Lightning Bolt 57%, shock arcs 28%, Electric Field 1% |
| void | 533, 6,500, 21,900 | 35, 59, 87 | Void Orb 56%, Null Field 8% |
| soul | 484, 5,800, 19,500 | 17, 33, 45 | Spirit Spiral 42%, Soul Shards 39% |
| kistorm | 460, 3,300, 7,400 | 25, 78, 111 | Spirit Fists 44% |
| fire | 572, 6,100, 22,800 | 38, 77, 63 | Inferno 59% |
| force | 568, 6,600, 19,300 | 16, 20, 23 | Psychic Bolt 43% |

What the bot shows:
- **Ki deals as much as the other schools.** Most of it comes from Spirit Fists and Rupture bursts. Flurry is a tenth of the damage, because the bot runs from crowds and Flurry needs to stand in one.
- **Soul is now level with the others.** Spirit Spiral gave it the crowd damage it lacked (it dealt about three quarters as much before).
- **Electric Field did not make Lightning safer.** Lightning still dies most on floors 2 and 3, and the field deals 1% to 4% of the damage. This is open for the balance step.
- **Null Field shows no clear change for Void.** One run is within the spread of the earlier ones.
- **Force and Soul are the safest.** Force pushes and Soul heals. Every other school dies two to five times as often on floors 2 and 3.
- The void, soul, fire, force and kistorm rows are from before the last change to Flurry and Electric Field, which does not touch them, except that kistorm holds both.

Not built in this pass:
- Movement skills, pairing classes and class rules for the six newer schools. A passive for Necromancy.
- New sounds. The new abilities and skills reuse the older ones.
- Poison, shrines, relics and school-keyed secrets, which the designer raised and has not yet ruled on.
- The on-screen benchmark was not rerun. The swarm's step in the bot runs is about 1.1 ms on floor 1, as before.
