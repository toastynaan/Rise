# 04 — Schools, Abilities, and Awakenings

## System rule

The eight schools are not classes. Players can invest in any combination. Each school has five foundational abilities in the full vision. Abilities use shared behavior systems configured by data.

## 1. Necromancy — Shadow Sovereign

**Identity:** Build an army, raise the fallen, command elite undead, and turn enemy deaths into battlefield resources.

| Ability | Automatic behavior |
|---|---|
| Raise Dead | Summons skeleton warriors that attack nearby enemies. |
| Shadow Archer | Summons ranged undead that fire at valid targets. |
| Shadow Assassin | Summons fast units that prioritize dangerous targets. |
| Grave Eruption | Erupts bones and undead beneath enemy clusters. |
| Bone Colossus | Summons a heavy construct that crushes nearby enemies. |

Awakening progression:
- Initiate: basic skeletons and summon limit.
- Adept: improved summon behavior and survivability.
- Ascendant: unlock elite summon archetypes.
- Sovereign: commander strengthens nearby undead.
- Transcendent: army gains advanced soul and shadow mechanics.

Summon archetypes for future expansion: Skeleton Warrior, Skeleton Archer, Shadow Assassin, Undead Knight, Shadow Beast, Wraith, Bone Golem, Lich, Grave Commander, Abomination.

## 2. Force — Psychic Overlord

**Identity:** Telekinesis, gravity, reflection, crushing, object throws, and battlefield control.

| Ability | Automatic behavior |
|---|---|
| Psychic Bolt | Fires telekinetic projectiles at targets. |
| Gravity Well | Pulls enemies and eligible objects into a central point. |
| Telekinetic Grasp | Lifts and throws eligible enemies or objects. |
| Psychic Barrier | Automatically blocks or reduces incoming damage. |
| Kinetic Explosion | Releases a shockwave that damages and launches targets. |

Awakening progression:
- Initiate: lift small objects.
- Adept: throw heavier objects and improve pull strength.
- Ascendant: manipulate multiple objects or enemy groups.
- Sovereign: reflect or redirect incoming projectiles.
- Transcendent: create large-scale debris storms and battlefield control.

## 3. Fire — Walking Cataclysm

**Identity:** Explosions, burning zones, firestorms, solar-scale attacks, and area denial.

| Ability | Automatic behavior |
|---|---|
| Fireball | Fires explosive projectiles at enemy clusters. |
| Flame Nova | Releases a circular explosion around the player. |
| Fire Pillar | Erupts flame beneath a dense enemy group. |
| Meteor | Calls a meteor down at a target location. |
| Inferno | Creates a persistent burning area. |

Awakening progression:
- Initiate: reliable burn application.
- Adept: fire spreads between nearby enemies.
- Ascendant: larger explosions and stronger fire zones.
- Sovereign: fire attacks trigger secondary bursts.
- Transcendent: large-scale inferno and meteor patterns.

## 4. Frost — Winter's Dominion

**Identity:** Slow and freeze enemies, create ice structures, and shatter controlled formations.

| Ability | Automatic behavior |
|---|---|
| Ice Shards | Fires sharp ice projectiles. |
| Frost Nova | Slows or freezes nearby enemies. |
| Ice Prison | Traps a target or group in ice. |
| Blizzard | Creates an area of falling ice and snow. |
| Glacier Breaker | Erupts ice spikes from the ground. |

Awakening progression:
- Initiate: chill and slow.
- Adept: longer control and more reliable freeze.
- Ascendant: shatter bonuses and ice structures.
- Sovereign: frozen enemies spread frost.
- Transcendent: large frozen domains and battlefield shaping.

## 5. Lightning — Eye of the Storm

**Identity:** Fast attacks, chain damage, electrical fields, overload, and speed.

| Ability | Automatic behavior |
|---|---|
| Lightning Bolt | Strikes a nearby enemy. |
| Chain Lightning | Jumps between multiple enemies. |
| Thunder Spear | Fires a piercing electrical projectile. |
| Electric Field | Surrounds the player with electrical damage. |
| Thunderstorm | Calls repeated strikes onto enemy clusters. |

Awakening progression:
- Initiate: reliable shock application.
- Adept: more chain targets.
- Ascendant: electrical fields and conductive interactions.
- Sovereign: attacks can form linked electrical networks.
- Transcendent: large-scale storm patterns.

## 6. Void — Worldbreaker

**Identity:** Portals, spatial distortion, singularities, teleportation, and implosion.

| Ability | Automatic behavior |
|---|---|
| Void Orb | Fires a projectile that implodes on impact. |
| Black Hole | Pulls enemies toward a singularity. |
| Rift Portal | Opens portals that redirect projectiles. |
| Spatial Collapse | Compresses enemies into a small area and damages them. |
| Dimensional Prison | Traps enemies inside a temporary spatial zone. |

Awakening progression:
- Initiate: small rifts and implosions.
- Adept: larger rifts and improved pull.
- Ascendant: projectiles can travel through portals.
- Sovereign: overlapping spatial effects.
- Transcendent: large-scale spatial collapse.

## 7. Blade — Sovereign of Severance

**Identity:** Invisible cuts, adaptive severing, summoned weapons, dimensional slashes, and executions. Blade is not merely a sword projectile school.

| Ability | Automatic behavior |
|---|---|
| Severing Slash | Sends cutting waves through enemies. |
| Cleave | Prioritizes tougher targets with stronger adaptive cuts. |
| Cross Slash | Fires intersecting cuts through enemy groups. |
| Blade Orbit | Summons blades that rotate around the player. |
| Judgement Cut | Marks an area and unleashes simultaneous dimensional slashes. |

Awakening progression:
- Initiate: cutting waves and basic penetration.
- Adept: cuts pass through more enemies.
- Ascendant: adaptive severing against armor and tagged objects.
- Sovereign: multiple simultaneous cuts and cutting zones.
- Transcendent: large-scale dimensional severance.

Blade's fantasy is to cut almost anything, but gameplay needs target rules:
- Normal enemies can be sliced apart.
- Armor can be severed or broken after sufficient damage.
- Elites resist instant execution.
- Bosses take severing damage but cannot be instantly killed.
- Tagged props and barriers can be cut.
- Indestructible terrain cannot be cut.

Use a `Severable` property/tag and a resistance or execution tier.

## 8. Soul — Soul Monarch

**Identity:** Drain life, harvest souls, create spirit attacks, and become stronger by consuming defeated enemies.

| Ability | Automatic behavior |
|---|---|
| Soul Drain | Drains life from nearby or marked enemies. |
| Soul Shards | Fires collected soul energy at targets. |
| Soul Chains | Links enemies and shares damage between them. |
| Spirit Doppelganger | Creates a spirit copy that attacks automatically. |
| Soul Devour | Consumes eligible defeated enemies for energy or resources. |

Awakening progression:
- Initiate: drain and collect souls.
- Adept: increase storage and extraction.
- Ascendant: spirit doubles and soul-powered attacks.
- Sovereign: transform soul energy into stronger attacks and summons.
- Transcendent: large-scale soul harvesting and spirit manifestation.

## Ability design rules

- Abilities should share reusable implementations: projectile, area, summon, slash, gravity, field, and status behaviors.
- Ranks should change behavior at key milestones.
- Targeting must be readable and consistent.
- Effects need limits so overlapping abilities do not obscure the battlefield.
- An evolved ability should remain understandable at a glance.
