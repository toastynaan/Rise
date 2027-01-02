# The Lightning school

Lightning does not blow anyone back. It holds whoever it strikes, makes them jerk, and burns them.

| Move | What it does | Starts with |
|---|---|---|
| Lightning Strike | A bolt from the sky strikes the nearest enemy. Thunderstorm is its Legendary form | 1 bolt on 1 enemy |
| Lightning Aura | A dome around you. Everyone inside is hurt twice a second, walks slower and is lit by the current. Nobody is stunned | everyone in the circle |
| Lightning Ball | A slow ball flies in a straight line. Every 0.6 s an arc shoots out of it. It starts small and grows as its damage does. It finds enemies only with the upgrade "Finds enemies" | 1 ball, 1 enemy at a time |
| Thunder Wave | Lightning runs over the ground and climbs up the first enemy it meets. The longest stun and the hottest burn | 1 wave that takes 1 |
| Lightning Spear | A thunderbolt with the head of a spear, thrown at the nearest enemy, fast and straight. It goes through whoever it kills and leaves a burnt hole | 1 bolt that pierces 1 |
| Chain Lightning | One bolt from your hand to the nearest enemy, as sleek and wide as the spear. More bolts and jumps only from upgrades | 1 bolt, 1 enemy, no jumps |

The class skills (Thunder Spear, Ride the Lightning) and Lightning Step are still in the old places.

## The rules

- **Stun and burn.** `stun` in a move's `.tres` is how long it holds. `status_time` and `status_power` are how long and how hot it burns. Heavy enemies are held half as long. Bosses only slow down. See `shared/electrocution.gd`.
- **The Aura is a steady current.** Its hits have `slow` in place of a stun: no jerk, no burn, and a charge on the enemy stays where it is.
- **Nothing jumps at first.** A hit on a Shocked enemy sends an arc to the next one only after something opens the arcs: a Lightning class, a Fusion with Lightning, Conductor or Last Spark. See `scripts/classes/lightning/lightning_rules.gd`.
- **No push.** Every hit comes from `make_strike()` in `shared/lightning_move.gd`, which has no force.
- **Nobody is torn apart.** `make_strike()` also sets `keeps_whole`, so bodies fall in one piece. Lightning Spear sets `bore`, the way it flew, and the body keeps a hole there. See `PIERCED` in `shaders/body.gdshaderinc`.

## The look

The pictures are in `art_source/lightning/`. Lightning is a white-hot hairline with fine kinks. It swells and thins out along its way, and its blue light fades out softly. It has no outline, no flat bands and no thick, even strips: those look like a cartoon. It gets thinner as it dies, not greyer. Lightning Spear is the model for the rest: one clean bolt with a few sharp bends that keeps its shape. Arcs should not jump about more than they must.

| Piece | What it is |
|---|---|
| `shared/electric.gdshaderinc` | The colours, and how every line is painted |
| `shared/live_arcs.gd` | Arcs that crawl over a ball, a dome, a body or a shaft |
| `shared/live_link.gd` | The shaft of the spear, held between two things as they move |
| `shared/electric_glows.gd` | Soft blue glows, in the air or on the ground |
| `shared/electrocution_look.gd` | The arcs on an enemy that is held |
| `scripts/lightning/lightning_bolts.gd` | One jagged bolt between two places |
| `scripts/lightning/lightning_fx.gd` | A strike from the sky, an impact, a flash. All flashes go through here, so they never strobe |

## Trying it

Press F5, then Escape, then "Practice yard". Q and E change the school, the arrow keys the move and its tier.

Tests: `tests/run_all.sh lightning`
