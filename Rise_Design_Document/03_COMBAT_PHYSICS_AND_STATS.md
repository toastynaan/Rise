# 03 — Combat, Physics, Stats, and Status Effects

## Combat model

All normal attacks are automatic. Each ability owns:
- Cooldown.
- Targeting rule.
- Range or area.
- Behavior type.
- Damage profile.
- School and tags.
- Rank and upgrade data.

The player controls movement, evasion, and positioning. Mouse aim may optionally influence directional attacks, but the game must remain playable without constant manual aiming.

## Targeting behavior

Use clear, reusable targeting profiles:
- Nearest valid enemy.
- Highest-threat enemy.
- Enemy cluster with highest density.
- Random valid enemy within range.
- Directional cone in movement or facing direction.
- Ground location with highest enemy density.
- Self-centered radius.
- No target required (orbit, barrier, summon aura).

Avoid every ability independently scanning the entire world every frame. Use a shared target query system with sensible update intervals and spatial partitioning.

## Physics identity

Physics should create combat outcomes:
- Gravity Well pulls eligible enemies and loose objects inward.
- Telekinetic Grasp lifts and throws eligible targets and props.
- Kinetic Explosion launches enemies and debris outward.
- Frost can freeze eligible objects or create temporary ice obstacles.
- Fire ignites tagged materials and can trigger explosive props.
- Lightning can travel through conductive targets and objects.
- Blade severs tagged destructible objects and can break magical barriers.
- Void pulls objects into rifts or relocates them.

### Object classes

| Class | Examples | Interaction |
|---|---|---|
| Light | Bones, small rocks, loose debris | Easy to lift and throw; low impact. |
| Medium | Barrels, crates, small statues | Useful projectiles; may have special properties. |
| Heavy | Pillars, large stone chunks | Harder to lift; high impact and destruction value. |
| Anchored | Walls, fixed architecture | Usually not movable; may be destructible by tagged attacks. |
| Magical | Runes, crystals, ward objects | Special school interactions. |

Each object should expose simple properties such as mass class, movable, destructible, flammable, conductive, freezeable, and severable. Use data tags rather than one-off code for every object.

## Physics progression

Force mastery can gradually expand:
- Initiate: lift small objects.
- Adept: throw medium objects and eligible enemies.
- Ascendant: control multiple objects or stronger enemy groups.
- Sovereign: manipulate heavy debris and large formations.
- Transcendent: create large debris storms and battlefield-scale manipulation.

This is a permanent run-long capability increase, not a timed buff.

## Performance rules

Do not use full rigid-body simulation for every enemy or tiny projectile.
- Swarm enemies use lightweight movement and simplified collision.
- Full physics is reserved for a limited number of meaningful objects.
- Use pooled projectiles and effects.
- Limit expensive target searches and status checks.
- Cap or merge tiny debris effects.
- Profile real scenes before choosing more complex rendering or simulation approaches.

## Core stats

Start with a small set. Add specialist stats only when a real ability needs them.

| Stat | Initial effect |
|---|---|
| Damage | Increases damage dealt by abilities. |
| Attack Speed | Reduces ability cooldowns; use one consistent formula. |
| Critical Chance | Chance for a hit to critically strike. |
| Critical Damage | Critical hit multiplier. |
| Area | Increases eligible attack radii and effect size. |
| Projectile Count | Adds projectiles to compatible abilities. |
| Movement Speed | Improves movement. |
| Max Health | Increases maximum health. |
| Armor | Reduces eligible physical damage. |
| Regeneration | Restores health over time. |
| Summon Damage | Increases summon damage. |
| Summon Count | Raises the active summon limit. |

### Specialist stats (add later)
- Projectile Speed.
- Duration.
- Range.
- Summon Health.
- Summon Attack Speed.
- Soul Capacity.
- Soul Gain.
- Status Chance.
- Status Duration.
- Knockback.
- Pickup Radius.
- Lifesteal.
- Chain Targets.
- Penetration.
- Gravity Strength.
- Severing Power.
- Destruction.
- Damage Reflection.
- Execution Chance.
- Summon Conversion.

Avoid overlapping stats. Attack Speed and Cooldown Reduction should not both exist unless they have clearly different rules.

## Damage model

Use a readable shared damage pipeline:
1. Base ability damage.
2. Ability rank and school modifiers.
3. Player global damage modifiers.
4. Critical roll.
5. Target resistance / armor.
6. Status and interaction modifiers.
7. Final damage and hit feedback.

Use diminishing returns or caps for stats that can scale indefinitely, especially cooldown reduction, critical chance, and damage reduction. Avoid multiplicative loops that make one interaction scale without limit.

## Status effects

| Status | Behavior | Schools |
|---|---|---|
| Burning | Damage over time; can ignite tagged props | Fire |
| Chilled | Reduces movement speed | Frost |
| Frozen | Immobilizes eligible enemies; vulnerable to shatter | Frost |
| Shocked | Enables chain effects and electrical reactions | Lightning |
| Marked | Makes an enemy a priority target | Blade, Soul |
| Severed | Increases vulnerability to cutting attacks | Blade |
| Weakened | Reduces enemy damage or resistance | Soul |
| Cursed | Makes targets more vulnerable to necromantic effects | Necromancy, Soul |
| Crushed | Stagger / brief control effect | Force |
| Corrupted | Increases vulnerability to Void effects | Void |

### Key status interactions
- Burning + Frozen → Thermal Shock.
- Shocked + Frozen → Electrical Shatter.
- Marked + Severed → Execution bonus against eligible targets.
- Cursed + Necromancy → Improved reanimation or summon benefit.
- Crushed + Blade → Increased cutting damage.
- Weakened + Soul Drain → Increased extraction.
- Burning + Void → Implosive explosion.
- Shocked + Gravity Well → Chain lightning through grouped targets.

Every interaction needs a trigger, cooldown or one-shot rule, and recursion guard. Secondary interaction damage should not endlessly retrigger the same interaction.
