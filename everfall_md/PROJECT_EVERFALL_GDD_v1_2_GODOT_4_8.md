# PROJECT: EVERFALL
## Game Design Document & LLM Development Reference

**Version:** 1.2  
**Engine target:** Godot 4.8  
**Status:** Working design authority  
**Working title:** Project Everfall (provisional)  
**Genre:** 3D third-person action roguelite with RPG/build-crafting elements  
**Target platform:** PC first (proposed)

> **Choose your path. Forge your build. Survive the Everfall.**

![Project Everfall visual direction moodboard](assets/everfall_art_direction_moodboard.png)

---

## How to use this document

This document is the current source of truth for the game's creative direction, core systems, prototype scope, and proposed technical architecture. It is written for the developer and for AI/LLM assistants helping design, implement, debug, or extend the project.

### Decision labels

| Label | Meaning |
|---|---|
| **LOCKED** | Explicitly decided. Do not silently change it. |
| **PROPOSED** | Recommended direction. Test and revise if needed. |
| **TUNABLE** | Prototype value or balance target, not a final shipped-game number. |
| **TBD** | Not decided. Ask before making a major assumption. |

### Change-control rules

- Preserve LOCKED decisions unless the developer explicitly changes them.
- When a new idea is introduced, label it PROPOSED until approved.
- Do not silently increase the prototype scope.
- When a decision changes, update this document and its version history.
- Godot implementation guidance must target **Godot 4.8**. Do not carry forward Godot 4.6 assumptions without checking compatibility.

---

# 1. Project snapshot

| Category | Current direction | Status |
|---|---|---|
| Working title | Project Everfall | PROVISIONAL |
| Genre | 3D third-person action roguelite with RPG/build-crafting elements | LOCKED direction |
| Engine | **Godot 4.8** | LOCKED |
| Camera | Free third-person camera; player-controlled rotation | LOCKED |
| Combat | Hybrid: automatic weapons/effects + limited manual actions + passives | LOCKED |
| World | Mixed structure: explorable regions, arenas, dungeons, secrets and bosses | LOCKED |
| Setting | Magical medieval fantasy; mysterious, colorful and adventurous, not relentlessly grim | LOCKED |
| Visual style | Stylized 3D graphic-novel/comic-book presentation with painterly materials and magical lighting | LOCKED direction |
| Build structure | Open upgrade pool; players can mix specialization tags | LOCKED |
| Character progression | Hybrid evolution: preserve character identity while adding build-reactive transformations | LOCKED |
| Platform | PC initially | PROPOSED |
| Multiplayer | Not decided | TBD |

# 2. High concept and player promise

Project Everfall is a magical medieval fantasy action roguelite. Players choose a distinctive starting character, explore dangerous regions, fight enemy groups, collect upgrades, and create a different build on each run. Moment-to-moment combat should be approachable; strategic depth comes from weapons, passives, summons, elemental effects, synergies, and visual evolution.

**Signature fantasy:** begin as a relatively basic skeleton warrior and, through run choices, become an undead commander, an infernal greatsword specialist, a blood-fueled death knight, or an unexpected hybrid. Another character might become a fire-wielding battle mage, frost spellblade, poison assassin, or beastmaster.

## Design pillars

1. **Simple controls, complex builds.** Keep the number of buttons and simultaneous decisions manageable. Put depth in the upgrade combinations.
2. **Open-ended experimentation.** Specializations are themes and tags, not rigid classes or exclusive skill trees.
3. **Distinct character identity.** Each character has a signature weapon, signature ability, and innate passive.
4. **Builds change gameplay.** Prefer upgrades that add mechanics or alter behavior over a long list of small percentage increases.
5. **Visible power fantasy.** Character appearance, VFX, sound, and enemy reactions communicate progression.
6. **Magical world.** Environments should feel wondrous, colorful, and mysterious even when dangerous.
7. **Replayability through combinations.** Encourage players to try different combinations and discover synergies.

# 3. Art direction and visual language

## Target aesthetic: a living fantasy graphic novel

The supplied visual references point toward the illustrated, high-contrast comic-book presentation of *The Wolf Among Us* combined with the magical color, expressive character design, and spell spectacle of *Hades II*. These are **high-level inspirations only**. Everfall must develop original silhouettes, motifs, palettes, lore, UI language, environments, and rendering identity. Do not copy either game's characters, assets, logos, compositions, or exact designs.

The desired result is **not relentlessly dark medieval fantasy**. It can contain danger, ruins, monsters, and dramatic shadows, but the overall mood should feel magical, adventurous, strange, and visually inviting.

## Visual targets

- Stylized 3D characters with expressive proportions and strong, readable silhouettes.
- Hand-painted or illustrated surface treatment, graphic shadow shapes, and dramatic directional lighting.
- Bold but controlled outlines. Use outlines to clarify forms, not to give every object the same visual weight.
- A magical palette built around purples, indigos, teal, emerald, warm gold, coral, and orange.
- Spell effects built from clear shapes: trails, impact bursts, runes, spectral particles, elemental accents, and readable silhouettes.
- Medieval fantasy architecture mixed with enchanted forests, floating ruins, ancient shrines, unusual creatures, luminous flora, and magical landmarks.
- Clear visual hierarchy during crowded fights: player attacks, enemy telegraphs, pickups, and hazards must remain readable.

## Rendering exploration for Godot 4.8

**PROPOSED rendering experiments:**

1. Create a custom spatial cel/toon shader with controllable shadow bands and material parameters.
2. Test an inverted-hull outline or another outline technique on one character before applying it globally.
3. Use hand-painted albedo, roughness, and emission maps where practical.
4. Use directional lighting and restrained fog/volumetric effects to establish atmosphere.
5. Keep VFX materials consistent with the graphic-novel language.
6. Profile performance before adopting expensive screen-space effects.

**Art acceptance test:** a graybox arena, one placeholder character, and one enemy should already read clearly under the intended lighting. Final art is not required for the first movement/combat milestone.

# 4. Core game loop and world structure

## Core loop

1. Choose a character and enter a region.
2. Explore paths and points of interest; discover encounters, treasure, secrets, and dungeon entrances.
3. Fight enemies using manual attacks, automatic weapons, summons, and abilities.
4. Collect experience and rewards; choose upgrades when leveling up.
5. Build synergies and evolve the character's appearance as the run develops.
6. Clear elite encounters and bosses; earn run rewards and unlock routes or rewards.
7. Return between runs with selected permanent unlocks and new content.

## Mixed world structure

The world is not a single flat survival arena. Regions combine explorable spaces, branching routes, combat arenas, optional encounters, dungeons, treasure, and boss spaces. A run can include open traversal and focused horde combat.

### First region: The Forgotten Wilds (working name)

- Ruined medieval settlement and forest paths.
- Abandoned buildings, enemy camps, and small points of interest.
- A small dungeon or crypt entrance.
- A central arena suitable for escalating enemy waves.
- A boss encounter that acts as a run milestone.

**Prototype constraint:** build one compact region with one main arena and a simple dungeon/side-area entrance. Do not build a large seamless world for Prototype 0.1.

# 5. Hybrid combat design

**LOCKED:** Combat is hybrid. The player manually controls a small set of high-agency actions while equipped weapons, summons, and passive effects contribute automatic damage or utility. The system must not become a piano of cooldowns.

## Combat layers

| Layer | Responsibility | Examples |
|---|---|---|
| Automatic attacks | Provide recurring build-driven offense without constant input. | Orbiting blades, floating skulls, auto-fired bolts, autonomous summons. |
| Manual combat | Give the player direct control and satisfying timing/positioning. | Primary weapon combo, optional heavy/charged attack, targeted spell. |
| Passives and synergies | Modify the player, weapons, summons, and combat rules. | Burn, lifesteal, projectile duplication, summon cap, critical effects. |

## Control philosophy

- Keep the initial control scheme small.
- Do not add multiple active hotbar abilities by default.
- A second manual action may be tested only if it improves combat without making the player manage too many buttons.
- Automatic weapons and passive effects should require no extra input.
- The player should spend most of their attention moving, positioning, choosing targets, and timing a few satisfying actions.

### Proposed PC input map (TUNABLE)

| Input | Action |
|---|---|
| WASD | Move |
| Mouse | Rotate free third-person camera |
| Left mouse | Primary attack |
| Q | One active/special ability |
| Space | Dodge |
| Shift | Sprint |
| Escape | Pause |

## Prototype combat kit: The Hollow

| Action | Prototype behavior |
|---|---|
| Primary sword | Three-hit manual combo; clear hit windows, recovery, and reliable hit detection. |
| Automatic weapon | One floating magical blade orbiting the player and damaging enemies on contact or with a simple periodic attack. |
| Active ability | Ground slam: manual activation, area damage, knockback, and cooldown. |
| Dodge | Short evasive movement with a clear cooldown. Whether it grants invulnerability is TBD. |
| Sprint | Movement speed modifier. Exact stamina behavior is TBD. |

## Combat quality requirements

- Attacks must not damage enemies through walls.
- Hit detection must be deterministic and independent of visual mesh bounds.
- Enemies must telegraph dangerous attacks clearly.
- Hit feedback must distinguish hit, block, stagger, and death.
- Automatic damage must not obscure the player's own actions.
- The player must be able to understand why damage happened.

# 6. Characters and identity

The initial archetypes below are a content direction, not a requirement to build all five in the first prototype. Every character has three identity anchors: **signature weapon, signature ability, and innate passive**. Most upgrade categories remain open to all characters.

| Character (working name) | Core identity | Possible build directions |
|---|---|---|
| **The Hollow** | Skeletal warrior; weapon-forward starting character. | Necromancer, Death Knight, Infernal Knight, Berserker, Bone Warrior. |
| **The Wraith** | Agile shadow/rogue identity. | Assassin, poison specialist, shadow dancer, critical specialist. |
| **The Seer** | Spellcaster and magic manipulator. | Fire, frost, lightning, arcane. |
| **The Gravekeeper** | Dedicated summoner/commander. | Skeleton army, spectral army, bone constructs, elite summons. |
| **The Outrider** | Ranged and tactical specialist. | Marksman, trapper, beastmaster, projectile specialist. |

**Character distinction rule:** overlapping build themes are allowed, but characters should approach them differently. For example, The Hollow might create temporary skeletons through combat triggers, while The Gravekeeper maintains and commands a larger army.

# 7. Character evolution

**LOCKED:** Hybrid evolution. Characters retain their recognizable identity, but major milestones add visible transformations. Evolution reflects the build the player actually created; it is not a forced class selection.

Evolution should be compositional. Fire and Necromancy together may produce flaming bone armor with spectral purple energy. Do not replace the entire character with an unrelated model. Preserve the original silhouette and recognizable features.

## Example evolution milestones

| Stage | Trigger (prototype target) | Visual direction |
|---|---|---|
| Base form | Run start | Original character silhouette, starting weapon, and equipment. |
| Awakening | Around level 5 (TUNABLE) | Build-related runes, armor accents, aura, weapon changes, or small accessories. |
| Ascended form | Around level 12 (TUNABLE) | More substantial armor/equipment transformation, stronger aura, and signature attack VFX. |

## Visual evolution implementation

- Keep a stable player gameplay root. Visual changes must not unexpectedly alter collision or movement.
- Use modular visual slots: armor, helmet, shoulders, accessories, weapon, and aura.
- Use material parameters, attachment scenes, particles, and alternate meshes for build expression.
- Separate gameplay tags from visual presentation. An `EvolutionComponent` reads build state and selects presentation layers.
- Support multiple simultaneous tags and define visual priority/blending rules when effects conflict.
- Provide a fallback appearance when no specialization is dominant.

# 8. Open build and upgrade system

**LOCKED:** Open build structure. Players can mix upgrades from multiple themes. Specializations are tags and synergies, not rigid skill trees or exclusive classes. Some upgrades may have prerequisites or equipment requirements, but a player should not be forced to commit to a single path.

## Initial specialization tags

| Tag | Mechanical themes | Example effects |
|---|---|---|
| Fire | Burn, ignition, explosions, heat. | Burning attacks, fire trails, explosive kills. |
| Necromancy | Summons, undead, souls. | Skeleton servants, summon damage, soul collection. |
| Frost | Slow, freeze, shatter, control. | Chill buildup, freeze, shatter damage. |
| Arcane | Projectiles, spell manipulation, energy. | Extra bolts, projectile speed, spell echoes. |
| Blood | Lifesteal, health exchange, sacrifice. | Heal on kill, spend health for power. |
| Martial | Weapons, heavy attacks, precision, criticals. | Sword shockwaves, heavy damage, critical effects. |

## Upgrade categories

| Category | Purpose | Example |
|---|---|---|
| Stat | Improve an existing attribute. | +10% attack speed, +15% health. |
| Weapon | Change an equipped weapon's behavior. | Sword attacks apply burn or create shockwaves. |
| Ability | Modify an active ability. | Ground slam creates ice spikes. |
| Transformative | Introduce a new mechanic. | Unlock a skeleton summon or convert an attack to fire. |

## Rarity and selection

**PROPOSED:** Common, Uncommon, Rare, Epic, and Legendary. On level-up, present three eligible choices. A player can choose any eligible option regardless of starting character or current specialization. Add reroll or skip only if playtesting shows it is needed; neither is locked.

## Upgrade definition fields

Each upgrade should define:

- Unique ID and display name.
- Short player-facing description and optional detailed tooltip.
- Rarity and one or more specialization tags.
- Effect definitions and target (player, weapon, ability, summon, enemy, or world).
- Prerequisites and exclusions, if any.
- Maximum stacks and stacking behavior.
- Optional visual unlocks or VFX parameters.
- Optional synergy contribution and UI icon.

## Example upgrade pool

| Upgrade | Tag/type | Effect concept |
|---|---|---|
| Sharpened Steel | Martial / Weapon | Increase sword damage. |
| Heavy Hands | Martial / Stat | Increase heavy attack damage. |
| Quick Recovery | Martial / Weapon | Reduce primary attack recovery. |
| Whirlwind | Arcane / Weapon | Increase orbiting blade speed. |
| Second Blade | Arcane / Weapon | Add another orbiting blade. |
| Bloodlust | Blood / Passive | Restore health on kills. |
| Iron Skin | Martial / Passive | Increase armor. |
| Explosive Impact | Fire / Ability | Ground slam creates a damaging explosion. |
| Extended Reach | Martial / Weapon | Increase sword reach. |
| Unstable Energy | Arcane / Ability | Dash strike creates a shockwave. |
| Bone Servant | Necromancy / Transformative | Summon a skeleton that attacks nearby enemies. |
| Grave Master | Necromancy / Passive | Increase summon damage. |
| Eternal Army | Necromancy / Passive | Increase summon limit. |
| Exploding Bones | Necromancy + Fire / Synergy | Summons explode on death. |
| Cold Blood | Frost / Passive | Increase damage against slowed enemies. |

## Synergies

Synergies are special interactions unlocked by collecting compatible upgrades or tags. They should reward experimentation, not require a fixed tree. Clearly communicate active and nearly completed synergies in the build UI.

| Synergy | Required themes | Effect concept |
|---|---|---|
| Burning Souls | Fire + Necromancy | Summons deal fire damage and explode on defeat, leaving burning ground. |
| Frozen Executioner | Frost + Martial | Heavy attacks against frozen enemies deal bonus damage and trigger a shatter burst. |

**Implementation rule:** use explicit data requirements (required tags, upgrade IDs, thresholds) rather than scattered hard-coded checks. Avoid accidental infinite loops between effects. Define trigger timing and stacking rules.

# 9. Run progression and permanent progression

Permanent progression should primarily unlock choices and content rather than create runaway numerical power. New ways to play are more valuable than mandatory long-term stat inflation.

| During a run | Between runs |
|---|---|
| Level up and choose upgrades. | Unlock characters and starting options. |
| Discover weapon/ability modifications. | Unlock regions, encounters, and content. |
| Build synergies. | Unlock cosmetics and visual variants. |
| Evolve character appearance. | Unlock additional upgrade content and challenges. |
| Defeat elites and bosses; collect run rewards. | Optional modest meta-progression, prioritizing variety over raw power. |

# 10. Enemies and encounter design

Enemy density should increase gradually as a run progresses. Begin with a modest count and profile performance before scaling toward large hordes. Every enemy must remain readable in the chosen art style.

| Enemy | Role | Behavior |
|---|---|---|
| Grunt | Basic melee enemy. | Approaches and performs a readable close-range attack. |
| Chaser | Fast pressure enemy. | Moves quickly and attempts to flank or surround the player. |
| Brute | Heavy threat. | Slow movement, high durability, and clearly telegraphed heavy attacks. |
| Prototype boss | Major encounter. | Distinct attack patterns, readable telegraphs, and at least one phase or escalation (PROPOSED). |

# 11. First playable prototype: Prototype 0.1

## Goal

Prove that one simple character can move, fight, combine automatic and manual attacks, gain upgrades, and create meaningfully different builds without requiring complicated controls. Prototype 0.1 is a vertical slice, not a content-complete game.

## Scope

| Area | Prototype scope |
|---|---|
| Playable character | The Hollow / skeletal warrior. |
| World | One compact Forgotten Wilds region with one arena and a simple side area or dungeon entrance. |
| Camera | Free third-person camera with collision handling. |
| Manual combat | Three-hit sword combo and one manual ground-slam ability. |
| Automatic combat | One orbiting magical blade. |
| Movement | WASD, sprint, dodge, and camera-relative movement. |
| Enemies | Grunt, Chaser, and Brute. |
| Boss | One basic boss encounter. |
| Upgrades | 15–20 initial upgrades, including Fire, Necromancy, Martial, and Blood themes. |
| Synergies | At least two functional synergies. |
| Evolution | Base form, one awakening milestone, and build-reactive visual effects for three build directions. |
| Run length | 10–15 minute test session (TUNABLE). |

## Prototype acceptance criteria

- Player movement and camera feel stable and responsive.
- Player can move, rotate camera, sprint, and dodge without animation or collision bugs.
- Primary combo registers hits reliably and respects attack timing/recovery.
- Ground slam damages and knocks back enemies in a readable area.
- Orbiting blade damages enemies without additional player input.
- Enemies can detect, approach, attack, take damage, die, and drop XP.
- Level-up offers three eligible upgrade choices and applies the selected effect.
- At least three builds are viable: summoning/necromancy, fire melee, and heavy martial/blood.
- At least two synergies activate and are communicated to the player.
- Visual evolution responds to build state without unexpectedly changing gameplay collision.
- One complete test run can be played from start through a boss encounter.

## Build order: keep the first playable small

1. Player movement and free camera in a graybox arena.
2. One enemy with health, approach behavior, and one telegraphed attack.
3. Sword combo and reliable hit detection.
4. One automatic orbiting weapon.
5. Ground slam and cooldown.
6. XP pickup, level-up flow, and a small upgrade pool.
7. Build tags and two synergies.
8. Additional enemy roles and a simple boss.
9. Build-reactive visual evolution.
10. One compact region dressing pass and audio/VFX polish.

Do not build the full roster, large world, or large upgrade library before the core loop is proven.

# 12. Godot 4.8 technical architecture

**Architecture direction:** modular scenes, reusable components, and data-driven Resources. Avoid a monolithic player script. Keep gameplay state and presentation separate. Use typed GDScript, clear naming, and small components with explicit responsibilities.

## Proposed player scene tree

```text
Player (CharacterBody3D)
├── CollisionShape3D
├── VisualRoot (Node3D)
│   ├── CharacterModel
│   ├── AnimationTree
│   ├── WeaponSocket (Node3D)
│   ├── ArmorSlots (Node3D)
│   ├── AuraEffects (Node3D)
│   └── TransformationEffects (Node3D)
├── CameraPivot (Node3D)
│   └── SpringArm3D
│       └── Camera3D
├── CombatComponent
├── WeaponController
├── AbilityController
├── StatsComponent
└── EvolutionComponent
```

## Component responsibilities

| Component | Responsibility |
|---|---|
| Player controller | Movement, gravity, facing, dodge/sprint state, and movement animation parameters. |
| Camera rig | Mouse look, pitch limits, camera collision, and follow smoothing. |
| Combat component | Attack requests, combo state, hit windows, and combat events. |
| Weapon controller | Equipped weapon instances and automatic weapon scheduling/behavior. |
| Ability controller | Active ability availability, cooldowns, and activation. |
| Stats component | Health, damage modifiers, armor, movement stats, and stat-change signals. |
| Upgrade manager | Eligibility, level-up choice generation, acquisition, and stack tracking. |
| Build/synergy manager | Active tags, upgrade ownership, and synergy detection. |
| Evolution component | Maps build state/milestones to visual attachments, materials, and effects. |
| Enemy AI | Sensing, navigation, telegraphs, attack execution, damage, and death. |
| Run manager | Run state, encounter pacing, XP, level, and reward flow. |

## Suggested project folders

```text
res://
  assets/
    characters/
    enemies/
    environments/
    weapons/
    textures/
    materials/
    audio/
    vfx/
  scenes/
    player/
    enemies/
    weapons/
    abilities/
    projectiles/
    pickups/
    arenas/
    dungeons/
    bosses/
    ui/
  scripts/
    player/
    combat/
    enemies/
    progression/
    world/
    managers/
  resources/
    characters/
    weapons/
    abilities/
    upgrades/
    synergies/
    evolutions/
  shaders/
  autoload/
```

## Resource-driven upgrade design

Create a custom `UpgradeDefinition` Resource (or equivalent typed data class) for each upgrade. The Resource describes identity, tags, rarity, prerequisites, stack limits, effect definitions, and optional presentation unlocks. Runtime systems interpret effect definitions and apply them to components. Avoid embedding all upgrade logic in a single giant `match` statement.

Start with a small set of reusable effect handlers:

- Stat modifier.
- Add weapon.
- Modify weapon.
- Modify ability.
- Summon.
- Add status effect.
- Unlock visual.

Add new effect types only when a real upgrade needs them. Keep effects inspectable and testable.

## Suggested data model concepts

- `CharacterDefinition`: identity, scene/model references, starting weapon, signature ability, innate passive, starting stats, and allowed cosmetic variants.
- `WeaponDefinition`: attack mode, damage, cadence, range, hit behavior, visual, and upgrade hooks.
- `AbilityDefinition`: cooldown, activation type, effect, targeting rules, and visual/audio references.
- `UpgradeDefinition`: tags, rarity, prerequisites, stack rules, and effect list.
- `SynergyDefinition`: requirements, effect payload, display data, and activation state.
- `EvolutionDefinition`: milestone, required build conditions, attachments/materials/VFX, and priority rules.

## Technical implementation cautions

- Use `CharacterBody3D` for the player controller and keep collision separate from visual meshes.
- Use `AnimationTree` for blend/state presentation once the animation set exists; do not let animation own core gameplay truth.
- Use signals/events for decoupled notifications such as health changed, enemy died, XP gained, upgrade acquired, and synergy activated.
- Use Resources as definitions, not mutable per-run state. Store runtime stacks and run-specific values in runtime objects.
- Define collision layers/masks deliberately for world, player, enemies, hurtboxes, hitboxes, projectiles, and pickups.
- Do not assume a visual mesh's bounds are a good combat hitbox. Use dedicated shapes/areas and clear active windows.
- Use object pooling only if profiling shows spawn/despawn cost is a real bottleneck.
- Test camera collision and player motion before adding large enemy counts.
- Check Godot 4.8 class/property/method availability when uncertain; do not rely on memory from older Godot versions.

# 13. Development roadmap

| Milestone | Deliverable | Exit condition |
|---|---|---|
| 1. Player foundation | `CharacterBody3D` movement, free camera, sprint/dodge, graybox arena. | Movement and camera feel reliable; no major collision/animation bugs. |
| 2. Combat foundation | Sword combo, hit detection, enemy health, and basic enemy AI. | One enemy can be fought and defeated consistently. |
| 3. Hybrid combat | Orbiting weapon and ground slam. | Manual and automatic damage work together clearly. |
| 4. Progression foundation | XP, level-up UI, Resource-driven upgrades, and runtime effects. | A chosen upgrade changes gameplay correctly. |
| 5. Open builds | Tags, prerequisites, stacking, synergy detection, and build summary. | Three distinct builds work from the same character. |
| 6. Evolution | Milestone tracking and modular visual changes. | Visuals respond to builds and preserve character identity. |
| 7. World slice | Forgotten Wilds arena, side area, enemy waves, and boss. | One complete short run is playable. |
| 8. Art/polish | Shader, outlines, materials, VFX, audio, and UI refinement. | The prototype communicates the target visual identity. |

# 14. Open questions and decisions not yet locked

These items remain open until the developer explicitly decides or playtesting provides evidence:

- Final game title and lore premise.
- Single-player only versus possible co-op/multiplayer.
- Run structure: fully procedural, authored region routes, or a hybrid of both.
- Exact run duration, map size, and number of stages per run.
- Whether dodge grants invulnerability and whether sprint uses stamina.
- Whether primary weapon is always manually controlled or some character weapons can auto-attack.
- Exact number of active abilities available to the player.
- Final character roster and which characters ship first.
- Whether characters are unlocked through story, challenges, currency, or other methods.
- How dominant build tags are calculated for evolution visuals, including mixed-build tie handling.
- Permanent meta-progression depth and economy.
- Final rarity odds, upgrade weights, stack limits, and balance values.
- Final rendering pipeline, outline method, and target performance budget.

# 15. Instructions for an LLM working on this project

Treat this document as the current design authority. Follow these rules when proposing or implementing features:

1. Preserve all LOCKED decisions unless the developer explicitly changes them.
2. Clearly label new ideas as PROPOSED; do not present them as already approved.
3. Do not silently expand scope. Prefer the smallest implementation that supports the prototype.
4. Prioritize simple player controls and deep build interactions over adding more buttons.
5. Keep character identity while allowing build-driven visual evolution.
6. Keep builds open; use tags, prerequisites, and synergies instead of rigid exclusive class trees.
7. Use **Godot 4.8-compatible** GDScript and APIs. Verify version-specific APIs when uncertain.
8. When the developer asks for a full script, provide complete, copy-pasteable scripts rather than fragments.
9. Use clean, beginner-readable code, typed variables where useful, clear naming, and small responsibilities.
10. Avoid C-style ternary expressions in GDScript; use explicit `if/else`.
11. Explain the exact node hierarchy, node names, input actions, and Inspector configuration required by code.
12. Do not invent asset paths, node paths, animation names, or Resource properties. Ask for the scene tree or asset details if they are necessary.
13. Keep gameplay logic independent from visual effects and animation wherever practical.
14. After code changes, explain what changed, how to install it, and how to test it.
15. When debugging, identify the likely root cause and request the exact error or relevant scene tree when needed; do not rewrite unrelated systems.

# 16. Immediate next task: Milestone 1

Create a Godot 4.8 third-person player foundation in a graybox test arena. Implement `CharacterBody3D` movement, camera-relative WASD movement, gravity, sprint, dodge, and a free mouse-look camera with sensible pitch limits and collision handling. Use placeholder geometry. Do not implement the full upgrade system, all characters, or final shaders yet.

## First task acceptance checklist

- [ ] Create the project folders and a minimal test scene.
- [ ] Create `Player (CharacterBody3D)` with `CollisionShape3D` and a placeholder `VisualRoot`.
- [ ] Create `CameraPivot → SpringArm3D → Camera3D`.
- [ ] Configure input actions and document their names.
- [ ] Implement camera-relative movement and gravity.
- [ ] Implement sprint and dodge with tunable exported values.
- [ ] Ensure camera mouse capture/release works and the camera does not clip through walls.
- [ ] Test slopes, steps, ledges, and collisions in a graybox arena.
- [ ] Keep movement code independent of final animations so `AnimationTree` can be added later.

---

## Appendix A — Quick reference for future implementation chats

**Game:** Project Everfall, a magical medieval fantasy 3D action roguelite.  
**Engine:** Godot 4.8.  
**Camera:** Free third-person.  
**Combat:** Hybrid — automatic weapons/effects + a small number of manual actions + passives.  
**World:** Mixed — explorable regions, arenas, dungeons, secrets, and bosses.  
**Visual identity:** Original stylized 3D graphic-novel fantasy; painterly surfaces, controlled outlines, expressive characters, magical lighting, colorful atmosphere.  
**Builds:** Open upgrade pool; combine Fire, Necromancy, Frost, Arcane, Blood, Martial, and future tags.  
**Evolution:** Hybrid and build-reactive; preserve character identity while adding modular visual changes.  
**Prototype:** The Hollow, Forgotten Wilds graybox/region, sword combo, orbiting blade, ground slam, three enemy types, one boss, 15–20 upgrades, two synergies.  
**First task:** Player movement and free third-person camera in a graybox arena.

**End of Project Everfall GDD — Version 1.2**
