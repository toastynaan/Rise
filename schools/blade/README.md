# The Blade school

Seven of its twelve moves are here. Cleave, Cross Slash and Phantom Blades are still in the old places (`scripts/abilities/blade/`). Cross Slash and Phantom Blade are to be redone. Blade Storm, Ground Splitter and Executioner's Strike are not built.

| Move | What it does | Starts with |
|---|---|---|
| Severing Slash | A long thin cut, level or diagonal, flies at the nearest enemy and stops in the first one. Upgrades let it cut more | 1 slash that cuts 1 |
| Crescent Slash | A tall crescent comes down from you onto the nearest enemy and throws splinters. Every fourth one comes down across | 1 crescent |
| Piercing Thrust | A fast, slim stab at the nearest enemy. Upgrades let it go through more | 1 stab that pierces 1 |
| Blade Orbit | A thin, level slash races all the way round you and cuts everyone in the circle. No sword is seen | 1 slash every 1.6 s |
| Flying Sword | A sword hangs beside you and cuts down whoever comes close | 1 sword |
| Blade Barrage | Swords form at your shoulders and are shot at the nearest enemies | 1 sword |
| Sword Rain | Swords fall out of the sky, cut where they land and stay standing | 1 sword |

## Trying it

| Open and press F6 | What you get |
|---|---|
| `blade_preview.tscn` | One move over and over on an empty stage. Keys 1 to 7: the move. T: colours. N: how many. C: camera. B: sun or dark. S: slow motion |
| `play_blade.tscn` | The real game, with only Blade dealt |

Tests: `tests/run_all.sh blade blade_moves`

## Colours

Steel has no colour of its own: dark ink, silver, white. `BladePaint.of(ability)` gives the school whose colours a move has. That is Blade, until a Fusion form makes it the other school. Every look takes that number, so a new Fusion form is coloured without any more work. The colours themselves are in `scripts/feedback/school_paint.gd`.

## What the moves share

| Piece in `shared/` | What it is |
|---|---|
| `steel.gdshaderinc` | How every cut is painted: white-hot edge, silver, a dark outline, a soft light |
| `blade_paint.gd` | Which colours, and one material for each shader and school |
| `spirit_sword.glb` | The one sword of the school, made by `art_source/blade_sword/build_sword.py` in Blender |
| `spirit_sword.gd` | That sword in the game: it appears, flashes, fades, or shatters. Black steel in every school; the light in it is white until a Fusion colours it |
| `sword_ribbon.gd` | The sheet of air behind a sword that swings |
| `sword_streak.gd` | The tail behind a sword that is shot or falls |
| `steel_shards.gd` | Splinters, all in one batch |
| `blade_sweep.gd` | A slash that goes round a place: whom it cuts, and when. Blade Orbit and Flying Sword use it |
| `sweep_look.gd` | What that slash looks like |
| `arc_mesh.gd` | The flat band that the shaders bend into slashes and rings |
| `blade_targets.gd` | The nearest enemies, with room between them |

## A new cut has to

- read from the game's camera, which is behind and above, and often almost level. A flying slash is a thin line with a small arc, level or diagonal, and its thickness turns to the camera. With more arc it looks like an arch that stands on the grass, and lines that run straight back look like icicles,
- lie along the ground on a slope, or half of it is under the grass. See `blade_sweep.gd`. A shot is tilted once, when it leaves, and then flies straight. See `slash_wave.gd`,
- call `player.offense.report_cut()`, so that summons and shadows copy it,
- call `SearingEdgeRule.leave()` or `leave_arc()`, so that it leaves a line with that Fusion,
- join the group `PortalShots.SHOTS` and have `launch()` and `pass_portal()` if it is a shot. See `barrage_sword.gd`.
