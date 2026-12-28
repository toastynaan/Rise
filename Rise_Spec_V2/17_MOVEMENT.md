# 17. Movement

**Date:** 28 December 2026 · **Status:** agreed with the designer, to build. This is the spec for the movement chat.

Read first: `README.md` and `13_DESIGN_PRINCIPLES.md` in this folder, then `11_BUILD_SYSTEM.md` and the hills and sliding part of `12_FOREST_WORLD.md` in `../Rise_Prototype_Spec/`. The rule numbers below are from doc 13. All numbers are starting values.

## The goal

**The feeling:** "I am fast because I am good, and faster because of what I picked."

The player has one hand-fired attack and one dash. Everything else fires by itself. So movement is what their hands do all game long (rule 7).

The designer's direction, 28 December 2026: movement works as in Megabonk. It grows during a run, through things like an extra jump from a shrine or speed that slowly rises. Sliding and tech let even a slow character go fast, and then the speed goes back to normal.

That gives two halves, and they must stay apart:

| | Growth | Tech |
|---|---|---|
| Comes from | Choices | Skill |
| Lasts | The whole run | A moment |
| Who has it | Those who picked it | Everyone, from the first minute |

## What there is today

| | Today |
|---|---|
| Running | 7.5 m/s. Agility adds 0.2% a point, up to 40%. The Swift passive adds 15%, or 25% upgraded |
| Jumping | One jump, 1.6 m. Nothing in a run changes it |
| Sliding | Plain physics: 18 m/s down the first hill. Nothing in a run changes it |
| Slide damage | 4, plus 0.4 for each m/s. Nothing in a run changes it, while enemy health triples over floor 1 |
| Dash | Shift, every 4.5 s. Comes with the first class at level 10 |
| Help the player never sees | A jump still works 0.1 s after an edge and 0.12 s before landing |

Two pieces of tech are already in the game. Both were measured in a test level on 28 December 2026:

- **Hopping.** After a slide, jumping at each landing loses only about 1 m/s each second. On foot, 18 m/s is gone in 0.7 s. This was intended.
- **Dash into a slide.** Holding slide during a dash keeps nearly all of its 30 m/s. On flat ground that carries the player about 63 m, every 4.5 seconds. Nobody planned it, and it beats every hill in the game.

## Part 1: growth

### Where it comes from

- **Shrines.** Today a shrine offers three stats. From now on one of the three is always a movement gift: +1 jump, +20% jump height, +8% run speed, or a slide that loses 20% less speed.
- **Trophies.** Five new ones. The names are placeholders.

| Trophy | Rarity | Each one gives |
|---|---|---|
| Weathercock | Common | +5% run speed |
| Goat Hoof | Common | +10% jump height |
| Grease Tin | Common | Slides lose 12% less speed |
| Snowball | Rare | Every second of a slide makes it hit 15% harder and wider, until it ends |
| Crow Feather | Epic | +1 jump |

- **Swift becomes the passive that slowly gets faster:** +5%, and 0.2% more with every level. Upgraded: +8% and 0.3%. It passes today's 15% at level 50.
- **Agility:** 0.4% run speed a point instead of 0.2%. The limit of 40% stays.

### Slide damage grows with the build
A slide at 15 m/s should kill the floor's basic swarm enemy in one pass, on every floor, for a player who put something into it. It grows with level and hit damage, as the trophies' hits do (`TrophyPower.make_hit`).

### Limits
- Run speed from all lasting upgrades: at most 12 m/s.
- Extra jumps: at most three. Jump height: at most double.
- Everything carries over to the next floor (`PlayerSnapshot`).

## Part 2: tech

Small, easy to try, hard to master. Every one ends back at normal speed.

1. **Slide and hop.** As today.
2. **Dash into a slide.** Kept, but the slide starts at 20 m/s at most. That is still faster than the first hill, and carries about 37 m on the flat.
3. **Clean landing.** Press slide within 0.15 s of landing: a push of 2 m/s, a sound and a ring of dust. Holding the key all the time does not count.
4. **Head hop. Our own.** Falling towards an enemy, press jump: you spring off its head and knock it down. Each hop in a row is a little lower (100, 90, 80, then 70%). Touching the ground starts it over. The horde becomes a floor for those who can walk on it.
5. **Kick off. Our own.** Next to a tree or a wall in the air, press jump: you push away from it and keep your speed in the new direction. A forest full of trees becomes a way to turn.

When several are possible, one press does the first of these: kick off, head hop, extra jump.

## Part 3: your school changes your slide. Our own

With three cards in a school, sliding gains one trait. With several schools it gains several. This ties the build to the hands.

| School | The slide |
|---|---|
| Frost | Leaves a thin line of ice. On any ice, slides lose almost no speed |
| Fire | Leaves a short trail of flames. Jumping out of a slide bursts |
| Blood | Each enemy you hit gives speed instead of costing it |
| Blade | Cuts what it hits instead of knocking it aside |
| Force | Those you hit fly far, and knock down others |

Only the five schools that are in runs. Start with Frost: `IceSheets.is_on()` already says whether the player stands on ice.

## Part 4: feel (rules 6 and 8)

- **Never a dead stop.** Hitting a trunk or a corner with the edge of the body slides you around it. Only a square hit stops you.
- **Cards wait.** Level-up cards wait until a slide or a jump is over, four seconds at most. Today they stop the player in mid-air. It is a small change in `level_up_flow.gd`.
- **A soft peak.** While jump is held, gravity is lower at the top of a jump, so there is time to aim the landing.
- **Sounds.** Jumping, landing, a slide and wind at speed are silent today, except for a faint sound as a slide starts.
- **Each piece of tech has its own small sign,** so that the player knows they did it. An extra jump leaves a puff of the fire that burns in the hero's eyes.
- **Teach by moment.** `SlideTip` shows one line the first time a slope appears. Do the same for each piece of tech, once, when it would help.

## Order of work

1. **A movement yard** in the training arena: a slope, gaps of 5, 9 and 12 m, ledges, a row of trunks and a standing crowd. No enemies hunting you.
2. **Tech and feel:** the dash limit, clean landing, corners, soft peak, cards that wait, sounds. Then head hop and kick off. **Let the designer play it before going on.**
3. **Growth:** extra jumps and jump height, shrines, trophies, Swift, Agility, slide damage.
4. **Schools:** Frost first, then the other four.

## Files

| This chat may change | Leave alone |
|---|---|
| `scripts/player/`, `scenes/player/player.tscn` | `scripts/risen/`, `art_source/`: write down which movements the body needs |
| `scripts/world/slide_tip.gd`, `scripts/skills/common/dash.gd` | `scripts/forest/`, `scripts/places/`, `scenes/floors/` |
| `scripts/trophies/`, `resources/trophies/` | `scripts/horde/`, `scripts/enemies/`, `scripts/mannequin/`: ask through what they offer today |
| `scripts/progression/`: stats, place rewards, passives | `scripts/ui/`, `scenes/ui/` |
| `resources/classes/simple_passives.tres`, `scripts/run/player_snapshot.gd` | Other skills and abilities |
| `tools/build_spike_arena.gd`, `scenes/arenas/`, new sounds | `rise_v2/README.md`: put notes at the end of this file instead |

- New kinds of `PlayerStats.Bonus` go at the **end** of the list. Trophies and passives store its numbers.
- `tools/make_sounds.py` is shared with the characters chat. Add new sounds at the end of it.
- **Start after the hero's and the UI's work is on `main`.** The hero's chat has changed `player.tscn`, `level_up_flow.gd` and scripts in `scripts/player/`, and its body already reacts to jumps and landings.
- Work in a separate copy of the project (a git worktree) on its own branch.

## Done when

- Five minutes in the yard are fun with no enemies and no upgrades. The designer decides.
- A player with no upgrades who knows the tech crosses the forest faster than one with two speed upgrades who only runs.
- Most runs find at least two movement upgrades on floor 1.
- Speed always goes back to normal within about ten seconds without a hill or new tech.
- The swarm is still dangerous to a fast player.
- `tests/run_all.sh slide progression class_skills` passes, with a few new checks for the limits.

## Decided by the designer, 28 December 2026

1. Agility gives 0.4% run speed a point. 50 points give 9.0 m/s instead of 8.25.
2. The dash still comes with the first class at level 10.
3. Level-up cards wait until a slide or a jump is over.

## Notes

Written by the movement chat, 28 December 2026. Branch `movement`. Everything in this spec is built. Bots and tests have checked it. No person has played it yet, and nobody has listened to the sounds.

### Try it

```
/Applications/Godot.app/Contents/MacOS/Godot --path <project>/rise_v2 res://scenes/arenas/movement_yard.tscn
```

R goes back to the top. L gives a level, to try the waiting cards. T opens the upgrades: Warrior gives the dash, Crow Feather an extra jump, and three cards of a school change the slide. The menu never takes cards away, so restart the yard to lose a school's slide.

**All numbers that control feel are in `resources/player/movement_feel.tres`.** Change these three first:

| Number | Now | What it does |
|---|---|---|
| `friction` | 2.4 | How soon a slide on the flat ends. Lower is longer |
| `landing_loss` | 0.15 | How much of the speed above running each landing takes. Lower makes hopping last longer |
| `clean_landing_push` | 2.0 | What a well timed landing is worth, in m/s |

### Decided

- **Jump distances are the same as before,** tapped or held: 5.3 m running, 8.9 m at 13 m/s, 12.3 m at 18 m/s. The gaps of 5, 9 and 12 m still work. The soft peak changes when the player falls, not how far they get. Onto ground 0.5 to 1 m lower, a held jump is up to 0.3 m shorter.
- **Each landing takes 15% of the speed above running speed.** This is new. "About 1 m/s each second" and "normal within ten seconds" could not both be true from 20 m/s: hopping took 13.8 s to fade, and dash and hop never faded at all. Landing downhill costs nothing.
- **Clean landings in a row give less:** 100, 60, 30, then 10% of the push.
- **Head hops run out.** 100, 90, 80, 70, 50, 30%, then none until 0.3 s on the ground. The row of the spec, 70% for ever, was almost untouchable in the crowd.
- **Two walls are no ladder.** Kicks get lower, end about 3.5 m above the last ground, and never use the same wall twice in a row.
- **The dash limit counts for every skill that moves the player.** Speed from before the dash is never lost.
- **Slide damage** is 10 + 0.1 x level + 0.014 x level squared, at 15 m/s. With one point of Might a level it kills the basic enemy in one pass on every floor, if that enemy stands alone.
- **Owed cards are saved.** Leaving a floor while cards wait does not lose them.
- **Shrines** show one movement gift among their three cards.
- **Nobody stays out of reach.** Whoever stands on a rock, pillar or wall slides off after 1.5 s. Whoever falls out of the level is put back for 10% health. See `player_footing.gd`.
- **School slides wear off.** Gliding on ice fades over 4.3 s of use and speed from Blood over 6 s. Both come back with rest. Without that, endless ice carried a slide for 19 s, or 45 s with full slide keeping.

### Measured

| "Done when" | Result |
|---|---|
| Fun for five minutes | Open. The designer decides |
| Tech beats two speed upgrades | Yes. 296 m of forest in 24 s against 33 s. A clumsy bot needs 27 s |
| Two movement upgrades on floor 1 | Every run is offered two or more. With blind picks 44 to 76% of runs take two |
| Normal within about ten seconds | 6.4 s hopping, 8.5 s with clean landings only, both from 20 m/s. Ice from abilities 10 s at most with all upgrades. Two cases go over, both with all upgrades: clean landings with three extra jumps, 12.2 s, and patches of ice far apart, 11.5 s |
| The swarm stays dangerous | On the ground yes. In the air only partly, see below |

Dash and hop on the flat averages 14.6 m/s, or 16.7 with perfect landings. Each dash counts as new tech. If that is too much, lower `dash_slide_speed`.

### Simplified

- Head hop, kick off and the extra jump play the normal jump animation.
- A slide's own ice line is at most 20 sheets, because all Frost abilities share 90.
- Blade and Force slides hit a lone enemy less hard than a plain slide. In a crowd Blade is about equal and Force about three times as strong.

### Needed from others

**Whoever works on the swarm (`scripts/horde/`)**
- A player in the air is still too safe: with all upgrades 72 damage a minute at minute 11, against 339 for running circles. The cause is `_PLAYER_HEIGHT_REACH` in `horde_steering.gd`: enemies strike only up to 1.4 m. At 3 m the numbers fit. It needs a leap or a grab the player can see, should count only for the strike, and only for players above the enemy. It also makes jumping harder for beginners.

**Level chat**
- After landing between two gaps, 18 m/s becomes about 16.4. Do not put two 12 m gaps in a row on flat ground.
- `river.gd`: the last dry place can be on the sloping bank, so a player who steers at the water goes in again. Note only places above about -0.3.
- With one extra jump a player gets onto 5 m walls and pillars. With two they get onto most rocks.
- At 18 m/s a player can jump the 10.4 m river and skip its bridges.

**The designer**
- An extra jump leaves a puff of orange fire, "the fire that burns in the hero's eyes". His eyes are dark on `risen-dark-eyes`. The puff still reads well, so it stays until someone wants another look.

**Hero's look**
- Body movements needed: a push off a wall with one leg, a stamp on a head with tucked knees, a second jump that differs from the first, and a small crouch for a clean landing.
- `Jump.jumped` now also fires for jumps in the air, so `RisenDust` puffs ground dust in mid-air. Check `is_on_floor()` there.

**UI chat**
- Show the run speed, jump height, extra jumps and slide keeping with their limits (`PlayerStats`, `MovementGrowth`), and the shrine gifts (`player.rewards.gifts.get_counts()`).

**Characters chat**
- `tools/make_sounds.py` has a new function at its end, `movement_sounds()`, with its own seed. Old sounds are unchanged.

**Whoever opens Void**
- `_PLAYER_KEEPS` in `world_stop.gd` needs "Tech" and "Slide". While Step Outside stops the world, landings, kicks, hops and extra jumps stop too. No run has it today.

**`rise_v2/README.md`, at the merge**
- The slide's numbers moved from `player_slide.gd` to `movement_feel.tres`.
- New: the yard, `scenes/player/player_tech.tscn` and the tests `movement`, `air_moves`, `growth`, `school_slides` and `school_blows`.

### The merge

Tried in a throwaway copy with `level-design`, `characters` and `risen-dark-eyes`.

- **One small conflict:** `main()` in `tools/make_sounds.py`. Keep both sides, and call `movement_sounds()` last, because it sets its own seed.
- **Tests:** `abilities` and `crimson_edge` fail in the merged copy, and they fail the same way without this branch. `grave_tide` fails on `main` already.
