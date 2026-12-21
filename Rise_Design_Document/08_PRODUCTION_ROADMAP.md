# 08 — Production Roadmap and Scope Control

## Guiding rule

Build the smallest version that proves the signature experience. Do not implement 40 abilities, 28 pairings, six floors, and a large relic pool before proving that one floor is fun.

## Phase 1 — Movement and survival prototype

Build:
- Player movement and dash/evade.
- One enemy with readable pursuit.
- Enemy spawning and population control.
- Health, damage, death, and restart.
- XP pickups and a simple level-up choice.
- One automatic attack.
- One small arena with collision and basic props.

Exit criteria:
- Movement feels good.
- The player can be surrounded and killed.
- Automatic attack feedback is readable.
- XP collection and upgrade choices feel rewarding.

## Phase 2 — Core ability framework

Build:
- Ability data resource.
- Ability manager and cooldown scheduling.
- Shared targeting manager.
- Projectile, area, summon, slash, and gravity behaviors.
- Six ability slots.
- Five-rank progression.
- Upgrade offer generation.

Exit criteria:
- New abilities can be authored mostly through data.
- Targeting and cooldowns are consistent.
- The game can run several abilities simultaneously without major performance problems.

## Phase 3 — Three-school vertical slice

Implement nine abilities:

**Necromancy:** Raise Dead, Shadow Archer, Bone Colossus.  
**Force:** Psychic Bolt, Gravity Well, Telekinetic Grasp.  
**Blade:** Severing Slash, Blade Orbit, Judgement Cut.

Implement three pairings:
- Grave Warlord.
- Undead Sword Monarch.
- Sword Emperor.

Exit criteria:
- A player can discover at least two distinct builds.
- The three schools feel mechanically different.
- Pairings change behavior, not only damage.
- One build can become spectacular while remaining vulnerable to specific threats.

## Phase 4 — Physics and destruction

Build:
- Object tags and interaction properties.
- Lift / throw / impact system.
- Gravity pull and knockback.
- Destructible props.
- Severable object rules.
- Limited full-physics object budget.
- Lightweight enemy movement for hordes.

Exit criteria:
- Physics creates useful combat decisions.
- Thrown objects feel powerful.
- Destruction is readable and performant.
- Physics does not turn the arena into uncontrollable noise.

## Phase 5 — Complete first run

Add:
- One complete floor.
- Enemy roles: swarm, chaser, ranged, armored, summoner.
- One elite modifier set.
- One boss with telegraphed attacks.
- A few relics and one cursed reward.
- A run timer and encounter pacing.
- A first pass at difficulty progression.

Target a fun 15–20 minute prototype first. Expand toward 30–40 minutes only when the shorter version is strong.

## Phase 6 — Expand content

Add the remaining five schools:
- Fire.
- Frost.
- Lightning.
- Void.
- Soul.

Then implement remaining pairings, awakening paths, triple evolutions, items, floors, bosses, and meta progression.

## Architecture principles for Godot 4.8

Recommended systems:
- `AbilityManager`
- `UpgradeManager`
- `SchoolMasteryManager`
- `InteractionManager`
- `StatusEffectManager`
- `SummonManager`
- `DamageManager`
- `TargetingManager`
- `RunDirector`
- `EncounterManager`

Keep ability definitions data-driven. Shared systems execute behaviors. Use events for status and combination triggers. Avoid per-frame all-to-all ability comparisons.

## Suggested project structure

```text
Rise/
├── scenes/
│   ├── player/
│   ├── enemies/
│   ├── bosses/
│   ├── abilities/
│   ├── projectiles/
│   ├── summons/
│   ├── effects/
│   └── world/
├── scripts/
│   ├── player/
│   ├── systems/
│   ├── abilities/
│   ├── enemies/
│   └── resources/
├── data/
│   ├── abilities/
│   ├── schools/
│   ├── interactions/
│   ├── upgrades/
│   └── items/
└── art/
    ├── characters/
    ├── environments/
    ├── props/
    ├── vfx/
    └── ui/
```

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| Too many systems before fun exists | Prototype one floor and three schools first. |
| Screen becomes unreadable | VFX budgets, clear silhouettes, effect prioritization. |
| Physics harms performance | Simulate only meaningful objects fully; simplify swarms. |
| Builds become overpowered too early | Tune XP pacing, diminishing returns, and enemy role counters. |
| Builds feel samey | Make pairings alter behavior and targeting. |
| Content scope explodes | Treat 8-school vision as a roadmap, not a first milestone. |
| Bosses are erased by auto-attacks | Execution resistance, telegraphs, phases, and movement tests. |

## First milestone definition

A weak player enters the Forgotten Crypt with one automatic ability. Within a short run, they add a summon and a Force ability, discover Grave Warlord, throw battlefield debris, and become dramatically stronger. A boss or elite formation still forces movement and can kill them.

If this is fun, Rise has its core.
