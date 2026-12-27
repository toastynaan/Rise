# Build waves

**Started:** 22 December 2026. The designer asked for this order of work: merge
Blade, Force and Necromancy, then add every other school in waves, one school at
a time with its classes, updating the older schools each time.

## What one wave delivers
1. The school in full: 5 abilities at every tier, 3 passives, 2 starter classes,
   their hand-fired skills and the movement skill.
2. Its Fusions with every school that is already built. This is the update to the
   older schools: new transformations for their abilities, a new ability, a class
   skill and a Fusion class for each pair.
3. The school opened on level-up cards and in the training arena.
4. Abilities that look a little better: cleaner shapes, trails, sparks and fades,
   made in code. No new assets and no changes to the models (the designer's rule).
5. Checks: its own test, the whole test suite, a benchmark, a bot run and
   screenshots that someone has looked at.

A wave is copied into `rise_v2` only when its checks pass, so the game there can
always be played. Anything left out or simplified is written in the table.

## Order
The order of waves 1 to 10 is the developer agent's choice, not the designer's.
Blood and Fire come first because they give Hellfire, the first Fusion planned.

| Wave | School | New Fusions | Status | Left out or simplified |
|---|---|---:|---|---|
| 0 | Blade, Force, Necromancy | 3 | **In `rise_v2`** | See Wave 0 notes |
| 1 | Blood | 3 | **In `rise_v2`** | See Wave 1 notes |
| 2 | Fire | 4 | **In `rise_v2`** | See Wave 2 notes |
| 3 | Frost | 5 | **In `rise_v2`** | See Wave 3 notes |
| 4 | Lightning | 6 | **In `rise_v2`** | See Wave 4 notes |
| 5 | Void | 7 | **In `rise_v2`** | See Wave 5 notes |
| 6 | Soul | 8 | **In `rise_v2`** | See Wave 6 notes |
| 7 | Ki | 9 | **In `rise_v2`** | See Wave 7 notes |
| 8 | Aegis | 10 | **In `rise_v2`** | See Wave 8 notes |
| 9 | Nature | 11 | **Paused.** School written, not balanced or fully checked | See "Paused" at the end |
| 10 | Earth | 12 | Waiting | |

## Wave 0 notes: Blade, Force, Necromancy
Checked: every test, a benchmark (400 enemies and an army of 48 at 121 fps),
screenshots, and bots on all three floors. Nobody has played it by hand yet.

Known issues:
- A single frozen frame of 0.4 to 1.1 seconds was seen in a few windowed runs.
  The cause is unknown. It never showed in the benchmark.
- Necromancy + Force is the weakest build in bot runs (113 downs against about
  40 for Blade or Force alone).
- Levels come faster than planned (about 40 on floor 1, not 30). Kept while only
  three of five floors exist, so a full run can reach a Legendary class.

Simplified against the design:
- **Blade:** Cross Slash cannot start a run. Slash waves stop at walls. Sheathe
  does nothing if you passed nobody.
- **Force:** Return Fire throws back arrows only. Landslide follows the stone's
  path. Fourth Hand takes the nearest armored enemy within 7.5 m.
- **Necromancy:** at most 36 summons stand at once.
- **Sword Dominion, Deathblade, Grave Tide:** each new Fusion ability has ranks
  but no tiers.
- **Grave Tide:** only Telekinetic Grasp, a slung well, Upheaval, Break Ranks and
  Siege Giant throw summons, and only warriors and archers. The Mythic wave
  breaks just in front of the player, to keep bodies out of the camera.

## Wave 1 notes: Blood, with Crimson Edge, Bloodgrip and Bloodbound
Checked: every test, a benchmark (400 enemies and an army of 46 at 127 fps),
screenshots, and bots on all three floors. Nobody has played it by hand yet.

Changed from the design:
- (Changed again on 26 December, see the end.) Blood heals at most 3% of full health a second, not 5%. At 5% the bot almost
  never went down after floor 1. Blood Lance, Crimson Pool, Leech Swarm and
  Hemorrhage hit about 25 to 40% harder in return.

Written by the developer agents, for the designer to review (the design gave
only the names of these class steps):
- **Bloodbinder:** Woven Flesh (Epic) sews a summon that falls in the ring
  together again, once. The Red Host (Mythic) raises up to 12 enemies that the
  charge kills, for 8 seconds.
- **Crimson Duelist:** Sanguine Executioner (Epic) adds blood on the floor to
  the blade. The Red Severance (Mythic) is a full circle that takes a leg.
- **Blood Puppeteer:** Marionette Master (Epic) claps a second time. Tyrant of
  Flesh (Mythic) also takes the three toughest heavy enemies as puppets.
- At Legendary all three recover their class skill 40% faster.

Left out: the Red Shell shows as a bubble around the player but has no number on
the screen. The three new Fusion abilities have ranks but no tiers.

## Wave 2 notes: Fire, with Hellfire, Searing Edge, Kinetic Inferno and Infernal Legion
Checked: every test, a benchmark (400 enemies and an army of 49 at 121 fps),
screenshots, and bots on all three floors. Nobody has played it by hand yet.

Changed from the design:
- A burning enemy on its feet does not light its own blood trail. It does when it
  dies. Otherwise no trail would last long enough to be led anywhere (Hellfire).
- Burning dead explode early once they are inside a crowd (Infernal Legion).
- Every third Pyre Archer arrow burns by itself, and Funeral Pyre brings two
  skeletons when lit, so both work without help from other cards.
- Critical Mass can fire once every 8 seconds at most.
- Blasts open up in the middle and fade fast, so they do not hide the player.
- Combustion and the burning dead were weakened, and Fireball, Fire Pillar, Cinder
  Trail, Funeral Pyre and the Tower raised: one effect did half of the work.

Written by the developer agents, for the designer to review (the design gave
only the names of these class steps):
- **Hellfire Mage:** Crimson Warlock (Epic): the eruption rains back as wet blood
  that can be lit again. Sovereign of the Burning Blood (Mythic): fire leaps to
  the nearest Bleeding enemy within 8 m, with no trail needed.
- **Infernal Swordsman:** Cinder Blademaster (Epic): ignited lines fall and burn on
  the floor. The Sun's Edge (Mythic): each line turns a quarter and ignites again.
- **Kinetic Pyre:** Comet Lord (Epic): a Comet rolls on from where Firelift lands.
  World Annihilator (Mythic): Firelift takes all fire within 20 m and three Comets
  roll on.
- **Pyre Caller:** Infernal Legate (Epic): enemies the tower kills rise burning.
  Emperor of Ash (Mythic): the tower sweeps once around the player.
- At Legendary all four recover their class skill 40% faster.

Known issue: with 250 enemies pressed against the player and a full Fire build,
the player is hard to see.

## Wave 3 notes: Frost, with Glacial Cataclysm, Frozen Legion, Cold Steel, Red Ice and Thermal Shock
Checked: every test, a benchmark (400 enemies and an army of 50 at 121 fps),
screenshots, and bots on all three floors. Nobody has played it by hand yet.

Changed from the design:
- Fire and ice end each other only with the Thermal Shock Fusion. Without it an
  enemy can be Burning and Frozen at once.
- Steam makes at most 40 enemies wander, for three seconds at most. Bosses see
  through it.
- Glacier Heart and The Ice Opens freeze a few enemies themselves if none are
  Frozen, and Crimson Glacier draws some blood first, so each works alone.
- Impaler's Row drags an enemy up to 12 m along the row to a free stake.
- Red Snow also grows new patches of red ice.
- A blast with no known striker breaks a plate of ice without freezing anyone.
- Glass Floor counts five frozen deaths within 3.6 m and 1.5 s. Ice Slide does not
  make the player immune.

Written by the developer agents, for the designer to review (the design gave
only the names of these class steps):
- **Cryomancer:** One Mass (Epic), Frozen Domain (Legendary).
- **Icebreaker:** Head-On (Epic), Iceberg (Legendary).
- **Steamcaller:** Elemental Magus (Epic): the jet leaves a cloud where it ends.
  Elemental Cataclysm (Mythic): the jet's path turns to ice after a second.
- **Frostblade:** Glacial Executioner (Epic): enemies frozen by The Long Silence
  die to the next cut. The Last Winter (Mythic): a full circle that returns two
  seconds later.
- **Rime Adept:** Cold Collision (Epic): whoever a sliding body strikes freezes and
  slides too. The Great Avalanche (Mythic): a lane three times as wide, with snow
  that knocks down.
- **Frostgrave Summoner:** Winter Muster (Epic): each breaking embrace sends out a
  freezing ring. The Iron Winter (Mythic): ten seconds of snow, and enemies that die
  Frozen rise as plated soldiers for eight seconds.
- **Frostblood Knight:** Flying Stakes (Epic): the stakes fly on when the row breaks.
  Red Winter (Mythic): a ring of stakes, then all blood nearby erupts.
- At Legendary all five Fusion classes recover their class skill 40% faster.

Known issues:
- Thermal Shock's burst still does 57% of that build's damage on floors 2 and 3,
  after it was cut by 30%. Survival is normal (50 downs).
- In Glacial Cataclysm, Psychic Bolt does 64% on floor 3 and sliding ice only 1%.
- Frozen Legion falls behind late (level 80, 81 downs), like other Necromancy.
- Cold Steel goes down often (89), like Searing Edge (86).
- Flying Stakes are hard to see.

## Wave 4 notes: Lightning, with Storm Edge, Skyhold, Storm Legion, Plasma, Live Blood and Absolute Storm
Checked: every test, a benchmark (400 enemies and an army of 49 at 121 fps),
screenshots, and bots on all three floors. Nobody has played it by hand yet.

Changed from the design:
- A chain never falls below 40% of its first strike. Overload grows 12% a jump.
- A standing spear draws lightning only within 26 m of the player and with an enemy
  within 4 m of it.
- Shock arcs were weakened by about 45%, and the arc cards with them. Chain
  Lightning, Thunderstorm, Electric Field, Ball Lightning and Thunder Spear hit
  harder in return.
- Skyhold's limit of 40 bodies off the ground binds only its own pieces.
- A strike carried by blood deals 55% damage. At most six copper rods stand.
- Frozen Sky freezes three enemies itself if nobody is Frozen. Heartstopper opens
  three wounds first, and slows bosses instead of holding them.
- With no summon missing, a grave that lightning wakes gives a passing body for 8 s.
- Rising Ball drops its enemies at a wall, but not when Pinball bounces it off ice.

Written by the developer agents, for the designer to review (the design gave
only the names of these class steps, or only their effects):
- **Stormcaller and Stormrunner:** the titles Three Rods, Forked Spear, Ahead of the
  Thunder and The Lit Path.
- **Thunder Executioner:** Heaven's Verdict (Epic): six swords ring your landing and
  fly at whoever is behind you. The Edge of the Storm (Mythic): the sword throws
  itself at two more tough enemies, and you follow.
- **Skybinder:** Storm Emperor (Epic): sweeps up five more light enemies a second.
  The Sky Itself (Mythic): five seconds aloft, then a second press drops everything
  on one place.
- **Plasma Mage:** Plasma Overlord (Epic): the ending rod hauls enemies in through the
  other beams. The Captive Star (Mythic): a star grows with each cut, then bursts.
- **Rimestorm Mage:** Back Down the Line (Epic): lightning runs back along White
  Thread. The Absolute Storm (Mythic): for 8 s every Frozen enemy is also Shocked.
- **Storm Sanguinist:** Live Wire (Epic): the path stays live for 4 s. The Living
  Current (Mythic): lightning leaps from all spilled blood within 12 m.
- **Galvanist:** Passed Along (Epic): an ending charge jumps to another summon. The
  Storm That Wakes the Dead (Mythic): for 8 s a bolt falls every half second, and
  what it kills fights for you.
- At Legendary all six recover their class skill 40% faster.

Known issues:
- Arcs still do 57% of the damage in Absolute Storm and 51% in Storm Legion on
  floor 3. In Lightning alone they do 39%.
- Anvil Cloud hangs mostly above the view. You see its shadow and its strikes.
- Plasma beams blend toward white in a packed crowd.
- The Blizzard test fails about once in 20 runs with 0 damage. It did so before this
  wave. The cause is unknown.

## Wave 5 notes: Void, with World Cut, Terminal Velocity, Rift Legion, Riftfire, Frozen Dimension, Open Vein and Dimensional Storm
Checked: every test, a benchmark (400 enemies and an army of 49 at 121 fps),
screenshots, and bots on all three floors. Nobody has played it by hand yet.

How portals work: normal enemies, thrown bodies, shots, summons and experience
pass. Heavy enemies and bosses are only Corrupted by touching one. The player
passes only with Rift Step. At most two pairs stand at once.

Changed from the design:
- Corpses do not pass portals. Extra Void Orbs hit at half strength.
- Slipped enemies wait half a second before they can strike, and never land within
  1.4 m of the player (World Cut).
- In Rift Legion a warrior that holds somebody travels to the grave furthest from the
  player, so the crowd is carried away. A summon that climbs out knocks over up to
  four light enemies.
- Fire crosses a rift once (Riftfire). At most 24 burning patches are copied.
- Cold Door's far mouth stands on the floor. Snow Globe crushes when it breaks.
- Step Outside stops everything but the player and the screens for two seconds.
  Ability cooldowns run on. Death ends it at once.
- Open Vein lets at most eight attacks a second out, at 80% damage.

Written by the developer agents, for the designer to review (the design gave
only the names of most of these class steps):
- **Riftwalker:** No Vacancy (Epic): a displaced enemy lands inside the toughest one
  nearby and bursts. **Voidheart:** Short Distance (Epic): every 4 s, for 2 s, what
  you strike close by also lands on a tough enemy up to 12 m away.
- **Riftblade:** Dimensional Executioner (Epic): the floor slides toward the open gap.
  The Edge of the World (Mythic): three more black lines cut across as it shuts.
- **Singularity Mage:** Master of the Endless Fall (Epic): the floor opens a second
  time. Point of No Return (Mythic): a black hole where the first body lands.
- **Rift Summoner:** Marshal of the Hollow Roads (Epic): three graves stay open at each
  end. Emperor of Every Grave (Mythic): the dead climb out of every open grave.
- **Hellgate Keeper:** Rift Pyrarch (Epic): a pillar of fire where the Trapdoor shuts.
  Lord of the Burning Door (Mythic): a Hellgate stands over the far rift.
- **Stillwalker:** Keeper of the Frozen Dimension (Epic): those you walked through leave
  the world and fall back. The Still World (Mythic): your path stays as ice.
- **Riftblood Occultist:** Both Ends Open (Epic): the tear stays open for 4 s. The Wound
  in the World (Mythic): for 8 s one wound is enough for the rule.
- **Riftstorm Mage:** The Ring Closes (Epic): the ring folds into a heap and a great
  bolt strikes it. Thunder Without a Sky (Mythic): the bolts turn as a wheel.
- At Legendary all seven Fusion classes recover their class skill 40% faster.

Known issues:
- Void is fragile up close: 83 downs alone, 109 in World Cut, 107 in Terminal
  Velocity (one bot run each).
- No long bot run reached Rift Legion or Riftfire with their class, so the balance of
  both is unknown.
- In World Cut, Blade Orbit does 50% on floor 3. In Terminal Velocity, Telekinetic
  Grasp does 49%.
- The Divide kills any normal enemy it catches, whatever its health.
- Many falling statues on one tight crowd can do very high damage.

## Wave 6 notes: Soul, with Death Warrant, Out of Body, Death Dominion, Soul Reaver, Soulflame, Spirit of Winter, Spirit Storm and Devouring Abyss
Checked: every test, a benchmark (400 enemies at 121 fps), screenshots, and bots
on all three floors. Nobody has played it by hand yet.

Open decision: Souls reach their limit of 50 early and stay there. Proposed: 50,
100 and 150 on floors 1, 2 and 3. It is 50 until the designer decides.

Known issues:
- Death Knell shows 11 to 34% of the damage on later floors. It strips health but
  cannot kill, so its share reads higher than its effect.
- The hungry hole (Devouring Abyss) is often behind the camera, and it does only
  about 5% of the damage.
- One Frost test run in 60 failed three checks on Icebreaker's charge. Not looked
  into yet.

Balance changes to older schools: each "Arc damage" card of Lightning Bolt and
Chain Lightning adds 1.2, not 2. Soul Lance hits 40% harder, not 60%, in a smaller
area. The two-school bot now takes both schools early, so older bot results do not
compare.

Changed from the design:
- **Soul:** doubles copy abilities that fire, nothing else. Death Knell tolls for
  heavy enemies of the swarm, not for bosses.
- **Death Warrant:** secondary cuts, cuts by doubles and Necromancy cuts do not
  behead. The row bonus does not lengthen class skills.
- **Out of Body:** souls stop at walls and pass at most 12 enemies a trip.
- **Death Dominion:** Colossi and assassins cannot become wraiths. At most eight
  come from the normal rule. Only area attacks can hurt a wraith.
- **Spirit of Winter:** the rider stands sunk into the wolf's back, because models
  must not change. The wolves run through walls.
- **Devouring Abyss:** only souls torn within 5 m feed the hole. Others fly home.

Written by the developer agents, for the designer to review (the design gave
only the names of most of these class steps):
- **Soulreaper:** Nothing Wasted (Epic), The Pale Reaper (Legendary).
  **Twinsoul:** The Way Back (Epic), Beside Yourself (Legendary).
- **Death Warrant:** Two Necks (Epic): two enemies are Condemned at a time. The Blade
  Above Every Neck (Mythic): the tenth beheading in a row condemns up to 40 Marked
  enemies within 15 m.
- **Out of Body:** No One Home (Epic): run through an empty body and its soul flies
  out again, twice as strong. The Hollowing (Mythic): an enemy that dies empty
  knocks out the souls of up to three nearby.
- **Death Dominion:** Fed by the Fallen (Epic): each execution keeps a wraith 2 s
  longer. The Unburied Court (Mythic): eight wraiths at once turn all other summons
  except Colossi for 6 s.
- **Soul Reaver:** Ebb (Epic): the flood runs back and hits again. The Bottomless Cup
  (Mythic): a whirlpool where the flood ends.
- **Soulflame:** Kept Flame (Epic): the Vigil's candles rise and hunt. Last Light
  (Mythic): a blue flame stands up out of every Burning enemy within 18 m.
- **Spirit of Winter:** White Pack (Epic): six small wolves run beside you. Long Night
  (Mythic): the ride ends in a howl that breaks the Frozen and kills the Fading.
- **Spirit Storm:** Open Line (Epic): a current runs from you through every soul in
  Last March. Voice of the Silent Sky (Mythic): each soul calls a bolt from the sky.
- **Devouring Abyss:** Lead the Pit (Epic): the open hole follows your aim. What the
  Pit Gives Back (Mythic): the swallowed are thrown up again, Marked and Fading.
- At Legendary all eight Fusion classes recover their class skill sooner.

## Wave 7 notes: Ki, with Empty Sword, Rebound, Hollow Fist, Heartbeat, Dragon Fist, White Crane, Galvanic Fist, Vanishing Blow and Borrowed Strength
Checked: every test, a benchmark (400 enemies, slowest 1% at 115 fps), screenshots,
and bots on all three floors. Nobody has played it by hand yet.

Known issues:
- Hollow Fist (90 downs), Vanishing Blow (95) and White Crane (87) are fragile: about
  three times the downs of Ki alone. One run each.
- The class skills of Heartbeat, Dragon Fist and White Crane, and the Crane kicks, did
  1% or less of the damage. The bot aims badly, so judge them by hand.
- Dragon Fist costs the most frames of the nine.

Changed from the design:
- **Ruptured:** a chain keeps 60% of its strength for each jump, not 70%. Death Touch
  bursts hit 25% harder. Bursts did about half of all damage before.
- **Real strikes:** some Ki rules make the swarm wind up and strike instead of hurting
  by touch. Without such a rule touch damage works as before.
- **Vanishing Fist, The Last Punch:** go where the camera looks.
- **Galvanic Fist:** a copied punch is capped at six normal punches.
- **Borrowed Strength:** a normal enemy dies as you put it on, not at the end.
- **White Crane:** the swarm does not strike while you fly. Arrows and bosses do.
- **The Perch:** a plain jump mounts it.

Written by the developer agents, for the designer to review (the design gave
only the names of most of these class steps):
- **Monk:** Broken Rhythm (Epic): a heavy blow cancels a strike and Ruptures the
  striker. The Dragon Returns (Legendary): Rising Dragon dives back down.
- **Shadowboxer:** Crossed Blows (Epic): an attack turned aside also Ruptures its victim.
  Eight Shadows (Legendary): images stay beside the last eight enemies struck.
- **Empty Sword:** There and Back (Epic): a cut of 10 m or more flies back. The Way You
  Came (Mythic): the heavy blow also cuts along the path you ran.
- **Rebound:** It Comes to You (Epic): balls home in on you. Mountains Move (Mythic):
  heavy enemies become balls too.
- **Hollow Fist:** Morning Drill (Epic): a heavy blow makes all hollow skeletons strike
  together. Passing the Fist (Mythic): a skeleton lands a last heavy blow as it ends.
- **Heartbeat:** Passed On (Epic): the heart leaps to the next tough enemy. The Last
  Heartbeat (Mythic): both hearts burst every wound within 9 m.
- **Dragon Fist:** The Dragon Turns (Epic): the rush turns to where you look. One Breath
  (Mythic): up to 12 Burning enemies feel the last punch too.
- **White Crane:** Never Down (Epic): the dive kicks off again. The Road Makes Itself
  (Mythic): each kick freezes up to three enemies ahead.
- **Galvanic Fist:** Passed Along (Epic): those the punch runs through throw one to the
  side. The Thousand-Fisted Storm (Mythic): 24 enemies copy each heavy blow, not 12.
- **Vanishing Blow:** Left Standing (Epic): each outline punches once. The Blow from
  Nowhere (Mythic): the same punch comes again from the far end.
- **Borrowed Strength:** A Row of Ghosts (Epic): you hold up to three strengths. The
  Borrowed God (Mythic): in a worn body every heavy blow has its strength.
- At Legendary all nine Fusion classes recover their class skill 40% sooner.

## Wave 8 notes: Aegis, with Shatterguard, Recoil, Deathwatch, Martyr, Divine Flame, Hollow Ice, Countercurrent, Misdirection, Afterlife and Broken Guard
Checked: every test, a benchmark with 400 enemies, screenshots of every Fusion, and
bots on all three floors. Nobody has played it by hand yet.

Known issues:
- Recoil (0 downs), Shatterguard (1), Martyr (1) and Misdirection (2) are still too safe
  over three floors. The barrier fix was not enough for them. One run each.
- Recoil's own rule did about 1% of the damage in an earlier run.
- In a dense crowd the shield-bearers of Deathwatch are hard to see.

Changed from the design:
- **Barrier:** half the planned size per mastery and Fortitude. It starts to refill after
  3 s and needs 6 s. Only one blow in three can be caught by shields and mirrors.
- **Fortitude:** adds 1% Aegis damage per point.
- **Bastion, Walking Fortress:** raises its own towers.
- **Wrong Target:** safe for 0.35 s. **Shield Door:** your own shots pass through.
- **Dead Reflection:** leaves a normal attacker just under the Fading line.
- **Trial by Combat:** the opening cut also hurts. **Springboard:** a plain jump into the
  disc works too, and the used disc slams the group below.
- **Sarcophagus:** fixed damage per blow. For a boss the coffin only throws its lid.
- **Deathwatch:** with no army, three passing dead carry the pieces.
- **Font of Blood:** takes no health while the barrier is full. **Crown of Thorns:** 12
  bodies for each cast. **Winter Guard:** a suit breaks at once on a heavy enemy.
- **Hollow Ice:** a fooled enemy cannot be fooled again for 3 s.
- **Take the Bolt:** no direct damage before Epic.

Written by the developer agents, for the designer to review:
- **Bulwark:** Still Standing (Epic), Three Times Over (Legendary).
  **Vanguard:** No Way Around (Epic), Shield-Bearers (Legendary).
- **Shatterguard:** Fallen Arms (Epic): every third kill by the swords adds one, up to
  eight. The Last Word (Mythic): as the barrier returns each sword stabs an enemy.
- **Recoil:** Battering Body (Epic): the flight breaks marked walls and carries enemies
  along. Immovable (Mythic): at five dents the crowd cannot push you.
- **Deathwatch:** Shield Bash (Epic): a caught blow throws back those in front. Last
  Relief (Mythic): bearers still standing charge as the barrier returns.
- **Martyr:** Hurled Back (Epic): a body that takes a blow is thrown at the striker.
  Hedge of Thorns (Mythic): a hedge runs out 11 m as the crown ends.
- **Divine Flame:** Walking Sun (Epic): the pillar walks through the crowd. Every Brand
  Burns (Mythic): a small pillar on up to 12 Branded enemies.
- **Hollow Ice:** Flying Splinters (Epic): shattering shells throw splinters. The Empty
  King (Mythic): a fifth, crowned shell freezes those near it.
- **Countercurrent:** Struck in Passing (Epic): a bolt hits everyone you ran through. The
  Shield of Storms (Mythic): the shield stays 6 s and calls bolts.
- **Misdirection:** A Second Front (Epic), The Hand from Nowhere (Mythic).
- **Afterlife:** Sworn Twice (Epic), Outlived (Mythic).
- **Broken Guard:** There and Back (Epic), The Unbroken Fist (Mythic).
- At Legendary the class skill comes back 40% sooner.

## Paused on 22 December 2026
The designer called a break after Wave 8. Nature is not in `rise_v2`. Its five abilities,
passives, movement skill and both classes are written, and its own tests passed. Open:
- It goes down too often over three floors: 84 (Grovekeeper) and 64 (Venomancer).
- Toxic Bloom does 46% of the damage on floor 3.
- The full test suite, the frame rate and some screenshots are still to do.
Then come Nature's 11 Fusions, then Earth with 12.

Open question for the designer: should the Soul limit rise with each floor (50, 100, 150)?

## Class ladder, first pass: 23 December 2026
`09_CLASS_LADDER.md` replaces the school waves for now. Fire, Blood and Frost follow it. The
other eight schools are untouched and stay in the training arena until they are converted.
Simplified or decided while building:
- **Merged abilities** extend the script of one of their two parts and add the other. They
  have ranks and a tier, but no forms to choose from yet.
- **Geyser** used to need steam from other abilities. Merging removes those, so it now makes
  its own.
- **Herald of Ruin** keeps the hand-fired skill the player already has. It has one rule of
  its own, Ruin, and no merge of its own.
- **Common classes** use effects that other schools already had. No new models.
- **Bases retuned:** Fireball, Fire Pillar and Glacier Breaker deal less. Blood Lance, Frost
  Nova, Ice Shards and the big moves Hemorrhage, Ice Prison, Cinder Trail and Blood Rite deal
  more.
- **To judge in play:** whether some rarities should hold more than three passives. The counts
  are two lists in `evolution_rules.gd`.
Still to come: save slots, the Fire-only start, school quests, Ascended, floors 4 and 5.

## The forest: 26 December 2026
`12_FOREST_WORLD.md` is the design. Floor 1 is now the forest. Floors 2 and 3 keep the old
stone floor. Simplified or decided while building:
- **The forest lasts 13 minutes** instead of 10, because there is more to walk to.
- **Adventurers far from the player have no bodies.** They are a point on a path, and grow a
  little stronger over time as if they were fighting.
- **They do not use the places,** only chests. They cannot open gates.
- **Enemies left more than 62 m behind come back ahead of the player,** out of sight.
- **Not every effect follows a slope.** Shots, waves, rings, blood, fire and ice do. The
  effects of schools that are not in runs yet have not been checked on hills.

## Build system, steps 1 to 7 of doc 11: 26 December 2026
Stats, grades, evolutions, experience, passives, trophies, and Blade and Force in runs are
built and merged with the forest. Decided while building:
- **Extra projectiles** make a move without projectiles go off again at 60% strength.
- **Mixed forms:** 18 are open with five cards in the partner school. 14 still need their class.
- **A maxed move** still gets cards, rarer, for +2% damage each.
- **The forge** offers three grades of the moves you hold, and raises one.
- **Mason's Hammer** also throws splinters from felled trees.
- **To look at in balance:** Blood Rite with many extra projectiles, and the merged moves, whose
  damage is far apart.

## Build system, step 8, balance: 26 December 2026
Judged with bot runs over three floors, mostly one or two for each build and setting. Two runs of
the same build differ a lot (Fire and Force went down 14 times on floor 3, then never), so only
what several builds share counts.

- **Floors 2 and 3 grow faster.** Before, no build went down on floor 3. See doc 02 for the numbers.
- **Last round, downs on floor 3:** Frost and Force 4, Crimson 10, Fire and Frost 1, Fire and
  Force 1, Blade 0, Hellfire 0. The danger comes in the last two or three minutes.
- **Powder Keg** deals about half. It was a fifth to a quarter of all damage in some builds.
- **Merged moves:** Comet, Guillotine and Glacier Heart hit harder, Conflagration softer.
- **Blood heals at most 3 health and 1% of full health a second,** not 3%. Runs without any Blood
  healing went down no more often on floor 3, so this limit is a precaution, not a proven need.
- **Levels** after the floors: about 50, 100 and 145 to 180. Mythic (200) needs floors 4 and 5.
- **Still open:** floor 1 is hard for bots (5 to 29 downs in most runs), but they do not dodge. Fire and Force and
  Frost and Force go down more than others on floor 2 (8 to 15 against 0 to 7; the careless build had 13).
