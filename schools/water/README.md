# The Water school

Water pushes, and ice freezes and breaks. Six of the seven water moves can turn to ice. Two more moves are ice from the start. It was called Frost until 2027-01-01. In the code it still is: `Schools.School.FROST`, `FrostFx`, `IceRules`.

| Move | As water | As ice | Starts with | Was |
|---|---|---|---|---|
| Water Splash | A wide splash in front of the player | **Frost Breath:** a cone of cold that lasts and freezes | everyone in front | new |
| Water Bolt | A bolt, as fast as a bullet | **Ice Shard:** shards that fly on through | 1 bolt, 1 enemy | `ice_shards` |
| Water Whip | A lash at the nearest enemy | Never ice. **Dark Water:** the whip turns black and freezes | 1 enemy | new |
| Water Wave | A wave that carries enemies off | **Glacier Breaker:** rows of spikes out of the ground | everyone in its way | `glacier_breaker` |
| Water Pulse | A ring around the player that pushes enemies back | **Frost Nova:** a ring that freezes | everyone in the ring | `frost_nova` |
| Water Orb | A slow orb that bursts | **Frozen Orb:** throws shards as it flies, and bursts cold | 1 orb | new |
| Water Spout | A geyser under an enemy throws it up | **Ice Spike:** a spike that freezes | 1 spout | new |

The two that are always ice are **big moves**. They come late in a run, and with the classes that are built on them.

| Move | What it does | Class | Where |
|---|---|---|---|
| Blizzard | A storm that blows sideways over the ground, back and forth through the enemies | Cryomancer | `blizzard/` |
| Ice Prison | Bars of ice close around the toughest enemy | Icebreaker | `scripts/abilities/frost/ice_prison.gd` |

**In Blizzard nothing comes from above.** Snow, splinters and blocks of ice all fly flat with the wind. The storm crosses the player's view from side to side (`blizzard/blizzard_path.gd`), dies down at the end of its line, and blows back. Only Eye of the Storm turns in a circle, around a player who stands still.

## The rules

- **Water never tears a body apart.** It throws it. Ice does both: whoever dies Frozen always shatters, and of those who were only Chilled about half do (`_ICE_BREAKS` in `scripts/horde/horde_damage.gd`).
- **One place decides this:** `shared/water_move.gd`. Every hit of a move goes through it. A form turns its move to ice by setting `iced` in the data file: 1 chills, 2 freezes.
- **Ice is always the first of the two Rare forms**, and staying water is the second. The Epic and Legendary forms follow the one that was taken (`needs`).

## The look

The pictures are in `art_source/water:frost/`. Water is **one smooth body**: lit from above, with long strokes along the stream, thin white threads, and foam in round bays along its borders. The world shows through it. The first version was made of flat cards, and the user said it "does not look like water". So water is now made of bent surfaces, and never of cards.

Ice is the opposite: **long, clear crystals with straight edges and bright ridges, out of dark broken ground**.

| Water | What it is |
|---|---|
| `shared/water.gdshaderinc` | How all water is painted, and its colours, clear and dark |
| `shared/water_clear.gdshaderinc` | What lies behind water shows through it |
| `shared/water_breaker.gd` | A breaking wave. `front()` for Water Wave, `ring()` for Water Pulse, `dash()` for Water Splash |
| `shared/water_sheet.gd` | The crown of a splash |
| `shared/water_column.gd` | The geyser of Water Spout |
| `shared/water_pool.gd` | Shallow water on the ground, and the whirlpool |
| `shared/water_current.gd` | Shallow water that pushes enemies |
| `shared/water_rope.gd` | The whip, and the tail of a bolt |
| `shared/water_ball.gd` | The orb. `water_swirl.gd` draws its ribbons |
| `shared/water_shed.tscn` | Loose drops, and splinters of ice |
| `shared/water_fx.gd` | Small splashes, ready to use |

| Ice | What it is |
|---|---|
| `shared/crystal.gdshader` | The paint of clear ice, `FrostLook.crystal()`. It needs a mesh whose UV.x goes across each face |
| `shared/frozen_ground.gd` | Dark ground that broke open: `split()` under a row, `crater()` under a spike or a ring |
| `scripts/frost/ice_spikes.gd` | All crystals that stand in the ground |
| `blizzard/look/snow_wind.gd` | Wind with snow in it: banners, streaks and flakes |
| `blizzard/look/snow_cloud.gd` | The low cloud of a storm, and the snow that runs over the ground |

**Marks on the ground are projected onto it** (`shared/on_ground.gdshaderinc`), so they follow hills. A flat square sinks into every slope.

**Keep the view clear.** Waves lie low close to the camera: `LOW_WITHIN` and `FULL_FROM` in `shared/breaker.gdshader`.

## Trying it

Press F5, then Escape, then "Practice yard". Q and E change the school, the arrow keys the move and its tier.

Tests: `tests/run_all.sh water:base` for how each move begins and what it does to a body, `tests/run_all.sh water:tiers` for every tier and form, or `water:tiers_water_orb` for one move. `tests/run_all.sh frost` has the ice itself.
