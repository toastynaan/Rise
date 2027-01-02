# Schools and their moves

One folder for each school, one folder for each move. Everything a move is made of is in its folder: its numbers, what it does, and what it looks like.

```text
schools/
├── blade/                           seven moves. See blade/README.md
├── blood/                           nine moves. See blood/README.md
├── lightning/                       six moves. See lightning/README.md
├── gravity/                         eight moves. See gravity/README.md
├── necromancy/                      eight moves. See necromancy/README.md
├── water/                           seven moves of water, and Blizzard. See water/README.md
├── shared/                          what every school may use: loose pieces that fly off
└── fire/
    ├── shared/                      what all Fire moves are painted with
    ├── ember_shot/  flame_lance/  cinder_spray/  fireburst/  flame_wave/
    ├── flame_strike/  burning_ground/  fire_mine/  fire_ring/  flame_trail/  flame_aura/
    └── fireball/
        ├── fireball.tres            numbers, upgrades, tiers and forms
        ├── fireball.gd              what it does: whom it aims at, what its burst sets off
        ├── fireball_shot.gd         how it flies, and what it bursts on
        ├── fireball_preview.tscn    the move alone on a small stage. Press F6
        ├── forms/                   what its Legendary and Fusion forms add
        └── look/                    what it looks like. Nothing here changes the game
            ├── fireball_look.tscn     the ball itself: glowing body and hot air
            └── *.gdshader             how each part is painted
```

## What a move starts with

In its base form a move has **one projectile, and it pierces one enemy**. More of both comes from upgrades and forms. So `base_values` has 1 for the count and 1 for `pierce`, and there is an upgrade for each. Water Bolt counts the enemies it flies on through, so there it is 0.

An area is no projectile: a ring, a pool, a rain or a burst still hurts everyone in it.

## Testing one school

**One move:** press F5, then Escape, then "Practice yard". Or open `scenes/arenas/practice_yard.tscn` and press F6. The arrow keys change the move and its tier, Q and E the school. The screen lists the other keys. A new move shows up there by itself once it is in `resources/abilities/ability_pool.tres`.

**A run with one school:** make a small scene that sets `CardDealer.only_school` and then opens the forest, like `schools/blade/play_blade.tscn`. Every card, altar and training tab then shows only that school, and its big moves come from the start. Leave the value in `card_dealer.gd` at `-1`, or real runs change too.

## The Fire look

Every Fire move is made of the same few pieces, in `schools/fire/shared/`. Change one here and it changes in all of them.

| Piece | File | Used by |
|---|---|---|
| The fire colours | `fire_color.gdshaderinc` | everything |
| The glowing plates | `plates.gdshaderinc` | Fireball, the blasts |
| The flames, how they rise, bend and tear | `flame.gdshaderinc`, on the cards of `flame_meshes.gd` | every flame |
| Flames that stay where they erupt | `flame_batch.gd`: `FlameBatch.of(self).add(…)` | Flame Wave, Fireburst, a ring that runs outward |
| Round fires on the ground | `round_fires.gd`, lit with `FirePatches.light(…, FirePatch.Look.ROUND)` | Flame Trail, Hot Ground |
| A field of low flames | `field_fire.gdshader`, lit with `FirePatches.light(…)` | Burning Ground, craters, seared lines |
| A circle of flames around the player | `flame_circle.gd` | Fire Ring, Flame Aura |
| Fire that shoots up out of the ground | `fire_jet.gd`: `FireJet.shoot(…)` | Flame Strike, Fire Mine |
| A thin streak of fire in the air | `fire_streak.gd` | Ember Shot, Flame Lance |
| Burnt ground | `burnt_ground.gd`: `BurntGround.scorch(…)`, `burn_ring(…)`, `burn_line(…)` | everything that touches the ground |
| What breaks off: smoke, chunks on ropes, flakes | `fire_shed.tscn`: `FireShed.of(self).ropes.add(…)` | everything |
| A blast | `fire_blast.tscn`: `FireBlast.play(…)` | Fireball, Fireburst, Fire Mine |

**Keep the view clear.** Flames stay low, and lower still close to the camera. A strong build gets more places that burn, not one big fire:
- A blast scorches at most 1.5 m (`_MOST_SCORCH` in `burnt_ground.gd`), however far it reaches. A thin ring shows its reach.
- The ball of a blast stays small (`_BIGGEST_BALL` in `scripts/fire/fire_fx.gd`).
- All fire lights together have a limit (`_MOST_TOGETHER` in `scripts/fire/fire_lights.gd`), or the grass turns yellow.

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
| The fire colours | `../shared/fire_color.gdshaderinc` | `fire_color()`. Everything uses it |
| How much it sheds | `look/fireball_look.tscn` | `cinder_gap`, `ropes_a_second`, `flecks_a_second` on the top node |
| How shed pieces fly: drag, weight, how long they live | `../shared/fire_shed.tscn` | the three nodes |
| When lumps turn to rust and smoke | `../shared/fire_shed.tscn` | the material of `Cinders` |
| How the burst looks, and how long it takes | `../shared/fire_blast.tscn` | the top node, and the materials |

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
3. Let its forms work together, whichever are on. `_test_all_forms` in `tests/test_fire.gd` checks it.
4. Make it work first, with plain shapes. Then paint it in `look/`.
5. Add it to the test of its school, for example `tests/test_fire.gd`.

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
| Fireburst | Yes | `fireburst` |
| Flame Wave | Yes | `flame_wave` |
| Fire Ring, with Fire Spin as its Epic form | Yes | `fire_ring` |
| Flame Trail | Yes | `flame_trail` |
| Flame Strike | Yes | `flame_strike`, was `fire_pillar` |
| Burning Ground | Yes | `burning_ground`, was `inferno` |
| Ember Shot | Yes | `ember_shot` |
| Flame Lance | Yes | `flame_lance` |
| Cinder Spray | Yes | `cinder_spray` |
| Fire Mine | Yes | `fire_mine` |
| Flame Aura | Yes | `flame_aura` |
