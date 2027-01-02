# The Blood school

Nine of its twelve moves are here. Three are not chosen yet.

Two more folders are not moves of this school. `blood_spikes` waits for Bloodstone, the Fusion of Ground and Blood, and is not dealt until that exists. `blood_nova` was replaced by Blood Pool. Its wave is still used by Crimson Eclipse, Second Heart and the Martyr's rule.

Every Blood hit opens a **wound**. The tenth wound on an enemy (the twentieth on a boss) bursts them all. So the moves come in three kinds: some open wounds, some hold enemies still while you do, and some cash the wounds in.

| Move | What it does | Its job | File names |
|---|---|---|---|
| Blood Bolt | Quick drops that all go for the enemy that bleeds most | One strong enemy | `blood_bolt` |
| Blood Spear | A fast crystal spear that pierces one enemy | Reaching far | `blood_spear`, was `blood_lance` |
| Blood Whip | A long lash in front of you. Its end hits twice as hard | Keeping them at a distance | `blood_whip` |
| Blood Rain | A pool opens in the air and rains on a group | The most wounds on the most enemies | `blood_rain` |
| Crimson Chains | A barbed chain is shot at one enemy, nails it to the ground and cuts it twice a second | Holding one enemy | `crimson_chains` |
| Blood Pool | A pool under you that goes where you go. It spreads when enemies come close, slows and wounds. Nothing stays behind until the form Deep Pool | When they are all around you | `blood_pool`, was `crimson_pool` |
| Blood Scythe | A wide, thin slash that cuts one enemy and kills it if it is nearly dead | Finishing off | `blood_scythe` |
| Blood Burst | The blood of an enemy boils up, and it explodes in blood with all its wounds. It hurts those around it | Cashing wounds in | `blood_burst`, was `hemorrhage` |
| Leech Swarm | A leech hangs on to an enemy and drinks, then flies home and heals you | Staying alive | `leech_swarm` |

## Trying it

Press F5, then Escape, then "Practice yard". E goes to the next school: Fire, Blade, Blood. Blood Burst and Blood Pool need enemies close by, so walk up to them. Blood Burst is strongest on enemies that bleed: combine it with another move in the full menu (T).

Tests: `tests/run_all.sh blood blood_moves`

## The Blood look

Blood is a **glossy liquid with hard edges**: flat reds, black shapes that run along the flow, white reflections with corners, a dark outline. When it goes hard it is a **crystal**: flat faces with white-hot edges. Magenta means danger from enemies, so blood stays true red.

All of it is in `shared/`. Change a piece here and it changes in every move.

| Piece | File | Used by |
|---|---|---|
| The colours, and how liquid and crystal are painted | `blood.gdshaderinc` | everything |
| A rope of running blood | `blood_strand.gd`: `BloodStrand.make(…)`, then `show_path(…)` | Whip, Chains, every string from `BloodFx.tendril(…)` |
| The tail behind something that flies | `blood_tail.gd`: `BloodTail.pull(…)` | Spear, Bolt, Leeches |
| The crystal shapes: spear head, spikes, splinters | `blood_crystal.gd` | Spear, Spikes, the heart of the Chains |
| Crystals that shoot out of a body or the floor | `spike_burst.gd`: `SpikeBurst.star(…)`, `thicket(…)` | Chains, Spikes |
| Blood that explodes out of a body, all liquid | `blood_blast.gd`: `BloodBlast.play(…)` | Burst |
| Splashes | `blood_splash.gd`: `BloodSplash.hit(…)`, `crown(…)`, `shatter(…)` | everything |
| Loose drops, strings, spouts and splinters | `blood_shed.tscn`: `BloodShed.of(self).drops.add(…)` | everything |
| A ring that shows how far something reaches | `splash_ring.gdshader`, by `BloodFx.ring(…)` | everything |
| The surface of a pool | `shaders/blood_pool.gdshader` | Pool, Rain, Spikes, and two moves of other schools |

What only one move has is in its own `look/` folder.

## I want to change…

| …this | Open | Where |
|---|---|---|
| Damage, cooldown, size, range | `<move>/<move>.tres` | `base_values` |
| The text or numbers of a form | `<move>/<move>.tres` | `milestones` |
| The reds | `shared/blood.gdshaderinc` | the `BLOOD_…` colours at the top |
| How far a chained enemy can strain | `crimson_chains/chain_hook.gd` | `_LEASH` |
| How long an enemy boils before it bursts | `blood_burst/blood_burst.tres` | `fuse` |
| How a leech hangs on its host | `leech_swarm/look/` | the bend is in the shader |
| How high the Rain hangs | `blood_rain/rain_cloud.gd` | `HEIGHT` |
| How big the Queen is | `leech_swarm/leech_swarm.gd` | `_QUEEN_SIZE` |
