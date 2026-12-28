# The six worlds

One dungeon, six floors, each its own world. The names, the identities and the way they connect are the designer's (28 December 2026). The mechanics, pieces and colours below them are the developer agent's first pass, to be judged in play.

The player goes down. Every floor ends in a place that the next one starts in: they leave through a gate and arrive on its other side.

| # | World | Identity | What it adds to play | How it ends, and the next begins |
|---|---|---|---|---|
| 1 | **The Verdant Wilds** | A bright, peaceful forest with old ruins | Moving and fighting in the open | A forest path runs into the broken **city gate** of an old kingdom |
| 2 | **The Forgotten Kingdom** | A city that nature has taken back | Exploring, and breaking buildings to get in | A **sunken stair** under the palace, with cold light from below |
| 3 | **The Hollow Depths** | Vast caves, crystals, lakes, old mines | Height: terraces, drops, springs | Two giant **bronze doors** in the rock, the doors of a tomb |
| 4 | **The Eternal Crypt** | Halls of dead kings | The dead get up again until their grave is broken | A **sealed vault door**, cracked, with fire behind it |
| 5 | **The Ember Realm** | Lava, burning fortresses, ground that gives way | Danger from the ground, fast fights | An old **gateway ring** full of stars |
| 6 | **The Astral Sanctum** | Islands in the sky, broken architecture, magic | The rules change while you play | The **core** |

## What every world must do

These are the eight rules of `GAME.md`, turned into work.

1. **The goal is always in view.** One huge shape stands over the way down and is seen from the arrival.
2. **Arriving feels like something.** The player starts high up and sees the world lie before them. The first path runs downhill, so the first thing they do is slide.
3. **Fresh each run.** A world is a set of pieces and a plan that deals them out from a seed. Later the plan becomes a real generator, and the pieces stay. So a piece never knows where it stands, and never counts on another piece.
4. **Every place has a purpose.** `WorldPiece.purpose` says which.
5. **The level guides in secret.** Paths, light and slopes lead to the pieces and to the way down. Warm light is where to go, cold light is the world.
6. **Small things move.** Something in the air, something on the ground that reacts, something that breaks at a touch every few steps.
7. **Momentum.** Every world has at least two long slide lines with gaps to jump, wide ways round every obstacle, and nothing that stops a fast player dead.
8. **It is fun with no reward attached.** Breaking the world is the first reward. Big things fall, crush enemies and leave rubble.

## The worlds

### 2. The Forgotten Kingdom
- **Look:** late golden sun, long shadows, pale sandstone, ivy, tall grass in the streets, teal haze in the distance. Between the bright forest and the dark caves.
- **Pieces:** houses with roofs that fall in, a market, a watchtower, a colonnade, a broken aqueduct to slide along, a plaza with a statue, a barracks with a fight in it, a royal garden, the palace over the way down.
- **Mechanic:** weak walls and cellars hide rooms with chests. Traps in the streets, floor plates with spikes and darts, hit enemies as hard as the player.

### 3. The Hollow Depths
- **Look:** near rock is almost black. Far away cold turquoise light, close by warm amber lamps. Huge simple shapes, a ceiling that is only guessed at. See `style/style_03_cave_two_lights.png`.
- **Pieces:** terraces with ramps, crystal fields, an underground lake with an island, a mine with rails and carts, a rope bridge over a chasm, a mushroom grotto, a hall of stalactites.
- **Mechanic:** big crystals. Broken, they burst, throw the player up or set each other off. Stalactites fall when hit. High ground is worth holding.

### 4. The Eternal Crypt
- **Look:** moon-grey stone and sick green mist, brown-black shadow, candle yellow where to go.
- **Pieces:** mausoleums, rows of graves, an ossuary of bones, a catacomb of narrow lanes, a throne hall of a dead king, a chapel with candles, a bone pit.
- **Mechanic:** necromancy. Enemies that die near a soul lantern or an open grave get up again until it is broken. Cursed things: take a great reward and wake the dead around it.

### 5. The Ember Realm
- **Look:** black basalt, orange lava, a dark red-violet sky, ash and sparks. The lava is the light.
- **Pieces:** a fortress with walls that break, a siege yard, a forge of giants, a field of geysers, basalt steps over lava, a bridge that falls behind you, an obsidian garden.
- **Mechanic:** the ground is dangerous. Lava rises and falls with a warning, geysers throw everyone up, thin crust breaks and drops enemies into the lava.

### 6. The Astral Sanctum
- **Look:** indigo and violet night full of stars, white-gold stone, cyan magic. Land that hangs in the air.
- **Pieces:** islands joined by bridges of light, a broken library in the air, stairs that lead nowhere, an orrery with turning rings, a hall of mirrors, a garden of floating stones, the great ring round the core.
- **Mechanic:** the rules shift. Every so often the world changes for a while: low gravity, time slows for the swarm, islands move, portals open. The player learns to use each one.

## When the `enemies` branch joins this one

The two merge without a conflict, so git will not point at these. Do them in the merge commit, then delete this section.

- Set `enemy_health` and `enemy_damage` to 1.0 in `floor_3.tres` to `floor_6.tres`. The new enemies already grow stronger with every floor, and both together would raise it twice.
- Take the `type_ids` line and the `type_id` parameter out of `scripts/worlds/world_run.gd`. The packs read the `FloorCast` of the floor.
- `spawns` in the FloorPlans no longer decides who appears. `resources/enemies/casts/floor_N.tres` does.
- Keep `seal_warden.tscn` as the node "SealWarden". The run swaps in the floor's own boss.
- Check `boss_health` on every floor with a bot: it multiplies 9000, or 11000 for the last boss.
