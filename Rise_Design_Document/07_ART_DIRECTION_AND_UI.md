# 07 — Art Direction, Color, and UI

## Visual identity

**Direction:** dark fantasy with painterly, high-contrast magical spectacle. The world is ancient, oppressive, and tactile; magic is luminous, graphic, and readable. The tone should feel like a blend of atmospheric dark fantasy, expressive anime-scale power, and premium action-game effects.

Avoid generic grey-brown realism. The world should have strong silhouettes, deliberate color grouping, and distinct material identities.

## Art pillars

1. **Dark world, bright powers:** environments stay relatively restrained so spell colors read instantly.
2. **Strong silhouettes:** enemies and summons must remain identifiable in a crowded horde.
3. **Material contrast:** stone, bone, metal, ice, ash, and magical energy should look and react differently.
4. **Escalating spectacle:** effects grow in scale and complexity as mastery rises, but retain readable centers and edges.
5. **Cohesive stylization:** use consistent proportions, lighting, roughness, and outline treatment across assets.

## Palette

Use these as a starting palette. Colors are design tokens, not a requirement that every asset use every color.

### Global palette

| Token | Hex | Use |
|---|---|---|
| Abyss | `#101018` | Deep background, shadow, UI base |
| Charcoal | `#1C1D27` | Stone shadow, panels |
| Slate | `#343746` | Secondary stone and UI surfaces |
| Bone | `#D8D0BE` | Skeletons, text highlights, pale stone |
| Ash | `#8C8B91` | Secondary text, dust, worn metal |
| Ember | `#F07836` | Fire accent, danger |
| Gold | `#D9AE55` | Legendary, relic highlights |
| Arcane Violet | `#9A6BDB` | Void / rare magic accent |
| Spectral Cyan | `#68C9D6` | Soul / frost highlight |
| Blood Red | `#B8444E` | Curses, elite danger, damage |

### School colors

| School | Primary | Secondary | Visual cue |
|---|---|---|---|
| Necromancy | `#8B6BCB` | `#34264E` | Violet shadow, bone ivory |
| Force | `#D9B96E` | `#6E8DAA` | Pale gold pressure rings, blue-grey debris |
| Fire | `#F07836` | `#F4C15D` | Orange flame with bright yellow core |
| Frost | `#79C9E8` | `#D8F3F7` | Cyan ice, pale white edges |
| Lightning | `#E6D66A` | `#7D8DDE` | Electric yellow with blue-violet arcs |
| Void | `#6C4BA8` | `#171323` | Deep purple, near-black distortion |
| Blade | `#D7DCE8` | `#9A6BDB` | White-silver cuts with violet afterimage |
| Soul | `#65C9B8` | `#B6F0D9` | Mint-cyan spirits and translucent glow |

### UI rarity colors

| Rarity | Color |
|---|---|
| Common | `#A8A8A8` |
| Uncommon | `#68B77B` |
| Rare | `#5A9BD5` |
| Epic | `#A477D6` |
| Legendary | `#D9AE55` |

Do not use rarity color as the only indicator. Pair it with an icon, label, border treatment, and sound.

## Environment art

### Forgotten Crypt
- Dark limestone, cracked tomb slabs, bone piles, old bronze, faded cloth.
- Violet necromantic glow should be localized to runes, portals, and summon effects.
- Palette: `#171820`, `#55515A`, `#B5AA98`, `#8B6BCB`.

### Burning Depths
- Blackened masonry, scorched iron, lava seams, ash drifts.
- Fire should illuminate nearby surfaces with warm bounce light.
- Palette: `#211715`, `#663326`, `#F07836`, `#F4C15D`.

### Frozen Catacombs
- Dark blue stone, translucent ice, frost buildup, pale mist.
- Keep ice highlights bright and edges readable.
- Palette: `#17232C`, `#416A7D`, `#79C9E8`, `#D8F3F7`.

### Storm Citadel
- Weathered pale stone, conductive metal, floating architecture, storm clouds.
- Use sharp yellow-blue lightning accents.
- Palette: `#252A38`, `#7C8796`, `#E6D66A`, `#7D8DDE`.

### Abyssal Realm
- Broken geometry, impossible arches, void seams, drifting fragments.
- Keep silhouettes clean; do not make the entire screen purple noise.
- Palette: `#100E18`, `#30233F`, `#6C4BA8`, `#B6A0E0`.

### Throne of the Fallen
- Mixed materials from previous floors, monumental scale, ruined royal architecture.
- Let the player's build colors become the strongest moving accents.
- Palette: global darks with restrained gold and school-color highlights.

## Character and enemy direction

- Player silhouette should be readable from a top-down or elevated camera.
- Use a strong cloak/armor silhouette and a clear head/weapon read.
- Summons should have distinct silhouettes: warrior, archer, assassin, knight, beast, wraith, golem, lich, commander.
- Swarm enemies can share a base rig and material variants; elites need distinct silhouettes and effects.
- Avoid tiny details that disappear at gameplay camera distance.

## VFX language

- Fire: broad, turbulent shapes; bright core, darker smoke edge.
- Frost: crystalline silhouettes, sharp shards, restrained fog.
- Lightning: thin branching paths with short bright flashes.
- Void: distortion rings, dark centers, edge refraction, debris drift.
- Blade: very fast high-contrast cut lines; minimal lingering clutter.
- Force: visible pressure rings, debris arcs, directional motion.
- Necromancy: violet-black energy, bone fragments, shadow trails.
- Soul: translucent wisps, flowing ribbons, bright cores.

Every effect should communicate its danger radius, direction, and timing. Large attacks need a clear center and boundary.

## Camera and impact

- Use restrained camera shake for normal hits and stronger shake for heavy impacts.
- Hit-stop should be brief and reserved for meaningful hits.
- Use knockback, stagger, particles, sound, and animation together.
- Avoid constant screen shake or bloom; spectacle needs contrast and quiet moments.

## UI direction

- Dark charcoal panels with restrained texture.
- Bone-white primary text; ash-grey secondary text.
- School colors appear as accents, not full-screen backgrounds.
- Level-up choices should be readable in under a second.
- Show ability name, school, rarity, concise behavior, and key stat change.
- Keep the battlefield visible behind upgrade UI where possible, but pause or slow combat to protect decision readability.
- Show interaction discoveries with a brief, distinct banner and a small visual explanation.
- Health, XP, floor timer, and threat cues must remain legible amid effects.

## Image board files

The `images/` folder contains original SVG boards:
- `rise_moodboard.svg` — overall world and atmosphere direction.
- `school_palette.svg` — school colors and identity.
- `ui_direction.svg` — interface and rarity treatment.

These are visual direction aids. Replace or supplement them with production concept art as the project develops.
