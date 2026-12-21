# 05 — Combinations and Evolutions

## Combination philosophy

A pairing should change how powers behave together. It should not be a generic damage bonus. Combinations are automatic once the player meets their requirements; no extra button presses are required.

Three interaction layers:
1. **Passive interaction:** a status or element reacts to another (Frozen + Fire → Thermal Shock).
2. **Ability interaction:** one ability changes the behavior or targeting of another (Gravity Well gathers enemies for Fireball).
3. **Signature evolution:** a rare transformation that changes the build's identity.

A pairing should require meaningful investment in both schools and at least one compatible ability from each. Avoid rigid exact upgrade sequences.

## All 28 two-school pairings

### Necromancy pairings

| Schools | Name | Behavior |
|---|---|---|
| Necromancy + Force | Grave Warlord | Telekinetic undead, lifted corpses and bones, thrown remains, orbiting bone ammunition. |
| Necromancy + Fire | Infernal Legion | Fire-infused undead, burning attacks, fallen summons explode into fire. |
| Necromancy + Frost | Frozen Legion | Ice-armored undead, freezing attacks, fallen summons create frost bursts. |
| Necromancy + Lightning | Storm Legion | Electrically charged undead; lightning chains through summons and enemies. |
| Necromancy + Void | Rift Summoner | Undead emerge through portals and teleport toward enemy clusters. |
| Necromancy + Blade | Undead Sword Monarch | Elite undead wield spectral weapons; army launches synchronized blade barrages. |
| Necromancy + Soul | Soul Monarch | Defeated enemies release souls that strengthen, heal, or evolve summons. |

### Force pairings

| Schools | Name | Behavior |
|---|---|---|
| Force + Fire | Kinetic Inferno | Gravity gathers enemies while fireballs orbit or bombard the group. |
| Force + Frost | Glacial Cataclysm | Ice structures and frozen enemies become telekinetic projectiles. |
| Force + Lightning | Storm Emperor | Gravity clusters enemies for chain lightning and electrical overload. |
| Force + Void | Singularity Mage | Gravity wells collapse into singularities that pull and crush. |
| Force + Blade | Sword Emperor | Floating weapons are controlled telekinetically and launched in barrages. |
| Force + Soul | Psychic Devourer | Souls are lifted and compressed into psychic projectiles or a soul singularity. |

### Fire pairings

| Schools | Name | Behavior |
|---|---|---|
| Fire + Frost | Elemental Cataclysm | Thermal shockwaves, steam bursts, and explosive shatters. |
| Fire + Lightning | Plasma Overload | Fire attacks become electrically charged and create plasma bursts. |
| Fire + Void | Hellgate | Fire attacks travel through portals and emerge from multiple locations. |
| Fire + Blade | Infernal Swordsman | Flaming cutting waves leave burning trails and explosive wounds. |
| Fire + Soul | Soulflame | Consumed souls fuel stronger fire attacks and soulfire explosions. |

### Frost pairings

| Schools | Name | Behavior |
|---|---|---|
| Frost + Lightning | Absolute Zero | Frozen enemies conduct lightning; electrical hits shatter frozen targets. |
| Frost + Void | Frozen Dimension | Void zones trap enemies in spatial pockets and freeze them. |
| Frost + Blade | Glacial Executioner | Blades freeze targets before shattering them with follow-up cuts. |
| Frost + Soul | Spirit of Winter | Soul-powered spirits drain and slow enemies, leaving frost effects. |

### Lightning pairings

| Schools | Name | Behavior |
|---|---|---|
| Lightning + Void | Dimensional Storm | Lightning passes through portals and strikes from unexpected directions. |
| Lightning + Blade | Thunder Executioner | Fast slashes release electrical arcs through each cut. |
| Lightning + Soul | Spirit Storm | Collected souls become electrical ammunition that chains between enemies. |

### Void pairings

| Schools | Name | Behavior |
|---|---|---|
| Void + Blade | Dimensional Executioner | Slashes travel through portals and converge on marked enemy groups. |
| Void + Soul | Devouring Abyss | Singularities consume souls and grow stronger as they absorb energy. |

### Blade + Soul

| Schools | Name | Behavior |
|---|---|---|
| Blade + Soul | Reaper Sovereign | Soul-powered spectral blades mark targets; executions feed soul energy back to the player. |

## Six initial triple-school signature evolutions

Triple evolutions should be rare and build-defining. Start with six; add more only after the two-school system is fun.

| Schools | Evolution | Behavior |
|---|---|---|
| Necromancy + Force + Blade | Undead Sword Monarch | Weapon-wielding undead use telekinetic blades and synchronized barrages. |
| Necromancy + Fire + Soul | Phoenix Necromancer | Souls fuel burning undead; fallen summons explode and can return stronger. |
| Force + Fire + Void | World Annihilator | Gravity gathers enemies into rifts that erupt in huge explosions. |
| Force + Frost + Lightning | Absolute Storm | Frozen enemies are suspended and struck by linked lightning. |
| Blade + Void + Soul | Reaper of Dimensions | Dimensional slashes harvest souls and trigger follow-up cuts. |
| Necromancy + Void + Soul | Eternal Abyss | Souls fuel summons that emerge through portals; deaths feed the cycle. |

## Interaction examples

### Grave Warlord
1. Gravity Well pulls enemies and eligible corpses into a cluster.
2. Necromancy summons attack the cluster.
3. Telekinetic Grasp or an automatic corpse-launch effect throws nearby remains.
4. Thrown remains deal impact damage and can trigger a bone burst.
5. The interaction has a cooldown and cannot recursively generate more throws from its own impact.

### Sword Emperor
1. Blade Orbit creates a rotating weapon set.
2. Force modifies weapon movement and targeting.
3. Weapons can be launched toward a cluster or held as a defensive orbit.
4. A higher mastery stage adds synchronized multi-angle attacks.

### Elemental Cataclysm
1. Frost applies Frozen or Chilled.
2. Fire hits a frozen target.
3. Thermal Shock deals burst damage and shatters the frozen state.
4. The burst can affect nearby enemies once, but cannot retrigger itself indefinitely.

## Interaction implementation rules

Every interaction needs:
- A clear trigger event.
- Eligible source and target tags.
- A cooldown or one-shot rule.
- A maximum chain depth.
- A readable visual cue.
- A defined damage and status result.
- A performance budget.

Do not continuously compare every school with every enemy. Use event-driven checks when an ability hits, a status is applied, an enemy dies, or an object changes state.
