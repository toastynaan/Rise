# The Gravity school

Gravity moves enemies: it pushes, pulls, lifts, drops and crashes them. It was called Force until 2027-01-01. In the code it still is: `Schools.School.FORCE`, `ForceThrows`, `ForceFx`.

| Move | What it does | Starts with | Was |
|---|---|---|---|
| Force Push | A ball of pushed air knocks the nearest enemy back into the others | 1 push, 1 enemy | `psychic_bolt` |
| Force Crush | Pulls a group together around a black ball, and crushes it a little | 1 well | `gravity_well` |
| Pulse | When an enemy gets close, everyone near is thrown outward and hurt | everyone in the circle | `kinetic_explosion` |
| Gravity Area | A circle around the player. Everyone in it is slowed and hurt twice a second | everyone in the circle | new |
| Zero Gravity | Lifts the nearest enemy, lets it float, and slams it down | 1 enemy | new |
| Gravity Throw | Picks up the nearest enemy and hurls it into the thickest group | 1 enemy | `telekinetic_grasp` |
| Collision | Yanks two enemies into each other. Later two crowds | 1 enemy from each side | new |
| Horizontal Gravity | Gravity goes sideways for the nearest enemy. It falls away from the player into whoever is behind it, and stops there | 1 enemy, falls into 1 | new |

Debris Storm is not one of the eight. It is still in its old place, because the Kineticist is built on it.

## The rules

- **Big enemies and bosses are never lifted.** Each move has something else for them, so none is useless in a boss fight: Zero Gravity presses them down, Collision hits them from two sides, Horizontal Gravity pushes them back.
- **Heavy enemies and bosses lose half as much speed** in Gravity Area. See `weigh_down()` in `scripts/horde/horde_bodies.gd` and `scripts/enemies/boss_status.gd`.
- **Bodies hurt themselves as they land.** Most moves only throw, and set what the landing does. The throws are in `scripts/horde/force_throws.gd`.

## The look

The pictures are in `art_source/gravity/`. Gravity is **clear as glass with a white edge**, periwinkle and indigo inside, and **black where it pulls**. Pushed air leaves **rings** that face the way it went. A ring ends by coming apart, not by turning see-through. Lightning is blue too, but it is jagged. Gravity is always round.

| Piece | What it is |
|---|---|
| `shared/gravity.gdshaderinc` | The colours. Everything uses them |
| `shared/air_rings.gd` | `AirRings.open(…)`: the rings. Every move leaves some |
| `force_push/look/push_ball.gdshader` | The glass ball, also the bubble of Zero Gravity |
| `force_crush/look/black_ball.gdshader` | The black ball with its white ring |
| `FloatGrab.show_slam(…)`, `Crash.show_at(…)` | A slam from above, and a crash from two sides |

**Keep the view clear.** The rings of a push get no wider than `_WIDEST` in `push_look.gd`, however strong the build is.

## Trying it

Press F5, then Escape, then "Practice yard". Q and E change the school, the arrow keys the move and its tier.

Tests: `tests/run_all.sh gravity` for how each move begins, `tests/run_all.sh force` for every tier, form and class.
