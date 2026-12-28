# 14. Art style

**Date:** 28 December 2026 · **For:** every chat that makes something the player sees: levels, characters, UI and effects.

**The designer's direction:** like Hades II, and like the three pictures below. Doc 07 of the vision pack still sets the colours of the schools and rarities. Where the two disagree on mood or shapes, this page wins.

The rules below are the developer agent's reading of the pictures. The designer can change any of them.

## The pictures

| Picture | What to take from it |
|---|---|
| [Ruin with pools of light](references/style_01_ruin_light_pools.png) | Flat painted shapes. Light falls on the floor in patches with hard edges. Small glowing butterflies and flowers. |
| [Night forests](references/style_02_night_forests.png) | Nearly black trees in front of bright, coloured mist. Two colours of light in one view. One bright figure on a calm background. |
| [Cave with two lights](references/style_03_cave_two_lights.png) | Huge simple shapes. Cold light far away, warm light where you should go. |

Take the ideas. Never copy a character, a place or a composition from another game.

## Seven rules

1. **Big flat shapes.** A rock is a few clean planes. No fine speckle, no realistic dirt.
2. **Dark in front, bright behind.** Trees and rocks close by are nearly black. The mist behind them carries the colour, so every outline is easy to read.
3. **Two lights in every view.** Cold light is the world. Warm light is where to go. This is how the level guides in secret (principle 5).
4. **Light has edges.** Sun and moon fall in patches with a clear border, not a soft blur.
5. **Small living lights.** Butterflies, fireflies, pale flowers. Few and tiny.
6. **The player and danger are read first.** The ground stays calm and dark. The player is the clearest figure on screen. One colour means danger and is used for nothing else.
7. **Shadows are ink.** On characters, shadow is one dark, sharp shape, as in Hades II. No thick outline around every enemy: with 400 of them it turns to noise.

## The mood of each world

| World | Cold light | Warm light | Darks |
|---|---|---|---|
| 1. Forest at night | Teal and blue mist, violet in the distance | Gold and coral | Blue-black |
| 2. Caves (proposed) | Pale turquoise | Burning orange rock | Charcoal |
| 3. Crypt (proposed) | Moon-grey and green | Candle yellow | Brown-black |

## Limits

- 400 enemies at 60 fps or better.
- Spell effects are the brightest thing on screen after the player. A level that glows everywhere hides them.
- Blood must stay readable on the ground.

## The style in the UI

Built on 28 December 2026. The colours are constants in `rise_v2/scripts/ui/ui_kit.gd`. Use them from there.

| Constant | Hex | Means |
|---|---|---|
| `INK` | `#0A101B` | What everything lies on. Rule 7. |
| `COLD` | `#7FB8C9` | The interface itself. |
| `GOLD` | `#F4C566` | "Go here" or "pick this": the way down, chests, points to spend, the card under the mouse. |
| `DANGER` | `#FF2E86` | "This can kill you", and nothing else: enemies on the map, boss bars, low health, the last minute, the collapse. |

- Shapes are flat planes with cut corners. No outlines, no gradients. The small shape that repeats is a diamond.
- A shadow is one hard shape. A patch of light has a slanted, hard edge.
- Text over the game lies on a strip of ink, so it can be read on bright mist. In code: `UiKit.label()` for text on ink, `strip()` or `outlined()` for text right on top of the game.

## Still open

- **Being hit.** A magenta border closed in from the screen edges. The designer found it too much, so it is off for now (`shows_edge` in `scripts/ui/hurt_flash.gd`). To come back to.
- **The danger colour.** The UI chat chose hot magenta, `#FF2E86`, and the UI uses it. The designer has not confirmed it yet. It is changed in one place, `UiKit.DANGER`. Not done: the warning marks on the ground are still red (`scripts/feedback/telegraph.gd`, `scripts/enemies/shockwave_ring.gd`) and should use the same constant.
- **Plasma.** The beams of this Fusion (Fire and Lightning) are orange and magenta (`shaders/plasma_beam.gdshader`). That clashes with the danger colour, so they need another second colour.
