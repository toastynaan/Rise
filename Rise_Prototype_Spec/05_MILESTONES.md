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
- Ability framework: data-driven abilities, six slots, five ranks, shared targeting.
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

## After the prototype

In rough order: real art for the player, Crawler and the crypt; controller support; floor two; the remaining schools; relics; the Sanctuary and meta progression.

## Code standards (every milestone)

- One job per script. About 200 lines at most.
- Typed GDScript. Short named functions. No ternaries. Tunables are exported.
- Every script starts with a comment that says what it is and where it attaches.
- Data lives in resources, not in code.
- Few tests. Test rules that break silently. Run only the tests for the area that changed.
- The project README is kept current in the same change.
