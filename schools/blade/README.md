# The Blade school

Seven of its twelve moves are here. Cleave, Cross Slash and Phantom Blades are still in the old places (`scripts/abilities/blade/`). Cross Slash and Phantom Blade are to be redone. Blade Storm, Ground Splitter and Executioner's Strike are not built.

| Move | What it does | Starts with |
|---|---|---|
| Severing Slash | One wide sweep round you. Its edge flies off as a wave only from Legendary on | 1 slash |
| Crescent Slash | A tall crescent comes down on the nearest enemy and throws splinters | 1 crescent |
| Piercing Thrust | A fast, long stab through everyone in its line | 1 stab |
| Blade Orbit | Blades circle you and draw a ring of liquid steel | its old numbers |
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
| `sword_forge.gd` | The four sword shapes: winged, leaf, great, katana |
| `spirit_sword.gd` | A sword of light: it appears, flashes, fades, or shatters |
| `sword_ribbon.gd` | The sheet of air behind a sword that swings |
| `sword_streak.gd` | The tail behind a sword that is shot or falls |
| `steel_shards.gd` | Splinters, all in one batch |
| `arc_mesh.gd` | The flat band that the shaders bend into slashes and rings |
| `blade_targets.gd` | The nearest enemies, with room between them |

## A new cut has to

- call `player.offense.report_cut()`, so that summons and shadows copy it,
- call `SearingEdgeRule.leave()` or `leave_arc()`, so that it leaves a line with that Fusion,
- join the group `PortalShots.SHOTS` and have `launch()` and `pass_portal()` if it is a shot. See `barrage_sword.gd`.
