# Rise: Godot project

Godot 4.8 project. The build authority is `../Rise_Spec_V2/`: its README says what still holds in the older `../Rise_Prototype_Spec/`. The long-term vision is `../Rise_Design_Document/`.

Current state: **the build system.** `11_BUILD_SYSTEM.md` in the spec says how stats, grades, moves, passives and trophies work together, and `09_CLASS_LADDER.md` says how classes climb. Fire, Frost, Blood, Blade and Force follow both, and only these five appear in a run (`open_schools` on `Player/LevelUp`). Necromancy, Lightning, Void, Soul, Ki and Aegis are built too, with all fifty-five Fusions (`resources/fusions/`), but not converted yet. Play them in the training arena. `08_BUILD_WAVES.md` lists what was simplified in each school. A run goes down three floors; the design calls for five. Floor 1 is the forest (`12_FOREST_WORLD.md`). Floors 2 and 3 still use the old stone floor.

The player is the Risen, a skeleton in a black crewneck, modelled and animated in Blender (see "The Risen"). Every other body is still a placeholder mannequin built from boxes and capsules. Stone, blood, fog and ability effects are made in code (`shaders/`, particles, simple shapes). Every sound is synthesized by `tools/make_sounds.py`.

## Run

Open `project.godot` in Godot 4.8 and press F5. The main scene is `scenes/floors/forest.tscn`.

The game starts fullscreen. Quit with Cmd+Q or from the pause menu. If it opens inside the editor's Game tab instead, turn off "Embed Game on Next Play" in that tab.

To try abilities without playing a run, press Escape and choose "Training arena". There, T opens a menu that sets any ability, tier, form, class, Fusion, passive, trophy and crowd size.

## How a run goes

A run goes down three floors. The first is a forest. The other two share one stone graybox for now.

1. You are teleported onto a hill at the south end of the forest and pick one of three abilities, each from a different school chosen at random. That starts the clock: 13 minutes. A run draws on three schools at most: once you hold cards from three, the others stop appearing. The first choice only offers abilities that can carry the first minute alone (`can_start_run` in the ability's data file).
2. The floor opens with about ten enemies, and the first levels are cheap, so a new build has time to grow. After 90 seconds a banner says the dungeon stirs: from then on every enemy gains health and damage by the minute. The crowd thickens the whole time, and tougher types join. Kills drop experience orbs. Walk over them. An orb left lying for five seconds drifts to you slowly, so kills made at range still pay.
3. Each level gives a choice of three cards. A card for an ability you own raises its rank by one and says which number grows. At its tier's highest rank (5, 10, 15, 22, 30, 40) an ability is offered a tier-up card, from Common to Mythic. Cards alone reach Legendary. A tier changes what the ability does. Once nothing is left to raise, its cards still come, rarer, and add 2% damage each. A lucky card gives two ranks. After level 100 only every second level has cards. The others give attribute points and do not stop the game. Spend attribute points with Tab.
4. On the card screen, R deals three new cards (a reroll) and B then a card removes that card from the run (a banish). You start with two rerolls and one banish.
5. At Rare an ability takes a form: you pick one of two or three, and keep it. Severing Slash becomes Crosscut (waves also go out behind you) or Heavy Edge (bigger, harder, slower).
   - **Grades** say how well an ability uses Might, Dexterity and Intelligence: A 150%, B 100%, C 50%. Cards show them, and a form can change them. So your attributes tell you which form to take.
   - **Mixed schools:** at Epic an ability can take a form from another school you hold five cards in, with no class needed. Fireball with Blade becomes Piercing Flame.
6. At level 10 you always get a class. The six Common ones (Warrior, Mage, Rogue, Guardian, Berserker, Summoner) are always offered. Six cards in one school add that school's two Uncommon classes. A class brings a hand-fired skill for the left mouse button, a movement skill, attribute points and passives.
   - **Evolutions** come at levels 25, 50, 100 and 200. Each moves the class up one rarity, and a strong build moves it up two. The rarity has a ceiling at each level: Uncommon, Rare, Epic, Legendary, Mythic. You can change to any class of that rarity from schools you hold.
   - **One school (Uncommon):** one of your basic abilities turns into the school's big move, such as Blizzard. At Rare a second one does.
   - **Two schools (Rare):** the class brings the Fusion of its schools and remakes one ability of each. Hellfire Mage turns Fireball into Hellfire and Blood Lance into Hell Lance.
   - **Merging (Epic and up):** the class's two abilities can become a single, much stronger one. That frees a slot for any school, even a fourth.
   - **Three schools (Mythic):** Herald of Ruin, for Fire, Blood and Frost with 30 cards each.
   - **Passives** come only from classes: one pick for each rarity, so one at Common and six at Mythic. A pick is a new passive or the upgrade of one you hold. They are plain boosts, such as +1% hit damage per level, and you keep them when the class changes.
   - **The special rule:** a class of Rare or better also brings one rule of its own.
7. Fast packs arrive from behind from 7:00. Exploding elites arrive from 5:00. They explode a second after they die.
8. Six parties of adventurers enter the forest during the raid, from one to four strong. They walk to the chests and then to the way down, and fight the swarm, each other and you. A dead party leaves what it looted, and its key. On the stone floors adventurers arrive at 7:00, 4:30 and 2:00 and hunt only you.
9. The forest has places that work once a run: three shrines (hold the ring, +10 to a stat), two Master's Graves (beat the ghost, evolve a move), a school altar, a forge (raises one grade of a move) and the Heart Tree (a seventh slot). Gates bar the way to some. A move of the right school opens a gate, and so does a key. A chest shows three trophies and you take one. Trophies stack without limit: Butcher's Cleaver gives +10% hit damage each time, and Powder Keg makes some kills explode.
10. The Seal Warden guards the way down in the deep grove in the north. Kill it and step onto the seal behind it to reach the next floor. You keep your whole build. Leaving early means arriving with fewer levels.
11. The next floor starts in its own core room. Its core offers three cards of a high rarity and gives one reroll. This floor's own enemies are a step above the last floor's, so it opens ahead of you. The last floor's enemies still appear, and now they die easily.
12. At 0:00 the floor starts to collapse. The swarm loses every limit and the floor is gone 60 seconds later. The way down is still open until then.
13. The seal of floor 3 is the dungeon core. Stepping onto it wins the run. The end screen lists the floor reached, the build and what share of the damage each ability dealt.

## Controls

| Input | Action name | Does |
|---|---|---|
| W / A / S / D | `move_forward`, `move_left`, `move_back`, `move_right` | Move, relative to the camera |
| Mouse | (mouse motion, no action) | Look |
| Space | `jump` | Jump. Also how to clear the Warden's shockwave ring. |
| C or right mouse (hold) | `slide` | Slide. Downhill it gains speed, on the flat it loses it. Jump from slope to slope to keep it. |
| Left mouse | `skill_primary` | Your class's skill, the one hand-fired skill of a run. Common classes: Great Cleave, Arcane Burst, Fan of Knives, Shield Slam, Whirlwind or Call the Fallen. Blade: Judgement Cut (hold to aim, release to cut). Force: Kinetic Slam. Necromancy: Command (the army charges where you look). Fire: Meteor. Frost: Absolute Zero or Ice Ram. Lightning: Thunder Spear or Ride the Lightning. Void: Black Hole. Soul: Reap or Spirit Doppelganger. Ki: Rising Dragon or Vanishing Fist. Aegis: Challenge or Battering Ram. |
| Shift | `movement_skill` | Your movement skill, such as Flash Step, Kinetic Leap, Cloud Walk or Shield Surf |
| Tab | `status_window` | Status window: spend attribute points, read the build. Tab or Escape closes it. Keys 1 to 6 spend a point. |
| Escape | `pause` | Pause menu |
| 1 to 9 | (keys, no action) | Pick a card on a choice screen |
| R / B | (keys, no action) | On a card screen: reroll the three cards, or banish one (B, then pick it) |
| F3 | `debug_overlay` | Frame rate and counts |
| G | `debug_god_mode` | The player cannot be hurt |
| `]` / `[` | `debug_more_enemies`, `debug_fewer_enemies` | Enemy target up or down by 100. Sandbox arena only. |

## How abilities work

- An ability is a data file in `resources/abilities/` (an `AbilityDefinition`) plus a small script. The data holds the numbers the ability starts with (`base_values`) and the list of numbers cards can raise (`upgrades`, one `AbilityUpgrade` each: how much a step adds, how many steps, and how often it is rolled). The script reads a number by name with `value("damage")`.
- An upgrade card rolls which number it raises (`UpgradeRoll`). Ranks and tiers are in `ability_tier.gd`.
- An upgrade's last step can switch something on through its `capstone`. Severing Slash's last "Enemies cut" step makes the wave cut everything and slice breakable walls.
- A tier step or form is an `AbilityMilestone` in the ability's `milestones` list. It adds to numbers, multiplies them, or sets a switch that the ability's script reads (`add`, `scale`, `assign`).
- To add one: write a script that extends `Ability` and overrides `_activate()`, make a `.tres` for it, and add the `.tres` to `resources/abilities/ability_pool.tres`. Cards and the status window pick it up from the pool.
- Abilities never deal damage themselves. They build a hit with `make_hit()` (which applies every bonus the player has) and pass it to `Hits`, which reaches both the swarm and bosses.
- Abilities pick targets with `Targeting`: nearest, toughest, or the middle of the thickest group.
- Several abilities share one script in `scripts/abilities/common/` and differ only in their data: `shot_ability.gd` (Soul Shards, Fireball and others), `nova_ability.gd` (Flame Nova, Frost Nova), `well_ability.gd` (Gravity Well). Try a new ability as data on one of these before writing a script.
- An ability's effects take the colour of its school (`get_color()`).
- A rule change (a passive or a class perk) is a name in `PlayerTraits`. The script that owns the rule asks `traits.has(&"name")`. The list is in `player_traits.gd`.
- **Bonuses** all go through `PlayerStats.set_bonus()`. The formulas are in `StatFormulas`: bonuses of one kind add up, different kinds multiply. A passive, a trophy or an attribute never changes an ability directly.
- **Grades** are in `AbilityGrades`. An ability lists its three in `grades`, and a form can replace them. Use `make_hit()` for a hit that Might raises, and `make_lasting_hit()` for damage over time, which Intelligence raises.
- **Extra projectiles** reach an ability through `get_extra_count()`. One that shoots nothing goes off again a moment later instead.
- A form with `mixes` on its milestone is open to any player with five cards in the partner school. Without it, the form needs the class that brings the Fusion.
- A class is a data file in `resources/classes/`. The number of schools in it decides its lowest rarity: none is Common, one Uncommon, two Rare, three Mythic. `passives` names the three simple passives it offers. `steps` hold its special rule and its names. A step with `is_resting` gives only the name: runs leave its rule out for now. `big_move`, `replaces` and `merged_ability` name the abilities it changes.
- The class ladder is split into small scripts in `scripts/progression/`:
  - `EvolutionRules`: levels, ceilings, and what counts as a strong build. **Tune the ladder here.**
  - `PlayerClasses`: the offers, and the class the player holds.
  - `EvolutionFlow`: what an evolution asks the player, in order.
  - `ClassPowers`: lifting tiers, big moves, remade abilities and merges.
  - `PlayerPassives`: which passives the player holds, what a pick offers, and the boosts they give. All of them are in `resources/classes/simple_passives.tres`.
- A rule's script reads its number with `grade(base, better)`. The better versions are in `resources/classes/passive_upgrades.tres`. Only the training arena gives them now.
- A trophy is an entry in `resources/trophies/trophies.tres`. Most add one bonus. One that does something by itself has a `power`, a script that extends `TrophyPower`. **The name players see is in one place:** `NAME` and `PLURAL` in `scripts/trophies/player_trophies.gd`.
- A merged ability (`scripts/abilities/merged/`) extends the script of one of its two parts and adds the other. It has upgrades for 60 ranks.
- Every hit carries a `source`, the id of the ability that made it. `DamageLog` (on the Player) adds up the damage each source dealt. The end screen and the balance bot print it. Use it to see which abilities are weak or too strong.

### Status effects and the newer schools

Fire, Frost, Lightning, Void, Soul and Ki each leave a status on what they hit. An ability names its status in its data file (`status`), with the numbers `status_time` and `status_power`. `Ability.make_hit()` puts it on every hit, so the ability's script does nothing for it.

| Status | School | What it does |
|---|---|---|
| Burning | Fire | Loses health every half second. When it dies the fire jumps to two enemies beside it, at 60% strength. |
| Chilled | Frost | Walks slower, by 80% at most and 50% for a boss. |
| Frozen | Frost | Cannot move or attack, and takes 1.5 times the damage of every hit. Not renewed while it lasts, 5 seconds at most, and not again for 4 seconds after. At most 100 at once. Heavy enemies and bosses turn Brittle. |
| Brittle | Frost | Heavy enemies and bosses only. Walks at half speed, stores 30% of the damage it takes, and takes that in one blow when the ice breaks. Not a status: see `IceRules`. |
| Shocked | Lightning | The next hit on it, from anything, arcs to the nearest other enemy within 4 m, which becomes Shocked in turn. It goes numb for 0.8 seconds: its touch does no harm and the player runs through it. A heavy enemy or a boss with nobody near takes the arc itself. See `ShockRules`. |
| Corrupted | Void | Takes more damage from every hit. |
| Marked | Soul | When it dies the player gains a Soul and a trace of health. Below 30% health it is Fading: grey, with its soul hanging half out, and Soul powers can execute it. A boss gives a Soul for each 2% of its health it loses. See `MarkRules`. |
| Ruptured | Ki | When it dies it bursts and hurts everything near. The burst Ruptures one more enemy, at 60% strength, six times at most. A Ruptured boss does not burst. A heavy blow on it hurts everything around it, once a second. |
| Bleeding | Blood | Carries wounds, up to ten. The tenth bursts them all. Bosses hold twenty. |

- An enemy can be Burning and Frozen at once. Only the Thermal Shock Fusion makes the two end each other.
- Frozen, Shocked and Corrupted work with every school: any hit profits from them.
- The rules are listed in `scripts/combat/status.gd`. `HordeStatus` applies them to the swarm, `StatusReactions` carries out the arcs and jumping fire, `RuptureRules` the bursts, and `BossStatus` applies the weaker boss versions.
- Force throws living bodies. `ForceThrows` (`horde.bodies.force`) starts every throw, carry and lob. The numbers that passives and class steps change are in `ThrowRules`, which `ForceTraits`, on the player, sets.
- Each of the six schools has one passive that changes its status: Wildfire, Shatter, Conductor, Unravel, Soul Feast and Pressure Points. The numbers they change are in `StatusRules` (`horde.status.rules`). `StatusTraits`, on the player, sets them from the player's traits. Soul Feast is handled in `Souls`.
- A status is stored per enemy in `HordeAgents` (`status_flags`, `status_times`, `status_powers`, `slows`). An enemy with a status is drawn in that status's colour.
- A reaction's damage is secondary (`HitInfo.is_secondary`), so it never sets off an arc. A body it kills can still burst or pass on its fire. Each link of such a chain is weaker than the last.
- Soul abilities use Souls too: Soul Shards hit harder for every Soul held. Necromancy spends the same Souls.

### Necromancy and the army

- Summons are not nodes. Each is a `Summon` object owned by `ArmySim` (`scenes/army/army.tscn`). `ArmyRenderer` draws them all as the ordinary mannequin. Colour, light and size tell the kinds apart: see `SummonLooks`.
- `ArmyBrain` decides where each summon walks, and an `ArmyOrder` (`army/orders/`) can move several at once: Command, Shield Wall, Encircle, the Commander's wedge. `ArmyCombat` makes them strike. `ArmyRecruiter` decides who is raised next, where and for how many Souls. A summon type is a `SummonType` file in `resources/summons/`.
- Summons hold the line. `HordeBlockers`, in the swarm, pushes enemies out of them. `ArmyGrapple` lets each hold a few enemies for a moment and be hurt by them.
- `Graves` (`army/graves/`) keeps the open graves: `add`, `find_near`, `find_nearest`, `use`, `count`. Twelve at most, one pool. A summon that falls leaves one, and the next climbs out of it.
- Passives and class steps that react to deaths and graves are an `ArmyRite` each, in `army/rites/`.
- Raise Dead, Shadow Archer, Bone Colossus and Shadow Assassin extend `raise_summons.gd`. The ability keeps its summon at a count. Summons added by an upgrade are free. Replacing a dead one costs Souls. A tier's switch reaches the army through `army.set_rule()`.
- Grave Eruption needs no army. Its parts are `BoneEruption`, `GraveCrack`, `CryptGate` and `SinkHole`.
- Souls: one for every four kills, one every two seconds, and one for every Marked enemy that dies, three for a heavy one, at most four of those a second. 50 at most. With a Soul ability, what is gained above that flies out as a loosed soul. Necromancy spends them and Soul abilities grow with them. See `souls.gd`.
- Summon damage and health grow with Spirit, not Might.
- The army's weakness is area damage. Every boss attack and blast goes through `EnemyAttacks`, which hurts the player and the summons alike.

### Fire

- `BurnRules` (`horde.status.burn`) knows who burns: `find_near()`, `is_burning()`, `get_seconds()`, `ignite()`, `put_out()`, and `melt()` for armor. `BurnRules.get_burning_bosses(self)` lists the bosses. `FireRules`, on the player, sets its numbers from passives and class steps.
- `FirePatches` holds all burning floor: `light()`, `find_near()`, `find_nearest()`, `find_from(ability id)`, `put_out()`, `put_out_near()`. At most 110 burn at once. An enemy on several patches of one ability is hurt once per beat.
- The look is shared: `FireFx` (bursts, rings, pillars, glowing floor), `FlyingEmbers` (lumps of fire that land and burn), `FlameCards`, `FireLights` (six real lights for everything) and `FireLook` (the meshes and materials).
- A body chars the longer it burns. `HordeRenderer` packs how far into the mannequin shader's limb mask.
- `PlayerStats.set_haste(name, share)` speeds up all automatic abilities for a time. Heat and Ashes use it.

### Frost

- `IceRules` (`horde.status.ice`) holds the rules of Chilled, Frozen and Brittle: `freeze()`, `chill()`, `thaw()`, `is_frozen()`, `is_chilled()`, `is_brittle()`, `is_iced()`, `find_frozen_near()`, `find_chilled_near()`, `count_frozen()`, `break_ice()`, and `freeze_boss()`, `chill_boss()`, `get_boss_ice()`, `break_boss_ice()` for bosses. A hit with the status Frozen goes through it too. `FrostRules`, on the player, sets its switches from class steps.
- `IceSheets` holds all ice, frost and snow on the floor: `lay()`, `find_near()`, `find_nearest()`, `find_from(source)`, `is_on()`, `melt()`, `melt_near()`, `count()`. At most 90 lie at once. A sheet chills, or freezes if its `freeze_time` is set.
- `FrostShards` moves every flying, stuck, hanging and falling piece of ice. `IceRow`, `Glacier`, `FrostRing`, `IcePrison` and `BlizzardStorm` are one attack each.
- The look is shared: `FrostFx` (rings, splinters, mist, a cold light), `IceSpikes` (all spikes in one batch), `IceShatter` (lumps of ice with physics, frozen limbs), `IcedBodies` (crystals on statues) and `FrostLook` (meshes and materials). The ice on the skin is in the mannequin shader. `IceRules` packs how much, and the cracks, into the limb mask.
- A body that dies Frozen or Brittle has `DeathInfo.iced` set, and `IceShatter` shows its death.
- `PlayerStats.set_pace(name, share)` speeds up running for a time. `set_school_rate(school, rate)` does it for the abilities of one school.

### Lightning

- `ShockRules` (`horde.status.shock`, or `ShockRules.find(self)`) knows who is Shocked and who is numb: `is_shocked()`, `find_shocked_near()`, `shock()`, `discharge()`, `discharge_near()`, `is_numb()`, `make_numb()`, `soak()` for wet enemies, and `is_boss_shocked()`, `find_shocked_bosses()`, `discharge_boss()` for bosses. Any hit that is not a side effect discharges a Shocked enemy. `ShockArcs` runs the arcs. `LightningRules`, on the player, sets their numbers from passives and class steps.
- `LightningBolts.draw(self, from, to)` draws a jagged bolt between two points. All bolts are one batch, and the shader makes the shape.
- `LightningFx` has the rest of the look: `strike()` for a bolt from the sky, `burst()`, `sparks()`, `flash()`. All flashes of light share one limit of 2.5 a second, so the screen never strobes. Never add a flash of your own.
- `ThunderLater.book()` lands a bolt after a delay. `FloorCharges` holds live floor, strike marks and burns. `LightningRods` holds the standing spears that draw strikes. `LightningBall.get_all()` lists the balls. `LightningTargets` finds what to jump to, swarm and bosses alike.
- `ChainRun`, `StormCloud`, `WalkingBolt`, `LightningBall`, `Thunderhead` and `FlyingSpear` are one attack each. `ShockView` draws the currents on Shocked (yellow) and numb (blue) bodies. `CharredBodies` makes what lightning killed smoke and twitch.

### Void

Void changes where enemies stand. Everything it does to a place goes through two objects, and a Fusion should use them too: `RiftRules` moves enemies, `Portals` opens doors. Both only ever put a body on open floor with a way to the player, at most 25 m from them, and never in a closed room.

**Moving enemies.** `RiftRules` (`horde.status.rift`, or `RiftRules.find(self)`). Only normal enemies move. Give heavy ones and bosses a burden instead.

- `relocate(index, place, is_free)` puts one somewhere else, once every two seconds for each enemy. `is_free` skips that wait. `send_back(index)` sends it behind the crowd. Both return false if it stayed.
- `fold(index, place, hold)` drags one there within a few ticks. `gather()` then `pack(indices, center, hold, first, spacing)` folds a group into a tight heap and returns serials. `release()` lets one go.
- `was_moved(index, seconds)`, `can_relocate(index)`, `is_folding(index)`. The signal `moved(moves)` reports every move once a tick, as `RiftMove`s.
- `corrupt()`, `corrupt_boss()`, `burden()`, `burden_boss()`, `burden_tough(center, radius)`, `double_share(key)`, `get_share(index)`. The strongest share counts, and 60% is the most.
- `hit_listeners` hears every hit on the swarm (`func(index, hit)`). `settlers` runs after the swarm has moved (`func(delta)`), to correct where it ended up.
- `RiftStore` takes enemies out of the world and puts them back as they were: `take(index)`, `spill(place, most)`, `let_out(place)`. Call `let_out()` in `_exit_tree()`, or they are lost.
- `RiftSpots` finds places: `find_open()`, `find_group()`, `find_other_group()`, `find_back()`, `on_floor()`. They return `Vector3.INF` for "nowhere".

**Portals.** `Portals.of(self)` makes the manager when needed. `Portals.find(self)` returns null if there is none.

- `find_place(turn)` returns a `PortalPlace` (`near`, `far` and the ways they face), or null. `open(near, far, seconds)` returns a `Portal`, or null if none may open there. Two pairs at most: a third closes the oldest. `close()` and `close_all()`.
- Then set what is special on the `Portal`: `is_permanent` (never closes, and lets 20 more through after a while), `width`, `is_flat`, `height` (far mouth in the air) with `landing` damage, `enemies_left` and `pace` (per second), `corrupt_time` and `corrupt_share`, `shot_copies` and `shot_share`, `snap_hit`, `source`.
- `passes_all` lets every attack through, as the Worldgate does. `Portals.gate` is that one, and no other portal may open beside it.
- To hear who passes: `portal.on_enemy` (`func(index)`) for one portal, or the signal `enemy_passed(portal, index)` for all.
- Normal enemies, thrown bodies, player shots, summons and experience pass. Heavy ones and bosses are Corrupted by touching it. Corpses and enemy shots do not pass. The player passes only with Rift Step (`find_step()`).
- A new shot passes if it joins the group `PortalShots.SHOTS` and has `pass_portal(place, direction, more_range)`. An ability that fires shots asks `Portals.aim(self, target)` for its target. One that strikes without a shot asks `Portals.strike_through(self)`.

**The rest.** `CrushLater.book()` hits a place a few ticks later, once a heap stands there. `RiftCell` is the Rift Prison: `RiftCell.stop(self, from, to)` and `blocks()` keep an enemy's attack inside a sealed one, so every new enemy attack must ask. `RiftSeam.open()` lays a black seam. `VoidRules`, on the player, runs the passives and class steps. `VoidLook` has the materials, `VoidFx` the pooled rings, marks and threads. Shrink anything big with `ClearView.get_room()`: a black ball hides the player at once.

### Soul

Three parts do the work. `MarkRules` (`horde.status.marks`, found with `MarkRules.find(self)`) knows who is Marked and who is Fading, and takes souls. `Souls`, on the player, counts them. `SoulFlights` moves those in the air. `SoulRules`, on the player, runs the passives and class steps and sets the line.

**Marked and Fading.** Any hit with the status Marked marks. `mark(index)`, `mark_boss(enemy)`, `mark_foe(foe)`, `is_marked`, `is_boss_marked`, `find_marked_near(place, radius)`. A Marked enemy at or under the line is Fading: `is_fading(index)`, `is_boss_fading(enemy)`, `find_fading_near(place, radius)`, and the list `fading`, made anew each tick. `horde.agents.fade_times[index]` is how long it has been so. `line` is one number for every Soul power. `raise_line(index, 0.5, 6.0)` lifts it for one enemy. Nothing lifts it above 50%.

**Taking souls.** Always go through these, so that the limits hold for every source together.

| Call | What it does |
|---|---|
| `execute(index, source, direction, force)` | A Fading normal enemy dies. A Marked heavy one is bitten instead. True if it died. |
| `execute_near(place, radius, source)` | The same for everybody in a circle, bosses too. Returns where the dead stood. |
| `execute_foe(foe, source, ...)` | The same for a `Foe`. |
| `bite(index, source, scale)`, `bite_boss(enemy, ...)`, `bite_foe(foe, ...)` | 5% of a Marked heavy enemy's full health, 1% of a boss's. Once in three seconds for one enemy, and never deadly for a boss. |
| `kill(index, source, ...)` | A normal enemy dies at any health. Not counted as an execution. |
| signal `executed(serial, place, source)` | Every execution. Do not hit from the handler. Note it and act in the next tick. |
| `damage_listeners`, `boss_damage_listeners` | `func(index or enemy, hit, amount)` hears what every hit takes. It must not hit either. |

**Souls.** `player.souls.add(n)` lets what is over 50 fly out. `heal_trace(amount)` is the only way Soul heals: 1% of full health a second for all of it together. `soul_takers` holds functions `func(death: DeathInfo) -> bool` that are asked first about each Marked enemy that dies. One that returns true keeps the soul, and nothing is counted. Death Dominion uses this, and Reincarnation wants it. `SoulFlights.of(self).loose(place, SoulRules.make_loosed(player))` sends out a loosed soul, ten at most. `bring(place)` is only the picture of a Soul coming home.

**Two places.** `SoulDoubles.of(self).plant(place, seconds)` leaves a double, three at most. `get_places()` and `get_echo_place()` say where they stand. A double holds its own copy of each ability it has fired. While a copy works, `player.offense.double_share` is above 0: hits are weaker, secondary and have `is_double`, and nothing heals. An ability that keeps something global (a rule, a trait, a second pool) must ask for that first, as `soul_shards.gd` does for its graves. Abilities that never fire, such as Blade Orbit, are not copied. `player.offense.after_fire` calls you each time an ability has fired.

**Looks.** `SoulFx` has the pooled effects: `ring`, `implode`, `sweep` (a scythe), `tear` (a soul leaves a body), `bite`, `flash`. `SoulThreads.of(self).draw(key, from, to, width, is_chain)` shows a thread or chain for as long as it is called every tick, and `flash()` shows one once. `SoulLook` has the shapes and `ghost_material()`. The grey of the Fading is in `mannequin.gdshader` (bits 22 and 23 of the limb mask, from `HordeAgents.soul_looks`). `FadingView` draws their souls in one batch.

`SoulChain` is one chain of Soul Chains: `get_prisoners()`, `anchor`, and `SoulChain.get_bound(self)` for everybody on any chain.

### Ki

`KiRules` (`KiRules.find(self)`), on the player, runs the class steps and knows every heavy blow. `RuptureRules` (`horde.status.ruptures`) runs the bursts. `HordeStrikes` (`horde.strikes`) gives the swarm real blows.

| Call | What it does |
|---|---|
| `ki.open_blow(hit, place, way)`, then strike with that `hit` | Makes the attack a heavy blow. Everything it hits is gathered. |
| signal `ki.heavy_landed(blow)` | Once for each heavy blow, in the tick after it. `HeavyBlow` has `foes`, `states` (what each foe carried when struck), `burns` (seconds each had been Burning), `origin`, `way`, `get_place()` and `is_free`. You may hit from the handler. |
| signal `ki.punched(place, way)`, `ki.note_punch(place, way)` | A fist of the player's own struck. Call the second for a new kind of punch. |
| `ki.try_safe(seconds)` | A moment in which nothing hurts the player. Refused if the last one is too fresh: safe moments fill half the time at most. Pass `true` for a skill, which has no such limit. |
| `ki.make_hit(source, damage, force)`, `ki.get_punch_damage()` | A finished Ki hit, and what one punch of this build is worth. |
| `ruptures.rupture(index, seconds, power)`, `rupture_foe(foe, ...)`, `is_ruptured(index)` | Ruptures by hand. A hit with the status Ruptured does the same. |
| signal `ruptures.burst_hit(place, serials)` | A body burst and hurt these. |
| `KiFloor.knock_down(horde, index, seconds)`, `knock_down_near(self, place, radius, seconds)`, `is_down(horde, index)` | Normal enemies only. One that lies down neither walks nor strikes. |
| `KiImages.of(self).leave(place, facing, seconds)` | An afterimage. Set `damage`, `rate`, `reach` on what it returns. Signal `punched(image, foe, way)`. `get_images()` lists them. |
| `KiFx.punch`, `heavy`, `ring`, `burst`, `palm`, `press`, `streak` | The pooled looks. `KiLook` has the shapes and materials. |

**Real blows.** Swarm enemies hurt by touch until a rule calls `horde.strikes.ask(&"my_rule", true)`. Then each one that reaches the player winds up and strikes, and the player can be gone by then. `missed(foe)` tells of every blow that found nobody, those of bosses too. `last_striker` is who struck last. `cancel(index)` stops a blow, `is_winding(index)` asks about one, and `turns` limits how many wind up at once. Always call `ask(..., false)` when the rule ends. `HealthComponent.take_damage()` returns false when a blow did nothing, and `turn_aside` is asked before a blow lands.

- A side effect (`HitInfo.is_secondary`) is never a heavy blow, and neither is what an image does.
- Many Bodies lets images repeat the player's abilities (`KiEcho`). It copies them the way `SoulDoubles` does, so `player.offense.double_share` is above 0 there too.
- `EnemyAttacks.tempo` and `horde.tempo` slow the bosses' attacks and the swarm. `EnemyAttacks.passes_under` lets ground attacks miss. Only one rule may set each at a time.

### Aegis

Two nodes on the player do the work. `AegisBarrier` (`player.barrier`, or `AegisBarrier.find(self)`) is the one barrier: what a blow takes, refilling, breaking and coming back. `AegisRules` (`AegisRules.find(self)`) answers blows, throws the pieces of a broken barrier, and runs the passives and class steps. A step extends `AegisStep` and overrides `_on_struck`, `_on_answered`, `_on_broke` or `_on_filled`.

A player has a barrier while they hold an Aegis ability or an Aegis class. `HealthComponent.guard` asks it about every blow, after armor. The swarm strikes real blows for as long (`horde.strikes`), so every blow has its striker.

**Hooks for Fusions.** The signals come in the tick after the blow, so a handler may hit enemies. The lists of functions are asked in the middle of a blow, so those must only note what to do. Take your function out again when the rule ends.

| Hook | What it is for |
|---|---|
| signal `barrier.struck(blow)` | Every blow. `AegisBlow` has `striker` (a `Foe`, or null), `place`, `way`, `amount`, `landing` (BARRIER, HEALTH, CAUGHT, DIVERTED), `catcher`, `style` (TOUCH, SHOT, CLEAVE, SLAM), `was_full`, `was_branded`, `is_broken`, `is_heavy`. |
| signal `barrier.broke(broken)` | `BarrierBreak` has `place`, `full`, `share_left`, `pieces` (one for ten points of the full size, 4 to 16), `striker` and `source` (the skill that broke it). |
| signals `barrier.returned`, `barrier.filled` | Broken is over. The barrier is full again. |
| `barrier.piece_takers` | `func(broken) -> bool`. True: the pieces are yours, and the burst does not happen. |
| `barrier.catchers` | `func(blow) -> bool`. True: you caught it. Set `blow.catcher` to a name. The next two blows always go through, unless you set `blow.is_free_catch`. |
| `barrier.catchers` | `func(blow) -> bool`. True: you caught it. Set `blow.catcher` to a name. The next blow always goes through, unless you set `blow.is_free_catch`. |
| `barrier.free_catchers` | The same, asked first and on every blow, for a catch that does not use up a turn. Crown of Thorns uses it. |
| `barrier.diverters` | `func(blow) -> bool`, asked while Broken. True: somebody else takes the blow. |
| `barrier.break_now(&"my_skill", has_burst)` | The player breaks it. Returns the `BarrierBreak`, or null if there was nothing to break. |
| `barrier.restore(amount)`, `restore(amount, true)` | Refills share 3% of the full barrier a second. Paid health (`true`) has 10% of its own. Returns what was added. |
| `barrier.spend(amount)`, `hold(seconds)`, `shorten_broken(seconds)` | Wears it down without a blow. Keeps it from breaking. Ends Broken sooner, never under three seconds in all. |
| `barrier.is_active()`, `is_up()`, `is_broken()`, `get_share()`, `get_full()`, `blow_count`, `blow_weight` | How it stands. Heavy blows count as three in `blow_weight`. |
| signal `aegis.answered(blow, foes)` | A blow was answered. `foes` holds the keys of everybody who felt it. |
| `aegis.answer_shapers` | `func(hit, foe)` changes an answer before it lands. |
| `aegis.answer_aimers` | `func(blow) -> Foe`: somebody else is answered in place of the striker. Null leaves it. |
| `aegis.answer_foe(foe, way)`, `aegis.answer_as_blow(foe)` | Answers one enemy. The second also sends the shared half to the Branded. |
| `aegis.make_hit(source, damage, force)`, `get_answer_damage()` | A finished Aegis side effect, and what an answer is worth. |
| `AegisBrand.put`, `put_near`, `is_on`, `take_off`, `find` | The Brand, for the swarm and bosses alike. |
| `AegisReflections.of(self).send(place, way, hit)`, signals `sent`, `touched` | A reflection, eight at most. |
| `AegisReflections.keepers` | `func(copy) -> bool`. True: this reflection is yours now that its charge is over. |
| `AegisHammers.of(self).drop(foe, hit, radius)`, signal `landed` | Anything of light that falls: hammers, the Skyfall shield, the keep. |
| `aegis.set_pace(index, pace, seconds)` | An enemy walks slower or faster for a time, without a state. |

- Do not add a second barrier. Blood's red shell already fills this one if there is one.
- Answers, shards and reflected blows of the class steps are side effects (`HitInfo.is_secondary`), so they set nothing off. What an ability throws or drops is a direct hit.
- `EnemyAttacks.style` says what kind of blow is landing. A new boss attack goes through `EnemyAttacks`, and an area that outlives its boss names it as `striker`, or nobody is answered.
- Rules that let the player walk through the crowd put their name in `PlayerCrowdPush.ignored_by`, so several can overlap.
- `AegisFx` has the pooled `ring`, `stamp`, `streak` and `pieces`. `AegisLook` has the shapes and materials. Everything is bright at its rim, clear inside, and thins out near the camera. Set `is_huge` on a drop that is larger than the player.

### Blade

- Every cut can take limbs (`HordeBodies.cut()`). Heavy enemies and bosses lose armor on the side that was cut instead, and cuts on that open side hit half again as hard (`ArmorSides`).
- `CutOnce` cuts each enemy once however long an attack lasts. Use it for anything that hangs, flies or sweeps. It knows enemies by `HordeAgents.serials`, which never change, while indices do.
- `PassedEnemies` notices whom the player runs past. Phantom Blades, Sheathe and Carried on the Wind use it.
- `PlayerOffense.blade_cut(direction)` fires when a Blade ability swings, at most about three times a second.
- A Blade ability calls `report_cut(direction, self)`. The Deathblade Fusion (`abilities/deathblade/`) copies the cut by the ability's id, in `DeadCuts`. A new Blade ability is copied as a plain sweep until it gets a case there.
- `SummonDash` rushes one summon along a path, and `FarSide` keeps it there for a while.
- The look is shared: `SlashFlash` (a thin line), `BladeArc` (a sweep), `SwordMesh` (steel and phantom swords), `SteelSparks` (pooled sparks and a short glint of light).

### Blood

- Every Blood hit opens a wound. `Wounds` (`horde.wounds`) counts them, up to ten on the swarm and twenty on a boss, and bursts them when full. Calls: `open()`, `open_around()`, `burst()`, `get_count()`, and `open_boss()`, `burst_boss()`, `get_boss_count()`. A burst never kills a boss. `HitInfo.wounds` and `HitInfo.bursts_wounds` do the same through a hit.
- The numbers that passives and class steps change are in `WoundRules` (`horde.wounds.rules`).
- `SpilledBlood` is the blood on the floor that powers can use: `SpilledBlood.of(node)`, then `spill()`, `is_wet()`, `get_places()`, `drink()`, `crawl()`. It is a capped set of floor cells that dry after eight seconds. `BloodSplats` in `scripts/gore/` is only a picture.
- `PlayerBlood` (`player.blood`) is health as a price. `pay()` never goes below 30% health and returns the strength to use: 1, or 0.5 when it could not be paid. All Blood healing goes through `heal()`, which is capped at 3 health and 1% of full health a second.
- `Prey` lets one script aim at a swarm enemy or a boss without asking which it is.
- The look is shared: `BloodLook` (materials and meshes) and `BloodFx` (pooled rings, bursts, tendrils and mist).

### Bloodbound (Blood + Necromancy)

- `BloodboundRule` (`abilities/bloodbound/`) splits the player's damage with the army through `HealthComponent.share_damage`. `BloodThreads` draws the threads. `ArmyRecruiter.pay()` takes health once the Souls run out.
- A Blood Thrall opens wounds and heals the player (`HitInfo.feeds`). Raise Dead's warriors are thralls with their tier. Any other summon becomes one with `summon.fill_with_blood()`.
- `ClosedRanks` is the army order behind Close Ranks. The Abomination is a passing summon with its own copy of its `SummonType`, so it can grow. `AbominationBody` sews more mannequin parts onto it.
### Crimson Edge (Blood + Blade)

- A cut that kills throws needles: `CrimsonEdgeRule` listens to `agent_killed`, and `BloodNeedles.of(node)` keeps every needle, 40 at most. `throw()` makes them, `gather()` and `take_gathered()` let Red Draw hold them back.
- Guillotine drinks spilled blood and drops a `FallingGuillotine`. Red Draw is `RedDrawBlade`. The shapes are in `CrimsonShapes`.
- `DeathInfo.source` says what killed an enemy. Blood Blades reads it.

### Bloodgrip (Blood + Force)

- `BloodgripRule` (`horde.wounds.grip`) books a yank when `HordeDamage` or `BigEnemy` reports a Force hit on a Bleeding enemy, or when a Bleeding body thrown by a Force ability lands. The yank starts in the next tick. Side effects (`is_secondary`) never yank.
- `Wounds.join()` and `join_boss()` give two enemies the wounds of both. `HordeBodies.let_go()` ends `carry()` with a straight fall.
- `Puppet` is one seized enemy, for Marionette and Tyrant of Flesh. `Curtain` is the clap of Curtain Call. `StringWhip`, `BeatingHeart` and `Implosion` are the three transformations.
- `RedStrings.of(node).draw(from, to, width)` shows a string for one tick. Call it on every tick.

### Kinetic Inferno (Fire + Force)

- `KineticInfernoRule` (`horde.bodies.force.fire`) moves burning floor toward open wells, lets thrown bodies take it along, and lights the floor where a Burning body lands. Set `FirePatch.is_carried` on a fire that must stay with something else. `FireShot.bend()` turns a fireball in flight.
- `RollingComet` is the ball of Comet, and of the class steps of Firelift. `FireCarpet` is the floor that Firelift tears up. `FurnaceHeart` sits in a `ForceWell`, and `OrbitingSuns` around the player.

### Infernal Legion (Fire + Necromancy)

- `BurningDead.of(army)` keeps the burning skeletons: `raise()`, `explode()`, `release()`. They are passing dead with `Summon.march_to` set, 20 at most, and never push another summon out. `InfernalLegionRule` raises one for every enemy that dies Burning, except those that their own explosions kill.
- The look is `SummonLooks.Look.EMBER`. `BurningDead` draws the flames on everyone who wears it, the Ember Guard too.
- `PyreFire` is the bonfire of Funeral Pyre. It listens to `ArmySim.fell`. `DamnedTower` is the tower of the class skill, carried by `SummonThrows`.
### Hellfire (Fire + Blood)

- `HellfireRule` (`abilities/hellfire/`) runs fire along `SpilledBlood`, cell by cell. `HellfireRule.touch(node, place, radius)` lights the blood there. `pour()` puts burning blood on a dry floor. Both do nothing without the Fusion, so any fire may call them. `Hits.circle` with a Fire hit, fire rings and fire patches already do.
- A burning enemy on its feet does not light its own trail. One that dies does. Otherwise no trail would live long enough to be led anywhere.
- `BloodRain.of(node).toss()` throws one gout of blood, lit or wet. Blood Sun, Hellmouth and the Sovereign's leap use it.
- `BloodFireView` draws the burning floor, `HellfireLook` holds the crimson fire materials.

### Searing Edge (Fire + Blade)

- `SearingEdgeRule` (`abilities/searing_edge/`) keeps the hanging lines. Every cut calls `SearingEdgeRule.leave()`, `leave_walls()` or `leave_arc()` with its own `HitInfo`. They do nothing without the Fusion. **A new Blade cut must call one of them**, next to `report_cut()`.
- A `HangingLine` is one line, a pair of walls or a ring. A `LineVolley` is a set that ignites together. Signature and The Sun's Edge are volleys of copied lines.
- `HorizonBlade` is a row of columns one meter wide, so that a wall stops only the part that meets it.
- A line in the way of a `FireShot` cuts it in two while it has `splits` left (Split Sun).

### Thermal Shock (Fire + Frost)

- `ThermalShockRule` (`abilities/thermal_shock/`) ends fire and ice that meet, on enemies and on the floor. `HordeStatus.react()` and `BigEnemy` ask it about each hit. `touch(node, place, radius)` tells it about fire without a hit. `is_lit()` answers whether fire touches a place.
- `SteamClouds` (`scripts/steam/`) holds up to eight clouds. `lay()` in an existing cloud widens it. `SteamPuffs` draws all steam in one batch.
- `LostEnemies` (`horde.lost`) makes up to 40 enemies in steam wander for at most three seconds. An enemy that found the player again cannot be lost for three seconds. Bosses are never lost.

### Cold Steel (Frost + Blade)

- `ColdSteelRule` (`abilities/cold_steel/`, `ice.steel`, null without the Fusion) keeps the veins. `HordeDamage` asks it about every cut. A cut on a Chilled enemy starts a vein, and a cut on a white one kills. `whiten(index)` makes a Frozen enemy white at once.
- Secondary hits are not cuts here. Freezes go through `IceRules`, so the Thaw rules hold.
- The attacks are in `scripts/coldsteel/`: `StuckSwords`, `StuckAxe`, `IceSwords`, `PendulumBlade` and `SilentCut`. `IceRow.raise` and `IceRow.on_grown` let a transformation change Glacier Breaker's row.
### Glacial Cataclysm (Force + Frost)

- `IceSlides` (`abilities/glacial_cataclysm/`) moves the sliding bodies. `IceSlides.of(node)` is null without the Fusion. `ForceThrows` and `HordeDamage` offer it every Force push on the swarm, so a new Force ability needs nothing more.
- One `Push` is one budget: every body it sets off shares its 20 slides, its bounces (Bank Shot) and whether it freezes those it strikes (Cold Collision). `make_push()` and `start()` slide a body without a Force hit.
- An `IceSheet` laid with the source `IceSlides.RINK` is so smooth that enemies slide on it without being Frozen (The Rink, Sheer Ice).

### Frozen Legion (Frost + Necromancy)

- `IcePlates` (`abilities/frozen_legion/`) keeps the plates of ice. `IcePlates.of(node)` is null without the Fusion. `wear()` gives a summon a plate, `step_out()` raises a soldier in one, `shelter()` hides the summons in a circle.
- `ArmySim.guards` is a list of functions that may take a blow for a summon. `ArmySim.hurt()` asks them first and tells them who struck. **A new attack on the army should pass its striker**, or a plate breaks without freezing anybody.
- `ColdPair` is one summon of Cold Embrace and its enemy. `StuckBodies` are the statues on a Glacier Colossus.

### Red Ice (Blood + Frost)

- `RedSpikes` (`abilities/red_ice/`) keeps every patch of red ice, 60 at most, and the spikes on the backs of Frozen enemies. `RedSpikes.of(node)` is null without the Fusion. `Wounds` reports each drip of blood to it.
- `RedEruption` turns spilled blood into red ice in a wave (Crimson Glacier, Red Winter).
- `StakeRow` is Impaler's Row, as a line or as a ring. It holds the enemies that hang on it with `HordeBodies.carry()`.

### Storm Edge (Lightning + Blade)

- `StormEdgeRule` (`abilities/storm_edge/`, `shock.edge`, null without the Fusion) sends a cut along with its arc. `ShockRules.discharge()` takes the hit that set the charge off, and `ShockArcs` calls `edge.repeat()` where the arc lands. Any cut that is not a side effect works, so a new Blade ability needs nothing more. Twenty a second at most.
- `StandingSwords.of(self).drop(place, hit, seconds)` stands a sword in the floor that flies at whoever is behind the player once they run past. `edge.blades.stab()` leaves a blade that lightning drives in again (`DrivenBlades`). `DeadQueue` is the trap in a hanging Cross Slash. `ReturningBlade` is Returning Thunder. `StormSteel` makes the swords.
- `PerSecond` (`combat/`) counts anything that has a limit per second.

### Skyhold (Lightning + Force)

- `SkyholdRule` (`abilities/skyhold/`, `SkyholdRule.find(node)`, null without the Fusion) lets every Shocked enemy in the air strike the one beneath it. It looks at the body flags, so anything that lifts or throws enemies works. 12 pieces at once, 3 strikes a second on one enemy.
- `hold_piece(key, place)` lets something that is no enemy strike as well (`HangingStones`). `room()` says how many more light enemies may be lifted: 40 off the ground at most. **Ask it before you lift anybody for Skyhold.** The older Force abilities do not ask, but what they lift is counted.
- `LiftedBodies` holds the enemies of one piece: `take()`, `carry()`, `drop()`, `fall_on()`. `Updraft`, `BallCargo` (Rising Ball), `DriftingCloud` (Anvil Cloud) and Throne of Storms use it. `StormPuffs` draws the dark cloud in one batch.

### Plasma (Fire + Lightning)

- `PlasmaRule` (`abilities/plasma/`, `PlasmaRule.find(node)`, null without the Fusion) joins enemies that are Burning and Shocked by a beam and cuts whoever crosses one. At most 15 beams, and an enemy is cut at most twice a second by all of them together. A cut is a side effect: it discharges nobody.
- `join(a, b, seconds)` makes a beam for another piece of the Fusion. An end is a `Foe` or a Callable that returns a place. **It takes the place of the oldest beam between enemies, and returns null when all 15 belong to such pieces.** `Hot Wire`, `Tethered Sun`, `Live Rail` and `FurnaceOrbs` (Arc Furnace) use it.
- `PlasmaRod` is the rod of Grounding Rod. While it stands, new beams run to it. `PlasmaBeamsView` draws all beams in one batch.
### Absolute Storm (Frost + Lightning)

- `AbsoluteStormRule` (`abilities/absolute_storm/`) hangs on `shock.arcs.cold`, which is null without the Fusion. An arc that leaves a Frozen enemy asks it whom to freeze. `AbsoluteStormRule.set_off(self, foe, hit)` shocks an enemy, strikes it and so discharges it.
- `StormFence`, `IceTrees`, `LiftedStatues` and `ThreadRun` are one attack each. `Pinball` tells a `LightningBall` which way it bounces off a statue.
- `FrostLook.make_crystals()` builds any shape out of crystals.

### Live Blood (Blood + Lightning)

- `shock.struck` is sent for each enemy the player's lightning strikes, and `shock.landed` for each bolt from the sky. Side effects send neither. **A handler must not hit anybody**: it notes the place and acts in the next tick.
- `LiveBloodRule` (`abilities/live_blood/`) carries strikes to others who stand in blood. One enemy is struck this way at most every 0.4 seconds.
- `BloodCurrent.spread(self, place)` finds every place that spilled blood leads to, and the way there. Red Conductor and Bloodstream use it.
- `CopperRod` is a standing lance. `LightningRods.next()` asks it first, so every ability that looks for a rod finds it. `PoolTwitch`, `StoppedHeart` and `LiveWire` are one attack each.

### Storm Legion (Lightning + Necromancy)

- `StormLegionRule` (`abilities/storm_legion/`) listens to `shock.struck` and `shock.landed` and wakes graves. `StormLegionRule.of(self)` is null without the Fusion. `wake(grave)` ignores the half second.
- `Galvanized` (`rule.galvanized`) keeps the summons with a current in them. `charge(summon, 5.0)` adds one. It sets `Summon.haste` and `Summon.shock_power`.
- `Breath.strike()` is a bolt whose victims sit up as passing dead. Breath of Life and `WakingSky` use it.
- `HuntRide` is one ride of the Wild Hunt, and `BoneHorses` draws the horses. `LivingMast` and `ThunderKnife` hold what those two transformations do.

### Open Vein (Blood + Void)

- `OpenVeinRule` (`abilities/open_vein/`, `horde.wounds.vein`, null without the Fusion) hears every Blood and Void hit on an enemy with five wounds, and lets it come out of the furthest other one in the next tick. **One attack is one `HitInfo`**: `HitInfo.passed_wound` says it has been through. Set it yourself on an attack that must stay out of the rule. Eight exits a second at most.
- `Wounded` finds enemies by their wounds, swarm and bosses alike: `furthest()`, `nearest()`, `most_in_view()`, `all_near()`.
- `VeinTears.open(self, place, size)` shows a red tear for a blink. `VeinTears.make()` gives one that you open and close yourself.
- `VeinRunner` steers a `VoidOrbShot`, `RedCell` feeds a `RiftCell`, and `Leech.burrows` is Burrowers. `AbyssHeart` is one Heart of the Abyss. `WoundThrow` is one Exit Wound: it holds the bodies in a `RiftStore`.

### Dimensional Storm (Lightning + Void)

- `DimensionalStormRule` (`abilities/dimensional_storm/`, `find(self)`, null without the Fusion) hears `RiftRules.moved` and sends a bolt after every relocated enemy that is Shocked. Six bolts a second, more wait up to 1.25 s. A bolt is secondary, Shocks nobody, discharges nobody and enters no portal, so it cannot set off another.
- `strike_line(from, to, hit, skip, counts, most_each)` is one bolt of your own. `claim()` asks for one of the six first. `spare(serial)` says that this move draws no bolt, because you drew it. `make_bolt_hit()` makes the hit.
- `StormDoor.put_on()` belongs to a portal, `Snapback` to a `Collapse` and `StormBelow` to a `StormCloud`. `SkyCrossing` is one Crossed Skies. `BanishedRing` is one Banishing Thunder and `StormWheel` its last step.
### World Cut (Void + Blade)

- `WorldCutRule` (`abilities/world_cut/`, `WorldCutRule.find(node)`, null without the Fusion) hears of every hit through `rift.hit_listeners` and counts what one `HitInfo` has hit. `rift.hit_way` is the way that hit travels. **A new cut must use one `HitInfo` for all its targets, or it never opens a line.**
- `slip(middle, way, length, hit)` opens a line by itself, without the four seconds. The Edge of the World uses it.
- `RoomGap` is The Divide. `ArmoryVolley` is one volley of The Open Armory. `SingleFile` folds a group into a line and shares cuts along it (`Collapse.file_toward` turns it on). `FarWave` answers a Severing Slash. `TwoCircles` tells Blade Orbit where each blade's circle has its middle.
- `SpaceTear.open()` (`scripts/void/`) shows a small upright tear. It is no portal.
- A shader value has to be set once before a tween can change it.

### Terminal Velocity (Void + Force)

- `TerminalVelocityRule` (`abilities/terminal_velocity/`, `.find(node)`, null without the Fusion) hears of every throw through `horde.bodies.force.falls`. **Throw with `force.throw`, `hurl` or `lob` and the body falls on through the floor. Throw with `bodies.toss()` and it does not.** `spare(serial, seconds)` leaves one body out.
- It moves bodies in a `rift.settlers` call, after they have landed.
- `CannonMouth.make(self, portal, impact)` turns a portal into a cannon through `portal.on_enemy`. `Vise.close_on()` pushes one enemy from two sides. `BentSpace` is the black point. It turns everything in the group `PortalShots.SHOTS`, ice shards, arrows and thrown bodies.
- `FallingPillar` is Bottomless Pillar. `EndlessFall` is one use of The Bottom Falls Out. `HoldingHole` is the black hole at its end.
- `RiftHoles.open(self, place, radius)` shows a pooled round hole in the floor or in the air.
- `portal.far_look` changes how wide the far mouth looks, or hides it.

### Rift Legion (Void + Necromancy)

- `GraveRoads` (`abilities/rift_legion/`, `RiftLegionRule.find(node).roads`) is an order of the army. Six times a second it looks for idle summons near a grave and for warriors that hold somebody beside one. `travel(summon, from, to)` sends one by hand.
- Whoever comes up knocks over up to four light enemies beside the grave.
- `BuriedFists.strike()` is called by `ArmyCombat` for every slam while the army has the rule `buried_fist`. `ArrowsFromBelow` answers for an archer that cannot shoot anybody. `ReturnFare.make()` goes into `portal.on_enemy`.
- `DeadFile` is one Long March. It moves its dead itself (`is_led`), so nothing hurts or stops them. `LegionFall` is one use of Down Together.
- Both put everybody back on the floor if they are freed early.
### Riftfire (Fire + Void)

- `RiftfireRule` (`abilities/riftfire/`, `RiftfireRule.find(node)`, null without the Fusion) keeps one portal open for good: `rule.pair`. It opens again beside the player when they walk away from it. `rule.open_trapdoor()` lays it flat for a moment.
- `FireCrossing` copies burning floor and bursts of fire from one mouth to the other. `Hits.circle()` and `FireRing` report every fire area to `RiftfireRule.touch()`. What has crossed is marked (`FirePatch.has_crossed`, `FireShot.has_crossed`) and never crosses again.
- `HellgateFall` is the gate and its curtain. `open()` takes the place of the one that stands. `FurnaceFlames` is a child of a `RiftCell` and holds up to eight flames.

### Frozen Dimension (Frost + Void)

- `FrozenDimensionRule` (`abilities/frozen_dimension/`, `FrozenDimensionRule.find(node)`, null without the Fusion) hears of Void hits through `rift.hit_listeners`. `rule.gone` is a `GoneBodies`: everybody who is out of the world. `gone.take(index)` sends one away for three seconds. At most 25 are gone at once.
- `WorldStop.begin(player, 2.0)` stands the world still for Step Outside. It switches off every child of the level but the player and the screens, without pausing the tree, and puts it all back when the time is up, the player dies, or the level goes. `WorldStop.is_on(node)` is true meanwhile. A new child of `Player` stops too, unless its name is in `_PLAYER_KEEPS`.
- What counts time in physics ticks (`Engine.get_physics_frames()`) does not stand still by itself. `WorldStop` moves the clocks of the swarm's ice and numbness.
- `SnowGlobe` is what a `Collapse` with `globe_time` leaves. `UpsideHall` and `HallIcicles` are the Inverted Hall.

### Soul Reaver (Blood + Soul)

- `SoulReaverRule` (`abilities/soul_reaver/`) sets `player.blood.over_full` and `player.souls.over_full`, which hear of healing that found no room, and `player.blood.pay_instead`, which is asked when the player cannot spare the health. One Soul is worth 1% of full health both ways.
- `SunderedSoul` is a torn-out soul. It is a real member of the swarm, so every attack can find it, but its limbs are hidden, it does no harm and its health is refilled each tick. What it suffers reaches the body in the next tick. `HordeSim.take_out()` removes it.
- `CupFlood` is a `RedTide` that heals and can run back. `BottomlessCup` is the whirlpool it can leave. `Leech.souls` above 0 makes a wraith.

### Soulflame (Fire + Soul)

- `SoulflameRule` (`abilities/soulflame/`, `find(self)`, null without the Fusion) gives a wisp for each enemy that dies Burning and sends them all out when a Soul ability has fired. `give_wisp(place)` makes one yourself. `take_wisp` lists those who are asked first and may keep it: `BlueHearth` does.
- `BlueWisps.of(self)` holds every wisp: following, waiting or hunting. The ones that follow hang on each other by springs, so a sharp turn swings them out.
- `BlueFire.of(self)` draws every blue flame in one batch. `add()` once a frame, `rise()` for one that leaps up, `stream()` for fire drawn to a node.
- `TorchShard` and `DrawnFlame` hold what those two transformations do. `VigilCircle` is one Vigil and `LastLight` its last step.

### Spirit of Winter (Frost + Soul)

- `SpiritWolf` (`abilities/spirit_of_winter/`) is the white wolf. `find(self)` gives it, or null. `call_to(player, place)` calls one, `feed()` makes it stay and grow, `howl(hit)` and `carry()` give it work. It is not a summon: enemies ignore it. `WolfTrail` finds its way round the crowd, `WolfHunt` its prey.
- `WolfView.of(self).add(place, yaw, size, pose)` draws any white wolf, once a frame. All of them are one batch: the mesh is in `WolfShape`, and `winter_wolf.gdshader` makes it run.
- `HowlWave.send()` is a howl in a cone, `send_round()` one in a circle that breaks ice.
- `SnowPack.of(player).join(place)` adds a small wolf. `Fetch` steers a shard to the wolf and back. `FrozenShackles` weighs a Soul Chain down.

### Spirit Storm (Lightning + Soul)

- `SpiritStormRule` (`abilities/spirit_storm/`, `find(self)`, null without the Fusion) keeps the souls of the Marked dead through `soul_takers` and pays them back later with `souls.hand_back(death, taker)`. `get_souls(self)` gives the `StandingSouls`: `add`, `nearest`, `light`, `send_home` (it pays) and `take` (it does not).
- Lightning goes over souls with `rule.lead(from, reach, skip, used)`, which leaves souls alone that lead to nobody, and `rule.cross(from, path)`, which draws it. `SpiritCurrent` does this for Chain Lightning, `lead_arc()` for shock arcs: twelve arcs a second at most, no new arcs, and `arc.boost` raises an arc's damage but never the charge it leaves.
- `HeldHands` belongs to `SoulDrain`, `GhostCargo` to a `LightningBall`. `BansheeRun` is one Banshee and `SoulMarch` one Last March with its class steps. Their hits come from `make_side_hit()`: they Shock and discharge nobody.

### Devouring Abyss (Void + Soul)

- `AbyssRule` (`abilities/devouring_abyss/`, `find(self)`, null without the Fusion) owns the `HungryHole` (`get_hole(self)`). Souls torn within 5 m of it fly into it first (`AbyssSouls`), widen it and are then paid with `souls.hand_back()`. `HungryHole._FOOD` and `_SHRINK` decide how wide a steady stream keeps it.
- `rule.swallow(index)` drops a Fading normal enemy in, ten a second at most. `AbyssFalls` always ends a fall with an execution, so nobody stays under the floor. `rule.touch(place, radius)` is what the hole does to everybody on it; `LooseTooth` uses it too.
- The hole follows by itself. Others move it with `jump_to`, `open_at`, `led_to`, `stay` and `pinned`. It never comes nearer to the player than its rim and 1.2 m, is shut inside walls, and doubles leave it alone.
- `AnchorChain` belongs to a `SoulChain`, `FarBreath` to `NullField`. `ThingBreach` is one breach of The Thing Below and `HangingCrowd` one By the Fingertips with its class steps. `AbyssView` draws a hole.

### Death Warrant (Soul + Blade)

- `DeathWarrantRule` (`abilities/death_warrant/`, `marks.warrant`, null without the Fusion) chooses who is Condemned and counts the row. `HordeDamage` asks it about every cut. A cut that is not a side effect beheads, so a new Blade ability needs nothing more. A tough enemy or a boss is bitten, and the blade moves on.
- `condemn(foes, seconds)` hangs a blade over more necks for a time. `get_nearest(place, reach)` is the Condemned enemy to aim at. `row` is how many heads have fallen in a row, and `player.offense.cut_length` is what it is worth. A cut with a length of its own multiplies by it.
- `HangingBlades` draws every blade in one batch, those of Patient Swords too. `GhostSteel` makes the sword and the scythe. `RiderCharge` is one charge of the Pale Rider and the lane it leaves.

### Out of Body (Soul + Force)

- `OutOfBodyRule` (`abilities/out_of_body/`, `horde.bodies.force.souls`, null without the Fusion) is told about every push of Force by `ForceThrows`, `HordeDamage` and `BigEnemy`. `take()` returns true if the soul took the push, and the body is then not thrown. `knock(foe, way, reach, seconds)` sends any soul out, `grip(foe)` takes hold of one, and `can_leave(foe)` says whether the limits allow it.
- A `LooseSoul` is one soul that is out. Call `hold(place)` every tick to carry it, or `fling(velocity, distance)` to let go. It goes home by itself. `GhostStones` and `FlailSwing` do this. Whoever it passes is struck by the rule.
- An empty body is held and numb, and its radius is below zero, so nobody bumps into it. `HordeSeparation` skips such pairs. The rule puts the radius back. `LooseSoulView` draws the souls and their cords.
- `SoulChain.is_loose` is Loose Anchor. `ForceBolt.souls_left` is Straight Through.

### Death Dominion (Soul + Necromancy)

- `DeathDominionRule` (`abilities/death_dominion/`, `of(self)`, null without the Fusion) is one of the `soul_takers`. It keeps every fifth soul and sends it into the nearest summon in the next tick. `raise_shadow(place, seconds, source, strength)` stands a dead enemy up as a black passing body. `take_recent()` gives the places where enemies died just now. Kills whose source is in `QUIET` raise nothing: list a new kind of risen enemy there.
- `Wraiths` (`rule.wraiths`) keeps who is one. `turn(summon, seconds)` makes one. The army reads `Summon.is_wraith`: it is not solid, so it holds nobody and the swarm cannot strike it, its hits Mark, and `ArmyCombat` calls `reap()` where its blow lands. `Grave.is_haunted` makes the next one out of a grave a wraith, by way of `ArmySim.climbed`.
- `Summon.foe` is the only enemy a summon fights while that one lives. `StolenShadow` and `ChainGang` use it.
- `ShadowStrip` is one Long Shadow. `has_place()` says who stands in it. `OpenMouths` is called by `BoneEruption` as it bursts.

### Galvanic Fist (Ki + Lightning)

- `GalvanicFistRule` (`abilities/galvanic_fist/`, `find(self)`, null without the Fusion) answers `ki.heavy_landed`: Shocked enemies near copy the blow. It uses up their charge with `punches.spend_charge(foe)`, which makes no arc. Blows of an afterimage are not copied by the rule; Second Teacher does that.
- `CrowdPunches` (`rule.punches`) makes enemies punch each other: `throw(foe, way, damage, source)` and `throw_wide(foe, damage, source)`. `damage` is a finished number, and the hits are side effects. `rule.answer(foe, damage)` is a wide punch that keeps a boss to one swing in five seconds.
- `SpeedBag` belongs to Ball Lightning and stays with the player, so it is not in `LightningBall.get_all()`. `StormAnswer` is a child of a `StormCloud` and takes over its strikes.
- `FistWatch` (`scripts/ki/`) tells when any Ki ability of the player strikes, not Flurry alone. Speed Bag and The Giant Within use it.

### Vanishing Blow (Void + Ki)

- `VanishingBlowRule` (`abilities/vanishing_blow/`, `find(self)`, null without the Fusion) owns the `Outlines`. `outlines.take(index)` knocks a normal enemy out of the world, and it is back after `GONE_TIME`. Pass `true` to go past the limit of twelve, as Shattered Air does. Each has a `RiftStore` of its own, and all come back when the rule ends.
- `LateFists` (`rule.fists.leave(foe, way, damage)`) lands a blow again on a heavy enemy or a boss that has not moved 2 m.
- `OpenCorners` lets enemies fall through images whose `corner` is above 0. `FistClock` is one Room of Fists. `CrackedAir` draws Shattered Air.

### Borrowed Strength (Soul + Ki)

- `BorrowedBlow` (`abilities/borrowed_strength/`) knows the five strengths. `read(horde, type_id)` finds an enemy type's strength from its data, so a new enemy needs no entry here. `perform(self, strength, place, way, damage, source)` throws one. The hits are side effects.
- `BorrowedStrengthRule` (`find(self)`, null without the Fusion) holds the strengths taken: `held` (oldest first), `last` and `worn`. `take(strength)` gives one. `BorrowedArms` draws them.
- `HeavyBlow.kinds` and `HeavyBlow.fading` hold each foe's type and whether it was Fading just before the blow, because the dead can no longer be asked.
- `ShortLeash` belongs to `SoulDrain`, `GiantLook` to The Giant Within. `KiWaveFront.carried_to` is Carried Off. `WornBody` takes the player's damage through `health.share_damage` and passes the rest on to whoever had it before.
### Empty Sword (Blade + Ki)

- `EmptySwordRule` (`abilities/empty_sword/`, `find(self)`, null without the Fusion) sends a cut ahead after every heavy blow, at most one a second. `get_length()` is how long the next one is: the way run since the last, 3 to 16 m. `make_hit(worth)` is a cut by an empty hand, counted in punches. Signal `sent(from, way, length)`.
- Its cuts belong to Blade, so they are never heavy blows and cannot set off the rule again.
- `PathCut.follow(self, path, hit)` cuts along any line of points, corners and all.
- `TurnedWrist` spends an enemy's next blow on its neighbor. `DuelShadow` is one shadow of The Other Duelist.

### Rebound (Force + Ki)

- `ReboundRule` (`abilities/rebound/`, `find(self)`, null without the Fusion) keeps the balls and moves them. A `ReboundBall` carries its living enemy along. If that enemy dies, a plain body takes its place and the rally goes on.
- `launch(index, way)` makes a ball without a heavy blow. `drive(ball, hit, half_width, bounces)` sends one straight through everything. `set_post(foe, seconds)` makes all balls fly at one enemy. `smash` is called for the next ball that comes back.
- A new thing that balls bounce off joins `BackboardPane.GROUP`.
- `HordeStatus` tells the rule of deaths by way of `horde.bodies.force.rally`. `ruptures.keeper` holds back the burst of a Ruptured ball, and `ruptures.release()` lets it go when the rally ends. There is one `keeper` at a time.

### Hollow Fist (Necromancy + Ki)

- `HollowFistRule` (`abilities/hollow_fist/`, `find(self)`, null without the Fusion) raises a skeleton from each normal enemy that a heavy blow kills. It reads `DeathInfo.is_heavy_blow`. `raise_bones(place, way, is_big, seconds, passes_on)` stands one up for a skill. `last_place` is where the last heavy blow landed, `INF` before the first.
- The skeletons are passing dead of the army, so army cards and rules reach them.
- `CornerBones`, `WokenFloor` and `SparringGiant` are the three transformations. `StiffDead` leads the four corpses of Stiff Procession itself. They are not summons.
- `KiImages.Copy.act` gives an afterimage something else to do than punch. Waiting Swordsman and Bones at the Corner use it. `KiWaveFront.rolled` tells where a wave is.
### Heartbeat (Blood + Ki)

- `HeartbeatRule` (`abilities/heartbeat/`, `find(self)`, null without the Fusion) beats, faster the lower the player's health. `beat` is sent after the hits of each beat. `beat_now()` beats once more. `claim_punch()` is true once after each beat and is what Racing Fists asks.
- `HeartInFoe` is the second heart. It rides on an enemy, hangs where that one died, and can leap into the next. Enemies between two hearts at most 14 m apart are hit by both.
- `Drumroll` holds the waiting fists as a child of Spirit Fists. `BloodRingWave.returns` makes any blood ring run back in (Double Beat).

### Dragon Fist (Fire + Ki)

- `DragonFistRule` (`abilities/dragon_fist/`) listens to `KiRules.heavy_landed` and throws a `FireCone`. `HeavyBlow.burns` holds how long each struck enemy had burned. What Bellows adds is kept in the rule, not in `burn_ages`, because Flashpoint counts those. Bosses do not keep how long they burn, so the rule counts it. Three cones a blow and eight a second at most.
- `HeavyBlow.seals` above 0 keeps the fire inside for that long: `SealedSuns` (Sleeping Sun).
- `FlyingDragon` hunts from one Burning enemy to the next, or flies straight. `CoiledDragon` lies around the player until the next heavy blow. Both look like `DragonBody`.
- `DragonFire.of(self)` draws every flame of this Fusion in one batch. It leaves out those between the camera and the player.

### White Crane (Ki + Frost)

- `WhiteCraneRule` (`abilities/white_crane/`) decides when the player kicks, counts to six and makes them rest. `CraneFlight` works out the movement, `KickTargets` who can be kicked. The signal `kicked` comes with every kick.
- It moves the player through `SkillSlots.movers`, a list of nodes with the same four movement functions as a skill. They are asked after the skills, and `is_skill_moving()` tells them to stand back.
- In flight the swarm near the player does not strike. Nothing else is blocked: arrows and bosses still hit.
- `Perch` is the pillar on an `IcePrison`. It has no collider: `CraneFlight` holds the player on top. `FrozenRoad` tells `KiWaveFront` whom to leave standing. `GlidingCrane` is the bird of Snow Crane.

### Misdirection (Aegis + Void)

- `MisdirectionRule` (`abilities/misdirection/`, `find(self)`, null without the Fusion) picks the target: the toughest enemy in the camera's view, behind no wall, within 25 m. `get_target()` returns it. `swing(foes, 5)` makes these strike it out of rifts.
- `RiftBlows` (`of(self)`) lands a blow out of a small rift: `land(foe, from, hit, delay)`. `most` on the returned `Blow` limits the health it takes. A rift is no portal and nothing else goes through.
- `WrongTurnRift.swallows(source, foe, style)` is asked in `EnemyAttacks.hit_circle` and `hit_line` and in `HordeStrikes`. True: the blow is gone and comes out in the crowd. A new boss attack that should go in must strike through those with its brain as `source`. Rings, circles that stay on the floor and charges do not.
- `Portal.is_carried` lets a near mouth move. Whoever sets it moves `near` and `near_way` every tick (Shield Door in `rift_portal.gd`).
- `BastionRing.stands_for` makes a ring the second of two. It lasts as long as the first and answers when that one does.

### Afterlife (Soul + Aegis)

- `AfterlifeRule` (`abilities/afterlife/`, `find(self)`, null without the Fusion) runs the ghost while the barrier is Broken: `is_ghost()`, `taken_count`. `GhostLook` hides `VisualRoot/Body` and draws the ghost in its place.
- `leave_suit(place, yaw)` leaves an `EmptySuit`, one at a time. It answers with `aegis.answer_foe` and ends with `aegis.burst`.
- `BastionRing.is_funeral` keeps a ring open while the player is a ghost. `TombOfLight` is one Locked Tomb.
- Dead Reflection lowers the attacker's health to just under its Fading line and writes the loss down in `DamageLog`.

### Broken Guard (Ki + Aegis)

- `BrokenGuardRule` (`abilities/broken_guard/`, `find(self)`, null without the Fusion) takes the pieces of the barrier with a `piece_taker` and holds `plates`. `send_plate(way)` lets one fly. `FistPlates` draws them.
- `GuardPlates` (`of(self)`) flies anything that shoves a crowd ahead of it: `send(place, way, reach, half_width, hit, shape)`. Plates, punched shields, the wall of Shell Breaker and the Unbroken Fist all use it. At most 24 fly at once.
- `CollarHand` is one open hand of Spirit Fists. `RingRopes` is a child of a `BastionRing`. `GripHand` draws Iron Grip.
- A Fusion's form of Bastion stands in the place of Tower Shields, so Walking Fortress raises towers by itself.

### Shatterguard (Blade + Aegis)

- `ShatterguardRule` (`of(self)`, null without the Fusion) is a piece taker of the barrier. Broken pieces become `swords` (`ShardSwords`), which circle the player until the barrier returns. Break the Vow sets `vow_way` before it breaks the barrier, and that break throws them as a row first. A barrier that was partly spent gives fewer.
- `ShardSwords` arms, throws, sends out (`lunge`) and gathers the swords in one batch. `BarrierSteel` is the look of every sword made of barrier light.
- `Riposte` belongs to Cleave, `AnsweringSword` to Guardian Shields (Sword and Shield), `PolishedSteel` to Mirror Ward. `DuelingRing` is the ring of Trial by Combat.

### Recoil (Force + Aegis)

- `RecoilRule` (`of(self)`) counts the dents and fires the next jump. `RecoilFlight` moves the player, throws the crowd aside and lands. Call `flight.fire(way, reach, dents)` for any other launch. `flight.shots` and `flight.landings` only count up, so an ability can watch them.
- A flight is a callable in `SkillSlots.movers`. The player asks each mover for a velocity after the skills. Use it for any movement that is not a skill.
- `Wingspan` belongs to Guardian Shields, `LongDrop` to Retribution, `BackBlast` to Kinetic Explosion. `ForceDisc` is the disc of Springboard.

### Deathwatch (Necromancy + Aegis)

- `DeathwatchRule` (`of(self)`) is a piece taker and a diverter of the barrier. The nearest summons run in and become `ShieldBearers`. While the barrier is broken, a blow on a player within 2 m of one hits the bearer. Each catches two, and the next blow always gets through to the player.
- With no army three passing dead take the pieces. They leave when the barrier returns.
- `march(count, way, wants_army)` sends an `OathMarch`, the row of Break the Oath.
- `FallenVerdict` belongs to Retribution, `Mausoleum` to Bastion, `SwornKnife` to Shadow Assassin. `StoneCoffin` is the coffin of Sarcophagus.

### Martyr (Blood + Aegis)

- `MartyrRule` (`abilities/martyr/`, `find(self)`, null without the Fusion) turns health paid through `player.blood` into barrier with `restore(amount, true)`, so the limit on paid health holds. The break wounds everyone near, at most once in four seconds.
- `MartyrRule.drink(self, 2.0)` lets a pool take health. It stops at 30% health or when the barrier has no room, and several pools take no more than one. `MartyrRule.await_break()` is the second ring of Penitent Rite.
- Martyr's Ring roots the player with `PlayerWalk.is_rooted` and keeps the barrier up with `barrier.hold()`. Crown of Thorns carries its bodies in front and at the sides, never between camera and player. `ThornHedge` is its last step.

### Divine Flame (Fire + Aegis)

- `DivineFlameRule` (`abilities/divine_flame/`, `find(self)`) holds the heat of the barrier. `add_heat()`, `take_heat()` and `get_heat_share()` are all an ability needs. The break takes all of it.
- `SunWheel.load_up()` lets a `ThrownShield` carry heat, and what is left comes home. `LanternShields` keeps what a Guardian Shield catches, `LanternFlight` is the one that flies. `WhitePillar` is any pillar of White Heat.
- Heat shows as `BarrierHeat`, flames at the feet. Keep it, and any new fire here, low or away from the player: it must not stand between camera and player.

### Hollow Ice (Aegis + Frost)

- `HollowShells` (`abilities/hollow_ice/`) is a group of ice figures that enemies hunt in place of the player. The break leaves one for up to 20 enemies, Shell Game four for up to 40. Only normal enemies are fooled. One that was fooled is safe from it for three seconds. A shell cannot break in its first second, or the hit that broke the barrier would break it too.
- `AegisReflections.keepers` holds functions that are asked when a reflection has run its way. `FrozenLikeness` uses it to keep a statue, for 12 seconds at most.
- `IcicleFringe`, `SharedSentence` and `FrozenLikeness` are children of the abilities they change. `WinterSuits` is one row of armor.

### Countercurrent (Aegis + Lightning)

- `CountercurrentRule` (`abilities/countercurrent/`, `find(self)`) replaces the push of an answer with numbness and answers numb enemies the player runs through. `ran_through` and `passes` count all of them, answered or not. `lift_limit(30, 2.0)` lifts the three a second for a time.
- The Shock it leaves is weak on purpose. Shock arcs already lead the damage of Lightning builds.
- `RallyFlight` steers a `LightningBall`. `StormGate` is one Thunder Gate, `StormShield` the shield of Take the Bolt.

Rules that let builds combine:

| Rule | Where |
|---|---|
| An enemy being knocked back takes 50% more cut damage | `horde_damage.gd` |
| Abilities that aim at the thickest group aim at an open Gravity Well | `targeting.gd` |
| A thrown body hits everything where it lands. Brutes hit harder. | `telekinetic_grasp.gd`, `body_impacts.gd` |
| A heavy enough hit next to a breakable wall breaks it | `destruction.gd` |
| A side effect never causes another side effect (`HitInfo.is_secondary`) | `body_impacts.gd`, `secondary_effects.gd` |
| Skeleton warriors carry blades and cut (Deathblade) | `army_combat.gd`, `spectral_blades.gd` |
| The three nearest summons copy every Blade cut (Deathblade) | `deathblade_rule.gd`, `dead_cuts.gd` |
| A normal enemy cut from two sides within half a second loses a limb (Deathblade) | `two_sides.gd` |
| The army charges into any open Force well (Grave Tide) | `army_brain.gd` |
| Force throws the player's summons, which get up where they land (Grave Tide) | `summon_throws.gd` |
| A third of the player's damage goes to the summons, all of it while the ranks are closed (Bloodbound) | `bloodbound_rule.gd` |
| Every ten enemies that die in a Crimson Pool give the army a warrior (Bloodbound) | `crimson_pool.gd`, `crimson_pool_zone.gd` |
| Wells drag burning floor and fireballs, and Burning bodies light the floor where they land (Kinetic Inferno) | `kinetic_inferno_rule.gd` |
| An enemy that dies Burning gets up, runs at the nearest crowd and explodes (Infernal Legion) | `infernal_legion_rule.gd`, `burning_dead.gd` |
| Fire that touches spilled blood runs along it and bursts the wounds of whom it reaches (Hellfire) | `hellfire_rule.gd` |
| Every cut leaves a line in the air, and all of them ignite together (Searing Edge) | `searing_edge_rule.gd` |
| Fire on ice, or ice on fire, bursts and leaves steam that enemies get lost in (Thermal Shock) | `thermal_shock_rule.gd`, `steam_clouds.gd` |
| A cut on a Chilled enemy freezes it two seconds later, and the next cut kills it (Cold Steel) | `cold_steel_rule.gd` |
| A Frozen enemy pushed by Force slides, and sets the Frozen enemies it strikes sliding (Glacial Cataclysm) | `ice_slides.gd` |
| The ice of a Frozen enemy becomes a plate on a summon, and whatever breaks the plate freezes (Frozen Legion) | `frozen_legion_rule.gd`, `ice_plates.gd` |
| Blood dripped by a Chilled enemy freezes into spikes that wound whoever walks over them (Red Ice) | `red_ice_rule.gd`, `red_spikes.gd` |
| A cut on a Shocked enemy travels along the arc and cuts whoever it reaches (Storm Edge) | `storm_edge_rule.gd` |
| A Shocked enemy in the air strikes whoever is beneath it (Skyhold) | `skyhold_rule.gd` |
| Enemies that are Burning and Shocked are joined by a beam that cuts (Plasma) | `plasma_rule.gd` |
| A pair of rifts stays open and carries fire, each flame once (Riftfire) | `riftfire_rule.gd`, `fire_crossing.gd` |
| A Void hit on a Frozen normal enemy knocks it out of the world, and it falls back three seconds later (Frozen Dimension) | `frozen_dimension_rule.gd`, `gone_bodies.gd` |
| An arc that leaves a Frozen enemy freezes the one it reaches (Absolute Storm) | `absolute_storm_rule.gd`, `shock_arcs.gd` |
| Lightning that strikes an enemy in spilled blood strikes everyone standing in blood near it (Live Blood) | `live_blood_rule.gd` |
| Lightning that strikes beside a grave wakes it, and the summon leaps and Shocks (Storm Legion) | `storm_legion_rule.gd`, `galvanized.gd` |
| A Blood or Void attack on an enemy with five wounds also comes out of the furthest other one (Open Vein) | `open_vein_rule.gd` |
| A Shocked enemy that Void relocates draws a bolt after it, through everyone between (Dimensional Storm) | `dimensional_storm_rule.gd` |
| Health paid to Blood becomes barrier, and a breaking barrier wounds everyone near (Martyr) | `martyr_rule.gd` |
| The barrier heats up with the damage it takes, and erupts when it breaks (Divine Flame) | `divine_flame_rule.gd` |
| The broken barrier stays as a shell of ice, and enemies strike it and freeze to it (Hollow Ice) | `hollow_ice_rule.gd`, `hollow_shells.gd` |
| Answers leave attackers numb, and running through the numb is answered too (Countercurrent) | `countercurrent_rule.gd` |
| A heavy blow makes Shocked enemies near throw the same punch, without an arc | `galvanic_fist_rule.gd`, `crowd_punches.gd` |
| An enemy that comes back into the world where another stands dies with it, and Ruptured ones burst | `outlines.gd` |
| A heavy blow that finishes a Fading enemy gives the next one that enemy's strength | `borrowed_strength_rule.gd`, `borrowed_blow.gd` |
| The pieces of a broken barrier circle the player as swords until it returns (Shatterguard) | `shatterguard_rule.gd`, `shard_swords.gd` |
| Blows dent the barrier, and the next jump fires the player as far as it is dented (Recoil) | `recoil_rule.gd`, `recoil_flight.gd` |
| Summons take the pieces of a broken barrier and catch blows for a player who stands with them (Deathwatch) | `deathwatch_rule.gd`, `shield_bearers.gd` |
| A Marked enemy that dies Frozen calls the white wolf or feeds it (Spirit of Winter) | `spirit_of_winter_rule.gd` |
| An enemy that dies Burning leaves a wisp, and a Soul ability that fires sends all of them hunting (Soulflame) | `soulflame_rule.gd` |
| Healing above full health becomes Souls, and Souls pay for Blood when health cannot (Soul Reaver) | `soul_reaver_rule.gd` |
| Souls of the Marked dead stand for three seconds, and lightning jumps over them (Spirit Storm) | `spirit_storm_rule.gd`, `standing_souls.gd` |
| Souls torn near the hole that follows you widen it, and the Fading who touch it fall in (Devouring Abyss) | `abyss_rule.gd`, `hungry_hole.gd` |
| One Marked enemy at a time dies to any cut, and each head taken in a row makes cuts longer (Death Warrant) | `death_warrant_rule.gd` |
| Force knocks the soul out of a Marked enemy and leaves the body standing empty (Out of Body) | `out_of_body_rule.gd` |
| Every fifth soul turns a summon into a wraith that Marks and executes (Death Dominion) | `death_dominion_rule.gd`, `wraiths.gd` |
| A heavy blow sends a cut ahead, as long as the player has run since the last one (Empty Sword) | `empty_sword_rule.gd` |
| A light enemy hit by a heavy blow flies to and fro, and the player strikes it again (Rebound) | `rebound_rule.gd`, `rebound_ball.gd` |
| A normal enemy killed by a heavy blow leaves its skeleton standing, and it fights for the player (Hollow Fist) | `hollow_fist_rule.gd` |
| The player's heart wounds everyone near on each beat, faster the more they are hurt (Heartbeat) | `heartbeat_rule.gd` |
| A heavy blow drives a Burning enemy's fire out of its back in a cone, longer the longer it burned (Dragon Fist) | `dragon_fist_rule.gd`, `fire_cone.gd` |
| A player who jumps into a Frozen or Brittle enemy kicks off it and flies to the next (White Crane) | `white_crane_rule.gd`, `crane_flight.gd` |
| A Volatile's death blast hurts other enemies as well as you | `death_blasts.gd`, `hazard_circle.gd` |
| The Bone Colossus's slam breaks breakable walls | `army_combat.gd` |
| A blow on the barrier also comes out of rifts beside the toughest enemy in sight (Misdirection) | `misdirection_rule.gd`, `rift_blows.gd` |
| While Broken the player is a ghost that Marks and executes whom it touches (Afterlife) | `afterlife_rule.gd` |
| The pieces of a broken barrier sit on the fists, and heavy blows send them out (Broken Guard) | `broken_guard_rule.gd`, `guard_plates.gd` |

## How the horde works

A swarm enemy is not a node. It is a row of numbers in `HordeAgents`. One loop moves all of them, and one draw call shows all of them. Read `04_HORDE_GORE_AND_DESTRUCTION_TECH.md` in the spec first. The short version:

- `NavGrid` lays 1.5 m cells over the floor and records each cell's height and whether it is a wall.
- `FlowField` gives every cell a direction toward the player. All enemies share it.
- `HordeGrid` sorts enemies into cells so nearby enemies are quick to find.
- `HordeSeparation` and `HordeSteering` move the enemies.
- `HordeRenderer` draws them with one MultiMesh. A shader swings the arms and legs.
- Attacks reach the swarm through `Hits`, which calls `HordeSim.damage_agent()` or `damage_circle()`. Nothing uses physics areas.
- `HordeDamage` applies each hit and reports deaths.
- `HordeSim.query_circle()` returns the enemies in a circle. The list is the caller's own copy, so it is safe to hit enemies while walking it.
- The enemy types a swarm can hold are listed in `resources/enemies/enemy_roster.tres`. A type's place in that list is its type id.
- A dying enemy is handed to `DeathDirector`, which picks a ragdoll, cheap flying pieces, or just blood.

## Where things are

| Folder | Holds |
|---|---|
| `scripts/horde/` | The swarm: data, navigation, steering, damage, status effects and their reactions, drawing, spawning, elite death blasts |
| `scripts/army/` | The player's summons: data, where they walk, how they fight |
| `scripts/gore/` | Death tiers: ragdolls, cheap pieces, slicing rules, blood |
| `scripts/destruction/` | Breakable walls and their flying chunks |
| `scripts/mannequin/` | The placeholder body of enemies, bosses and summons: its parts, seams and meshes |
| `scripts/risen/` | The player's body: which clip plays, and every small movement on top of the clips |
| `art_source/the_risen/` | The Blender source of the player's body. Godot ignores this folder. |
| `assets/characters/` | Models exported from Blender |
| `scripts/abilities/` | The ability framework: definitions, upgrades, loadout, targeting, hits, kill side effects. `common/` holds the scripts several abilities share. `blade/`, `force/`, `necromancy/`, `fire/`, `frost/`, `lightning/`, `void/`, `soul/`, `ki/`, `aegis/` and `blood/` hold the abilities with a script of their own. `status_traits.gd` passes status passives on to the swarm. |
| `scripts/classes/` | Class steps and passives that need a script of their own. `blade/`: one `TraitRule` script per trait, started by `blade_rules.gd`. `blood/`, `fire/`, `frost/` and `lightning/` work the same way, with `blood_rules.gd`, `fire_rules.gd`, `frost_rules.gd` and `lightning_rules.gd`. |
| `scripts/blood/` | Wounds, spilled blood, and health as a price |
| `scripts/fire/` | What all of Fire shares: who burns, burning floor, flying embers, and the look |
| `scripts/frost/` | What all of Frost shares: who is Chilled, Frozen and Brittle, ice on the floor, flying ice, the attacks and the look |
| `scripts/lightning/` | What all of Lightning shares: who is Shocked and numb, the arcs, the attacks, and the look |
| `scripts/ki/` | What all of Ki shares: Ruptured bodies, heavy blows, knocking down, afterimages, the attacks and the look. Its class steps are in `scripts/classes/ki/`, with `ki_rules.gd`. |
| `scripts/aegis/` | What all of Aegis shares: the barrier, blows and breaks, the Brand, hammers, reflections, mirrors, the Bastion's ring, and the look. Its passives and class steps are in `scripts/classes/aegis/`, with `aegis_rules.gd`. |
| `scripts/skills/` | Hand-fired skills: the two slots (class skill and movement skill), the base script, camera aiming, the class skills and the movement skills. `common/` holds those of the Common classes |
| `scripts/attacks/` | Things abilities launch: the cutting wave, the kinetic blast, bolts, the gravity well, ground zones, the void orb, ice spikes, spiralling spirits, beams |
| `scripts/progression/` | Experience, orbs, attributes and their formulas, grades, traits, Souls, cards, upgrade rolls and rarity, level-up flow, classes, passives |
| `scripts/trophies/` | Trophies: the list, what a chest shows, what the player has, and one script for each that does something by itself |
| `scripts/run/` | One floor's run: phases and clock, pacing, adventurer waves, pack spawns, chests, core, exit. Also what differs between floors (`floor_plan.gd`, `spawn_share.gd`) and what is carried between them (`player_snapshot.gd`). |
| `scripts/enemies/` | Bosses, which are real nodes: the shared body, Knight, Archer, Mage, Seal Warden, charge, shockwave, delayed blast circles. `enemy_attacks.gd` is how all of them deal area damage. |
| `scripts/combat/` | Hit and death descriptions, the list of status effects and the numbers passives change in them, health for scene nodes, and the damage log |
| `scripts/player/` | Input, running, jumping, camera, crowd push, death |
| `scripts/feedback/` | Visual feedback only. Deleting any of these changes nothing about gameplay. |
| `scripts/ui/` | HUD pieces and screens. They build their controls in code with `UiKit`. |
| `scripts/world/` | Level helpers, sloping ground (`ground_heights.gd`, `ground_tilt.gd`), and the sandbox arena's setup |
| `scripts/forest/` | The forest itself: ground, river, trees that can be felled, rocks, grass |
| `scripts/places/` | Places that give something once, the gates between them, keys, and `WorldMap`, which knows them all |
| `scripts/adventurers/` | Parties of adventurers: when they come, where they go, whom they fight |
| `autoload/` | `GameEvents` (game-wide signals), `Sfx` (sounds), `HitStop`, `GamePause`, `Codex` (classes found, saved between runs), `Ascent` (which floor the run is on, that floor's plan, and the build carried to the next) |
| `resources/` | Data: `enemies/`, `summons/`, `abilities/`, `classes/`, `floors/`. Each of the first three has one list file: `enemy_roster.tres`, `summon_roster.tres`, `ability_pool.tres`. `floors/` has one `FloorPlan` per floor. |
| `assets/audio/` | Generated placeholder sounds. Replace a `.wav` with a real one of the same name. |
| `shaders/` | Mannequin, the Risen and his eyes, blood splat and cutting wave shaders |
| `scenes/` | One folder per kind of scene |
| `tools/` | Scene builders for the floors and the sandbox arena, their shared helpers (`scene_builder.gd`), each floor's raid schedule (`forest_run.gd`, `floor_01_run.gd`), and the sound generator |
| `tests/` | Headless tests, the benchmark and the balance bot |

## Scenes

```text
Forest (scenes/floors/forest.tscn, generated by tools/build_forest.gd)
│   Where things stand: tools/forest_layout.gd. The hills: tools/forest_hills.gd.
├── WorldMap, WorldPaths, SlideTip           places/world_map.gd, adventurers/world_paths.gd, world/slide_tip.gd
├── Ground, River, Air, Trees, Rocks, Cliffs forest/*.gd
├── Bridge..., GreatTree, FrozenRiver        four ways over the river
├── Shrine1-3, OpenGrave, CryptGrave, Forge, SchoolAltar, HeartTree   places/*.gd
├── Thorns, Boulder, BloodSeal, CryptDoor    places/*_gate.gd
├── Run                                      as below, with Parties (adventurers/adventurer_parties.gd). Built by tools/forest_run.gd.
└── Core                                     run/arrival_circle.gd

Floor01 (scenes/floors/floor_01.tscn, generated by tools/build_floor_01.gd)
├── Sun, WorldEnvironment (run/breach_mood.gd), room lights
├── Floor, walls, platforms, ramps, blocks   StaticBody3D on the "world" layer
├── Breakable1-8, GuardianPillar1-4          scenes/props/breakable_wall.tscn
├── AlcoveDoorNW/SE, ChestNW/SE              two sealed corners. run/chest.gd. Epic cards or better.
├── SealWarden                               scenes/enemies/seal_warden.tscn. In group "guardian".
├── ExitSeal (Node3D)                        run/exit_seal.gd
├── Horde                                    scenes/horde/horde.tscn
├── Gore                                     scenes/gore/gore.tscn
├── Army                                     scenes/army/army.tscn
├── XpOrbs (MultiMeshInstance3D)             progression/xp_orbs.gd
├── Run (Node)                               run/run_director.gd. In group "run". Built by tools/floor_01_run.gd.
│   ├── Pacing (Node)                        run/raid_pacing.gd. Reads the floor's plan from Ascent.
│   ├── MiniBosses (Node)                    run/mini_boss_schedule.gd. Holds three AdventurerWave resources.
│   ├── LurkerPacks (Node)                   run/pack_spawns.gd. The floor's fast pack enemy, from behind the player.
│   └── Elites (Node)                        run/pack_spawns.gd. The floor's exploding elite.
├── Core (Node3D)                            run/core_altar.gd
├── Player                                   scenes/player/player.tscn
├── Hud                                      scenes/ui/hud.tscn
└── DebugHud                                 scenes/ui/debug_hud.tscn

SpikeArena (scenes/arenas/spike_arena.tscn, generated by tools/build_spike_arena.gd)
    The sandbox. Same Horde, Gore, Army, XpOrbs, Player, Hud and DebugHud, with no Run.
    Adds SandboxSetup (world/sandbox_setup.gd) and RestartOnPlayerDeath.

Horde (Node3D)                      horde/horde_sim.gd. In group "horde".
├── NavGrid (Node3D)                horde/nav_grid.gd
├── Renderer (MultiMeshInstance3D)  horde/horde_renderer.gd
├── Spawner (Node)                  horde/horde_spawner.gd
└── DeathBlasts (Node)              horde/death_blasts.gd. Elites explode after they die.
    Enemy types, by id: 0 Crawler, 1 Brute, 2 Lurker, 3 Volatile. Listed in resources/enemies/enemy_roster.tres.

Army (Node3D)                       army/army_sim.gd. In group "army".
└── Renderer (MultiMeshInstance3D)  horde/horde_renderer.gd
    Summon kinds, by id: 0 warrior, 1 archer, 2 colossus, 3 assassin, 4 knight, 5 commander, 6 champion. Listed in resources/summons/summon_roster.tres.

Gore (Node3D)                       gore/death_director.gd. In group "gore".
├── Ragdolls (Node3D)               gore/ragdoll_pool.gd. Makes 25 Ragdoll nodes.
├── Gibs (Node3D)                   gore/gib_sim.gd
├── Splats (MultiMeshInstance3D)    gore/blood_splats.gd
└── Bursts (Node3D)                 gore/blood_bursts.gd

Player (CharacterBody3D)            player/player_controller.gd. In group "player". Holds the ability pool.
├── Input (Node)                    player/player_input.gd. The only gameplay script that reads input.
├── CollisionShape3D                capsule, radius 0.4, height 1.8. Origin is at the feet.
├── VisualRoot (Node3D)             player/player_facing.gd. Turns to face movement.
│   └── Body (Node3D)               scenes/player/the_risen.tscn
├── CameraPivot (Node3D)            player/camera_rig.gd. Yaw.
│   └── SpringArm3D                 pitch and camera collision. Length 6.5.
│       └── Camera3D                feedback/camera_shake.gd
├── Walk, Jump (Node)               player/player_walk.gd, player/player_jump.gd
├── CrowdPush (Node)                player/player_crowd_push.gd. Makes the swarm solid.
├── Health (Node)                   combat/health_component.gd. 100 health, 0.3 s grace after a hit.
├── Death (Node)                    player/player_death.gd
├── Stats (Node)                    progression/player_stats.gd. The six attributes and every bonus.
├── Traits (Node)                   progression/player_traits.gd
├── Offense (Node)                  abilities/player_offense.gd. Builds every hit.
├── Impacts (Node)                  abilities/body_impacts.gd. Landing bodies.
├── Effects (Node)                  abilities/secondary_effects.gd. Kill side effects.
├── StatusTraits (Node)             abilities/status_traits.gd. Status passives.
├── BladeRules (Node)               classes/blade/blade_rules.gd. Blade passives and class steps, one child each.
├── FireRules (Node)                classes/fire/fire_rules.gd. Fire passives and class steps, one child each.
├── FrostRules (Node)               classes/frost/frost_rules.gd. Frost passives and class steps, one child each.
├── LightningRules (Node)           classes/lightning/lightning_rules.gd. Lightning passives and class steps, one child each.
├── ForceTraits (Node)              abilities/force/force_traits.gd. Force passives and class steps.
├── Blood (Node)                    blood/player_blood.gd. Paying with health, and Blood healing.
├── BloodRules (Node)               classes/blood/blood_rules.gd. Blood passives and class steps.
├── Experience (Node)               progression/experience.gd
├── Abilities (Node3D)              abilities/ability_loadout.gd. One child node per owned ability.
├── Skills (Node)                   skills/skill_slots.gd. One child node per equipped skill.
├── DamageLog (Node)                combat/damage_log.gd. Damage dealt, by ability.
├── Souls (Node)                    progression/souls.gd. The resource of Necromancy and Soul.
├── Classes (Node)                  progression/player_classes.gd
├── Passives (Node)                 progression/player_passives.gd
├── Trophies (Node)                 trophies/player_trophies.gd. One child per trophy with a power.
├── CommonRules (Node)              classes/common/common_rules.gd
└── LevelUp (Node)                  progression/level_up_flow.gd

Body (Node3D)                       risen/risen_body.gd. The Risen. Generated by tools/build_risen.gd.
├── Model                           assets/characters/the_risen/the_risen.glb
│   └── TheRisen/Skeleton3D         53 bones. The modifiers below run in this order, after the clips.
│       ├── Lean                    risen/risen_lean.gd. Leans, banks, squashes on landing.
│       ├── Gaze                    risen/risen_gaze.gd. Looks at the nearest enemy.
│       ├── Feet                    risen/risen_feet.gd. Puts the feet on slopes.
│       ├── Springs                 risen/risen_springs.gd. Chain, hem and pockets swing.
│       └── Head/EyeFire            risen/risen_eye_fire.gd. Sparks and light from the eyes.
├── AnimationTree                   one stance at a time, gestures of the upper body on top
├── Motion (Node)                   risen/risen_motion.gd. Chooses the stance, matches steps to speed.
├── Gestures (Node)                 risen/risen_gestures.gd. Casting, flinching, idle habits.
├── Look (Node)                     risen/risen_look.gd. Eye fire by power, blinks, hit flash.
└── Dust (Node3D)                   risen/risen_dust.gd. Dust under steps and landings.

Knight, Archer, Mage, SealWarden (CharacterBody3D)  enemies/big_enemy.gd. In group "big_enemies". Layer "big_enemy".
├── CollisionShape3D
├── Body (MeshInstance3D)           mannequin/mannequin_display.gd
├── Health (Node)                   combat/health_component.gd. 1,500, 600, 800 and 6,000 health.
└── AI (Node)                       enemies/knight_ai.gd, archer_ai.gd, mage_ai.gd or warden_ai.gd

Hud (CanvasLayer)                   scenes/ui/hud.tscn
├── HurtFlash (ColorRect)           ui/hurt_flash.gd. First, so that everything else stays readable over it.
├── Vitals (Control)                ui/hud_vitals.gd. Portrait, health, experience, level. Points, barrier and Souls when there are any.
│   ├── HudPortrait                 ui/hud_portrait.gd. Films a copy of his head that wears the real body's materials.
│   └── HudBar                      ui/hud_bar.gd. The pointed bar. Bosses and hints use it too.
├── Clock (Control)                 ui/hud_clock.gd. Floor, raid clock and kills, beside the map.
├── Objective (Control)             ui/hud_objective.gd. The goal. Shows when it changes, then fades.
├── BossBar (Control)               ui/boss_bar.gd. Up to three bosses.
├── Banner (Control)                ui/hud_banner.gd. Announcements.
├── Map (Control)                   ui/hud_map.gd. The round map. Works on every floor.
│   ├── HudMapGround                ui/hud_map_ground.gd. Terrain from the NavGrid, and the enemies.
│   └── HudMapMarks                 ui/hud_map_marks.gd. Rim, north, places, chests, rivals, the way down.
├── Hint (Control)                  ui/hud_hint.gd. What the place in front of the player wants.
├── ChoiceScreen (CanvasLayer)      ui/choice_screen.gd. In group "choice_screen".
├── StatusWindow (CanvasLayer)      ui/status_window.gd
├── PauseMenu (CanvasLayer)         ui/pause_menu.gd
└── EndScreen (CanvasLayer)         ui/end_screen.gd
```

The HUD has no ability bar. `ui/hud_slots.gd` still draws one: add a full-screen Control named "Slots" with that script to `hud.tscn` to bring it back.

## The Risen

The look is fixed: oversized black crewneck, brown cargo trousers, white high-tops, a silver chain, bare skull and hands. The clothes never change. Only the fire in his eyes shows his power: `RisenLook.power` rises with the class tier and the level.

`art_source/the_risen/` builds him from nothing. Each file has one part: `sweater.py`, `skull.py`, `palette.py` (colours), `clips_ground.py` (idle and running), `clips_upper.py` (casting) and so on. To change him:

1. Edit the numbers, then open `build_all.py` in Blender's Text Editor and press Run Script. **It empties the open scene first.** It writes `the_risen.blend` and the `.glb`.
2. Go back to Godot, which imports the `.glb` by itself.
3. Only after adding or renaming a clip: `godot --headless -s tools/build_risen.gd`.

To work by hand instead, edit `the_risen.blend` and export over the `.glb`. The next `build_all.py` overwrites both.

- A clip whose name ends in `-loop` loops. Godot drops the ending.
- Vertex colours hold the paint. Their alpha says what the material is: 0 cloth, 0.33 rubber, 0.66 bone, 1 metal.
- When he dies, the end screen waits 1.9 seconds so the fall can be seen (`end_screen.gd`).
- Effects that draw a second body, such as `GhostLook`, `WornBody` and `GiantLook`, still use the mannequin.

## Building levels for the swarm

The swarm reads the level through the nav grid, not through physics.

- Put floors and walls on the "world" physics layer (layer 1).
- Keep wall faces on multiples of 1.5 m. `tools/build_floor_01.gd` places walls by grid cell, which guarantees it.
- A wall must be more than 3 m tall. Anything up to 2.5 m tall is a ledge that enemies climb. The player can jump onto 1.5 m.
- Nothing may hang over a doorway or a breakable section. The grid reads heights from above, so a beam would read as a wall.
- The grid covers 90 m × 90 m around the origin and one storey. Change `NavGrid`'s exports for a different size.
- **Slopes:** give `NavGrid.ground` a `GroundHeights` resource, and build the ground's collision from the same one. Heights are then measured from the ground. Keep slopes under 0.55 m up for each meter along x or z.
- Something new that lies flat on the floor needs `GroundTilt.lay(self)`. Something that flies level needs `nav.glide(place, above)`. Both do nothing on level floors.
- On a large map set `flow_reach` and `straggler_range` on the Horde, so the path map stays small and nobody is left behind.
- The two builder scripts rewrite their scenes. Edits made to those scenes in the editor are lost when they run again.
- To add an enemy or summon type, add its file to the end of `enemy_roster.tres` or `summon_roster.tres`. Every level reads those files, so nothing needs rebuilding.
- Swarm enemies spawn 22 to 40 m from the player, behind a wall when one is there (`HordeSpawner.find_spot()`).

## Tuning

| To change | Look at |
|---|---|
| How well an ability uses each attribute | `grades` in `resources/abilities/*.tres`, and on its milestones |
| What a passive or a trophy gives | `resources/classes/simple_passives.tres`, `resources/trophies/trophies.tres` |
| How rare each trophy is | `scripts/trophies/trophy_dealer.gd` |
| How many cards open a mixed form | `MIX_CARDS` in `scripts/progression/fusions.gd` |
| How an ability starts, and what each upgrade step adds | `base_values` and `upgrades` in `resources/abilities/*.tres` |
| How often a card rolls one upgrade over another | `weight` on the upgrade |
| An ability's forms, and the level that offers them | `milestones` in `resources/abilities/*.tres` |
| Rerolls and banishes at the start, how often a free attribute point comes, and how many schools one run can draw on | exports on `Player/LevelUp` |
| What a status does: the frozen damage bonus, burn tick | constants in `scripts/horde/horde_status.gd` and `status_reactions.gd` |
| How long and how many may be Frozen, and how Brittle ice stores and breaks | constants in `scripts/frost/ice_rules.gd` and `brittle_coats.gd` |
| How far an arc jumps, and how long an enemy is numb | constants in `scripts/lightning/shock_arcs.gd` and `shock_rules.gd` |
| How long and how strong an ability's status is | `status_time` and `status_power` in its `.tres` |
| What a status passive changes, and by how much | exports on `Player/StatusTraits` |
| A class skill's cooldown, damage and size | `base_values` in the skill's `.tres` in `resources/abilities/` |
| Class perks and automatic points | `resources/classes/*.tres` |
| What an attribute point is worth | exports on `Player/Stats` |
| How fast levels come | exports on `Player/Experience` |
| How much experience a floor's enemies give | `xp_scale` in the floor's file |
| How often cards come after level 100, points on the levels between | exports on `Player/LevelUp` |
| Orb pickup radius, and how soon and how fast orbs drift to the player | exports on `XpOrbs` |
| Which abilities the core may offer first | `can_start_run` in `resources/abilities/*.tres` |
| Enemy count and spawn speed on a floor | `resources/floors/floor_N.tres` |
| Which enemy types a floor's swarm holds, and when each joins | `spawns` in the floor's file. One `SpawnShare` per type. |
| How fast enemies gain health, damage and speed inside a floor, and how long before that starts | `health_growth`, `damage_growth`, `speed_growth`, `growth_delay` in the floor's file |
| How thin a floor's opening is | `start_count`, `start_rate` and `ramp_curve` in the floor's file |
| How slow enemies are when a floor opens, and for how long | `opening_speed`, `opening_time` in the floor's file |
| How strong a floor's bosses are | `boss_health`, `boss_damage` in the floor's file |
| How rare a floor's cards are, and what its core gives on arrival | `rarity_chances`, `core_gift`, `rerolls_gained` in the floor's file |
| How many floors, and which scene each one is | `FLOORS` and `_PLANS` in `autoload/ascent.gd` |
| What is carried from floor to floor | `scripts/run/player_snapshot.gd` |
| The core breach | exports on `Run/Pacing` |
| Clock length, collapse length | exports on `Run` |
| When adventurers, packs and elites arrive, and which pack and elite type each floor uses | `tools/forest_run.gd` or `tools/floor_01_run.gd`, then rebuild the floor |
| How a slide feels | exports on `Player/Slide` |
| Hills, and where the forest's places stand | `tools/forest_hills.gd`, `tools/forest_layout.gd`, then rebuild the forest |
| Summon health, damage and attack speed | `resources/summons/*.tres` |
| Soul income and cap | exports on `Player/Souls` |
| Highest rank of each tier | `MAX_RANK` in `ability_tier.gd` |
| Evolution levels, rarity ceilings, strong builds | `evolution_rules.gd` |
| Boss attacks | exports on each boss's `AI` node |
| Enemy types | `resources/enemies/*.tres`. The roster's order is in `enemy_roster.gd`. |

`tests/run_bot.sh` plays a whole raid headless in about three minutes, or all three floors with one build in about seven. A floor should end near level 45, 95 and 145. It prints the level, kills, crowding and damage taken for each minute, then each ability's upgrades and its share of the damage. Use it after changing pacing or ability numbers. One run varies a lot from the next, so compare builds on several runs each.

## Tests

```sh
tests/run_all.sh              # every test file
tests/run_all.sh horde        # only the areas you changed
tests/run_bench.sh            # benchmark: 500 enemies in a window, about 25 seconds
tests/run_bench.sh 500 fullscreen
tests/run_bot.sh hellfire     # balance bot, with a build. The builds are listed in tests/bot_picks.gd
tests/run_bot.sh careless     # a bad start: random cards, and the weakest class offered
tests/run_bot.sh blade 3 cleave   # stop after 3 minutes, and start with Cleave
tests/run_bot.sh blade 10 "" lap  # a bot that never dodges (the default runs from crowds)
tests/run_bot.sh blade 10 "" kite 3   # climb all three floors with one build
```

| File | Covers |
|---|---|
| `test_horde.gd` | Spawning, chasing, walls, climbing, damage, contact with the player |
| `test_risen.gd` | The player's body: its stances, casting, eye fire by class, and the fall when he dies |
| `test_gore.gd` | Slicing, reused ragdolls, death tiers, cleanup, breakable walls |
| `test_abilities.gd` | The six Blade and Force abilities, three of the hand-fired skills, and the combining rules |
| `test_blade.gd` | Every Blade ability at every tier and form, what the tiers add, Openings on tough enemies, the Blade passives, every step of the Severer and Bladedancer |
| `test_fire.gd` | Every Fire ability at every tier and form, burning floor, the Fire passives, the skills, every step of the Pyromancer and Ashwalker |
| `test_frost.gd` | Every Frost ability at every tier and form, the Thaw rules, Brittle ice, ice on the floor, the Frost passives, the skills, every step of the Cryomancer and Icebreaker |
| `test_lightning.gd` | Every Lightning ability at every tier and form, Shocked and numb, arcs on bosses, the Lightning passives, the skills, every step of the Stormcaller and Stormrunner |
| `test_force.gd` | Every Force ability by tier, thrown bodies, the Force passives, the Kineticist and the Telekinetic |
| `test_schools.gd` | Six of the status effects and their reactions, all automatic abilities of Fire, Frost, Lightning, Void, Soul and Ki in both forms, the core's first offer and the three-school limit |
| `test_blood.gd` | Wounds, spilled blood, health as a price, every Blood ability at every tier and form, the Blood passives and skills, every step of the Blood Reaper and Bloodrager |
| `test_crimson_edge.gd` | Needles, Red Crescent, Blood Blades, Thousand Needles, Guillotine, Red Draw and the Crimson Duelist line |
| `test_bloodgrip.gd` | The yank, on the swarm and into a boss, Red Strings, Beating Heart, Implode, Marionette, Curtain Call and the Blood Puppeteer line |
| `test_kinetic_inferno.gd` | Wells and throws that move fire, Furnace Heart, Burning Hail, Orbiting Suns, Comet, Firelift and the Kinetic Pyre line |
| `test_infernal_legion.gd` | The burning dead and their limits, Ember Guard, Pyre Archers, Open Grave, Funeral Pyre, Tower of the Damned and the Pyre Caller line |
| `test_glacial_cataclysm.gd` | Sliding bodies and their limits, walls, Break Shot, The Rink, Bank Shot, Glacier Heart, Sheer Ice and the Rime Adept line |
| `test_frozen_legion.gd` | Plates of ice and their limits, Cold Muster, Glacier Colossus, March in White, The Ice Opens, Cold Embrace and the Frostgrave Summoner line |
| `test_red_ice.gd` | Frozen drips, spikes and their limits, Red Rime, Red Icicle, Red Snow, Crimson Glacier, Impaler's Row and the Frostblood Knight line |
| `test_storm_edge.gd` | Cuts along arcs and their limit, open sides, Swordfall, Thunder Verdict, Dead Queue, Returning Thunder, Follow the Blade and the Thunder Executioner line |
| `test_skyhold.gd` | Bodies in the air that strike, their limits, Updraft, Hanging Stones, Rising Ball, Anvil Cloud, Throne of Storms and the Skybinder line |
| `test_plasma.gd` | The web of beams and its limits, Hot Wire, Tethered Sun, Live Rail, Arc Furnace, Grounding Rod and the Plasma Mage line |
| `test_absolute_storm.gd` | The ice that moves with the arcs and its limit, Storm Fence, Pinball, Frozen Bolt, Frozen Sky, White Thread and the Rimestorm Mage line |
| `test_live_blood.gd` | Strikes that blood carries and their limits, Red Conductor, Copper Lance, Twitching Pool, Heartstopper, Bloodstream and the Storm Sanguinist line |
| `test_storm_legion.gd` | Graves that lightning wakes and the limits, Galvanized summons, Waking Storm, Living Mast, Thunder Knife, Wild Hunt, Breath of Life and the Galvanist line |
| `test_world_cut.gd` | World Cut: the line that lets the room slip and its limits, the three transformations, The Open Armory, The Divide close to walls and the class line |
| `test_terminal_velocity.gd` | Terminal Velocity: bodies that fall three times and the limits, the three transformations, Bottomless Pillar, The Bottom Falls Out and the class line |
| `test_rift_legion.gd` | Rift Legion: summons that travel between graves and take enemies along, the three transformations, The Long March, Down Together and the class line |
| `test_riftfire.gd` | The pair that follows the player, fire that crosses once, Round Trip, Distant Footsteps, Furnace Cell, Hellgate, Trapdoor and the Hellgate Keeper line |
| `test_frozen_dimension.gd` | Bodies that leave the world and their limits, Oubliette, Snow Globe, Cold Door, The Inverted Hall |
| `test_world_stop.gd` | Step Outside and how it ends: by itself, death, pause menu, level-up card, climb. The Stillwalker line |
| `test_galvanic_fist.gd` | Copied punches and their limits, heavy enemies and bosses, the three transformations, Thunder Kata, One-Inch Punch and the class steps |
| `test_vanishing_blow.gd` | Outlines, two in one place, limits, fists that land twice, the three transformations, Room of Fists, Shattered Air and the class steps |
| `test_borrowed_strength.gd` | Which enemy gives which strength and what it does, the three transformations, The Giant Within, Wear the Beast, its limits and the class steps |
| `test_shatterguard.gd` | The swords of a broken barrier, the three transformations, Trial by Combat, Break the Vow and the class steps |
| `test_recoil.gd` | Dents, launches and their pause, the three transformations, Springboard, Human Cannon and the class steps |
| `test_deathwatch.gd` | Shield-bearers and the limit on their catches, the three transformations, Sarcophagus, Break the Oath and the class steps |
| `aegis_pair_harness.gd` | Not a test. The shared start of the three above. |
| `test_martyr.gd` | Martyr: the rule and its limits, Martyr's Ring, Crown of Thorns, every transformation and class step |
| `test_divine_flame.gd` | Divine Flame: heat and the eruption, Burning Halo, White Heat, every transformation and class step |
| `test_hollow_ice.gd` | Hollow Ice: the shell and who is fooled, Winter Guard, Shell Game, every transformation and class step |
| `test_countercurrent.gd` | Countercurrent: numb answers, running through, Thunder Gate, Take the Bolt, every transformation and class step |
| `test_ki.gd` | Ruptured and its chain, heavy blows, safe moments, the swarm's real blows, every Ki ability at every tier and form, the passives, and images that copy other schools |
| `test_ki_classes.gd` | Monk and Shadowboxer: every class step, Rising Dragon, Vanishing Fist, Cloud Walk, and health lost with 200 enemies pressing in |
| `test_aegis.gd` | The barrier and its limits, answers, the break, every hook for Fusions, the passives, real blows, and every Aegis ability at every tier and form |
| `test_aegis_classes.gd` | Bulwark and Vanguard: every class step, Challenge, Battering Ram, Shield Surf, and health lost with 200 enemies pressing in |
| `test_misdirection.gd` | The target, blows out of rifts and their limits, the three transformations, Wrong Turn against real strikes and bosses, Wrong Target and the class steps |
| `test_afterlife.gd` | The ghost and its limits, the three transformations, Locked Tomb, Give Up the Ghost and the class steps |
| `test_broken_guard.gd` | The eight plates, the three transformations, Iron Grip, Shell Breaker and the class steps |
| `test_class_skills.gd` | The class skills of Fire, Frost, Lightning, Void and Soul, and their status passives |
| `test_soul_reaver.gd` | Healing that becomes Souls, Souls that pay for blood, Reaver's Kiss, Wraith Leeches, Feast of Two Cups, Sunder on the swarm and a boss, The Spilled Cup and the Soul Reaver line |
| `test_soulflame.gd` | Wisps, their limit and how often they fly, Torchbearers, Drawn Flame, Blue Hearth, Will-o'-Wisp, Vigil and the Soulflame Adept line |
| `test_spirit_of_winter.gd` | The white wolf, its place, leaps and growth, Fetch, Snow Pack, Frozen Shackles, Howl, Winter Ride and the Winter Huntsman line |
| `test_death_warrant.gd` | The Condemned, the row and its end, tough enemies, Next of Kin, Patient Swords, Scythe Dance, the Pale Rider, Open Season and the Headtaker line |
| `test_out_of_body.gd` | Souls that fly, empty bodies and the limits, tough enemies, Straight Through, Ghost Stones, Loose Anchor, Soul Flail, Exorcism and the Soulthrower line |
| `test_death_dominion.gd` | Every fifth soul, what a wraith does, Stolen Shadow, Open Mouths, Chain Gang, Long Shadow, Last Order, the Wraithcaller line, and that a Soul card does not starve the army |
| `test_empty_sword.gd` | The cut and its length, Bladed Hands, Waiting Swordsman, Turned Wrist, The Other Duelist, One Stroke and the Swordless Adept line |
| `test_rebound.gd` | Balls, their returns, limits and deaths, Doubles Partner, Smash, Sparring Post, Backboard, Home Run and the Rebound Fighter line |
| `test_hollow_fist.gd` | Skeletons and their limits, Bones at the Corner, Wake the Floor, Sparring Giant, Stiff Procession, Out of Their Skins and the Hollow Monk line |
| `test_heartbeat.gd` | The beat and its pace, fifteen at most, Racing Fists, Drumroll, Double Beat, Hundred Pulse, Second Heart on the swarm and a boss, and the Crimson Fist line |
| `test_dragon_fist.gd` | Cones by how long the fire burned, bosses, Bellows, Sleeping Sun, Coiled Dragon, Dragon's Breath, Dragon Rush and what stops it, and the Fist of the Sun line |
| `test_white_crane.gd` | Kicks on the swarm and a boss, six in a row and the rest, Frozen Road, White Feathers, The Perch, Snow Crane, Falling Crane and the Frostfist line |
| `test_ki.gd` | The Ruptured status, Flurry's heavy blow, the six class skills of the newer schools, the six status passives, the Monk |
| `test_progression.gd` | Experience orbs, levels, attributes, card dealing, upgrades and maxed abilities, grades, forms, mixed forms, passives, trophies, banishing, and one whole class ladder up to a merge |
| `test_class_ladder.gd` | The Common passives and skills, passive upgrades, Hell Lance, the merged abilities and Herald of Ruin |
| `test_spirit_storm.gd` | Standing souls and their limits, chains and arcs over them, the three transformations, Banshee, Last March and its class steps |
| `test_devouring_abyss.gd` | How the hole follows, eats and shrinks, who falls in, the three transformations, The Thing Below, By the Fingertips and its class steps |
| `test_soul.gd` | Marked, Fading, executions, bites, the Soul count, every Soul ability at every tier and form, the passives, skills and class steps, and doubles of every school's abilities |
| `test_army.gd` | Raising summons, Souls, the army fighting, following and dying, Command, the two Necromancy pairings |
| `test_necromancy.gd` | Graves, the front line, every Necromancy ability at every tier, its passives and both of its classes |
| `test_enemies.gd` | The Volatile's blast, the Archer, the Mage, boss attacks against the army, and chests |
| `test_ui.gd` | The HUD: the health bar, the portrait's eyes, and that the map points the right way. The status window and pause menu, driven by real key events: Tab and Escape open and close them |
| `test_run.gd` | On the real floor: core room, pacing and the swarm's mix, packs, adventurers, the Warden, core breach, the climb to floor 2 with the build carried, the escape from the last floor |
| `test_bench.gd` | Not a test. Frame rate and simulation cost under load. |
| `test_bot.gd` | Not a test. Plays one raid, or a climb of several floors, and reports its pacing. `bot_kite.gd` is how it moves and `bot_picks.gd` how it chooses cards. A build of two schools keeps slots free until it holds a card of both. |

Keep tests few. Test rules that can break without anyone noticing.

### Benchmark result (21 December 2026, MacBook Pro M3 Max)

500 enemies and an army of 48 summons, native fullscreen (3456 × 2168), with a five-ability build firing: 250 fps average, slowest 1% of frames 168 fps, horde step 2.15 ms, army step 0.6 ms. This is with the status system in (it was 255 fps before it). The M1 result without the army was 267 fps.

### Balance bot result (22 December 2026, waves 0 to 5)

The bot runs from crowds and picks cards for its build. It dodges worse than a person, so compare builds with it and do not read it as difficulty. One climb of three floors per build. Blade and Force were run before the bot could jump; the others after. The Fire rows are from just before Combustion and the burning dead were weakened and Fire's picked abilities raised.

| Build | Level after floors 1, 2, 3 | Downs in all |
|---|---|---:|
| blade | 42, 76, 114 | 41 |
| force | 46, 79, 117 | 39 |
| necro | 39, 60, 90 | 68 |
| mixed (Blade + Force) | 42, 70, 99 | 62 |
| deathblade | 42, 70, 105 | 73 |
| warlord (Necromancy + Force) | 43, 71, 99 | 113 |
| blood | 35, 58, 89 | 30 |
| bloodbound (Blood + Necromancy) | 33, 54, 77 | 25 |
| fire | 46, 81, 119 | 53 |
| hellfire (Fire + Blood) | 45, 79, 118 | 49 |
| searing (Fire + Blade) | 43, 73, 109 | 86 |
| inferno (Fire + Force) | 46, 80, 117 | 73 |
| legion (Fire + Necromancy) | 46, 78, 116 | 71 |
| frost | 44, 78, 116 | 46 |
| coldsteel (Frost + Blade) | 44, 70, 113 | 89 |
| firefrost (Frost + Fire) | 42, 77, 116 | 50 |
| cataclysm (Frost + Force) | 42, 73, 110 | 50 |
| frozenlegion (Frost + Necromancy) | 38, 59, 80 | 81 |
| redice (Frost + Blood) | 41, 68, 108 | 20 |
| lightning | 46, 77, 118 | 42 |
| stormedge (Lightning + Blade) | 43, 68, 106 | 64 |
| skyhold (Lightning + Force) | 45, 74, 111 | 40 |
| plasma (Lightning + Fire) | 44, 79, 118 | 40 |
| absolutestorm (Lightning + Frost) | 45, 80, 119 | 26 |
| liveblood (Lightning + Blood) | 35, 58, 84 | 17 |
| stormlegion (Lightning + Necromancy) | 46, 77, 116 | 40 |
| void | 40, 66, 102 | 83 |
| worldcut (Void + Blade) | 41, 65, 103 | 109 |
| terminal (Void + Force) | 42, 70, 111 | 107 |
| riftlegion (Void + Necromancy), never reached its Fusion | 40, 70, 107 | 55 |
| riftfire (Void + Fire), never reached its Fusion | 46, 80, 120 | 48 |
| frozendimension (Void + Frost) | 43, 74, 110 | 93 |
| openvein (Void + Blood) | 42, 68, 104 | 20 |
| dimstorm (Void + Lightning) | 45, 78, 117 | 54 |
| soul | 43, 73, 109 | 36 |
| twinsoul | 45, 78, 117 | 17 |
| deathwarrant (Soul + Blade) | 43, 72, 107 | 32 |
| outofbody (Soul + Force) | 44, 74, 109 | 37 |
| deathdominion (Soul + Necromancy) | 41, 77, 111 | 28 |
| soulreaver (Soul + Blood) | 43, 72, 109 | 17 |
| soulflame (Soul + Fire) | 46, 78, 117 | 58 |
| winterspirit (Soul + Frost) | 43, 74, 113 | 49 |
| spiritstorm (Soul + Lightning) | 46, 80, 119 | 30 |
| abyss (Soul + Void) | 42, 71, 111 | 55 |
| ki | 43, 72, 107 | 23 |
| shadowboxer | 41, 64, 95 | 44 |
| emptysword (Ki + Blade) | last floor: 112 | 29 |
| rebound (Ki + Force) | last floor: 111 | 35 |
| hollowfist (Ki + Necromancy) | 42, 66, 97 | 90 |
| heartbeat (Ki + Blood) | 39, 55, 76 | 25 |
| dragonfist (Ki + Fire) | 43, 77, 115 | 63 |
| whitecrane (Ki + Frost) | 28, 52, 84 | 87 |
| galvanicfist (Ki + Lightning) | 44, 74, 108 | 28 |
| vanishingblow (Ki + Void) | 41, 67, 100 | 95 |
| borrowedstrength (Ki + Soul) | 42, 71, 105 | 40 |
| aegis | 39, 69, 104 | 3 |
| vanguard | 35, 61, 91 | 10 |
| shatterguard (Aegis + Blade) | 44, 71, 111 | 1 |
| recoil (Aegis + Force) | 39, 63, 99 | 0 |
| deathwatch (Aegis + Necromancy) | 37, 53, 72 | 17 |
| martyr (Aegis + Blood) | 38, 62, 93 | 1 |
| divineflame (Aegis + Fire) | 45, 74, 113 | 10 |
| hollowice (Aegis + Frost) | 42, 71, 108 | 12 |
| countercurrent (Aegis + Lightning) | 43, 70, 96 | 14 |
| misdirection (Aegis + Void) | 41, 64, 99 | 2 |
| afterlife (Aegis + Soul) | 43, 76, 114 | 19 |
| brokenguard (Aegis + Ki) | 43, 65, 96 | 25 |
| heartbeat (Blood + Ki) | 39, 55, 76 | 25 |
| dragonfist (Fire + Ki) | 44, 73, 111 | 48 |
| whitecrane (Ki + Frost) | 43, 71, 99 | 54 |

One run each. The same build can go down twice as often in the next run. The bot looks away from the crowd and hardly jumps, so White Crane is barely played here: 17 kicks at most on a floor. A trial bot that turned to the crowd and jumped at Frozen enemies kicked 59 and 116 times on floors 1 and 2, and the kicks were still 1% of the damage. Second Heart, Dragon Rush and Falling Crane were 1% or less in every run.

## Code conventions

- One job per script. About 200 lines at most. `horde_steering.gd` is slightly over because its one loop must not be split. `tests/test_bot.gd` is over too: it is a tool, not game code. The two scene builders in `tools/` are long lists of placements.
- Typed GDScript. Short named functions. No ternaries. Tunables are exported.
- Every script starts with a comment that says what it is and where it attaches.
- Data lives in resources (`resources/`), not in code.
- UI screens build their controls in code and take colours and sizes from `UiKit`.
- Scripts in `scripts/horde/` are hot loops. They copy arrays into local variables and avoid function calls per enemy on purpose. Measure with `tests/run_bench.sh` before and after changing them.
- Keep this README's scene trees and test table current in the same change.
