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

Empty. The movement chat writes here what it decided, what it simplified, and what it needs from others.
