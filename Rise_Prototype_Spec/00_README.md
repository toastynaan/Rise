# RISE — Prototype Spec

**Version:** 1.0 · **Date:** 20 December 2026 · **Engine:** Godot 4.8 · **Project folder:** `rise_v2/`

This pack is the build authority for the prototype. Where it disagrees with `Rise_Design_Document/` (the vision pack), this pack wins. The vision pack stays unedited as the long-term direction.

## Read in this order

1. `00_README.md` — decisions and what changed from the vision pack.
2. `01_PLAYER_CAMERA_CONTROLS.md` — movement, camera, inputs, manual skills.
3. `02_FLOOR_CLOCK_AND_ENEMIES.md` — story frame, floor flow, raid clock, enemies, guardian.
4. `03_ABILITIES_CLASSES_AND_PROGRESSION.md` — abilities, cards, classes, attributes.
5. `04_HORDE_GORE_AND_DESTRUCTION_TECH.md` — how 300+ enemies, ragdolls, slicing, blood and breakable walls work.
6. `05_MILESTONES.md` — M0, M1, M2 scope and exit criteria.
7. `06_CORE_SYSTEM.md` — the agreed next design: schools, Fusions, ability and class tiers, attributes, items, five floors. Not built yet. It wins over docs 00 to 05 where they disagree.
8. `07_SCHOOL_CATALOG.md` — every school's abilities, classes and Fusions, designed one school at a time. In progress.
9. `08_BUILD_WAVES.md` — what is built, wave by wave, and what was simplified.
10. `09_CLASS_LADDER.md` — how classes, passives and ability tiers work. It wins over doc 06 where they disagree.
11. `10_MOVE_BOOK.md` — every attack: what it does and how it looks.
12. `11_BUILD_SYSTEM.md` — stats, formulas, grades, passives, trophies and experience. Built, and balanced with bot runs only. It wins over docs 06 and 09 where they disagree.
13. `12_FOREST_WORLD.md` — the first world: the map, hills and sliding, places to find, gates and adventurers. It wins over docs 00, 02 and 06 on the direction of travel and the story.
14. `13_DESIGN_PRINCIPLES.md` — the designer's rules for goals, levels and game feel. Every design is checked against it.
15. `14_ART_STYLE.md` — the look: Hades II and three pictures, as seven rules. For everything the player sees.
16. `15_LEVEL_DESIGN.md` — bringing the forest to a finished standard. To build.
17. `16_CHARACTERS.md` — the enemy list, the Seal Warden and the rivals: how each looks, moves, fights and dies. To build.

## The game in one paragraph

Rise is a third-person horde-survival roguelite in the style of Megabonk, with destructible walls and bloody body slicing. You are teleported to the top of a dungeon. Each floor is its own world. You go down, floor by floor, to take the dungeon core at the bottom. Other adventurers want it too, alone and in teams, and they fight the dungeon, each other and you. Attacks are automatic. You move, jump, pick upgrades and fire one or two class skills by hand. You start weak and become terrifying, and the dungeon keeps getting harder.

## Decisions at a glance

| Area | Decision |
|---|---|
| Reference | Megabonk for moment-to-moment play. Added: breakable walls, slicing, ragdolls, blood. |
| Camera | Third-person, mouse look. |
| Combat | Automatic abilities. One manual class skill on left mouse. |
| Base movement | Run, jump and slide. A slide gains speed downhill and loses it on the flat (doc 12). No sprint. No dodge by default. |
| Evasion | Comes from the build. It sits in a separate movement slot (Shift). |
| Direction of travel | Down. The run starts at the top and ends at the dungeon core (doc 12). |
| Floor shape | One compact open dungeon floor with continuous spawns and things to seek out. Handcrafted graybox for the prototype. Three floors share it since the formula pass. |
| Floor length | 10 minutes. Extend to 15 only if play shows it helps. |
| Floor clock | A raid clock. At zero the floor collapses. |
| Floor exit | Kill the floor guardian to open the way down. |
| Enemies | Dungeon spawns are the swarm. Adventurers are fewer, smarter and act as mini-bosses. In the forest adventurers also fight the swarm and each other (doc 12). |
| Horde size | Starts small. 300 or more at peak. Tech target is 500 at 60 fps on the dev Mac. |
| Corpses | Do not persist. Blood stays. Pieces fade. |
| Destruction | Marked wall sections break into chunks. Heavy hits break them. |
| Progression | Level-up cards give abilities, ability upgrades and behaviour passives. No plain stat cards. Abilities grow in small random steps, take one of two forms at level 6, and cards can be rerolled or banished. |
| Difficulty | Enemies are replaced more than inflated: each floor brings tougher types, and old types stay weak. See docs 02 and 03. |
| Stats | Four attributes: Might, Vitality, Agility, Spirit. |
| Classes | LitRPG classes replace school mastery, awakenings and pairings. |
| Levels | One about every 30–40 seconds. 15–20 per floor. |
| Summons (M2) | 30–50 at the end of a run. Re-raised with Souls gained from kills. |
| Art | Primitive mannequins and graybox. Art comes after the mechanics work. |
| Input | Mouse and keyboard first. Controller later. |
| Old project | `rise/` (Project Everfall) is abandoned. Small pieces are ported. |

## What this pack overrides in the vision pack

| Vision pack says | Prototype spec says |
|---|---|
| Top-down or elevated camera (doc 07) | Third-person mouse look. |
| No manual casting (docs 01, 03) | One manual class skill. Everything else is automatic. |
| Player climbs out (doc 02) | Player goes down, since 26 December 2026 (doc 12). |
| Dash or evade in the base kit (doc 08) | Jump only. Evasion is a movement-slot skill from the build. |
| School mastery stages, awakenings and pairing unlocks as separate systems (docs 02, 04, 05) | One class system. See doc 03. |
| 25–40 levels across six floors (doc 02) | About 21 levels on floor 1 and 11 on each floor after. |
| Stat upgrades on level-up cards (doc 02) | Stats come from class growth and free points. |
| Corpses and bones as Force ammunition (docs 03, 05) | No persistent corpses. Force throws live enemies and wall chunks. Grave Warlord is redesigned in M2. |
| Blade cuts tagged props (doc 04) | Destruction is about walls. Only heavy hits and the Blade manual skill break them. |
| "Undead Sword Monarch" names both a pairing and a triple (doc 05) | The Necromancy + Blade class is "Deathblade". The triple keeps "Undead Sword Monarch". |
| "Soul Monarch" names both a school title and a pairing (docs 04, 05) | Soul is built (schools pass). Its starter class is "Soulreaper". The pairing has no class yet. |
| Five abilities per school (doc 04) | Three or four per school. |
| Eight schools (doc 04) | Nine. The designer added Ki, a school of punches (doc 03). |
| All 28 pairings and six triples (doc 05) | A run draws on three schools at most. Statuses carry the cross-school play for now: Frozen, Shocked and Corrupted profit every school, and fire with frost is a Thermal Shock. Pairing classes exist only for Blade, Force and Necromancy. |
| First slice: Necromancy, Force, Blade (docs 00, 08) | M1 is Blade and Force. Necromancy arrives in M2. |
| Sanctuary hub, meta-currency, relics, merchant, shrines (docs 02, 06) | Out of the prototype. Chests and one elite are in M2. |

## Open items

These were chosen by the developer agent and can be changed by the designer at any time.

- Breakable walls are marked sections only (doc 04).
- Swarm enemies can climb onto platforms after a short delay (doc 02).
- The first ability is picked from three offered by the core, each from a different random school (doc 03).
- Souls are shared by Necromancy and Soul (doc 03).
- Ki pass choices, each marked in doc 03: the three Ki abilities and the Ruptured status, the three abilities that fill gaps, the six class skills and their numbers, the six status passives, the Monk.
- Schools pass choices, each marked in doc 03: three schools a run, which three abilities each elemental school got, the six statuses and their numbers, the thirty forms, the five starter classes.
- The Hades II colour weighting given for Everfall is not carried over. Art direction is decided when art starts.
- Formula pass choices, each marked in its doc: three floors on one layout, the enemy tiers and their numbers (doc 02), the eighteen forms, reroll and banish counts, rarity by floor, a free point every second level (doc 03).
- M2 choices made while building, each marked in its doc: what rarity gives and what a chest holds (doc 03), Soul income (doc 03), the Volatile as the one elite (doc 02), who arrives at 4:30 and 2:00 (doc 02), health growth (doc 02).
- M1 tuning made while building, each marked in its doc: the XP curve (doc 03), the Severer's perk (doc 03), spawn speed and health growth (doc 02), the grace period after a hit (doc 01).
