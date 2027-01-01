# Schools and their moves

One folder for each school, one folder for each move. Everything a move is made of is in its folder: its numbers, what it does, and what it looks like.

```text
schools/
└── fire/
    └── fireball/
        ├── fireball.tres            numbers, upgrades, tiers and forms
        ├── fireball.gd              what it does: whom it aims at, what its burst sets off
        ├── fireball_shot.gd         how it flies, and what it bursts on
        ├── fireball_preview.tscn    the move alone on a small stage. Press F6
        ├── forms/                   what its Legendary and Fusion forms add
        └── look/                    what it looks like. Nothing here changes the game
            ├── fireball_look.tscn     the ball itself: glowing body and hot air
            ├── fireball_trail.tscn    what it sheds: lumps and smoke, chunks on ropes, flakes
            ├── fireball_impact.tscn   the burst
            ├── *.gdshader             how each part is painted
            └── *.gdshaderinc          what those share: the fire colours, the plates, and how shed pieces move
```

## I want to change…

| …this | Open | Where |
|---|---|---|
| Damage, cooldown, speed, size, range | `fireball.tres` | `base_values` |
| What a card raises, and by how much | `fireball.tres` | `upgrades` |
| The text or numbers of a form | `fireball.tres` | `milestones` |
| Whom it aims at | `fireball.tres` | `aim`: 0 the nearest, 1 the thickest group, 2 at random |
| How far it flies on when it misses | `fireball.gd` | `_FLIES_PAST` |
| What its burst sets off | `fireball.gd` | `burst()` |
| How thin and long it is drawn | `look/fireball_look.tscn` | `thin` and `long` on the top node |
| Its shape, plates and cracks, the hot air | `look/fireball_look.tscn` | click a part, then its material in the Inspector |
| The fire colours | `look/shed.gdshaderinc` | `fire_color()`. Everything uses it |
| How much it sheds | `look/fireball_look.tscn` | `cinder_gap`, `ropes_a_second`, `flecks_a_second` on the top node |
| How shed pieces fly: drag, weight, how long they live | `look/fireball_trail.tscn` | the three nodes |
| When lumps turn to rust and smoke | `look/fireball_trail.tscn` | the material of `Cinders` |
| How the burst looks, and how long it takes | `look/fireball_impact.tscn` | the top node, and the materials |

`fireball_look.tscn` burns in the editor, so you see a change to the body at once. What it sheds needs real flight. To see that, and the burst, open `fireball_preview.tscn` and press F6:

| Key | Does |
|---|---|
| 1, 2, 3 | Size: first pick, a few upgrades, Great Fireball |
| C | Camera: from the side, from behind, riding along |
| B | Background: sunny grass or dark cave. Check both |
| S | Slow motion |
| Space | Shoot now |

## Making a new move

1. Copy the folder of the move that is most like yours, and rename its files and `class_name`s.
2. Give the `.tres` a new `id`, and add it to `resources/abilities/ability_pool.tres`. Cards and menus find it there.
3. Make it work first, with plain shapes. Then paint it in `look/`.
4. Add it to the test of its school, for example `tests/test_fire.gd`.

**Keep the two halves apart.** Scripts outside `look/` decide what happens. Scripts inside `look/` only show it. You can then repaint a move without breaking it.

A move is finished when all of these are true:
- It has a job that no other move of its school has.
- You can name it from its outline alone, without its colour.
- It has a sound and a mark on the ground of its own.
- You can see each upgrade, not only read it on a card.
- It reads on sunny grass and in the dark.

## Where the other moves are

Moves come here one at a time, as each is redone. Until then they are in the old places:

| Part | Old place |
|---|---|
| Numbers | `resources/abilities/<move>.tres` |
| What it does | `scripts/abilities/<school>/<move>.gd` |
| What it launches, with its look | `scripts/attacks/` |
| What all moves of a school share | `scripts/<school>/` |

| Fire | Here? | Name in the files |
|---|---|---|
| Fireball | Yes | `fireball` |
| Fire Ring and Fireburst | Not yet. Today they are one move | `flame_nova` |
| Flame Strike | Not yet | `fire_pillar` |
| Burning Ground | Not yet | `inferno` |
| Flame Trail | Not yet | `cinder_trail` |
| Ember Shot, Flame Wave, and the rest of the twelve | Not built | |
