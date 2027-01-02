# The Water school

Water pushes. Six of its seven moves can turn to ice, and ice freezes and breaks. It was called Frost until 2027-01-01. In the code it still is: `Schools.School.FROST`, `FrostFx`, `IceRules`.

| Move | As water | As ice | Starts with | Was |
|---|---|---|---|---|
| Water Splash | A wide splash in front of the player | **Frost Breath:** a cone of cold that lasts and freezes | everyone in front | new |
| Water Bolt | A bolt, as fast as a bullet | **Ice Shard:** shards that fly on through | 1 bolt, 1 enemy | `ice_shards` |
| Water Whip | A lash at the nearest enemy | Never ice. **Dark Water:** the whip turns black and freezes | 1 enemy | new |
| Water Wave | A wave that carries enemies off | **Glacier Breaker:** rows of spikes out of the ground | everyone in its way | `glacier_breaker` |
| Water Pulse | A ring around the player that pushes enemies back | **Frost Nova:** a ring that freezes | everyone in the ring | `frost_nova` |
| Water Orb | A slow orb that bursts | **Frozen Orb:** throws shards as it flies, and bursts cold | 1 orb | new |
| Water Spout | A geyser under an enemy throws it up | **Ice Spike:** a spike that freezes | 1 spout | new |

Ice Prison and Blizzard are not in this list. They are still in their old place, because the Icebreaker and the Cryomancer are built on them.

## The rules

- **Water never tears a body apart.** It throws it. Ice does both: whoever dies Frozen always shatters, and of those who were only Chilled about half do (`_ICE_BREAKS` in `scripts/horde/horde_damage.gd`).
- **One place decides this:** `shared/water_move.gd`. Every hit of a move goes through it. A form turns its move to ice by setting `iced` in the data file: 1 chills, 2 freezes.
- **Ice is always the first of the two Rare forms**, and staying water is the second. The Epic and Legendary forms follow the one that was taken (`needs`).

## The look

The pictures are in `art_source/water:frost/`. Water is **flat blue with hard borders, round and fat, with torn foam on top**. Ice is pointed and pale. That is how the two are told apart, so water must never get a pointed outline.

| Piece | What it is |
|---|---|
| `shared/water.gdshaderinc` | The colours, clear and dark. Everything uses them |
| `shared/water_lobes.gd` | `WaterLobes.of(self).add(…)`: one fat lobe. Waves, splashes and spouts are many of them |
| `shared/water_swirl.gd` | A turning ring that lies flat: Water Pulse, the whirlpool, the ground under a spout |
| `shared/water_rope.gd` | The whip, and the tail of a bolt |
| `shared/water_ball.gd` | The orb with its ribbons |
| `shared/water_current.gd` | Shallow water on the ground that pushes enemies |
| `shared/water_shed.tscn` | Loose drops and splinters |
| `shared/water_fx.gd` | Whole splashes. `climb()` keeps a moving lobe on a slope |

**Keep the view clear.** Lobes stay low close to the camera: `LOW_WITHIN` and `FULL_FROM` in `shared/lobe.gdshader`.

## Trying it

Press F5, then Escape, then "Practice yard". Q and E change the school, the arrow keys the move and its tier.

Tests: `tests/run_all.sh water:base` for how each move begins and what it does to a body, `tests/run_all.sh water:tiers` for every tier and form, or `water:tiers_water_orb` for one move. `tests/run_all.sh frost` has the ice itself.
