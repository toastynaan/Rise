# 10 — Move Book

**Date:** 24 December 2026 · **Status:** describes what is built, plus ideas for the look.

Every attack in Rise: what it does, and how it looks in the game. Numbers and rules live in the data files. This book is for reading, picking favourites and deciding what to change.

## How to read it

- **What it does** is the text of the game's own cards.
- **How it looks** describes the effects as they are built today. It was read from the effect code, with a small sample checked twice. Nobody has watched every move with this text in hand.
- **Ideas for a better look** are proposals. Nothing under that heading is built.
- **Tiers.** The move itself is Common. Each tier keeps what came before and adds one thing. At Rare you pick one of two forms and keep it.
- **Big moves** come mainly from a class. From level 25 they can also appear as cards, once you hold 8 cards in their school. Only Fire, Frost and Blood have them sorted out so far.
- **None** in a table means the move gains nothing new at that tier.
- **Legendary is the most that cards can reach.** Mythic needs a Mythic class.
- **In runs today:** Fire, Frost and Blood. The other eight schools and their Fusions are in the training arena until they are converted.
- **Not in here:** passives. They change rules and are not attacks.

## What every attack shares

- **Blood and limbs.** Cuts split bodies at the neck, waist, shoulder or hip. Blood stays on the floor.
- **Bodies are the payoff.** Heavy hits throw the dead as ragdolls, and they tumble into others.
- **Walls break.** Marked wall sections fall into chunks under heavy hits.
- **States show on the body.** An enemy with a state takes that state's colour. If it has several, one of them shows, in a fixed order.
- **One colour a school,** so you can tell in a crowd which attack did what.

## Contents

| School | Moves |
|---|---|
| [Fire](#fire) | [Fireball](#fireball), [Flame Nova](#flame-nova), [Fire Pillar](#fire-pillar), [Inferno](#inferno), [Cinder Trail](#cinder-trail), [Conflagration](#conflagration) |
| [Frost](#frost) | [Ice Shards](#ice-shards), [Frost Nova](#frost-nova), [Glacier Breaker](#glacier-breaker), [Blizzard](#blizzard), [Ice Prison](#ice-prison), [White Grave](#white-grave) |
| [Blood](#blood) | [Blood Lance](#blood-lance), [Leech Swarm](#leech-swarm), [Crimson Pool](#crimson-pool), [Hemorrhage](#hemorrhage), [Blood Rite](#blood-rite), [Crimson Eclipse](#crimson-eclipse) |
| [Blade](#blade) | [Severing Slash](#severing-slash), [Cleave](#cleave), [Phantom Blades](#phantom-blades), [Cross Slash](#cross-slash), [Blade Orbit](#blade-orbit) |
| [Force](#force) | [Psychic Bolt](#psychic-bolt), [Kinetic Explosion](#kinetic-explosion), [Telekinetic Grasp](#telekinetic-grasp), [Debris Storm](#debris-storm), [Gravity Well](#gravity-well) |
| [Necromancy](#necromancy) | [Raise Dead](#raise-dead), [Shadow Archer](#shadow-archer), [Shadow Assassin](#shadow-assassin), [Bone Colossus](#bone-colossus), [Grave Eruption](#grave-eruption) |
| [Lightning](#lightning) | [Lightning Bolt](#lightning-bolt), [Chain Lightning](#chain-lightning), [Electric Field](#electric-field), [Thunderstorm](#thunderstorm), [Ball Lightning](#ball-lightning) |
| [Void](#void) | [Void Orb](#void-orb), [Null Field](#null-field), [Rift Portal](#rift-portal), [Rift Prison](#rift-prison), [Spatial Collapse](#spatial-collapse) |
| [Soul](#soul) | [Soul Drain](#soul-drain), [Soul Shards](#soul-shards), [Spirit Spiral](#spirit-spiral), [Soul Devour](#soul-devour), [Soul Chains](#soul-chains) |
| [Ki](#ki) | [Flurry](#flurry), [Palm Strike](#palm-strike), [Spirit Fists](#spirit-fists), [Ki Wave](#ki-wave), [Afterimage](#afterimage) |
| [Aegis](#aegis) | [Shield Throw](#shield-throw), [Guardian Shields](#guardian-shields), [Retribution](#retribution), [Bastion](#bastion), [Mirror Ward](#mirror-ward) |
| [Common classes](#common-classes) | Whirlwind, Shield Slam, Arcane Burst, Fan of Knives, Call the Fallen, Great Cleave, Dash |

**Fusions.** Find the two schools in the grid.

| | Frost | Blood | Blade | Force | Necromancy | Lightning | Void | Soul | Ki | Aegis |
|---|---|---|---|---|---|---|---|---|---|---|
| **Fire** | [Thermal Shock](#thermal-shock-fire--frost) | [Hellfire](#hellfire-fire--blood) | [Searing Edge](#searing-edge-fire--blade) | [Kinetic Inferno](#kinetic-inferno-fire--force) | [Infernal Legion](#infernal-legion-fire--necromancy) | [Plasma](#plasma-fire--lightning) | [Riftfire](#riftfire-fire--void) | [Soulflame](#soulflame-fire--soul) | [Dragon Fist](#dragon-fist-fire--ki) | [Divine Flame](#divine-flame-fire--aegis) |
| **Frost** |  | [Red Ice](#red-ice-frost--blood) | [Cold Steel](#cold-steel-frost--blade) | [Glacial Cataclysm](#glacial-cataclysm-frost--force) | [Frozen Legion](#frozen-legion-frost--necromancy) | [Absolute Storm](#absolute-storm-frost--lightning) | [Frozen Dimension](#frozen-dimension-frost--void) | [Spirit of Winter](#spirit-of-winter-frost--soul) | [White Crane](#white-crane-frost--ki) | [Hollow Ice](#hollow-ice-frost--aegis) |
| **Blood** |  |  | [Crimson Edge](#crimson-edge-blood--blade) | [Bloodgrip](#bloodgrip-blood--force) | [Bloodbound](#bloodbound-blood--necromancy) | [Live Blood](#live-blood-blood--lightning) | [Open Vein](#open-vein-blood--void) | [Soul Reaver](#soul-reaver-blood--soul) | [Heartbeat](#heartbeat-blood--ki) | [Martyr](#martyr-blood--aegis) |
| **Blade** |  |  |  | [Sword Dominion](#sword-dominion-blade--force) | [Deathblade](#deathblade-blade--necromancy) | [Storm Edge](#storm-edge-blade--lightning) | [World Cut](#world-cut-blade--void) | [Death Warrant](#death-warrant-blade--soul) | [Empty Sword](#empty-sword-blade--ki) | [Shatterguard](#shatterguard-blade--aegis) |
| **Force** |  |  |  |  | [Grave Tide](#grave-tide-force--necromancy) | [Skyhold](#skyhold-force--lightning) | [Terminal Velocity](#terminal-velocity-force--void) | [Out of Body](#out-of-body-force--soul) | [Rebound](#rebound-force--ki) | [Recoil](#recoil-force--aegis) |
| **Necromancy** |  |  |  |  |  | [Storm Legion](#storm-legion-necromancy--lightning) | [Rift Legion](#rift-legion-necromancy--void) | [Death Dominion](#death-dominion-necromancy--soul) | [Hollow Fist](#hollow-fist-necromancy--ki) | [Deathwatch](#deathwatch-necromancy--aegis) |
| **Lightning** |  |  |  |  |  |  | [Dimensional Storm](#dimensional-storm-lightning--void) | [Spirit Storm](#spirit-storm-lightning--soul) | [Galvanic Fist](#galvanic-fist-lightning--ki) | [Countercurrent](#countercurrent-lightning--aegis) |
| **Void** |  |  |  |  |  |  |  | [Devouring Abyss](#devouring-abyss-void--soul) | [Vanishing Blow](#vanishing-blow-void--ki) | [Misdirection](#misdirection-void--aegis) |
| **Soul** |  |  |  |  |  |  |  |  | [Borrowed Strength](#borrowed-strength-soul--ki) | [Afterlife](#afterlife-soul--aegis) |
| **Ki** |  |  |  |  |  |  |  |  |  | [Broken Guard](#broken-guard-ki--aegis) |

Also: [Herald of Ruin](#herald-of-ruin), the one class of three schools, [Looks to improve](#looks-to-improve), and [Card texts to correct](#card-texts-to-correct).

## Fire

*The walking cataclysm. One spark becomes a room on fire.*

**Colour:** orange.

**State: Burning.** Loses health every half second. When it dies, the fire jumps to two enemies beside it at 60% strength.

**How the state looks:** The body chars black from the outside in, with embers in the cracks. Flames and thin smoke stand on it, taller for harder fires. It weaves with swinging limbs and dies as coal and sparks.

**How we make the look**

- Flames are flat cards that always face the camera, so hundreds can burn at once. Each has a pale yellow heart, an orange body, dark red edges and a few rising sparks. They thin out close to the camera.
- Rings, pillars, whirls and tails are curtains of flame wrapped around an open tube or funnel. Balls of fire have a bright heart and a dark crust.
- Burning floor is a scorched patch with a ragged edge and glowing cracks. After a blast the glow dies first and the soot stays for about seven seconds.
- Six real lights are shared by all fires and move to where most is burning, so a big fire lights the crowd orange.
- Blasts share one picture: a ball of fire that breaks up, an orange ring on the floor, sparks and soot. Big ones add a flash of light and dark smoke.

**Moves at a glance**

| Common | Uncommon | Rare (pick one) | Epic | Legendary | Mythic |
|---|---|---|---|---|---|
| [Fireball](#fireball) | Ember Shower | Cluster Bomb / Scorch | Burning Ground | Little Sun | Solar Event |
| [Flame Nova](#flame-nova) | Flying Torches | Second Sun / Backdraft | Wall of Flame | Chain Reaction | None |
| [Fire Pillar](#fire-pillar) | Molten Crack | Twin Pillars / Volcano | Melted Armor | Fault Line | None |
| [Inferno](#inferno) | Fed by the Dead | Firestorm / Kiln | Creeping Fire | Fire Whirl | None |
| [Cinder Trail](#cinder-trail) | Flare-Up | Long Road / Broad Burn | Walking Torches | Ring of Fire | Walking Cataclysm |

### Fireball

**What it does:** Throws one fireball at the thickest group of enemies. It bursts and sets them burning.

**How it looks:** A ball of orange flame the size of a head flies flat and fast with a long tail of fire. It bursts into a breaking ball of fire, an orange ring and sparks, and leaves a glowing spot that fades to soot.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Ember Shower** | The burst throws embers that land just outside it and set enemies burning there. | Five small lumps of fire hop out of the burst in low arcs. Each leaves a glowing spot that fades within a second. |
| Rare | **Cluster Bomb** | The burst breaks into three small fireballs that hop on and burst again. | Three small fireballs hop out of the burst in an arc and go off again, each with its own ball of fire, ring and sparks. |
| Rare | **Scorch** | Enemies burn twice as hard, and half again as long. | The flames on a victim stand slightly taller and burn longer. The difference is hard to see. |
| Epic | **Burning Ground** | The burst leaves the floor on fire. | The burst leaves a patch of scorched floor with glowing cracks and waist-high flames for a few seconds. |
| Legendary | **Little Sun** | Every fifth fireball is a slow sun that rolls through the crowd and burns all it touches. | A ball of fire as tall as you, crowned with flames, rolls slowly toward the thickest group. It ends in a large burst. |
| Mythic | **Solar Event** | The sun stops at the thickest group, swells for two seconds, then goes nova. | The sun stops and doubles in size, dragging the crowd in. A ring of flame and a pillar burst out, and the camera shakes. |

Fusion forms: Hellfire ([Hellfire](#hellfire-fire--blood)), Orbiting Suns ([Kinetic Inferno](#kinetic-inferno-fire--force)), Round Trip ([Riftfire](#riftfire-fire--void)), Split Sun ([Searing Edge](#searing-edge-fire--blade)), Tethered Sun ([Plasma](#plasma-fire--lightning)).

### Flame Nova

**What it does:** A ring of fire bursts from you when enemies are close. It pushes them back and sets them burning.

**How it looks:** A curtain of flame about chest high runs outward from your feet with an orange ring on the floor. Enemies slide back with flames on them, and the curtain thins out at its edge.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Flying Torches** | Bodies it kills are thrown, and burn what they land on. | Up to ten dead bodies fly outward, each with a lump of flame on it, and burst into fire where they land. |
| Rare | **Second Sun** | A second, wider ring follows the first. | A moment later a second curtain of flame follows the first and runs a third further out. |
| Rare | **Backdraft** | The ring hits 40% harder and throws enemies through the air. | The ring looks the same. Light enemies now leave the ground and fly outward. |
| Epic | **Wall of Flame** | The ring stays standing for two seconds. Enemies that cross it burn and are pushed out. | The curtain stops at its edge and stands as a circle of fire for two seconds. Whoever touches it is pushed back burning. |
| Legendary | **Chain Reaction** | Every Burning enemy the ring touches releases a small ring of its own. | Just after the ring passes, each enemy that was already burning lets off its own ball of fire with an orange ring and sparks. |

Fusion forms: Bloodflame Nova ([Hellfire](#hellfire-fire--blood)), Coiled Dragon ([Dragon Fist](#dragon-fist-fire--ki)), Crown of Dawn ([Divine Flame](#divine-flame-fire--aegis)), Whiteout ([Thermal Shock](#thermal-shock-fire--frost)).

### Fire Pillar

**What it does:** A pillar of fire erupts under the toughest enemy nearby and throws light ones into the air.

**How it looks:** The floor glows, and a moment later an orange column with a bright core shoots up to three times your height. Light bodies fly straight up. An orange ring, sparks and a small shake go with it, then it thins out and leaves soot.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Molten Crack** | The pillar leaves a molten crack that burns whoever stands on it. | A round patch of melted, glowing stone with small flames stays for three seconds where the pillar stood. No long crack is drawn. |
| Rare | **Twin Pillars** | A second pillar erupts under another tough enemy. | A second column of the same size shoots up under another tough enemy at the same moment. |
| Rare | **Volcano** | The pillar keeps erupting for two seconds and spits embers. | The column stands for two seconds. Rings keep running out from its foot, and lumps of fire arc away and leave glowing spots. |
| Epic | **Melted Armor** | An armored enemy or boss it hits takes 20% more damage from everything for four seconds. The pillar breaks marked walls. | No effect of its own. Nothing marks the softened enemy, and the only visible change is that marked walls break apart. |
| Legendary | **Fault Line** | A row of pillars chases the target across the floor. | Smaller pillars go up one after another in a row from you to the target and bend after it. The last one is full size. |

Fusion forms: Open Grave ([Infernal Legion](#infernal-legion-fire--necromancy)).

### Inferno

**What it does:** Sets a patch of ground on fire under the thickest group of enemies. A big move.

**How it looks:** An orange ring runs out and a wide patch of floor lights up: scorched stone, glowing cracks and a stand of flames up to head height. It burns for four seconds and turns the crowd around it orange.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Fed by the Dead** | Every enemy that dies in the fire makes it last longer, up to six seconds more. | With each death inside, all the flames and the glow of the floor leap up for a moment. |
| Rare | **Firestorm** | The fire covers more than twice as much ground. It comes 15% slower. | The burning patch is half again as wide across, with more flames that stand slightly taller. |
| Rare | **Kiln** | The fire deals 80% more damage and burns 80% harder. It is 15% smaller. | The patch is slightly smaller. Its flames look the same, so nothing shows that they are hotter. |
| Epic | **Creeping Fire** | The fire creeps toward the nearest crowd. | The whole patch slides over the floor toward the crowd with its flames, at a slow walk. It leaves nothing behind. |
| Legendary | **Fire Whirl** | The fire becomes a tornado. It drags enemies in, spins the light ones up and flings them out. | A twisting funnel of flame three times your height stands on the patch. The crowd slides in, and light bodies circle up and fly out. |

Fusion forms: Blue Hearth ([Soulflame](#soulflame-fire--soul)), Crimson Inferno ([Hellfire](#hellfire-fire--blood)), Frostfire ([Thermal Shock](#thermal-shock-fire--frost)).

### Cinder Trail

**What it does:** Running leaves flames behind you for two seconds. A big move.

**How it looks:** Each stride leaves a round patch of scorched floor with glowing cracks and a few waist-high flames. The patches overlap into a burning road behind you that dies down from the far end.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Flare-Up** | Landing from a jump makes the whole trail flare up and burn further out. | As you land, every flame of the trail leaps to twice its height. An orange ring and a blast go out from your feet. |
| Rare | **Long Road** | The trail lasts twice as long. | No new effect. The burning road behind you is simply twice as long. |
| Rare | **Broad Burn** | The trail is twice as wide. | The patches are twice as wide and carry more flames, slightly taller than before. |
| Epic | **Walking Torches** | Burning enemies leave a short trail of their own. | Small patches of low flame appear under burning enemies near you as they run. Each one lasts about a second. |
| Legendary | **Ring of Fire** | Close a loop with the trail and everything inside it erupts. | The floor inside the loop glows, then tall columns of fire shoot up from edge to middle. Light bodies fly and the camera shakes. |
| Mythic | **Walking Cataclysm** | The ground burns in a wide circle around you. A closed loop also calls a pillar down on every tough enemy inside. | A wide disc of scorched, glowing floor with low flames moves with you. Closing a loop raises a tall pillar under each tough enemy inside. |

Fusion forms: Distant Footsteps ([Riftfire](#riftfire-fire--void)), Live Rail ([Plasma](#plasma-fire--lightning)).

### Conflagration

**What it does:** Whirls of fire tear up the thickest group and wander on through the crowd. They grow with everyone who dies in them. Running leaves a broad road of flames. Made from Epic on, by merging two moves into one.

**How it looks:** A column of fire as tall as a house blasts up with an orange ring and a shake, tears off limbs and throws bodies. It leaves a turning funnel of flame that wanders on, spins bodies up and flings them out. A broad road of flames follows you.

### Fire skills

You fire these by hand. A class brings them.

| Skill | From | What it does | How it looks |
|---|---|---|---|
| **Detonate** | Ashwalker | Every Burning enemy within 12 m explodes, the nearest first. The harder it burns, the harder it explodes. | An orange ring runs out from you and the game stops for a blink. Then each burning enemy bursts in a ball of fire, from near to far. Limbs tear off, and the camera shakes harder with more victims. |
| **Meteor** | Pyromancer | Calls a meteor onto the spot you aim at. It launches and burns what it lands on, breaks walls and leaves the ground on fire. | The target floor glows, and a burning rock bigger than you falls over your shoulder with a long tail of flame. It lands in a fireball, a column of fire, a golden ring and dust. Bodies fly, the game freezes for a blink, and the floor burns on. |
| **Comet Step** (movement) | Both | A dash that cannot be hit. It burns everything it passes and leaves flames behind. | A burst of fire marks the start, and you shoot forward inside a long cone of flame. Enemies are thrown aside, burning patches stay on your path, and a second burst goes off where you stop. |

**What the classes add later**

| Class | Tier | Upgrade | What it does | How it looks |
|---|---|---|---|---|
| Ashwalker | Legendary | **Scorched Earth** | Detonated enemies leave burning ground. | A patch of scorched floor with flames burns for four seconds where each enemy exploded. |
| Ashwalker | Mythic | **Heart of the Volcano** | At full Heat you cannot be pushed, and everything that touches you burns. | After a burst of fire, a low crown of flames burns in a circle around you. Whoever touches you is thrown off burning. |
| Pyromancer | Legendary | **Meteor Shower** | Meteor becomes a shower of five. | Four smaller meteors fall one after another in a ring around the first, each with its own blast and burning floor. |
| Pyromancer | Mythic | **Undying Flame** | Fires you light never go out until their victim dies. | No effect of its own. The usual flames simply stay on a body until it dies. |

**Ideas for a better look**

- Melted Armor: let the victim's armor glow orange, sag and drip onto the floor for the four seconds it is soft.
- Kiln: make the flames denser and almost white at the heart, with a brighter floor, so the smaller patch looks hotter.
- Undying Flame and Scorch: give these fires their own colour or a much taller flame on the body, so they stand out from a plain fire.

## Frost

*Winter walks into the room. The swarm stops where it stands, and you go in and break it.*

**Colour:** pale blue.

**State: Chilled, Frozen and Brittle.** Chilled enemies walk slower. Frozen ones cannot move or attack and take half again as much damage. Heavy enemies and bosses turn Brittle instead: they walk at half speed, store part of the damage they take, and take it in one blow when the ice breaks.

**How the state looks:** Thin blue rime climbs a Chilled body from the feet. A Frozen one is a lumpy ice statue that shatters when it dies. Brittle heavy enemies wear the same coat, with bright cracks that spread.

**How we make the look**

- Solid ice is one material: deep blue inside, pale at the edges, with flat crystal faces and white flaws. Spikes, bars, shards and blocks are all built from the same pointed crystals.
- Ice on the floor comes in three kinds: thin rime with needle patterns, dark clear ice with pale cracks, and dull deep snow. Each grows from the middle and fades.
- A burst of cold is a blue ring of light on the floor with a spray of glinting splinters. Bigger ones add pale mist and a short blue light.
- Spikes shoot up in a tenth of a second, stand for a moment and sink back into the floor.
- What breaks leaves real lumps of ice that bounce, roll and can be kicked. They are gone after about five seconds.

**Moves at a glance**

| Common | Uncommon | Rare (pick one) | Epic | Legendary | Mythic |
|---|---|---|---|---|---|
| [Ice Shards](#ice-shards) | Splinters | Hail / Glacial Lance | Ice Garden | Chandelier | None |
| [Frost Nova](#frost-nova) | Frozen Floor | Deep Freeze / Ice Burst | Catching Cold | Undertow | None |
| [Glacier Breaker](#glacier-breaker) | Standing Ice | Fissure / Avalanche | Fork | Glacier | Ice Age |
| [Blizzard](#blizzard) | White-Out | Icefall / Snowdrift | Eye of the Storm | Endless Storm | Whole Winter |
| [Ice Prison](#ice-prison) | Breaking Bars | Ice Tomb / Cell Block | Icicles | Glass Coffin | None |

### Ice Shards

**What it does:** Fires two shards at the nearest enemy. They pass through one enemy, and those they hit walk slower.

**How it looks:** Two glinting splinters of ice, each about a meter long, fly flat and fast in a narrow fan. They go through bodies, leave rime on them and break into small chips where they end.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Splinters** | A shard that hits a Frozen or Brittle enemy splits into three splinters. They fly on into the enemies behind. | At an iced enemy the shard breaks in a spray of chips, and three shards half its size fan out behind the victim. |
| Rare | **Hail** | Twice as many shards. Each deals 40% less. | Twice as many shards fly in a wider fan. Each one looks the same as before. |
| Rare | **Glacial Lance** | A third fewer shards, twice as heavy. They pass through 4 more enemies. | Fewer shards fly, and each one is nearly twice as long and thick. |
| Epic | **Ice Garden** | Spent shards stay stuck in the floor, up to 20. With the next volley they fly again, each at the enemy nearest to it. | Spent shards stay stuck in the floor at a tilt, without their glow. At the next volley they leap out and fly again. |
| Legendary | **Chandelier** | Every fifth volley flies upward, hangs over the thickest group for a second, then falls all at once. | A dozen larger shards fly up and hang over the crowd, points down. After a second all of them fall and break into chips. |

Fusion forms: Break Shot ([Glacial Cataclysm](#glacial-cataclysm-frost--force)), Fetch ([Spirit of Winter](#spirit-of-winter-frost--soul)), Icicle Fringe ([Hollow Ice](#hollow-ice-frost--aegis)), White Feathers ([White Crane](#white-crane-frost--ki)).

### Frost Nova

**What it does:** A ring of frost bursts from you when enemies are close. It freezes them for two seconds.

**How it looks:** Rings of ice spikes shoot up one outside the other from your feet, lean outward, reach waist height and sink at once. A blue ring, splinters and mist go with them. Enemies are left standing as statues of ice.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Frozen Floor** | The ring leaves frost on the floor for two seconds. Enemies that step on it are Chilled. | A thin pale crust of frost with needle patterns covers the whole circle for two seconds. |
| Rare | **Deep Freeze** | Enemies stay Frozen 60% longer. | No effect of its own. The statues simply stand longer. |
| Rare | **Ice Burst** | A second, wider ring follows the first. | A moment later a second ring of spikes follows the first and runs a third further out. |
| Epic | **Catching Cold** | An enemy that bumps into one the ring froze is Frozen too, for half as long. It goes no further than that. | An enemy that walks into one of the statues gives off a spray of splinters and turns to ice too. |
| Legendary | **Undertow** | After two seconds the ring rushes back to you. Frozen normal enemies below half health die, and Brittle ice breaks at once. | Two seconds later spikes rise in shrinking circles that close on you. Weakened statues shatter, and ice bursts off heavy enemies. |

Fusion forms: Cold Muster ([Frozen Legion](#frozen-legion-frost--necromancy)), Red Rime ([Red Ice](#red-ice-frost--blood)).

### Glacier Breaker

**What it does:** A row of ice spikes bursts out of the ground toward the thickest group. It throws what it kills and freezes the rest.

**How it looks:** Pointed crystals burst from the floor three abreast and race away from you, leaning forward. They grow taller toward the end, up to your own height, then sink after half a second. Killed bodies fly, others turn to ice, and the camera shakes.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Standing Ice** | The spikes stay for two seconds. Enemies that squeeze between them are cut and Chilled. | The spikes stay up for two seconds as a jagged hedge of ice. |
| Rare | **Fissure** | The row is 80% longer and 30% wider. | The row of spikes is almost twice as long and a third wider. |
| Rare | **Avalanche** | Two more rows fan out to the sides. Each row deals 25% less. | Three rows of spikes race out at once, spread like a fan. |
| Epic | **Fork** | Where a row meets a Frozen or Brittle enemy it forks in two, up to four times. It breaks marked walls. | At an iced enemy a small circle of spikes and a blue ring burst up, and two new rows run on at an angle. |
| Legendary | **Glacier** | Every fourth time, a mass of ice grinds 10 m across the floor. It carries normal enemies along and leaves them Frozen. | A ridge of large leaning crystals, as tall as you, grinds forward and pushes bodies ahead. It leaves clear ice, and the camera trembles. |
| Mythic | **Ice Age** | Where the Glacier stops, it breaks into twelve rows of spikes, one in every direction. | Where the ridge stops it breaks into lumps of ice, and twelve rows of spikes race out like the spokes of a wheel. |

Fusion forms: Boiling Fissure ([Thermal Shock](#thermal-shock-fire--frost)), Row of Swords ([Cold Steel](#cold-steel-frost--blade)), Storm Fence ([Absolute Storm](#absolute-storm-frost--lightning)).

### Blizzard

**What it does:** A storm of ice and snow follows 7 m behind you, as if on a long rope. It hurts enemies under it and slows them. A big move.

**How it looks:** Snow drives slantwise and long splinters of ice fall hard inside a wide circle under a faint cold light, with a disc of rime beneath. It trails behind you and swings out when you turn. No cloud is drawn above it.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **White-Out** | An enemy that spends two seconds in the storm is Frozen. | Enemies that stay under the storm go from a thin coat of rime to full statues of ice. |
| Rare | **Icefall** | Huge blocks of ice fall on the toughest enemies in the storm. The storm itself deals 30% less. | Blocks of ice wider than a body drop onto tough enemies and smash into lumps, with a blue ring, splinters and a small shake. |
| Rare | **Snowdrift** | The storm leaves deep snow for four seconds. Enemies wade through it at half speed. | A wide track of dull, grey-white deep snow lies where the storm has passed, in place of thin rime. It fades after four seconds. |
| Epic | **Eye of the Storm** | When you stand still the storm catches up, closes around you and falls twice as hard. | The storm slides over you when you stand still, and its ice splinters fall much faster. No wall or eye is drawn. |
| Legendary | **Endless Storm** | The storm never stops. It follows you for the rest of the floor. | No new effect. The same storm never stops and follows you everywhere. |
| Mythic | **Whole Winter** | Snow falls on everything within 18 m of you. Every second, the ten enemies that have been Chilled longest are Frozen. | Fine snow falls all around you, far out in every direction. Each second several chilled enemies turn to ice with a puff of splinters. |

Fusion forms: March in White ([Frozen Legion](#frozen-legion-frost--necromancy)), Red Snow ([Red Ice](#red-ice-frost--blood)), The Rink ([Glacial Cataclysm](#glacial-cataclysm-frost--force)).

### Ice Prison

**What it does:** Bars of ice close around the toughest enemy nearby. A heavy enemy is held and Brittle. A boss is slowed and Brittle. A big move.

**How it looks:** Nine slanted bars of ice, taller than the prisoner, shoot up in a ring and lean in over it with a blue ring and splinters. The prisoner is coated in ice that cracks as it takes damage. After three seconds the bars fall apart into lumps.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Breaking Bars** | When the bars break they fly outward, and leave everything they hit Chilled. | When the prison opens, nine long shards of ice fly out in all directions through the crowd. |
| Rare | **Ice Tomb** | Holds half again as long. The ice stores half of the damage taken instead of 30%. | The same open bars stand half again as long, and the bright cracks in the ice spread faster. It does not look like a tomb. |
| Rare | **Cell Block** | Three smaller prisons, on three different enemies. | Three slightly smaller cages of ice close at the same moment around three enemies. |
| Epic | **Icicles** | Each time the prisoner loses a tenth of its health, an icicle flies out and freezes the enemy it hits. At most six for each prison. | A thick shard of ice shoots out of the prisoner at a nearby enemy, which turns to ice. |
| Legendary | **Glass Coffin** | When the ice of the prisoner breaks, the stored damage also strikes every enemy within 5 m. | When the ice breaks, two circles of spikes and a wide blue ring burst out with lumps of ice and a strong shake. |

Fusion forms: Oubliette ([Frozen Dimension](#frozen-dimension-frost--void)), Shared Sentence ([Hollow Ice](#hollow-ice-frost--aegis)), The Perch ([White Crane](#white-crane-frost--ki)).

### White Grave

**What it does:** A storm that never ends follows you and freezes who stays in it. Every few seconds it buries the three toughest enemies in tombs of ice, which strike everyone near when they break. Made from Epic on, by merging two moves into one.

**How it looks:** A wide storm of snow and ice splinters follows you without end, and blocks of ice drop in it. Every few seconds cages of ice close around three tough enemies, then burst into flying bars, spikes and a blue ring. The tombs are the same bars as Ice Prison.

### Frost skills

You fire these by hand. A class brings them.

| Skill | From | What it does | How it looks |
|---|---|---|---|
| **Absolute Zero** | Cryomancer | Freezes everything within 9 m for four seconds, however many are Frozen already. Heavy enemies and bosses turn Brittle. | Rings of ice spikes race out from you in a fifth of a second, with two blue rings, mist and a cold light. The game stops for a blink and the camera shakes. Everyone in the circle is a statue of ice. |
| **Ice Ram** | Icebreaker | Charge 14 m behind a prow of ice and scoop up to 25 enemies, then crush them all. A heavy enemy or boss stops you, takes the whole impact and turns Brittle. | A low wedge of leaning crystals forms ahead of you, with spikes and mist along both sides and a heap of bodies carried in front. At the end it shatters in blood, lumps of ice, a ring of spikes and a hard shake. |
| **Ice Slide** (movement) | Both | Shoot forward on a ribbon of ice, steering as you slide. You run faster on the ribbon, and enemies on it walk slower. | A blue ring and splinters mark the start. You shoot forward on a ribbon of dark clear ice with pale cracks, and small spikes spring up along both edges. The ribbon stays for four seconds. |

**What the classes add later**

| Class | Tier | Upgrade | What it does | How it looks |
|---|---|---|---|---|
| Cryomancer | Legendary | **Frozen Domain** | Absolute Zero leaves the floor frozen for five seconds. Whatever walks onto it freezes. | The whole circle turns to dark cracked ice with a frosted rim for five seconds. Whoever steps on it becomes a statue. |
| Cryomancer | Mythic | **Winter's Dominion** | When you stand still, cold spreads from your feet, up to 12 m, and freezes all it reaches. It sinks away when you move, and needs 8 seconds to start again. | Dark ice grows out from your feet, small spikes rising at its edge, and turns enemies to statues. It shrinks away quickly when you move. |
| Icebreaker | Legendary | **Iceberg** | Ice Ram becomes an iceberg. You can steer it, and enemies it brushes past are Frozen. | The wedge of ice is nearly half again as large. Enemies it only brushes past turn to statues. |
| Icebreaker | Mythic | **The Moving Glacier** | At full speed a wave of ice runs 4 m to each side of you. It freezes what it reaches, and Breaker strikes what was already Frozen. | At full speed chest-high spikes spring up in a swept-back wing on each side of you and sink at once. |

**Ideas for a better look**

- Ice Tomb and White Grave: close the prisoner in one solid coffin of thick clear ice, in place of the same open bars that Ice Prison uses.
- Eye of the Storm: let a turning wall of snow stand around you with calm air in the middle, so the storm visibly closes in.
- Geyser: put a clear column of water and falling drops inside the steam, because the spout now reads as a puff of white.

## Blood

*Everything that bleeds belongs to you, including yourself.*

**Colour:** red.

**State: Bleeding.** Each Blood hit opens a wound. The tenth wound bursts them all at once for heavy damage. A boss holds twenty.

**How the state looks:** Blood spreads over the body with every wound until it is almost wholly red, and it drips on the floor as it walks. At ten wounds it bursts in a fountain of drops.

**How we make the look**

- Everything is made of the same wet blood: nearly black in the middle, bright red at its edges, shiny, with a surface that swells and shifts. Lances, leeches, drops, thorns and waves are solid shapes in that one material.
- Four short effects return in nearly every move: a torn red ring that runs over the floor, a string of blood that whips between two bodies and fades in a blink, fat drops that fly in a curve into your chest, and a dark red cloud.
- Blood on the floor comes in two kinds. Old stains stay for the whole floor. Fresh blood is a little redder, spreads from flat ragged splats, and dries and shrinks away after eight seconds. Only the fresh kind can be used by powers.
- Light is rare: a short red glow at bursts and little else. The school is dark and wet, so it stands apart from the bright schools.
- What a fight leaves behind is gore. Burst bodies come apart at the joints, blood sprays up and onto walls, and pools spread under the dead.

**Moves at a glance**

| Common | Uncommon | Rare (pick one) | Epic | Legendary | Mythic |
|---|---|---|---|---|---|
| [Blood Lance](#blood-lance) | Red Line | Impale / Split Lance | Blood Calls | Crimson Spear | Heartseeker |
| [Leech Swarm](#leech-swarm) | New Host | Brood / Gorged | Kept Hungry | The Queen | None |
| [Crimson Pool](#crimson-pool) | Thirst | Deep Pool / Feeding Pool | Red Hands | Red Tide | None |
| [Hemorrhage](#hemorrhage) | Red Spray | Arterial / Mass Hemorrhage | Slow Death | Bursting Heart | None |
| [Blood Rite](#blood-rite) | Returned in Kind | Deep Cut / Shared Pain | Desperate Rite | Blood Moon | Red Communion |

### Blood Lance

**What it does:** A lance of blood at the nearest enemy. It passes through three and opens a wound in each. Ten wounds burst.

**How it looks:** A spear of dark, wet blood about two meters long flies flat and fast at chest height, straight through bodies that redden as it passes. At the end it thins to nothing over a small red splash on the floor.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Red Line** | It leaves a line of spilled blood behind it. | A line of fresh red splats appears on the floor under the lance as it flies, and dries away after eight seconds. |
| Rare | **Impale** | It flies at the toughest enemy and pins it to the floor or wall for two seconds. | The lance stops slanted through the chest of its victim, which leans back and hangs there. With a wall close behind, the body slides back against it. |
| Rare | **Split Lance** | Three thinner lances in a fan. | Three lances leave you at once in a narrow fan, each about three quarters of the normal size. |
| Epic | **Blood Calls** | The lance flies back to you, wounding again. Each enemy it passes heals you a little. | At the end of its flight the lance turns its point toward you and shoots back into your chest, reddening more bodies on the way. |
| Legendary | **Crimson Spear** | Every fifth lance is a great spear that passes through everything and bursts all the wounds it touches. | Every fifth lance is nearly twice as long and thick. Bodies along its path burst one after another in fountains of blood. |
| Mythic | **Heartseeker** | That spear does not stop. It hunts from enemy to enemy for five seconds. | The great spear keeps flying. It swings round in tight curves at chest height from one body to the next, and up to three such spears can hunt at once. |

Fusion forms: Copper Lance ([Live Blood](#live-blood-blood--lightning)), Hell Lance ([Hellfire](#hellfire-fire--blood)), Red Icicle ([Red Ice](#red-ice-frost--blood)), Thousand Needles ([Crimson Edge](#crimson-edge-blood--blade)).

### Leech Swarm

**What it does:** Three leeches latch on for two seconds and open wounds. Then they fly back to you, biting everything on the way, and heal you a little.

**How it looks:** Three fat, wet worms as long as a forearm wriggle through the air to nearby enemies. They cling to the sides of the bodies, swell and throb as they drink, then weave back to you and melt into a drop that sinks into your chest.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **New Host** | When a host dies, its leech jumps to another enemy. | When a host falls, its leech lifts off the body and flies straight on to the next one, up to four times. |
| Rare | **Brood** | Twice as many leeches, and smaller ones. | Six thin little leeches fly out in place of three, so the air around the crowd is full of them. |
| Rare | **Gorged** | Fewer leeches, and fatter ones. Each heals you much more. | Two leeches fly out, each longer than a man's leg and very fat. The drop that sinks into you at the end is bigger too. |
| Epic | **Kept Hungry** | Leeches that come home circle you and bite whatever comes close, until they are sent out again. | Leeches that come home do not vanish. They circle you at waist height, bobbing up and down, until the next swarm leaves. |
| Legendary | **The Queen** | A huge leech latches onto the toughest enemy and births small ones until it dies. | A leech longer than a man throbs on the toughest enemy, and small ones keep leaving her. When her host dies she shrinks away in a wide red splash. |

Fusion forms: Burrowers ([Open Vein](#open-vein-blood--void)), Wraith Leeches ([Soul Reaver](#soul-reaver-blood--soul)).

### Crimson Pool

**What it does:** A pool of blood under the thickest group. It slows enemies and opens a wound every second.

**How it looks:** A glossy pool of dark blood opens under the crowd with a red splash. Its ragged edge creeps in and out and slow waves run over it. Those inside redden each second. At the end it shrinks away.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Thirst** | It drinks the spilled blood around it and grows. | Patches of fresh blood near the edge vanish one by one, strings of blood run from them into the pool, and the pool grows visibly wider. |
| Rare | **Deep Pool** | Enemies sink to their knees and barely move. | The surface turns inward like a drain, and the enemies in it stand sunk up to their knees. |
| Rare | **Feeding Pool** | It heals you while you stand in it. | No effect of its own. Your health bar rises while you stand in the pool, but nothing flows to you. |
| Epic | **Red Hands** | Hands of blood reach out and pull in enemies that pass near. | Seven tapering arms of blood, without fingers, sway around the rim. Red strings whip out to enemies nearby, and those are yanked toward the pool. |
| Legendary | **Red Tide** | When the pool ends, it rises as a wave and sweeps through the crowd. | The pool rises into a curling wave of blood as high as a man. It rolls through the crowd, leaves the floor wet and collapses in a splash. |

Fusion forms: Font of Blood ([Martyr](#martyr-blood--aegis)), Red Grave ([Bloodbound](#bloodbound-blood--necromancy)), Twitching Pool ([Live Blood](#live-blood-blood--lightning)).

### Hemorrhage

**What it does:** Bursts every wound on the two most wounded enemies near, and sprays wounds on four around each. If nothing is Bleeding, it opens three wounds instead. A big move.

**How it looks:** A string of blood whips from your chest to the victim, which bursts: a fountain of drops, a red ring, a red flash and a lasting stain. Light bodies that die come apart. More strings lash out to the enemies beside it.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Red Spray** | The burst sprays wounds onto the enemies around it. | Twice as many strings of blood lash out from the burst, up to eight, each to another body close by. |
| Rare | **Arterial** | It hits twice as hard and leaves half the wounds open. | No effect of its own. A victim that survives simply stays red and keeps dripping, because half its wounds are still open. |
| Rare | **Mass Hemorrhage** | It bursts three enemies at once. | Two more victims burst at the same moment, each with its own string from your chest, fountain and ring. |
| Epic | **Slow Death** | A boss or heavy enemy it bursts keeps bleeding: a wound every second for six seconds. | Each second for six seconds a patch of fresh blood opens under the tough enemy, so it wades in its own blood or leaves a trail. |
| Legendary | **Bursting Heart** | A target it kills explodes and bursts the wounds of everything within 5 m. | The dead victim goes off with a deep blast, a wide red ring, a dark red cloud and a shake. The wounded around it burst too. |

Fusion forms: Implode ([Bloodgrip](#bloodgrip-blood--force)).

### Blood Rite

**What it does:** With enemies close, spends 4 health and releases a ring that wounds everything near. It never takes you below 30% health. Then it is half as strong. A big move.

**How it looks:** A torn red ring bursts from your feet and runs over the floor, dragging streaks and drops behind it. Blood sprays up around you, a red light flashes, and a patch of fresh blood stays where you stood.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Returned in Kind** | Each enemy the ring kills gives you 1 health. | No effect of its own. Only your health bar shows the health that each kill returns. |
| Rare | **Deep Cut** | It costs twice as much and hits two and a half times as hard. | No effect of its own. The ring looks the same, and only your health bar shows the higher price. |
| Rare | **Shared Pain** | It adds the damage you took since the last rite. | No effect of its own. The ring looks the same however much pain is in it. |
| Epic | **Desperate Rite** | Below half health the ring is twice as wide. | Below half health the same red ring runs out twice as far, with a wider red flash. |
| Legendary | **Blood Moon** | For four seconds after a rite, every wound counts double. | A glowing ball of blood, a little over half a meter wide, hangs above your head for four seconds. Its red light falls on everything around you. |
| Mythic | **Red Communion** | During the Blood Moon, any damage you take is also dealt to every Bleeding enemy in the room. | While the moon is up, each blow you take sends thin strings of blood from your chest to as many as ten Bleeding enemies, and they flinch with you. |

Fusion forms: Double Beat ([Heartbeat](#heartbeat-blood--ki)), Penitent Rite ([Martyr](#martyr-blood--aegis)).

### Crimson Eclipse

**What it does:** A red moon rises and a wide ring of blood wounds everyone. A moment later every wound inside it bursts at once. It spends 4 health. Made from Epic on, by merging two moves into one.

**How it looks:** A small moon of glowing blood swells above your head while a wide red ring runs out over the floor. Half a second later strings of blood shoot from the wounded up to the moon, bodies burst in fountains, a red cloud rises around you, and the camera shakes.

### Blood skills

You fire these by hand. A class brings them.

| Skill | From | What it does | How it looks |
|---|---|---|---|
| **Exsanguinate** | Blood Reaper | Tears the blood from every Bleeding enemy in view. Their wounds burst and the blood streams to you as health. | A red splash bursts around you and the camera shakes. Then the Bleeding enemies in view burst one after another, the nearest first. Fat drops tear loose from each, fly in high curves, stretch as they speed up and sink into your chest. |
| **Offering** | Bloodrager | Gives up a third of your health. Everything within 7 m is thrown back, wounded, and hurt by several times that amount. | Two red rings burst from you, one on the floor and one at knee height, with a dark red cloud. Fourteen strings of blood lash out on all sides. Bodies tumble away, the camera shakes hard, and a large wet patch stays. |
| **Blood Mist** (movement) | Both | You become a red mist for half a second. Nothing can hurt you, and you pass through enemies and wound them all. | Your body vanishes in a red splash. In its place a string of dark red clouds streaks forward through the crowd, and the bodies it crosses redden. A second splash puts you back together. |

**What the classes add later**

| Class | Tier | Upgrade | What it does | How it looks |
|---|---|---|---|---|
| Blood Reaper | Legendary | **Blood Returned** | Exsanguinate's blood turns into lances and flies back out. | After the last drops reach you, up to twelve lances shoot out from you like the rays of a star. Each leaves a wet red line on the floor. |
| Blood Reaper | Mythic | **The Red Harvest** | All spilled blood on the floor crawls toward you and wounds what it passes. | Every patch of fresh blood in the room slides slowly over the floor toward you, merges with others on the way and vanishes at your feet. |
| Bloodrager | Legendary | **Paid in Full** | If Offering kills ten enemies, all the health it cost comes back. | Ten fat drops of blood rise from a circle around you and fly back into your chest one after another. |
| Bloodrager | Mythic | **Too Angry to Die** | At zero health you fight on for five seconds. Thirty kills in that time bring you back at 30%. Once a floor. | A roar sounds and a line on the screen names the thirty kills you need. A red ring bursts from you twice a second, and a wider one marks success. |

**Ideas for a better look**

- Returned in Kind: let a drop of blood fly from each enemy the rite kills into your chest, as Exsanguinate already does.
- Deep Cut and Shared Pain: make the ring of Blood Rite thicker, darker and taller the more health or pain goes into it, so a strong rite looks strong.
- Blood Moon and Crimson Eclipse: hang a large moon high behind the crowd and tint the room red, in place of the ball of blood just over your head.

## Blade

*Nothing you pass stays whole.*

**Colour:** steel white.

**State: Maimed and Felled.** A cut that leaves a normal enemy badly hurt takes a limb. One without a leg is Felled: it crawls, and dies by itself after ten seconds. Heavy enemies and bosses lose armor on the side that was cut.

**How the state looks:** A Maimed enemy loses an arm in a spray of blood and keeps a wet red stump. Without a leg it falls flat and crawls. Heavy enemies lose armor plates and show a raw red patch.

**How we make the look**

- Everything is cold, pale steel. Cuts are thin blue-white lines, pointed at both ends, that appear at full length and are gone in a fifth of a second.
- Swords share one simple shape, a little longer than an arm. The circling blades are solid steel and the phantom blades are see-through blue light.
- Heavy cuts add a thin arc that races round, a cold flash of light and a hard ringing sound. The biggest ones shake the camera and freeze the game for a blink.
- Small yellow sparks jump where a blade bites, and blood sprays the way the cut goes.
- The bodies carry most of the show. They split at the neck, waist or hips, the parts tumble and drip, and the blood stays on floor and walls.

**Moves at a glance**

| Common | Uncommon | Rare (pick one) | Epic | Legendary | Mythic |
|---|---|---|---|---|---|
| [Severing Slash](#severing-slash) | Follow Through | Crosscut / Heavy Edge | Ankle Cut | Severance | Endless Edge |
| [Cleave](#cleave) | Through and Through | Headsman / Reaping Arc | Find the Gap | Next in Line | None |
| [Phantom Blades](#phantom-blades) | From Above | Twin Phantoms / Hanging Swords | Vanguard | Untouchable Dance | Procession |
| [Cross Slash](#cross-slash) | Quartered | Star Cut / Scissors | Hanging Cross | The Mill | None |
| [Blade Orbit](#blade-orbit) | Arrow Cutter | Outer Ring / Razor Wind | Homing Steel | Steel Blossom | None |

### Severing Slash

**What it does:** Sends a cutting wave at the nearest enemy. It cuts the first enemy it reaches.

**How it looks:** A thin pale crescent, tilted like a diagonal cut and wider than a man is tall, flies out very fast. Fine streaks of air trail it. The body it meets splits and the top half is thrown.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Follow Through** | The first enemy a wave kills does not count, so the wave flies on. | No effect of its own. The first body falls in two and the crescent flies on through it. |
| Rare | **Crosscut** | Every slash also sends the same waves out behind you. | A second crescent leaves your back at the same moment, going the other way. |
| Rare | **Heavy Edge** | Waves hit 60% harder and are half again as wide. The slash is 25% slower. | No effect of its own. The crescent is wider, but its edge is as thin as before and it sounds the same. |
| Epic | **Ankle Cut** | Every third wave skims the floor. A normal enemy that survives it loses a leg, whatever its health. | Every third crescent lies flat just above the floor and strikes yellow sparks from the stone. Survivors lose a leg and crawl. |
| Legendary | **Severance** | The wave cuts everything in its path and slices marked walls. | The crescent passes through everyone in its way without stopping, and marked walls break open where it hits. |
| Mythic | **Endless Edge** | A wave that meets a wall it cannot slice turns and comes back. It crosses the room three times. Six such waves fly at once. | At a wall a slanted pale line flashes and the crescent turns round without fading. Several cross the room at once. |

Fusion forms: Closing Walls ([Searing Edge](#searing-edge-fire--blade)), From Both Sides ([World Cut](#world-cut-blade--void)), Red Crescent ([Crimson Edge](#crimson-edge-blood--blade)).

### Cleave

**What it does:** One heavy cut at the toughest enemy nearby. Made for Brutes and bosses.

**How it looks:** A thin arc of pale steel, taller than a man, chops down through the target in a tenth of a second. A cold flash of light, sparks, blood and a heavy chopping sound go with it. No weapon is seen.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Through and Through** | The cut passes through its target and lands on whoever stands behind it. | After the chop a long pale line shoots on through the target and those behind it. |
| Rare | **Headsman** | Cleave hits 50% harder, and beheads any normal enemy it leaves under 40% health or crawling. | The arc is the same, but heads come off clean at the neck and tumble away in a spray of blood. |
| Rare | **Reaping Arc** | The cut is three times as wide. It hits 20% softer. | The arc lies on its side and sweeps flat across the whole group, much wider but still as thin as a wire. |
| Epic | **Find the Gap** | Cleave takes a piece of armor from a heavy enemy or boss, whatever its health. It always lands on an open side. | A few dark armor plates spin off the target, and the bare side shows as a raw red patch with a faint glow. |
| Legendary | **Next in Line** | When Cleave kills, it strikes the next toughest enemy at once. At most five strikes in a row. | The same chop appears on one enemy after another, a tenth of a second apart. Nothing is drawn between them. |

Fusion forms: Frozen Axe ([Cold Steel](#cold-steel-frost--blade)), Next of Kin ([Death Warrant](#death-warrant-blade--soul)), Riposte ([Shatterguard](#shatterguard-blade--aegis)), Thunder Verdict ([Storm Edge](#storm-edge-blade--lightning)), Two Executioners ([Deathblade](#deathblade-blade--necromancy)).

### Phantom Blades

**What it does:** Run past an enemy and a phantom sword appears behind it and stabs it. Each enemy at most once every three seconds.

**How it looks:** A see-through blue sword with bright edges takes shape behind the enemy, draws back and thrusts through it toward you. A pale line marks the stab, and the sword shrinks away at once.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **From Above** | Jumping over an enemy counts. That sword drops from above and pins a normal enemy to the floor for a second. | The sword appears above the enemy and drops point first with sparks and an upright pale line. It stands in the floor while it pins. |
| Rare | **Twin Phantoms** | Two swords cross through each enemy from opposite sides. | Two phantom swords stab from the far left and far right, so their pale lines cross in the body. |
| Rare | **Hanging Swords** | Each sword waits in the air for two more seconds and falls on the next enemy beneath it. | A phantom sword hangs point down above head height, bobbing softly. It drops on whoever walks under it, or shrinks away. |
| Epic | **Vanguard** | After its stab, the sword flies ahead of you and cuts the first enemy in your way. | A phantom sword shoots out ahead of you at chest height with a pale streak behind it, and thins away at the first body. |
| Legendary | **Untouchable Dance** | Run past ten enemies without being hit, and ten swords ring you and fly outward. | Ten phantom swords burst out around you like the spokes of a wheel, each with a pale streak, and a ringing sound. |
| Mythic | **Procession** | Each enemy you pass leaves a sword trailing behind you, up to twenty. They cut whatever chases you. A hit scatters them in every direction. | A line of phantom swords floats behind you, bobbing along the exact path you ran. When you are hit they shoot out in a ring. |

Fusion forms: Icicle Swords ([Cold Steel](#cold-steel-frost--blade)), Patient Swords ([Death Warrant](#death-warrant-blade--soul)), Turned Wrist ([Empty Sword](#empty-sword-blade--ki)).

### Cross Slash

**What it does:** Two cuts cross through the thickest group. Whoever stands where they meet is cut twice.

**How it looks:** Two long pale lines cross at chest height in the middle of the group, both at the same moment. A cold light flashes where they meet, bodies split, and the lines are gone at once.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Quartered** | An enemy killed at the crossing comes apart, and the pieces knock back those around it. | A body killed at the crossing bursts apart at every joint in a double spray of blood, with a small shake. |
| Rare | **Star Cut** | Four cuts go through the same point, not two. | Four pale lines cross in one point and make a star with eight arms. |
| Rare | **Scissors** | The two cuts start wide apart and close, driving the crowd into the crossing. They hit 40% harder. | The two lines swing shut from both sides in a quarter of a second, dragging the crowd to the middle before they flash. |
| Epic | **Hanging Cross** | The cross stays in the air three seconds longer. Each enemy that walks into it is cut once. | The two lines stay at chest height with a faint blue shimmer above and below, like thin walls of blade. At the end they thin out. |
| Legendary | **The Mill** | The hanging cross turns like the sails of a windmill. Lead the swarm through it. | The hanging lines and their shimmer turn slowly around the crossing. Bodies are shoved the way the sails move. |

Fusion forms: Crossing Swords ([Deathblade](#deathblade-blade--necromancy)), Dead Queue ([Storm Edge](#storm-edge-blade--lightning)).

### Blade Orbit

**What it does:** A blade circles you and cuts whatever it touches.

**How it looks:** A steel sword circles you at chest height, edge first, with a thin arc of bright air behind it. Yellow sparks and blood jump where it bites, and limbs fly off.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Arrow Cutter** | Blades cut arrows out of the air. Each blade can cut one every two seconds. | A short pale line flashes across the arrow with a slash sound, and its streak ends there. The blade does not turn toward it. |
| Rare | **Outer Ring** | A second ring of as many blades circles further out, the other way round. | More swords circle at almost twice the distance, the other way round, so the two sets of bright trails cross. |
| Rare | **Razor Wind** | The blades spin 70% faster and cut 40% harder. | No effect of its own. The same swords go round much faster, with trails of the same length. |
| Epic | **Homing Steel** | When nothing is inside the circle, the blades fly out to the nearest enemies, cut once and return. | Swords leave the circle point first and fly straight at enemies. A pale line flashes where each one cuts, then it flies back to its place. |
| Legendary | **Steel Blossom** | Every six seconds the circle opens out to 8 m and closes again. Normal enemies that survive lose an arm on the way out and a leg on the way back. | With a ringing sound the circle swells to the size of a room and shrinks back. Arms fly on the way out, legs on the way back. |

Fusion forms: Blood Blades ([Crimson Edge](#crimson-edge-blood--blade)), Hovering Court ([Sword Dominion](#sword-dominion-blade--force)), Ring Left Behind ([Searing Edge](#searing-edge-fire--blade)), Two Circles ([World Cut](#world-cut-blade--void)).

### Blade skills

You fire these by hand. A class brings them.

| Skill | From | What it does | How it looks |
|---|---|---|---|
| **Sheathe** | Bladedancer | Put the sword away: every enemy you ran past in the last five seconds is cut at once, wherever it is now. | A pale line flashes through every enemy you passed, all in the same moment, wherever they are. The game freezes for a blink, the camera shakes and a cold light flashes on you. No sword is seen going away. |
| **Judgement Cut** | Severer | Hold to mark a zone where you look. Release to fill it with cuts. Cuts through breakable walls. | While you hold, a thin pale violet ring lies on the floor where you look. On release a tangle of long pale lines fills it, with a cold flash, a strong shake and a short freeze. Bodies come apart and marked walls break. |
| **Flash Step** (movement) | Both | A short dash that cannot be hit and cuts everything it passes through. | You shoot forward in a blink. Two thin pale lines, one on each side, show the way you went and fade at once. Your body leaves no trail or afterimage. |

**What the classes add later**

| Class | Tier | Upgrade | What it does | How it looks |
|---|---|---|---|---|
| Bladedancer | Epic | **Parting Gift** | The hit that ends Untouched sets off Sheathe for free, at most once every 20 seconds. | The two phantom swords at your back vanish as you are hit, and the pale lines of Sheathe flash through everyone you passed. |
| Bladedancer | Legendary | **Second Pass** | After Sheathe, a phantom of you runs the same five seconds of path again and cuts what stands on it. | A see-through blue figure of you, a phantom sword at each side, runs your path at twice your speed. Pale lines flash where it cuts. |
| Bladedancer | Mythic | **The Unseen Edge** | While you run, the swarm strikes at where you stood half a second ago. Bosses and adventurers are not fooled. | No effect of its own. You only see the crowd run at and strike the empty floor behind you. |
| Severer | Epic | **Falling Timber** | The Standing Dead fall away from you, and each takes the legs from one enemy behind it. | The dead stand for a second, then topple away from you. An enemy behind each one loses a leg in a spray of blood and crawls. |
| Severer | Legendary | **Verdict** | Judgement Cut also cuts every Maimed enemy in view, inside the zone or not. | At the same moment a pale line flashes through every enemy in view that has lost a limb or shows open armor. |
| Severer | Mythic | **Nothing Is Whole** | A normal enemy that comes within 10 m of you loses an arm. The first cut that lands on it takes its leg. | Arms fly off enemies as they come near you, with blood and here and there a short pale line. The first cut then takes a leg. |

**Ideas for a better look**

- Sheathe: mark each enemy you pass with a faint thread of steel, and show the sword sliding home just before all the lines flash.
- Unseen Edge: leave a fading blue figure of you on the spot the swarm strikes at, so the player sees the trick work.
- Heavy Edge and Razor Wind: give the wide wave a thick, bright edge with a deeper sound, and let the trails of the fast blades close into a full ring.

## Force

*The crowd is ammunition, and every wall is an anvil.*

**Colour:** gold.

**State: Staggered.** An enemy that lands from a throw or a push lies on its back for a moment. Cuts hurt more while it is being knocked back.

**How the state looks:** There is no mark or colour. A Staggered enemy lies flat on its back on the floor for a second and a half, then gets up. A heavy one is down for only half a second.

**How we make the look**

- The school colour is a dull sand gold with a warm white middle. It is only light laid over the scene, so Force never looks solid unless it is throwing stone.
- Bent air is the signature. Balls, domes and panes shift the picture behind them like thick glass, and only their outline glows.
- Every blast is made of the same parts: a flat gold ring that races over the floor with dust streaks behind it, a dome of bent air that swells and is gone in a quarter second, and for bigger blasts a warm flash and brown dust.
- The real show is the bodies. They tumble through the air, raise dust where they land, lie on their backs and leave blood where they die.
- Stones, slabs and craters use the dungeon's own cracked grey stone, so what flies looks torn out of the room. Nothing of Force stays on the floor for long. Dust, holes and slabs are gone within about three seconds.

**Moves at a glance**

| Common | Uncommon | Rare (pick one) | Epic | Legendary | Mythic |
|---|---|---|---|---|---|
| [Psychic Bolt](#psychic-bolt) | Plow | Lance / Concussion | Ricochet | Bulldozer | None |
| [Kinetic Explosion](#kinetic-explosion) | Pressure | Double Blast / Directed Blast | Hard Landing | Cradle | None |
| [Telekinetic Grasp](#telekinetic-grasp) | Loose Stones | Barrage / Meteor | Heavy Lift | Wrecking Ball | Twin Moons |
| [Debris Storm](#debris-storm) | Rubble | Boulder Belt / Shrapnel | Return Fire | Landslide | The Room Obeys |
| [Gravity Well](#gravity-well) | Weightless | Twin Wells / Singularity | Slingshot | Falling Sky | None |

### Psychic Bolt

**What it does:** Fires one bolt at the nearest enemy and knocks it back into the others.

**How it looks:** A gold spark inside a small ball of bent air flies flat at chest height with a tapering gold trail. It bursts in a small ring and a bubble of bent air, and the target tumbles back into the crowd.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Plow** | The target plows through three enemies behind it and leaves them on the floor. | The thrown target knocks over up to three enemies it passes, who are tossed low to the sides. The bolt itself looks the same. |
| Rare | **Lance** | A bolt flies on through the crowd and bursts three times. | The bolt does not end at the first enemy. It leaves a row of three gold bursts in a line through the crowd. |
| Rare | **Concussion** | Bursts are 80% wider and throw enemies far harder. Bolts hit 30% harder. The bolt is 20% slower. | The bolt is a little bigger and its burst ring almost twice as wide. Bodies are thrown much further. |
| Epic | **Ricochet** | Bolts burst once more, and bounce off walls toward the nearest enemy, up to three times. | At a wall the bolt bursts, then a short gold streak shows its new way as it darts off toward the next enemy. |
| Legendary | **Bulldozer** | Every fifth bolt carries its target along. The body sweeps up to 15 light enemies ahead of it and crushes them all against the first wall. | A bolt twice the size becomes a shield of bent air taller than you, with a broad gold trail. Bodies pile up in rows before it and are crushed against the wall in sprays of blood. |

Fusion forms: Bank Shot ([Glacial Cataclysm](#glacial-cataclysm-frost--force)), Straight Through ([Out of Body](#out-of-body-force--soul)), Vise ([Terminal Velocity](#terminal-velocity-force--void)).

### Kinetic Explosion

**What it does:** When four enemies press in on you, a shockwave throws them straight outward.

**How it looks:** A gold ring races outward from your feet with streaks of dust, a second one opens at chest height, and a dome of bent air swells over you. A warm flash, dust and a shake go with it, and bodies tumble away on all sides.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Pressure** | The tighter they are packed, the further they fly. | No effect of its own. The bodies fly visibly faster and further when many were pressed around you. |
| Rare | **Double Blast** | A second, wider shockwave catches them in the air and throws them again. | A third of a second later the same rings and dome go off again, half as wide again, and the bodies still in the air are kicked further. |
| Rare | **Directed Blast** | The whole blast goes one way, at the thickest group, and throws twice as far. | After the ring at your feet, four rings run off along the floor in one direction, each wider than the last. A thick gold beam lies through them, and the bodies all fly that way. |
| Epic | **Hard Landing** | Landing from a jump sets it off too, at most every three seconds. A higher fall makes it wider. | The same rings, dome and dust burst out from under your feet as you touch down, wider after a high fall. |
| Legendary | **Cradle** | The blow passes from body to body through a packed crowd. The front rank drops, and the back rank is thrown across the room. | Short gold lines jump from chest to chest outward through the crowd with a quick rattle of thuds. Bodies along the way drop on their backs, and those at the far edge are flung off. |

Fusion forms: Back Blast ([Recoil](#recoil-force--aegis)), Break Ranks ([Grave Tide](#grave-tide-force--necromancy)), Smash ([Rebound](#rebound-force--ki)), Updraft ([Skyhold](#skyhold-force--lightning)).

### Telekinetic Grasp

**What it does:** Picks up the nearest light enemy and hurls it into the thickest group. Everything it lands on is hit.

**How it looks:** A thin gold line flicks from your chest to an enemy. It is plucked off its feet, sails tumbling in an arc over the crowd and crashes down in a puff of dust. The landing itself shows no ring.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Loose Stones** | Picks up loose wall chunks first, and throws them at the toughest enemy. | Gold lines catch up to three real chunks of broken wall. They shoot off as solid blocks, and each hit shows a gold ring and a bubble of bent air. |
| Rare | **Barrage** | Throws 3 more bodies. Each lands 25% softer. | Three more bodies go up at once, each on its own gold line. They come down spread around the group. |
| Rare | **Meteor** | Landings are 70% wider and hit 60% harder. The grasp is 25% slower. | No effect of its own. The body lands in the same small puff of dust, and only more enemies around it are hurt. |
| Epic | **Heavy Lift** | Lifts one armored enemy at a time and throws it half as far. It lands three times as hard and breaks a marked wall it hits. | A big armored enemy is hoisted off the floor on a gold line and dropped a short way off. Those around the landing are knocked on their backs. |
| Legendary | **Wrecking Ball** | Seizes the heaviest enemy it can lift and swings it around you for three seconds, then lets go. If nothing heavy is near, it packs ten light ones into a ball. | A big armored enemy or a clump of bodies swings around you in a halo of bent air, tied to your chest by a pulsing gold beam. It bats enemies away, then flies off. |
| Mythic | **Twin Moons** | Two wrecking balls swing in opposite directions and never stop. When one breaks, the hand takes another. | Two of these balls on pulsing gold beams swing around you in opposite directions without a stop, crossing in front of and behind you. |

Fusion forms: Burning Hail ([Kinetic Inferno](#kinetic-inferno-fire--force)), Red Strings ([Bloodgrip](#bloodgrip-blood--force)), Spinning Throw ([Sword Dominion](#sword-dominion-blade--force)).

### Debris Storm

**What it does:** Running pulls stones off the floor. They circle you and hit what they touch. Turn sharply and they fly on the way you were running.

**How it looks:** Fist-sized lumps of cracked grey stone rise from under you as you run and circle at waist to chest height, turning as they go. On a sharp turn they shoot off tumbling, with a puff of dust, a thin gold streak and a small shake.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Rubble** | Loose wall chunks you pass join the circle. They hit four times as hard and break marked walls. | Real chunks of broken brick wall lift off the floor and circle among the stones, clearly bigger than them. When flung, they fly as heavy blocks and each hit shows a gold ring. |
| Rare | **Boulder Belt** | Three huge stones that knock down whatever they hit. | Three boulders wider than a body replace the small stones. Each one that touches somebody leaves them on their back or sends them flying. |
| Rare | **Shrapnel** | Twice as many small stones, flung in a wide fan. | Up to a dozen smaller stones make a dense ring around you. On a sharp turn they spray out in a broad fan. |
| Epic | **Return Fire** | An arrow that meets a circling stone is sent back at its shooter. The stone breaks. | The arrow's pale streak ends at a stone, which is gone in a small gold ring. A thin gold line snaps back to the archer's chest. No arrow flies back and no pieces fall. |
| Legendary | **Landslide** | Flung stones roll on along the floor and sweep light enemies into the nearest wall. | Flung stones swell to almost twice their size, sink to the floor and roll on, puffing dust all the way. At a wall each one ends in a gold ring and a bubble of bent air. |
| Mythic | **The Room Obeys** | At full run the circle grows to 5 m and lifts up to 20 light enemies into it. A sharp turn throws them all. | The stone ring swings far out, and living enemies are lifted off their feet into it, circling at three heights. A sharp turn hurls the whole wheel of bodies away together. |

Fusion forms: Bone Belt ([Grave Tide](#grave-tide-force--necromancy)), Ghost Stones ([Out of Body](#out-of-body-force--soul)), Hanging Stones ([Skyhold](#skyhold-force--lightning)).

### Gravity Well

**What it does:** Opens a small well in the thickest group of enemies and drags them together.

**How it looks:** Thin gold streaks spiral over the floor in two layers toward a big glassy ball of bent air at chest height with a glowing seed in it. The spiral tightens and speeds up, then ends in a gold ring and a bubble of bent air.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Weightless** | Light enemies inside float off the floor. When the well closes they drop and lie still. The more bodies it holds, the harder they land. | Enemies hang between knee height and well above your head, slowly tumbling in the spiral. When it closes they all drop at once in puffs of dust and lie flat. |
| Rare | **Twin Wells** | A second well opens at another group of enemies. | Two of the same gold spirals turn at once, over two different groups. |
| Rare | **Singularity** | The well drags twice as hard, lasts 30% longer and crushes for 20 more damage. | No new look. The same gold spiral stays open longer, and the crowd is snatched to its middle much faster. |
| Epic | **Slingshot** | When the well closes, everything light inside is flung at the toughest enemy nearby. | When the well closes, all the floating bodies shoot off in one swarm along a gold streak. They land together on the target in a gold ring and dust. |
| Legendary | **Falling Sky** | Gravity turns over. Up to 40 light enemies fall upward, hang above the room, then come down together on the toughest enemy, or on the thickest group. | The gold spiral opens upside down high above, and the bodies rise and circle under it. Then a gold disc fills on the floor and they all crash down on it in dust, with a shake. |

Fusion forms: Beating Heart ([Bloodgrip](#bloodgrip-blood--force)), Bent Space ([Terminal Velocity](#terminal-velocity-force--void)), Furnace Heart ([Kinetic Inferno](#kinetic-inferno-fire--force)), Thresher ([Sword Dominion](#sword-dominion-blade--force)).

### Force skills

You fire these by hand. A class brings them.

| Skill | From | What it does | How it looks |
|---|---|---|---|
| **Kinetic Slam** | Kineticist | Leap and dive. The landing launches enemies and breaks walls. A longer fall makes a wider blast. | You leap high, stop and drop like a stone. The landing sends out two gold rings, a dome of bent air, a flash and dust, with a hard shake and a tiny freeze. Bodies fly up and outward and cracked walls break. No crater stays. |
| **Upheaval** | Telekinetic | Lifts every light enemy where you look, up to 30. A second later they fly where you look then. | A wide gold ring and a dome of bent air open where you look. Up to thirty bodies and loose wall chunks rise overhead and hang there for a second. Then they all sail off along a gold streak and land together in a gold ring and dust. |
| **Kinetic Leap** (movement) | Both | Launches you up and forward. The take-off knocks nearby enemies away. | A gold ring, a bubble of bent air and dust burst where you stood. A broad gold streak follows you up as you shoot forward through the air, and nearby bodies are knocked away. |

**What the classes add later**

| Class | Tier | Upgrade | What it does | How it looks |
|---|---|---|---|---|
| Kineticist | Epic | **Third Step** | The third bounce makes your class skill ready. | Each bounce off a fallen enemy bursts in a gold ring under you, larger each time. The third adds one wide ring at chest height. Nothing else shows that the skill is ready. |
| Kineticist | Legendary | **Aftermath** | Everything Kinetic Slam throws is dragged back into the crater a second later and crushed together. | A second after the slam, gold lines snap from the scattered bodies to the crater. They fly back into one tight heap, which bursts in two gold rings and a heavy shake. |
| Kineticist | Mythic | **Unstoppable Force** | After three seconds at full run the crowd cannot block you. Light enemies in the way are thrown aside. | A wide gold burst marks the moment. Then a man-high shell of bent air with a bright gold rim runs just ahead of you, and bodies are knocked off to both sides. |
| Telekinetic | Epic | **Fourth Hand** | Third Hand also plucks a charging armored enemy off its feet and holds it for two seconds, once every ten seconds. | A gold line grabs an armored enemy as it closes in, with a small ring under it. It hangs well above the crowd, slowly turning, for two seconds, then drops flat. |
| Telekinetic | Legendary | **Torn Floor** | Upheaval tears loose the slab of floor under its targets. The slab lands with them and crushes a 6 m circle. | A jagged round slab of floor as wide as a small room lifts out and leaves a black hole. It flies with the bodies and slams down in gold rings with a heavy shake. |
| Telekinetic | Mythic | **Which Way Is Down** | Every 30 seconds the room tips toward where you look. For two seconds every light enemy within 20 m falls that way until it meets a wall. | Three gold arrowheads float ahead of you for a second. Then the camera shakes, and every light enemy lifts off and falls sideways until it hits a wall. The room itself does not tilt. |

**Ideas for a better look**

- Meteor: let the landing leave a cracked crater with a wide gold ring and flying stone chips, so the bigger hit can be seen.
- Return Fire: let the stone burst into splinters and a real arrow fly back and stick in the archer.
- Singularity: turn the core black and let dust and small stones stream into it, so it stands apart from the plain well.

## Necromancy

*You never fight alone. What falls gets up again, and it gets up for you.*

**Colour:** violet.

**State: None on enemies.** Its mechanic is the army and the graves. A summon that falls leaves a grave, and the next one climbs out of it. Kills give the Souls that raise the dead.

**How the state looks:** The school puts no colour or mark on its victims. An enemy caught by a summon stops, turns to face it and thrashes its limbs until it slips free.

**How we make the look**

- Every summon is the same jointed mannequin as the enemies in other colours. Warriors are pale bone with dark gaps painted between the ribs, archers dark violet, assassins black smoke, and the giant old bone with a violet fire in its chest.
- Violet is the light of the dead. It sits in the eyes, in the graves, along the edge of a body that climbs, and in the ring that runs over the floor at every big impact.
- The floor is alive. Bone spears, clods of earth and groping skeleton hands shoot up out of it, stand for a moment and sink back. They are small solid models that cast shadows.
- Nobody simply appears. A body claws its way up hand over hand. When it falls it breaks into a skull, ribs and long bones that bounce, lie for a few seconds and sink. Those who fight only for a while are darker, with a bright violet edge.
- Graves stay on the floor: a dug hole that looks deep from every side, violet mist at the bottom, heaped earth, a leaning stone with a glowing cross, a skull and loose bones.

**Moves at a glance**

| Common | Uncommon | Rare (pick one) | Epic | Legendary | Mythic |
|---|---|---|---|---|---|
| [Raise Dead](#raise-dead) | Grave Wards | Legion / Death Guard | Shield Wall | They Rise Again | Grave Commander |
| [Shadow Archer](#shadow-archer) | Through and Through | Volley / Blast Arrows | Rear Guard | Black Rain | None |
| [Shadow Assassin](#shadow-assassin) | Cut Short | Crossed Knives / Silent Blade | Pointing Finger | Thousand Shadows | None |
| [Bone Colossus](#bone-colossus) | Iron Fist | Twin Colossi / Titan | Grave Eater | Falling Tower | None |
| [Grave Eruption](#grave-eruption) | Restless Ground | Mass Grave / Falling Bones | Grave Road | The Crypt Opens | The Great Grave |

### Raise Dead

**What it does:** Raises one skeleton warrior. It strikes what comes near you and holds one enemy. When it falls it leaves a grave, and is raised again for 3 Souls. Kills give Souls.

**How it looks:** Skeleton hands and clods of earth break the floor, and a pale skeleton with violet eyes claws its way out. It walks up and chops down with its bare arm. When it falls it scatters into bones and leaves a grave with a glowing stone.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Grave Wards** | Warriors carry wards and hold two enemies each. | A shield of violet light, broad on top and pointed below, hangs in front of each warrior. It flares when the warrior is struck. |
| Rare | **Legion** | 2 more warriors, then 30% more warriors on top of the total. | No new look. There are more of the same skeletons, and they stand in a wider ring around you. |
| Rare | **Death Guard** | Warriors have 70% more health, hit 30% harder and never leave your side. | The warriors look the same. They stay close around you and no longer run after enemies further off. |
| Epic | **Shield Wall** | When the crowd closes in from one side, the warriors form a line there. The line turns as you run. | The warriors run to the side the crowd comes from and stand in a line there, its ends bent back toward you. The line swings round as you move. Nothing is drawn besides the bodies. |
| Legendary | **They Rise Again** | Every 20 seconds, every summon with an open grave climbs out at once, for free. | Graves flash violet all over the floor, and a body claws out of each at the same moment. A roar sounds and the camera shakes a little. |
| Mythic | **Grave Commander** | One warrior becomes a giant. Every 15 seconds it leads the others in a wedge straight through the thickest group and back, cutting all in the way. | In a ring of gold light one warrior grows into a giant of dark iron with gold eyes and a gold fire in its chest. It leads the rest in a running wedge, all arms chopping and earth flying. |

Fusion forms: Blood Thralls ([Bloodbound](#bloodbound-blood--necromancy)), Ember Guard ([Infernal Legion](#infernal-legion-fire--necromancy)).

### Shadow Archer

**What it does:** Raises one skeleton archer that stays close to you and shoots up to 13 m. Raised again for 4 Souls.

**How it looks:** A slim figure in dark violet with bright eyes climbs from the floor and stays near you. It has no bow. It holds both arms out, and a thin arrow of violet light with a dark tail flies flat and fast to its target.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Through and Through** | An arrow that kills flies on into the enemy behind. | The same arrow turns in the air where its victim dies and flies on into the next enemy behind. |
| Rare | **Volley** | Archers shoot 50% faster. | No effect of its own. The archers raise their arms more often and more arrows are in the air. |
| Rare | **Blast Arrows** | Arrows burst twice as wide and hit 20% harder. | Each arrow ends in a small, faint violet ring on the floor. The arrow itself looks the same. |
| Epic | **Rear Guard** | Archers shoot first at whatever is closing on your back. | No effect of its own. The archers turn round and shoot past you at enemies behind your back. |
| Legendary | **Black Rain** | Every fifth shot, all archers fire into the air together. Two seconds later a band of shadow arrows falls across the thickest group. | All archers shoot straight up together. After a pause a band of violet arrows falls from the sky, running from one end to the other. They stick in the floor for a moment among faint violet rings. |

Fusion forms: Arrows from Below ([Rift Legion](#rift-legion-necromancy--void)), Pyre Archers ([Infernal Legion](#infernal-legion-fire--necromancy)).

### Shadow Assassin

**What it does:** An assassin hides in your shadow. Every 4 seconds it stabs the toughest enemy within 14 m in the back and returns. Raised again for 6 Souls.

**How it looks:** A figure of black smoke with bright violet eyes stands up behind the target and kicks up a little earth. Two crossed streaks of violet light flash through the victim, and a kill cuts the body apart. The figure sinks into the floor.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Cut Short** | The stab interrupts: a heavy enemy staggers and loses its attack. Bosses do not. | No mark of its own. The heavy enemy goes down for a moment and waits before it attacks again. |
| Rare | **Crossed Knives** | A second assassin. Both strike the same target from opposite sides. | Two smoke figures stand up on opposite sides, and two violet crosses flash through the same target at once. |
| Rare | **Silent Blade** | It hits twice as hard. When it kills, it strikes again at once, up to three times. | After a kill the figure is gone at once and stands behind the next victim in the same moment, with a new violet cross each time. |
| Epic | **Pointing Finger** | A shadow stays on the target for four seconds. Every archer shoots at it, and the Colossus walks toward it. | A glowing violet dagger hangs point down over the target, bobbing and turning. A black pool of shadow with a crawling violet rim lies under its feet and follows it. |
| Legendary | **Thousand Shadows** | Every fifth strike, ten shadows split off and stab ten other enemies at the same moment. | A wide violet ring runs over the floor, and faint copies of the assassin strike ten enemies at once with a violet cross through each. They shrink away within half a second. |

Fusion forms: Blade in the Back ([Deathblade](#deathblade-blade--necromancy)), Stolen Shadow ([Death Dominion](#death-dominion-necromancy--soul)), Sworn Knife ([Deathwatch](#deathwatch-necromancy--aegis)), Thunder Knife ([Storm Legion](#storm-legion-necromancy--lightning)).

### Bone Colossus

**What it does:** Raises one giant that slams the ground, throws enemies back and holds up to six. Raised again for 20 Souls.

**How it looks:** A giant of old bone, twice as tall as a man, claws out of the floor among grasping hands, a violet fire in its chest. It raises both arms and slams them down. Short spears and earth burst up, a violet ring runs out and the camera shakes.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Iron Fist** | It can also hold one heavy enemy at a time. | No effect of its own. One heavy enemy now stops and thrashes against the giant like the smaller ones do. |
| Rare | **Twin Colossi** | A second Colossus. Each has 20% less health. | A second giant of the same look walks ahead of you with the first. |
| Rare | **Titan** | The Colossus has twice the health, hits 50% harder and its slam is 30% wider. | The giant itself is no bigger. Only the violet ring and the circle of spears around its slam grow wider. |
| Epic | **Grave Eater** | Below half health it pulls open graves into its body. Each one heals it and makes its next slam wider, up to four graves. | Bones burst out of an open grave and fly in an arc to the giant. The grave flashes violet and closes, and the next slam throws up a wider ring of spears. |
| Legendary | **Falling Tower** | When it dies it topples toward the thickest group and crushes a strip 10 m long. Four passing dead climb out of the wreck. | The dying giant falls forward like a tree with its arms thrown out. Bones, earth and violet light burst up along the strip, the camera shakes, and dark skeletons climb out. |

Fusion forms: Buried Fist ([Rift Legion](#rift-legion-necromancy--void)), Flesh Colossus ([Bloodbound](#bloodbound-blood--necromancy)), Glacier Colossus ([Frozen Legion](#frozen-legion-frost--necromancy)), Living Mast ([Storm Legion](#storm-legion-necromancy--lightning)), Siege Giant ([Grave Tide](#grave-tide-force--necromancy)), Sparring Giant ([Hollow Fist](#hollow-fist-necromancy--ki)).

### Grave Eruption

**What it does:** Every 6 seconds bones burst up under the thickest group and throw light enemies into the air. The spot becomes a grave.

**How it looks:** The earth trembles and spits clods for a moment. Then bone spears shoot up in a circle, the tallest in the middle, with loose bones, earth and a violet ring of light. Light enemies fly up, the spears sink back and an open grave stays.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Restless Ground** | Open graves within 15 m of you erupt with it, up to six, at half the size. | Open graves near you tremble and burst in quick order after the first one, each with a smaller circle of spears. |
| Rare | **Mass Grave** | Three passing dead climb out and fight for eight seconds. | Three dark skeletons with glowing violet edges claw out of the floor around the spears. They crumble into bones when their time is up. |
| Rare | **Falling Bones** | What flew up comes down a second later, over twice the area. | Large bones and skulls rain from high above onto a wider circle a second later. Earth jumps and a fainter violet ring marks where they land. |
| Epic | **Grave Road** | The floor splits from grave to grave, up to six. Whoever stands on the crack is hit. | A jagged crack with violet light inside races over the floor from grave to grave. Short spears pop up left and right along it, then it fades. |
| Legendary | **The Crypt Opens** | Every fifth eruption a crypt gate rises. For six seconds the passing dead pour out and run straight through the crowd, twelve in all. | A stone gate with skulls above its door rises from the floor and shakes the camera. The doorway is black with violet mist. Dark skeletons run out one after another, then the gate sinks back. |
| Mythic | **The Great Grave** | After the crypt closes, the floor sinks 6 m wide under the thickest group and swallows normal enemies. | A round, ragged pit opens with violet mist deep inside and skeleton hands around its rim. Normal enemies sink out of sight and heavy ones stand in it to the waist. The camera shakes hard, then the pit shuts. |

Fusion forms: Open Mouths ([Death Dominion](#death-dominion-necromancy--soul)).

### Necromancy skills

You fire these by hand. A class brings them.

| Skill | From | What it does | How it looks |
|---|---|---|---|
| **Exhume** | Gravekeeper | Every open grave within 20 m bursts, throws light enemies up and gives out one of the dead for ten seconds. If fewer than three are open, new ones open in front of you. | One grave after another bursts, the nearest first. Bone spears, earth and violet rings shoot up, light enemies fly, and a dark skeleton with a violet edge claws out of each hole. A roar sounds and the camera shakes. |
| **Command** | Necromancer | Orders the whole army to charge where you look. Summons deal double damage for 4 seconds. | A wide violet ring flashes where you look, skeleton hands reach up out of the floor there and earth flies. A roar sounds, the camera shakes and the whole army runs to the spot. Nothing on the summons shows that they strike harder. |
| **Grave Step** (movement) | Both | Sink into the floor and climb out 8 m ahead. Nothing can hurt you on the way. Summons close by come with you, and a grave stays where you sank. | You drop into the floor in a blink among skeleton hands, flying earth and a violet ring. Heaving earth runs ahead, and you spring up with the same burst. Summons near you sink and climb out around you, and a grave stays behind. |

**What the classes add later**

| Class | Tier | Upgrade | What it does | How it looks |
|---|---|---|---|---|
| Gravekeeper | Epic | **Iron Grip** | The hands also hold heavy enemies, for half as long. An enemy that dies in their grip gives a Soul. | The same small skeleton hands that hold normal enemies now reach up around a heavy one. Nothing at the grave shows the Soul it gives. |
| Gravekeeper | Legendary | **One Body** | If Exhume opens six graves or more, the dead climb out as one Bone Colossus that lasts ten seconds. | Every grave bursts, but only one body climbs out: a dark Bone Colossus with a violet edge, at the nearest grave. Nothing shows the other dead joining it. |
| Gravekeeper | Mythic | **The Endless Graveyard** | Graves never close until used, and 24 can be open. Grave Step can come up at any grave you look at. | The violet graves stay open, up to two dozen of them. With Grave Step you spring up at the grave you look at, though nothing marks it beforehand. |
| Necromancer | Epic | **No Rest** | A summon that falls while Encircle holds gets up again at once, for free. Once each. | The fallen summon bursts into a few bones, skeleton hands reach up on the spot, and it claws its way out again. |
| Necromancer | Legendary | **From Below** | Command no longer makes the army run. It sinks into the floor and bursts out at the chosen point. | The army drops into the floor among flying earth. A moment later all of it claws out at the chosen spot between skeleton hands, and light enemies above it are thrown up. |
| Necromancer | Mythic | **Arise** | The strongest heavy enemy, elite or adventurer you have killed on this floor stands up and serves until it falls. | The dead enemy climbs out as a black figure with a violet outline, as big as it was in life. A wide violet ring, a circle of skeleton hands, a roar and a shake mark the moment. |

**Ideas for a better look**

- Give the warriors of Raise Dead a chipped sword and those of Shadow Archer a bow, because both now strike and shoot with empty hands.
- When a warrior or the Colossus with Iron Fist holds an enemy, bend its arm around that enemy so that the grip can be seen.
- In One Body, let the bones of every opened grave fly to the first one and stack up into the Colossus before it rises.

## Lightning

*The living storm. The crowd is the wire, and you are the fastest thing in it.*

**Colour:** yellow.

**State: Shocked.** The next hit on it sends an arc to the nearest enemy within 4 m, which becomes Shocked in turn. The first one goes numb for a moment, so you can run through it.

**How the state looks:** Thin yellow currents flicker over a Shocked body. When it is discharged an arc leaps from chest to chest, and the body goes numb: cold blue currents all over it, slumped forward and jerking.

**How we make the look**

- Every bolt is a flat strip of light that always turns to the camera. It is bent into a jagged line with side branches, jumps to a new shape many times a second and is gone in a blink.
- Live lightning is warm gold with a white heart. Cold blue means numb or a dying charge. In the Fusions it takes on ice blue, violet, blood red or sea green.
- A strike from the sky always has the same parts: the bolt, a gold ring that runs over the floor, a spray of thin sparks, a short light and a black star-shaped scorch that fades after a few seconds.
- The screen never strobes. Only two or three flashes of light a second are allowed, and strikes that come faster are drawn thin and dim.
- Bodies show the current. They jerk with flying limbs, and those killed by lightning turn black, smoke for a while and twitch on the floor.

**Moves at a glance**

| Common | Uncommon | Rare (pick one) | Epic | Legendary | Mythic |
|---|---|---|---|---|---|
| [Lightning Bolt](#lightning-bolt) | Live Floor | Forked / Thunderclap | Strikes Twice | Walking Bolt | None |
| [Chain Lightning](#chain-lightning) | Least Resistance | Overload / Twin Chain | Full Circuit | Living Current | The Grid |
| [Electric Field](#electric-field) | Contact | Faraday Cage / Live Wire | Slipstream | Trip Switch | None |
| [Thunderstorm](#thunderstorm) | Rod | Tempest / Eye of the Storm | Downpour | Hammer of the Sky | None |
| [Ball Lightning](#ball-lightning) | Rebound | Scatter / Great Ball | Caught in Orbit | Keep It Alive | Storm Heart |

### Lightning Bolt

**What it does:** A bolt from the sky strikes the nearest enemy and leaves it Shocked.

**How it looks:** A jagged gold bolt with a white heart and side branches drops out of the sky. A gold ring runs out from its foot, sparks spray and a short light goes over the floor. A black, star-shaped scorch stays for a few seconds, its cracks glowing at first.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Live Floor** | The floor stays live for a second where a bolt lands. Whoever steps on it is Shocked. | Jagged yellow currents crawl over a round patch of floor where the bolt landed, inside a thin glowing rim, and fade after a second. |
| Rare | **Forked** | Twice as many strikes. Each deals 35% less. | Two separate bolts fall at the same moment on different enemies. A single bolt does not split in two. |
| Rare | **Thunderclap** | Strikes are more than twice as wide and hit 30% harder. They come 20% slower. | The ring, the scorch and the light are more than twice as wide. The bolt itself is no thicker, and the camera does not shake. |
| Epic | **Strikes Twice** | Each bolt leaves a glowing mark. A second later another bolt hits the same spot. | A notched gold ring glows on the floor and a second ring closes in on its middle. When it has closed, another bolt lands there. |
| Legendary | **Walking Bolt** | Every fifth bolt stays lit and walks through the crowd for three seconds. One at a time. | One bolt stays lit from sky to floor and writhes, gliding from enemy to enemy, throwing sparks and leaving a line of scorch marks. |

Fusion forms: Frozen Bolt ([Absolute Storm](#absolute-storm-frost--lightning)), Swordfall ([Storm Edge](#storm-edge-blade--lightning)).

### Chain Lightning

**What it does:** Strikes the nearest enemy, then jumps to three more. Each jump is a little weaker.

**How it looks:** A forked gold bolt leaps from your chest to the nearest enemy and on from body to body, so fast that the whole line seems to appear at once. Sparks fly at each body, each bolt is a little thinner, and all of it is gone in a blink.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Least Resistance** | The chain looks for Shocked enemies first. A jump to one does not count, up to twice the normal jumps. | No effect of its own. The line bends toward enemies that already flicker yellow and runs on longer. |
| Rare | **Overload** | The chain grows 12% stronger with each jump, up to three times the first strike. | Each bolt is a little thicker than the one before it. Only on a long chain are the last ones clearly wider than the first. |
| Rare | **Twin Chain** | A second chain starts from another enemy. Both deal 20% less. | Two lines of lightning leave your chest at the same moment and run through different parts of the crowd. |
| Epic | **Full Circuit** | When the chain runs out it leaps back to you, then out at enemies on your other side. Once a cast. | A thick bolt leaps back into your chest with sparks and a flash, and a new line runs out on the other side. |
| Legendary | **Living Current** | The chain does not run out while a fresh enemy is in reach, up to 40 jumps. Each jump rank adds two. | The same bolts race on through the whole crowd. The first ones have faded before the last ones land. |
| Mythic | **The Grid** | Every enemy the chain passes stays joined to the last by a thread. When it ends, the whole line is struck from the sky at once. | A thin gold thread stays between all it struck. Then bolts fall along the whole line at once, with a deep blast and a shake. |

Fusion forms: Hot Wire ([Plasma](#plasma-fire--lightning)), Line of the Departed ([Spirit Storm](#spirit-storm-lightning--soul)), Red Conductor ([Live Blood](#live-blood-blood--lightning)).

### Electric Field

**What it does:** A field around you. Arcs strike three enemies inside it again and again, first those in your way.

**How it looks:** A faint gold circle lies on the floor around you, with a jagged, trembling edge and thin currents that crawl inside it. Thin bolts jump from your chest to a few enemies in it again and again, with a spray of sparks at each.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Contact** | An enemy that touches you is Shocked at once. | Sparks spray from the body that touches you, and yellow currents start to crawl over it. |
| Rare | **Faraday Cage** | Strikes twice as many enemies. Each strike deals 30% less. | No cage is drawn. Twice as many thin bolts leave your chest at once, and the circle on the floor looks the same. |
| Rare | **Live Wire** | Strikes hit 50% harder and arc twice as hard. The field is 15% smaller. | No effect of its own. The circle is a little smaller, and the bolts look the same as before. |
| Epic | **Slipstream** | While you run, the field stretches into a long wedge ahead of you. | As you run the circle shrinks around your feet and stretches into a long glowing wedge ahead of you. When you stop it flows back. |
| Legendary | **Trip Switch** | When enemies close in on every side, every Shocked enemy in the field goes off at once and the ring goes numb. Once every 8 seconds. | A gold ring runs outward with a flash, a blast and a shake. Arcs leap everywhere, and the enemies around you turn blue and slump. |

Fusion forms: Second Pulse ([Countercurrent](#countercurrent-lightning--aegis)).

### Thunderstorm

**What it does:** Calls a storm over the thickest group of enemies. It strikes again and again, every third time the biggest.

**How it looks:** A dark, flat thundercloud opens high over the crowd and turns slowly, with a dull yellow glow inside and a black shadow on the floor. Gold bolts drop beneath it one after another, each with a ring, sparks and a scorch. Then the cloud thins out.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Rod** | A strike on a heavy enemy or a boss runs on to three enemies at its feet. | From the big enemy that was struck, short bolts run out low over the floor to those at its feet. |
| Rare | **Tempest** | The storm strikes twice as often. Each strike deals 30% less. | The bolts fall twice as often, so more of them are drawn thin and dim. The cloud looks the same. |
| Rare | **Eye of the Storm** | The storm stays over you and moves with you. It is 20% smaller. | The cloud, a little smaller, hangs over your head and goes where you go, and its shadow lies around your feet. |
| Epic | **Downpour** | It rains beneath the storm. Shock arcs jump twice as far from wet enemies. They stay wet for four seconds. | Thin grey streaks of rain pour down under the whole cloud. Wet enemies look no different. |
| Legendary | **Hammer of the Sky** | The cloud darkens for its last second. Then one huge bolt strikes the biggest enemy beneath it and breaks weak walls. | The cloud turns black. Then a huge double bolt lands in a wide gold ring and dust, with a deep blast and a hard shake. |

Fusion forms: Call and Answer ([Galvanic Fist](#galvanic-fist-lightning--ki)), Storm Below ([Dimensional Storm](#dimensional-storm-lightning--void)), Waking Storm ([Storm Legion](#storm-legion-necromancy--lightning)).

### Ball Lightning

**What it does:** Hangs a ball of lightning ahead of you that strikes what comes near. Run into it to send it flying.

**How it looks:** A clear ball of yellow light with crackling veins and a touch of blue hangs at chest height and lights the floor. Thin bolts snap from it to nearby enemies. Run into it and it shoots off in a ring of sparks, slows down and ends in a gold ring.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Rebound** | Each bounce off a wall makes the ball faster and stronger, up to five times. | The ball leaves each wall visibly faster. It gets no brighter or bigger, and the ring and sparks at the wall stay the same. |
| Rare | **Scatter** | Hitting the ball breaks it into three small ones that fly apart. | The ball bursts in a gold ring and three balls of about half its size fly out in a fan, each with small bolts. |
| Rare | **Great Ball** | A big, slow ball that hits 60% harder and lasts twice as long. | The ball is nearly as wide as a man is tall. Its light reaches further over the floor, and it flies off more slowly. |
| Epic | **Caught in Orbit** | A flying ball that meets a heavy enemy or a boss circles it and strikes until you knock it loose. | The ball swings around the big enemy in a tight, fast circle at chest height, and thin bolts keep snapping into the body. |
| Legendary | **Keep It Alive** | Each time you hit the ball its time starts anew and it grows, up to three sizes. | With each hit the ball swells by a third and shines at full strength again, in place of slowly growing dim. |
| Mythic | **Storm Heart** | Hit a full-sized ball once more and it shoots up and becomes a thunderhead. For five seconds it strikes every Shocked enemy in the chamber, once a second. | The ball shoots straight up in a flash and becomes a huge dark cloud. Once a second a volley of bolts drops from it. |

Fusion forms: Ghost Ball ([Spirit Storm](#spirit-storm-lightning--soul)), Pinball ([Absolute Storm](#absolute-storm-frost--lightning)), Rally ([Countercurrent](#countercurrent-lightning--aegis)), Rising Ball ([Skyhold](#skyhold-force--lightning)), Speed Bag ([Galvanic Fist](#galvanic-fist-lightning--ki)).

### Lightning skills

You fire these by hand. A class brings them.

| Skill | From | What it does | How it looks |
|---|---|---|---|
| **Thunder Spear** | Stormcaller | Throws a spear of lightning the way you face. It goes through every enemy in a long line and leaves them Shocked. | A white and gold spear of light, longer than a man, crosses the room in a blink with a thick forked bolt behind it. Sparks fly at each body. The game halts for an instant, the camera shakes, and a thin line of light hangs along its way. |
| **Ride the Lightning** | Stormrunner | Leap from body to body through up to eight enemies ahead, Shocked ones first. Each is struck and discharged. Nothing can hurt you on the way. | You vanish in a ring of sparks. Thick gold bolts leap from body to body where you go, many a second, with a small ring and sparks at each. You step out behind the last one in a wider ring, with a flash and a shake. |
| **Lightning Step** (movement) | Both | Become a bolt and stand 9 m further on. You shock the enemies you pass and discharge the Shocked. Thunder strikes where you left. | You vanish in a ring of sparks and a thick forked bolt runs to the place where you stand again, in a second ring. Enemies on the way throw sparks. A gold ring closes on the spot you left, and a bolt from the sky lands there. |

**What the classes add later**

| Class | Tier | Upgrade | What it does | How it looks |
|---|---|---|---|---|
| Stormcaller | Epic | **Three Rods** | Up to three spears stand at once. Each strike goes to the next one in turn. | Up to three spears of light stand slanted in enemies or in the floor, and small currents crackle from each to the ground around it. |
| Stormcaller | Legendary | **Forked Spear** | Thunder Spear forks at each enemy it goes through and throws a smaller spear to each side, up to twelve. | At each body the spear passes, two spears of half its size shoot off to the left and right with thin bolts behind them. |
| Stormcaller | Mythic | **No Distance** | Your shock arcs reach any enemy you can see. | No effect of its own. The arcs are the same thin yellow bolts, but they now run across the whole screen. |
| Stormrunner | Epic | **Ahead of the Thunder** | An enemy numbed that way is also struck, and its arc jumps to the next one in your path. | A cold blue bolt snaps from you to the enemy ahead, sparks fly, and a yellow arc jumps on to the next one. |
| Stormrunner | Legendary | **The Lit Path** | The way of Ride the Lightning stays lit. A second later thunder strikes along all of it, in order. | A bright jagged line stays low over the floor along your way, with a gold ring at each stop. Then bolts fall along it. |
| Stormrunner | Mythic | **Become the Storm** | After two seconds of running without a stop you pass through normal enemies unharmed and strike each one. Stopping or being hit ends it. | A gold ring and a flash mark the change. Then cold blue currents crawl all over you, and blue bolts lick at the floor behind. |

**Ideas for a better look**

- Let the ball of Rebound turn whiter and drag a longer tail of currents after each wall, so that you see how strong it has become.
- Give Thunderclap a bolt twice as thick, a rolling ring of dust and a small camera shake.
- While The Absolute Storm lasts, let snow and small ice-blue bolts turn around you, so that its eight seconds can be seen.

## Void

*Distance means nothing to you. The enemy is wherever you put them.*

**Colour:** purple.

**State: Corrupted.** Takes more damage from every hit, from any school.

**How the state looks:** A Corrupted enemy turns violet from head to foot, as if dyed. Its strength does not show, and bosses do not change colour at all.

**How we make the look**

- The colours are a black that swallows light and a violet rim with a pale pink core.
- Portals, rifts and seams are flat sheets with a moving pattern: a dark middle, arms that turn slowly inward and a thin bright edge. They open and shut from the sides like an eye.
- Orbs, moons and stars are all one black ball with a violet rim that melts into the air. It shrinks when it gets between the camera and you.
- Whoever is moved leaves a thin upright slit of violet light where they vanish and another where they appear. Folded floor makes enemies slide there in a blink.
- A streaked ring runs inward for a crush and outward for a push, often with a short violet light. Nothing stays on the floor except the blood of the dead.

**Moves at a glance**

| Common | Uncommon | Rare (pick one) | Epic | Legendary | Mythic |
|---|---|---|---|---|---|
| [Void Orb](#void-orb) | Last Jump | Event Horizon / Unstable | Black Seam | Black Moon | Eclipse |
| [Null Field](#null-field) | Erasure | Repulsor / Decay | Skipped Ground | Inversion | None |
| [Rift Portal](#rift-portal) | Long Drop | Gunport / Pitfall | The Door Shuts | Crossroads | Worldgate |
| [Rift Prison](#rift-prison) | Under the Giant | Maw / Wide Rift | No Empty Cells | Sealed Cell | None |
| [Spatial Collapse](#spatial-collapse) | Held Fast | Twin Collapse / Aftermath | Pressed Into It | Folded Room | None |

### Void Orb

**What it does:** Sends a slow orb through the thickest group. It drags enemies along, Corrupts them and implodes at the end.

**How it looks:** A black ball with a violet rim, about a metre wide, drifts at chest height over a dark whirl on the floor. Enemies are dragged along. At the end it is gone, and a violet ring runs inward with a flash and a blast.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Last Jump** | At the end of its path the orb blinks into the thickest group within 6 m and implodes there. | The orb vanishes in a slit of violet light, appears in the thickest group in another, hangs there for a blink and implodes. |
| Rare | **Event Horizon** | The orb is half again as large and drags enemies twice as hard. | The ball and the whirl beneath it are half again as large, and enemies are dragged after it much faster. |
| Rare | **Unstable** | The implosion deals more than twice the damage. The orb's touch deals 30% less. | No effect of its own. The orb looks the same, and its implosion shows the same ring and flash. |
| Epic | **Black Seam** | The orb leaves a black seam. After a second it closes like a zip and folds the enemies on both sides into one line. | A black cut with wavy violet lips lies in the floor along the orb's whole path. It closes from one end to the other, and the crowd slides onto the line. A thread of light fades last. |
| Legendary | **Black Moon** | A second orb circles wide around you and swallows normal enemies. When it holds 20, it flies at the toughest enemy and implodes with all of them inside. | A black ball with a violet rim circles you, now near, now far, and grows with each enemy it takes. Full, it flies off, spills a heap of bodies and crushes them under an inward ring. |
| Mythic | **Eclipse** | Two moons circle on opposite sides. When both are full they meet above the thickest group, and for three seconds everything normal within 12 m is folded into the dark between them. Once every 30 s. | Both moons meet above the crowd and swell into one black ball twice a man's height across. A huge whirl turns on the floor. Bodies slide in, vanish, and spill out crushed with a strong shake. |

Fusion forms: Loose Tooth ([Devouring Abyss](#devouring-abyss-void--soul)), Vein Runner ([Open Vein](#open-vein-blood--void)).

### Null Field

**What it does:** A field around you. Each pulse hurts, Corrupts and shoves back every enemy inside it.

**How it looks:** A faint violet disc with slowly turning arms lies on the floor around you and moves with you. With each pulse a streaked violet ring runs out from your feet, and everyone in it slides back and turns violet.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Erasure** | Each pulse erases an arrow or small shot that enters the field. | The arrow's streak ends at the edge of the disc, and a thin slit of violet light flashes there. |
| Rare | **Repulsor** | Pushes twice as hard, and the field is 25% larger. | The disc and its ring are wider, and enemies slide back much further. There is no effect of its own. |
| Rare | **Decay** | Deals more than twice the damage. It pushes half as hard. | No effect of its own. The disc and ring look the same, and enemies slide back only half as far. |
| Epic | **Skipped Ground** | The push becomes a skip. Normal enemies vanish and stand 5 m further back, behind the ones who followed them. With Decay they skip half as far. | Enemies no longer slide. Each vanishes in a slit of violet light and stands behind the others in a second slit. |
| Legendary | **Inversion** | Every fifth pulse turns inside out. Normal enemies within twice the field's size are folded onto its edge, in a tight ring around you. | On the fifth pulse a wide violet ring runs inward with a flash of light and a deep sound. The crowd slides in a blink into a tight circle around you. |

Fusion forms: Far Breath ([Devouring Abyss](#devouring-abyss-void--soul)), Nobody Behind ([Vanishing Blow](#vanishing-blow-void--ki)), Swing at Nothing ([Misdirection](#misdirection-void--aegis)).

### Rift Portal

**What it does:** Opens a door before you and another in a far crowd. Your shots go through it, and enemies that run into it are sent away, Corrupted.

**How it looks:** Two upright ovals, a little taller than a man, open from a slit like an eye. The near one has a bright ragged violet rim and a dark you can see through. The far one is dimmer and darker. Bodies and shots flash in a slit of light as they pass.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Long Drop** | The far mouth opens 3 m up in the air. Enemies fall out of it and hurt what they land on. | The far mouth lies flat in the air, higher than a man. Enemies drop out of it one after another onto the crowd. |
| Rare | **Gunport** | A shot that goes through comes out as two, each at 60% strength. | One shot goes in, and two leave the far mouth side by side in a narrow fan. There is no other effect. |
| Rare | **Pitfall** | The near mouth lies flat on the floor, is twice as wide and swallows twice as many enemies. | The near mouth lies on the floor as a wide dark pool with a violet rim. Enemies who step on it blink out in a slit of light. Nobody is seen falling. |
| Epic | **The Door Shuts** | When the portal closes, both mouths snap shut like a blade. Normal enemies in one are cut in half. Tough ones take a heavy cut. | Both mouths snap shut with the sound of a blade, and a violet ring runs inward at each. Enemies in them fall in two halves at the waist, with blood. |
| Legendary | **Crossroads** | Two portals open at once, on two sides of you. They lead to the same crowd from two sides. | Four mouths stand open: one on either side of you, and two that face each other across the far crowd. |
| Mythic | **Worldgate** | Every 40 s a gate 8 m wide opens before you for six seconds. Every attack passes through it, and up to 60 enemies run in and fall out of the ceiling over the furthest crowd. | A very wide, almost clear violet gate opens before you with a deep sound and a camera shake. Another as wide hangs flat above the far crowd, and bodies rain out of it. |

Fusion forms: Cannon Mouth ([Terminal Velocity](#terminal-velocity-force--void)), Cold Door ([Frozen Dimension](#frozen-dimension-frost--void)), Return Fare ([Rift Legion](#rift-legion-necromancy--void)), Shield Door ([Misdirection](#misdirection-void--aegis)), Storm Door ([Dimensional Storm](#dimensional-storm-lightning--void)).

### Rift Prison

**What it does:** Opens a rift under the thickest group. Enemies inside are held there, hurt and Corrupted.

**How it looks:** A round dark hole opens in the floor like an eye, with violet arms that turn inward and a thin bright rim. Prisoners are dragged toward its middle and flinch twice a second. It shuts the way it opened.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Under the Giant** | It opens under the toughest enemy nearby. Heavy enemies and bosses are not held, but inside it their Corruption is twice as strong. | The same rift opens under the big one. Nothing shows that its Corruption is doubled. |
| Rare | **Maw** | The rift snaps shut and hurts everything still inside. | The hole snaps shut with a blast and a camera shake. A violet ring runs inward and a violet light flashes. |
| Rare | **Wide Rift** | The rift is half again as large and holds 30% harder. | The hole is half again as wide, and its prisoners are dragged inward faster. There is no effect of its own. |
| Epic | **No Empty Cells** | When a prisoner dies, the nearest normal enemy within 12 m takes its place. Up to 10 for each rift. | An enemy outside vanishes in a slit of violet light. A second slit opens where the dead one stood, and he stands there, already violet. |
| Legendary | **Sealed Cell** | No attack made inside the rift can leave it, and nobody walks out. It holds a boss for two seconds, once every 12 s. | A low fence of thin violet light bars stands around the edge, at about chest height. A second bright line runs around the floor. Arrows shot inside end at the fence. |

Fusion forms: Furnace Cell ([Riftfire](#riftfire-fire--void)), Red Cell ([Open Vein](#open-vein-blood--void)).

### Spatial Collapse

**What it does:** Folds the floor under the thickest group. Enemies end up on one point and are crushed.

**How it looks:** A dark violet whirl appears under the group and shrinks to a third in a blink. The crowd slides with it into one tight pile. Then a violet ring runs inward with a flash and a blast, and the pile is crushed.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Held Fast** | Survivors stay packed on that point for one second. | The small whirl stays under the pile for a second, and the survivors stand on it packed body to body. |
| Rare | **Twin Collapse** | A second collapse opens at another group. | A second whirl opens under another group at the same moment and folds it in the same way. |
| Rare | **Aftermath** | The space springs open again, hurts the survivors and scatters them. | A violet ring runs outward with a duller blast, and the survivors slide apart in all directions. |
| Epic | **Pressed Into It** | If a tough enemy is within reach, the fold closes on it. Each body pressed into it hurts it, up to 15. | A dark violet line flashes from the group to the big one. The crowd slides over and packs itself around its body, and the camera shakes harder. |
| Legendary | **Folded Room** | The floor between the two thickest groups folds away, and they slam into each other. A marked wall between them breaks. | A whirl opens under each group, and dark violet lines join them. Both crowds slide together and meet in the middle. A marked wall between them breaks into rubble. |

Fusion forms: Single File ([World Cut](#world-cut-blade--void)), Snapback ([Dimensional Storm](#dimensional-storm-lightning--void)), Snow Globe ([Frozen Dimension](#frozen-dimension-frost--void)).

### Void skills

You fire these by hand. A class brings them.

| Skill | From | What it does | How it looks |
|---|---|---|---|
| **Black Hole** | Riftwalker | Opens a black hole on the spot you aim at. It drags enemies in, then crushes them. | A black ball with a violet rim, taller than a man, hangs quivering above a great dark whirl on the floor. The whirl tightens while everyone slides to its middle. It ends in an inward ring, a violet flash, a blast and a camera shake. |
| **Pocket Dimension** | Voidheart | Swallows every normal enemy within 6 m, up to 40. Three seconds later they fall out in one heap where you look. Tough enemies stay and are Corrupted. | Everyone around you vanishes at once in slits of violet light, and a violet ring runs inward with a shake. A small black ball floats at your shoulder and beats faster and faster. Then the bodies drop from the air in a heap and are crushed with a blast. |
| **Rift Step** (movement) | Both | Vanish and stand 8 m further on. Normal enemies where you land trade places with you, Corrupted. Step into a near mouth to come out of the far one. | You are gone in a slit of violet light and stand in another further on. A violet ring runs outward where you were and one runs inward where you land. The enemies from there now stand in your old place, violet. |

**What the classes add later**

| Class | Tier | Upgrade | What it does | How it looks |
|---|---|---|---|---|
| Riftwalker | Epic | **No Vacancy** | Displacement drops its enemy inside the toughest enemy nearby. The body bursts and hurts it. | The enemy vanishes in a slit of light and comes apart at every joint inside the big one, with a spray of blood, an inward violet ring and a flash. |
| Riftwalker | Legendary | **White Hole** | What survives the crush of Black Hole falls out of a White Hole onto the next thickest group, hurting both. | A round opening with a pale violet rim hangs flat high in the air for a moment. The survivors rain out of it onto the group below. |
| Riftwalker | Mythic | **No Walls** | A shot that would hit a wall comes out of the wall opposite and flies on, up to three times. | A slit of violet light flashes at the wall where the shot vanishes. Another flashes at the wall opposite, and the shot flies on from there. |
| Voidheart | Epic | **Short Distance** | Every four seconds, for two seconds, what you strike close by also lands on one tough enemy up to 12 m away. | A thin dark violet line flickers low over the floor from you to the big one. Each blow that carries over flashes as a slit of light on it. |
| Voidheart | Legendary | **Dead Star** | Pocket Dimension crushes what it swallows into a star. It flies where you look and collapses, harder for each body inside. | A black ball with a brighter violet rim, larger for more bodies, flies where you look over a fast whirl. It spills its bodies and crushes them. The camera shakes and time stops for an instant. |
| Voidheart | Mythic | **The Long Yard** | The last 4 m around you are three times as long for enemies to cross. Bosses cross them at two thirds speed. | A faint violet disc lies around you, its arms turning the other way. Enemies on it come closer at a crawl. It looks much like the disc of Null Field. |

**Ideas for a better look**

- Corrupted: let violet cracks creep over the body, more of them the stronger it is, and show them on bosses too.
- Pitfall: let enemies sink through the flat mouth with their arms up instead of blinking out.
- Unstable: let the orb tremble, bulge and leak violet light on its way, and end in a wider burst that cracks the floor.

## Soul

*The body is a shell. You take what is inside.*

**Colour:** green.

**State: Marked and Fading.** A Marked enemy gives you a Soul when it dies. Low on health it is Fading, and Soul powers can execute it.

**How the state looks:** A Marked enemy has a pale green outline. A Fading one turns ash grey, and a pale upper body slips half out of its back and sways there. A Marked boss shows no outline, only the pale soul once it fades.

**How we make the look**

- Everything is pale mint green light with a bright outline and a thin middle you can see through. It frays like smoke where it ends.
- Every soul and spirit is the same drop of light with a waving tail, followed by smaller copies of itself. All are drawn together, so dozens can fly at once.
- Threads wave like smoke and carry beads of light to you. Chains hang through, show their links and have light running along them.
- When a soul is taken, a pale upper body is pulled up out of the corpse, stretches and fades. The corpse still falls and bleeds as usual.
- The big shapes, such as the skull, the jaw, the scythe and the reaper, are made of the same ghostly light. Green rings and short green lights mark the blows, and nothing stays on the floor but blood.

**Moves at a glance**

| Common | Uncommon | Rare (pick one) | Epic | Legendary | Mythic |
|---|---|---|---|---|---|
| [Soul Drain](#soul-drain) | Tightening Grip | Siphon / Wither | Tripwire | The Long Pull | None |
| [Soul Shards](#soul-shards) | Easy Prey | Hungry Shards / Soul Lance | Splinters | Requiem | Fifty Graves |
| [Spirit Spiral](#spirit-spiral) | Last Breath | Wraith Swarm / Haunt | Homeward | The Procession | None |
| [Soul Devour](#soul-devour) | Dragged Through | Feast / Gluttony | Still Hungry | The Maw | World Eater |
| [Soul Chains](#soul-chains) | Open Shackle | Long Chain / Dead Weight | Next in Line | One Fate | None |

### Soul Drain

**What it does:** Pale threads tie you to the three nearest enemies within 9 m, drain them and Mark them. A thread snaps when its enemy is out of reach.

**How it looks:** Pale green threads run from your chest to the throats of the nearest enemies. They wave and bow upward like smoke, and beads of light run along them to you. They thicken as they hold and fade out when they break.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Tightening Grip** | The longer a thread holds, the harder it drains, up to double after three seconds. | No effect of its own. The thread grows thicker over three seconds, but it does that without this upgrade too. |
| Rare | **Siphon** | A thread also pulls a Soul from its living victim every two seconds. | Every two seconds a small soul with a tail springs from the victim and flies home to you. |
| Rare | **Wither** | Three more threads. | Six threads instead of three spread from your chest. They look the same. |
| Epic | **Tripwire** | Threads hurt and Mark every enemy they pass through, each once a second. Circle, and they sweep the crowd. | The threads look the same. Those they cross only flinch and get a pale outline. |
| Legendary | **The Long Pull** | A thread that holds for four seconds rips the soul out. A normal enemy drops dead at any health. A heavy enemy or boss is bitten. | A pale upper body is pulled up out of the victim, and it drops dead toward you. On a big one a small green ring runs inward with a light. |

Fusion forms: Drawn Flame ([Soulflame](#soulflame-fire--soul)), Held Hands ([Spirit Storm](#spirit-storm-lightning--soul)), Reaver's Kiss ([Soul Reaver](#soul-reaver-blood--soul)), Short Leash ([Borrowed Strength](#borrowed-strength-soul--ki)).

### Soul Shards

**What it does:** Two shards fly at random enemies and Mark them. Each hits harder for every Soul you hold.

**How it looks:** Two pale green crystals, each as long as a sword with a short smoky tail, fly straight and fast at chest height. Each ends in a small green ring on the floor, and the victim gets a pale outline.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Easy Prey** | Shards choose Fading enemies first. A shard that kills flies on to one more. | After a kill the crystal turns in the air and flies on to another enemy, a grey one if it can. |
| Rare | **Hungry Shards** | Shards fly on through three more enemies. | The crystal flies on through the crowd and leaves a small green ring at each enemy it strikes. |
| Rare | **Soul Lance** | Shards hit 40% harder over a wider area. They come 20% slower. | The crystals are longer and thicker, their rings are wider, and volleys come less often. |
| Epic | **Splinters** | A shard sticks in a heavy enemy or boss. When five are in it, they tear out together. | Crystals stay stuck in the big one's body like quills. At the fifth they all vanish, with one green ring inward, one outward and a light. They are not seen tearing out. |
| Legendary | **Requiem** | Every fifth volley has one extra shard for every five Souls you hold. | On the fifth volley a green ring runs out from your feet, and a whole swarm of crystals leaves at once. |
| Mythic | **Fifty Graves** | Up to 50 shards hang around you. Each waits for an enemy within 15 m to start Fading, then flies out and executes it. Five grow back each second. | Small crystals hang around you in five low rings that turn against each other, points outward. As enemies turn grey, crystals dart out at them one after another. |

Fusion forms: Torchbearers ([Soulflame](#soulflame-fire--soul)).

### Spirit Spiral

**What it does:** With enemies close, two spirits spiral outward from you. They hurt and Mark all they pass.

**How it looks:** Two drops of pale green light with long tails wind outward from you at chest height, bobbing as they go. They pass through walls and bodies, leave pale outlines on those they touch and are gone at the edge.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Last Breath** | At the end of its path, each spirit dives into the toughest enemy nearby. | At the edge each spirit rises a little, then shoots down into the big one and ends in a small green ring. |
| Rare | **Wraith Swarm** | Twice as many spirits. Each deals 35% less. | Four spirits wind outward instead of two. They look the same. |
| Rare | **Haunt** | The spirits circle twice as long and hit 20% harder. | The spirits stay in the air twice as long. They look the same. |
| Epic | **Homeward** | Before they dive, the spirits wind back in to wherever you are, and cross the crowd a second time. | The spirits turn at the edge and wind back in to you, following you as you run. |
| Legendary | **The Procession** | An enemy killed by a spirit joins the spiral as another spirit, up to twelve in all. | A pale upper body is pulled out of the dead one, and a new spirit takes its place in the spiral where it fell. |

Fusion forms: Scythe Dance ([Death Warrant](#death-warrant-blade--soul)), Snow Pack ([Spirit of Winter](#spirit-of-winter-frost--soul)).

### Soul Devour

**What it does:** Executes every Fading enemy within 8 m and drags the bodies to you. Other Marked enemies in reach are hurt.

**How it looks:** Every grey enemy around you drops, and its body is thrown toward you. Pale threads flash from you to each body while a green ring runs inward to your feet. For many bodies a green light flashes and the camera shakes.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Dragged Through** | The bodies hurt and Mark the living enemies they are pulled through. | No effect of its own. Those the bodies are pulled through only flinch and get a pale outline. |
| Rare | **Feast** | What you swallow comes back out as one howling skull, thrown at the toughest enemy. It is larger for each body, up to 20. | A pale see-through skull with dark sockets and open jaws leaves you, trailing five wisps. With many bodies it is as tall as a man. It bursts in a green ring, a light and a shake. |
| Rare | **Gluttony** | Reaches half again as far. Enemies fade at a quarter more health, for every Soul power. | The green ring runs in from further out, and enemies turn grey sooner. There is no effect of its own. |
| Epic | **Still Hungry** | A devour that takes ten enemies or more is followed by a second one a moment later. | A moment later the threads and the inward ring flash a second time, and more bodies drop. |
| Legendary | **The Maw** | A pale jaw closes on the toughest Marked enemy in reach. A heavy enemy or boss is bitten for double. A heavy one is held still for a second. | Two rows of pale see-through teeth, one above and one below, snap together on the victim. A green ring runs out and the camera shakes. The teeth stay shut for a moment and fade. |
| Mythic | **World Eater** | After a devour that takes 20, the next one has no reach. It takes every Fading enemy you can see. | A huge faint green ring runs in from far across the room with a green light and a hard shake. Grey enemies drop all over the view. |

Fusion forms: Feast of Two Cups ([Soul Reaver](#soul-reaver-blood--soul)), Parting Breath ([Afterlife](#afterlife-soul--aegis)).

### Soul Chains

**What it does:** Shackles the toughest enemy nearby to five around it for five seconds and Marks them. A third of the damage dealt to one also reaches the others.

**How it looks:** A green ring runs out at the feet of the big one. Pale iron chains hang from its neck to the necks of those around it, sagging a little, with light running along the links. They follow every step and fade out at the end.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Open Shackle** | When a shackled enemy dies, its shackle snaps shut on another one nearby, up to five times for each chain. | The dead one's chain fades, and a new one fades in on another neck. Nothing snaps shut. |
| Rare | **Long Chain** | Shackles twice as many enemies. Each passes on 25% less. | Twice as many chains spread from the big one's neck. They look the same. |
| Rare | **Dead Weight** | Shackled enemies cannot walk more than 3 m from the tough one. | Prisoners who try to walk off are dragged back over the floor on their chains. The chains look the same. |
| Epic | **Next in Line** | When the tough enemy dies, the chain drags its other prisoners to the next toughest within 12 m and shackles that one. Once for each chain. | The prisoners slide in a blink into a circle around the next big one. One green ring runs inward and one outward, and the chains hang from the new neck. |
| Legendary | **One Fate** | When any enemy on the chain is executed, every other normal enemy on it dies too. A tough one is bitten. Once for each chain. | Everyone on the chain drops dead at once, with a pale soul pulled out of each. A wide green ring runs out with a green light and a deep toll. |

Fusion forms: Anchor Chain ([Devouring Abyss](#devouring-abyss-void--soul)), Chain Gang ([Death Dominion](#death-dominion-necromancy--soul)), Frozen Shackles ([Spirit of Winter](#spirit-of-winter-frost--soul)), Loose Anchor ([Out of Body](#out-of-body-force--soul)).

### Soul skills

You fire these by hand. A class brings them.

| Skill | From | What it does | How it looks |
|---|---|---|---|
| **Reap** | Soulreaper | A scythe sweeps round you. It hurts and Marks everything within 6.5 m and executes the Fading. | A wide crescent of pale green light sweeps once round you at waist height and drags a thin wake. A toll sounds, the camera shakes hard and time stops for an instant. Grey enemies drop with their souls pulled out. The scythe itself is not shown. |
| **Spirit Doppelganger** | Twinsoul | Your echo stops where it is and becomes a spirit double for eight seconds. It fires every attack you fire, at 40% strength. | Where your faint echo walks, a green ring runs inward and another outward with a green light and a shake. A brighter double of your body stands there in pale light, and your attacks leave from it a moment after yours. At the end its soul rises and fades. |
| **Reaper's Stride** (movement) | Both | Dash 7 m and Mark everything you pass. Each Fading enemy in the way is executed and carries you 1 m further, up to 14 m. | A green ring runs out where you start. As you dash you leave pale upper bodies behind you that rise and fade. Those you pass get a pale outline, and grey ones drop and are thrown ahead. |

**What the classes add later**

| Class | Tier | Upgrade | What it does | How it looks |
|---|---|---|---|---|
| Soulreaper | Epic | **Nothing Wasted** | Each enemy a Full Harvest executes also flies out as a loosed soul, up to ten. | Up to ten souls with tails spring out of the dead, curve through the air at the living and end in small green rings. |
| Soulreaper | Legendary | **The Pale Reaper** | A giant reaper of pale light rises and swings Reap for you. It clears a half circle 14 m deep and breaks marked walls. | A hooded giant of pale light, as tall as a house, rises from the floor ahead of you and swings its scythe. A crescent sweeps the half circle, marked walls break, the camera shakes hard, and it fades. |
| Soulreaper | Mythic | **Death's Due** | A normal enemy that has been Fading for two seconds dies by itself. | Grey enemies simply drop where they stand, while a pale upper body is pulled up out of each. Nothing announces it. |
| Twinsoul | Epic | **The Way Back** | When your double ends, it runs back to you and executes every Fading enemy on its way. | A green ring runs out at its feet, and the double sprints to you. Grey enemies on its way drop with their souls pulled out. |
| Twinsoul | Legendary | **Beside Yourself** | Spirit Doppelganger leaves two doubles: one where your echo is, and one where you stand. | A second double of pale light appears where you stand, with the same rings and light. |
| Twinsoul | Mythic | **Two Bodies, One Soul** | Your echo is a full double at all times. | The echo that walks behind you is brighter and more solid, and your attacks also leave from it all the time. |

**Ideas for a better look**

- Open Shackle: let the loose chain whip across the floor and clamp onto the next neck with a clank and sparks.
- Splinters: let the five crystals burst out of the body in all directions with a spray of blood, instead of vanishing.
- Dragged Through: let the bodies skid along the floor to you on their threads, leave a smear of blood and knock over whoever is in the way.

## Ki

*One unarmed fighter inside a crowd of hundreds, and the crowd is the one in trouble.*

**Colour:** blue.

**State: Ruptured.** When it dies it bursts and hurts everything near. The burst Ruptures one more enemy, a little weaker.

**How the state looks:** Thin blue white cracks glow over the chest, belly and head and pulse like a heartbeat, on bosses too. When the body dies, a blue ring bursts out with a flash and a muffled blast.

**How we make the look**

- Everything is clear blue light with a pale outline and a thin, see-through middle, so the crowd stays visible behind it.
- The shapes are hands: closed fists on a stretched forearm, open palms and faded copies of you. An arm shoots out from your shoulder, holds for a moment and is gone in a quarter of a second.
- Heavy blows are the one white thing. The arm turns white, a white ring snaps open at chest height, a short light flashes, the camera nudges and a deep thud sounds.
- Bursts and landings are thin double rings that run outward along the floor and leave the middle empty.
- Little stays behind. Only the great palms press a dark blue hand print into the floor, and it fades after five seconds.

**Moves at a glance**

| Common | Uncommon | Rare (pick one) | Epic | Legendary | Mythic |
|---|---|---|---|---|---|
| [Flurry](#flurry) | Next! | Hundred Fists / Iron Fist | Back Kick | Six Arms | The Last Punch |
| [Palm Strike](#palm-strike) | Reeling | Open Palm / Death Touch | From Inside | Five Steps | None |
| [Spirit Fists](#spirit-fists) | Archers First | Barrage / Comet Fist | Same Line | Heaven's Palm | None |
| [Ki Wave](#ki-wave) | Pile On | Long River / Two Shores | Undertow | Unbroken Breath | None |
| [Afterimage](#afterimage) | Turn Away | Crowd of One / Perfect Copy | Drawn Line | Many Bodies | Never There |

### Flurry

**What it does:** Fast punches at the nearest enemy. Every third is a heavy blow that knocks back everything in front of you. For a moment after it you cannot be hurt.

**How it looks:** Arms of blue light shoot from your left and right shoulder in turn and end in a glowing fist on the enemy's chest. The heavy one is white, twice as big, with a white ring, a thud and a small shake. Bodies fly back in a spray of blood.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Next!** | A punch that kills is followed at once by a punch at the next enemy, up to 3 in a row. | After a kill the next arm is out almost before the last has faded, so up to three more bodies drop in one quick rattle. |
| Rare | **Hundred Fists** | Punches come 40% faster. Each deals 20% less. | No new shape. The blue arms come so fast that two or three are often visible at once. |
| Rare | **Iron Fist** | Every second punch is a heavy blow, and it reaches 30% further. | Every second arm is the big white one, and it stretches further, so the white ring and the thud come far more often. |
| Epic | **Back Kick** | Each heavy blow is followed by a kick that clears the space behind you. | After the heavy blow a thick blue arm with a big fist shoots out behind you at waist height. No leg is drawn. |
| Legendary | **Six Arms** | Four ghost arms unfold from your back. Each punches a different enemy, in every direction. | Four see-through blue arms with closed fists sway behind your shoulders. With each punch more arms of light strike out to all sides. |
| Mythic | **The Last Punch** | Every 20 seconds your fists turn white. The next heavy blow crosses the whole room where you look and breaks marked walls. Normal enemies in the lane die. Heavy enemies and bosses take ten punches' worth. | White fists glow at your sides while it is ready. The blow shows only as a flat lane of blue light, with a hard shake and bodies thrown. |

Fusion forms: Bellows ([Dragon Fist](#dragon-fist-fire--ki)), Bladed Hands ([Empty Sword](#empty-sword-blade--ki)), Racing Fists ([Heartbeat](#heartbeat-blood--ki)).

### Palm Strike

**What it does:** Strikes the toughest enemy in reach and Ruptures it. A Ruptured enemy bursts when it dies, and the burst Ruptures another.

**How it looks:** A white arm shoots from your shoulder and an open hand of blue light slaps flat onto the enemy's chest, with a white flash and a thud. Glowing cracks spread over its body. When it dies, a blue ring bursts out of it.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Reeling** | The target reels back into the crowd and Ruptures the first two enemies it bumps into. Heavy enemies and bosses stand, and Rupture the two nearest instead. | The struck enemy slides backward through the crowd. A blue streak jumps to each one it bumps, and cracks light up on them. |
| Rare | **Open Palm** | Strikes 2 more enemies. Each strike deals 20% less. | Three white arms and three open hands land on three enemies in the same moment. |
| Rare | **Death Touch** | A normal enemy left under 25% health dies at once. Bursts hit 25% harder. | No effect of its own. A weak enemy simply drops dead under the hand, and the rings that burst out of bodies look the same. |
| Epic | **From Inside** | The palm lands twice: once on the skin, and once from inside a second later. The second hit ignores armor. | A second later another open blue hand, a little larger, pushes out of the enemy's far side with a dull thud. |
| Legendary | **Five Steps** | A struck normal enemy walks five more steps and drops dead. A heavy enemy or boss takes a hit from inside with each step instead. | The cracked enemy walks on. A blue ring opens under it at every step, each wider than the last. At the fifth it bursts. |

Fusion forms: Arm's Length ([Vanishing Blow](#vanishing-blow-void--ki)), Sleeping Sun ([Dragon Fist](#dragon-fist-fire--ki)), Sparring Post ([Rebound](#rebound-force--ki)).

### Spirit Fists

**What it does:** Two ghost fists fly at enemies further away. Each punches through two enemies and knocks them back.

**How it looks:** Two closed fists of blue light, each bigger than a head, fly out from beside your shoulders at chest height with a faint forearm trailing behind. They thud through bodies and knock them back. A fist that runs out of room ends in a small ring on the floor.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Archers First** | Fists go for archers and mages first, and stop the attack they are preparing. | The fists fly past the front row at the archers and mages. When one stops an attack, a blue ring opens under the shooter. |
| Rare | **Barrage** | Twice as many fists. Each deals 40% less. | Twice as many blue fists leave you in one volley and spread out to different enemies. |
| Rare | **Comet Fist** | Fists are twice as wide and hit 120% harder, as heavy blows. They fly and come slower. | The fists are half as big again and drift more slowly. Each hit gives the white ring, the flash and the deep thud. |
| Epic | **Same Line** | Every heavy blow you land sends one more fist down the same line, at most one a second. | After a heavy blow one more blue fist leaves your shoulder and flies on along the line of the punch. |
| Legendary | **Heaven's Palm** | Every fifth volley becomes one huge open hand. It drops on the thickest group, flattens it and leaves its print in the floor. | A blue circle fills on the floor and an open hand as big as a house slams down. A dark blue hand print stays behind. |

Fusion forms: Collar Hands ([Broken Guard](#broken-guard-ki--aegis)), Drumroll ([Heartbeat](#heartbeat-blood--ki)).

### Ki Wave

**What it does:** Every 4 seconds a low wave rolls along the floor toward the thickest group and knocks normal enemies down for a second.

**How it looks:** A curl of see-through blue water, thigh high and as wide as a road, rolls away along the floor. Its crest is white, light streams up its back and the ends trail behind. Everyone it touches falls over. At the end it sinks flat and fades.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Pile On** | Fallen enemies trip the ones running up behind them. | No light of its own. Enemies who run into the fallen ones pitch over them, so the front of the crowd piles up. |
| Rare | **Long River** | The wave is half as wide and rolls more than twice as far. | The same curl of blue water, only half as wide, runs on in a narrow stream far into the crowd. |
| Rare | **Two Shores** | A second wave rolls out behind you. Both roll 30% less far. | Two waves leave you at once, one ahead and one behind, and each sinks away sooner. |
| Epic | **Undertow** | A wave that meets a wall rolls back once and knocks down whoever has just stood up. It breaks marked walls. | The wave hits the wall with a thud and a blue ring, turns round and rolls all the way back. Marked walls burst into rubble. |
| Legendary | **Unbroken Breath** | Every fourth wave is held. A beam pours from your palms for 2 seconds and turns with the camera. | A thick tube of streaming blue light pours from your chest to the nearest wall and swings with your view. Rings break where it ends. |

Fusion forms: Carried Off ([Borrowed Strength](#borrowed-strength-soul--ki)), Frozen Road ([White Crane](#white-crane-frost--ki)), Wake the Floor ([Hollow Fist](#hollow-fist-necromancy--ki)).

### Afterimage

**What it does:** A sharp turn while running leaves an afterimage at the corner. It punches whatever comes near for 2 seconds.

**How it looks:** A see-through blue copy of you stays at the corner, frozen in mid stride, with a bright outline and frayed feet. It turns to whoever comes close and arms of blue light shoot from its chest. Then it fades in a blink.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Turn Away** | You cannot be hurt for 0.2 seconds as you turn. | No effect of its own. Nothing on your body shows the safe moment. |
| Rare | **Crowd of One** | Up to six images, left three times as often. Each stands 25% shorter. | Up to six blue copies stand along your path at once, punching on all sides, and each fades sooner. |
| Rare | **Perfect Copy** | One image only. It stands twice as long and ends with a heavy blow. | A single copy stands much longer. As it goes, a blue ring and a white flash burst from its feet and throw the bodies around it back. |
| Epic | **Drawn Line** | When a new image appears, the last one dashes to it and strikes everything in between. | The old copy shoots across the floor to the new one, arms of light striking everyone it passes, and fades as it arrives. |
| Legendary | **Many Bodies** | Each image also repeats the next automatic ability you fire, from any school, once, at 40% strength. | The attack you just used goes off again from where the copy stands, with all its own effects. The copy itself does not change. |
| Mythic | **Never There** | Every 8 seconds the next blow that would hurt you hits an image instead. You slip 3 m the way you are running and land a heavy blow on the attacker. | A blue copy stays where you stood while you slide aside in an instant. A big white arm shoots from it into the attacker. |

Fusion forms: Ancestors ([Borrowed Strength](#borrowed-strength-soul--ki)), Bones at the Corner ([Hollow Fist](#hollow-fist-necromancy--ki)), Doubles Partner ([Rebound](#rebound-force--ki)), Open Corner ([Vanishing Blow](#vanishing-blow-void--ki)), Second Teacher ([Galvanic Fist](#galvanic-fist-lightning--ki)), Waiting Swordsman ([Empty Sword](#empty-sword-blade--ki)).

### Ki skills

You fire these by hand. A class brings them.

| Skill | From | What it does | How it looks |
|---|---|---|---|
| **Rising Dragon** | Monk | Dash where you look, then an uppercut that launches everything within 4 m and breaks marked walls. You cannot be hurt on the way. | A blue ring opens under you and you shoot forward. At the end a big white arm strikes straight up, a pale gold ring runs out, the game freezes for a moment and the crowd is flung into the air. You hop up with it. Marked walls burst. |
| **Vanishing Fist** | Shadowboxer | Vanish for a second. Fists strike up to 20 enemies within 8 m and Rupture the five toughest. You step out where you look, up to 8 m away. | You disappear in a blue ring. White arms strike out of empty air from ever new sides, one enemy after another, each with a white flash and a thud. Cracks light up on the first five. You step out in a second ring where you look. |
| **Cloud Walk** (movement) | Both | Run across the heads of the crowd for 1.5 seconds. Ground attacks miss, each enemy you step on is knocked down, and the landing is a heavy blow. | A blue ring opens and you spring up to run just above head height. A small ring flashes on each head you step on and that body drops. You come down in a wider ring with dust, a white flash and a shake. |

**What the classes add later**

| Class | Tier | Upgrade | What it does | How it looks |
|---|---|---|---|---|
| Monk | Epic | **Broken Rhythm** | The four whose turn it is light up. A heavy blow that catches one before it strikes cancels its attack and Ruptures it. | A thin pale ring lies under each of the four, and blue light covers their raised arm. Catching one opens a ring and cracks it. |
| Monk | Legendary | **The Dragon Returns** | Rising Dragon carries you up with it. Then you dive, and the landing knocks down everything within 8 m. | You fly high with the uppercut and drop like a stone. Two blue rings race over the floor with dust and a hard shake. |
| Monk | Mythic | **Every Breath a Blow** | Every direct hit from a Ki ability is a heavy blow. | Every Flurry arm is now the big white one. Waves, fists and beams also hit with the white ring, flash and deep thud. |
| Shadowboxer | Epic | **Crossed Blows** | An attack turned aside by Slip also Ruptures the enemy it hits. | An arm of blue light goes from the enemy that missed you into its neighbor, and glowing cracks spread over the one it hits. |
| Shadowboxer | Legendary | **Eight Shadows** | Vanishing Fist leaves an afterimage beside the last eight enemies it struck. Each punches for 2 seconds. | As you step out, up to eight blue copies of you stand among the enemies you struck, punch, and then fade together. |
| Shadowboxer | Mythic | **The Space Between Blows** | When ten attacks in a row miss you, everything but you slows to a crawl for 1.5 seconds, at most once every 10 seconds. | A wide blue ring runs out and the crowd moves at a crawl. A smaller ring marks the end. The world keeps its colours. |

**Ideas for a better look**

- The Last Punch: send a white fist as tall as a door down the lane, throw the bodies to both sides and leave a scorched furrow, because now only a flat glow on the floor shows it.
- Back Kick and the other blows: draw a leg of light for the kick, and give your own body simple punch, kick and sword stance poses, because now only the arms of light act out the blows.
- Ancestors and Open Corner: give an ancestor the real outline of the brute or crawler it came from, and fill the open corner with a black hole in your shape with a violet rim.

## Aegis

*Every blow meant for you lands on them.*

**Colour:** warm white.

**State: The barrier, and Branded.** The barrier takes the blows meant for you and strikes back. An enemy that hits it is Branded for six seconds and feels half of every later blow to the barrier.

**How the state looks:** Your barrier is a thin golden outline around you. It lights up where it is struck, cracks as it wears down and breaks into splinters. Branded enemies carry a glowing shield on chest and back.

**How we make the look**

- Every shape is a thin plate or figure of ivory and gold light: a bright rim, a cross of lines on the face and an almost clear middle, so you can still see the crowd through it.
- The shapes are plain and easy to know at a glance: kite shield, tall tower shield, arched mirror, war hammer and castle keep.
- Shields fade when they come close to the camera or stand between it and you, so they never hide the fight.
- Three short effects return everywhere: a golden double ring that runs over the floor, a shield that flashes against a body when it is struck, and splinters of light that spin away and drop.
- Nothing stays on the floor. The light goes out, and only dust, thrown bodies and broken walls show what happened.

**Moves at a glance**

| Common | Uncommon | Rare (pick one) | Epic | Legendary | Mythic |
|---|---|---|---|---|---|
| [Shield Throw](#shield-throw) | Coming Home | Ricochet / Great Shield | The Shield Remembers | Skyfall | None |
| [Guardian Shields](#guardian-shields) | Marked by Splinters | Phalanx / Satellites | Groundbreaker | Closing Ring | None |
| [Retribution](#retribution) | Branded by the Law | Eye for an Eye / Judgment | The Weight of the Blow | The Sentence | Day of Reckoning |
| [Bastion](#bastion) | Over the Line | Citadel / Marching Order | Tower Shields | Falling Keep | Walking Fortress |
| [Mirror Ward](#mirror-ward) | In Kind | Twin Mirrors / Dark Glass | The Other Side | Hall of Mirrors | None |

### Shield Throw

**What it does:** A shield flies at the nearest enemy, bounces to two more and returns to you. It Brands what it hits.

**How it looks:** A kite shield of gold light flies off at chest height, spinning flat like a plate. At each body it hits, an upright shield flashes and the victim is knocked back. Then it curves home and vanishes at your chest.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Coming Home** | On its way back the shield strikes everything between it and you. | On the way home the spinning shield also knocks bodies about, with a smaller shield flash on each. |
| Rare | **Ricochet** | It bounces twice as often, and off walls too. | The shield zigzags much longer. Where it bounces off a wall, a small gold ring marks the spot and it rings like metal. |
| Rare | **Great Shield** | One wide shield flies straight and carries a row of bodies ahead of it. | A wide, tall shield of light flies upright and slower. Bodies pile up in rows in front of it and tumble on when it lets go. |
| Epic | **The Shield Remembers** | Each blow you take between two throws makes the next shield bigger, up to three times the size. | The next shield is visibly larger for every blow you took, up to three times the size, and so are its flashes. |
| Legendary | **Skyfall** | Every fifth shield goes up. It lands as a tower-sized shield on the toughest enemy, Brands everything within 5 m and breaks marked walls. | After a short wait a shield as tall as a tower drops point first from the sky, with a golden ring, dust and a hard shake. You do not see it go up. |

Fusion forms: Sunwheel ([Divine Flame](#divine-flame-fire--aegis)).

### Guardian Shields

**What it does:** Two shields circle you and bash what they meet. One can catch a blow. It shatters, its shards fly at the enemies in front of it, and it grows back in 4 seconds.

**How it looks:** Two see-through kite shields of gold light, about as tall as your chest, circle you and shove back the bodies they meet. One that catches a blow bursts into splinters that fly forward. Its place stays empty until it pops back.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Marked by Splinters** | Shards Brand what they hit. | The splinters look the same, but the small glowing shield lights up on the chest of each enemy they reach. |
| Rare | **Phalanx** | While you run the shields lock together in front of you and plow the way open. | While you run, the shields glide out of their circle and close into a wall just in front of you. Bodies are pushed off to both sides. |
| Rare | **Satellites** | Bigger shields that circle far out, at 5 m. | The shields are as tall as a man and sweep a wide circle five meters out, through the middle of the crowd. |
| Epic | **Groundbreaker** | Landing from a jump drives every shield into the ground and sends out a ring that throws light enemies. | As you land, the shields dip and tilt into the floor. A golden ring runs out, dust puffs up, the camera shakes and light bodies fly. |
| Legendary | **Closing Ring** | Every 8 seconds the shields fly out to 8 m, then rush back in and sweep the crowd to your feet. | The shields whirl faster and sweep far out, then rush back in with the crowd dragged behind them. A gold ring at your feet and a shake end it. |

Fusion forms: Lantern Shields ([Divine Flame](#divine-flame-fire--aegis)), Punching Shields ([Broken Guard](#broken-guard-ki--aegis)), Sword and Shield ([Shatterguard](#shatterguard-blade--aegis)), Weeping Shields ([Martyr](#martyr-blood--aegis)), Wingspan ([Recoil](#recoil-force--aegis)).

### Retribution

**What it does:** A hammer of light falls on the toughest enemy near you. It falls once more for each blow you have taken since last time, up to five more.

**How it looks:** A see-through war hammer of gold light, taller than you, drops head first on the target in a blink. A small gold ring, a puff of dust and a light shake follow, then it fades. More hammers fall right after it.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Branded by the Law** | Each hammer Brands the enemies around its target. | The gold ring under each hammer runs out further, and the small glowing shields light up on the enemies it crosses. |
| Rare | **Eye for an Eye** | All the hammers become one, which hits half again as hard as they would together. | One hammer falls in place of many. With each blow you took it is larger, up to almost three times the normal size. |
| Rare | **Judgment** | The hammers fall on different Branded enemies and hit everything within 2 m. | The hammers come down all over the crowd, each on another enemy that wears the glowing shield, with a wider gold ring under each. |
| Epic | **The Weight of the Blow** | A blow from a heavy enemy or boss counts as three. Three more hammers may fall. | No effect of its own. After a heavy blow the row of falling hammers is simply longer, up to nine in all. |
| Legendary | **The Sentence** | Every 12 seconds a hammer appears above the toughest enemy. For 5 seconds it grows with each blow you take. Then it falls. | A hammer of light hangs above the toughest enemy, slowly turning. It swells with each blow you take, then drops with a wide ring and dust. |
| Mythic | **Day of Reckoning** | When your barrier breaks, a hammer falls on every Branded enemy in the room, up to 30. At most once every 20 seconds. | Just after your barrier bursts, hammers rain down over the whole room in quick succession, one on each enemy that wears the glowing shield. |

Fusion forms: Long Drop ([Recoil](#recoil-force--aegis)), Thunder Hammer ([Countercurrent](#countercurrent-lightning--aegis)), Verdict of the Fallen ([Deathwatch](#deathwatch-necromancy--aegis)).

### Bastion

**What it does:** A great shield slams down at your feet and leaves a ring of light for 4 seconds. While you stand in it, each blow you take is answered against every enemy inside.

**How it looks:** A kite shield of light twice your height slams down, with dust and a hard shake. A bright golden line with a row of battlements stays on the floor around you. For each blow you take, the whole ring flares and the enemies inside are knocked.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **Over the Line** | Enemies that step over the line are Branded. | The small glowing shield lights up on the chest and back of each enemy that crosses the golden line. |
| Rare | **Citadel** | The ring is far larger, and enemies inside walk slower. | The golden line runs more than half again as far out, and the enemies inside it walk at about half their pace. |
| Rare | **Marching Order** | A smaller ring that moves with you. | The golden ring is a quarter smaller and slides over the floor with you wherever you go. |
| Epic | **Tower Shields** | Each blow you take in the ring raises a tower shield at its edge, up to eight. When the ring ends they topple outward and crush what they fall on. | With each blow a tall shield of light rises at the line. At the end they all fall outward like doors and hit the floor with dust and a shake. |
| Legendary | **Falling Keep** | As the ring ends, a shadow follows you for one second. Then a keep of light drops there. It crushes everything within 7 m, leaves you unharmed and breaks marked walls. | A dark disc with a golden rim grows under you. Then a see-through castle keep as tall as a house drops there, with dust and a hard shake, and fades. |
| Mythic | **Walking Fortress** | The ring never ends and moves with you. The towers topple every time eight have risen, and a keep falls every fourth time. | The golden ring never goes out and moves with you. Shields rise around it and topple again and again, and at times the keep comes down on top. |

Fusion forms: Funeral Ring ([Afterlife](#afterlife-soul--aegis)), Mausoleum ([Deathwatch](#deathwatch-necromancy--aegis)), The Ring ([Broken Guard](#broken-guard-ki--aegis)), Two Rings ([Misdirection](#misdirection-void--aegis)).

### Mirror Ward

**What it does:** A tall mirror stands on your side nearest the crowd for 3 seconds and catches up to three blows. Each time the attacker's reflection charges back through the crowd.

**How it looks:** A tall arched mirror with a golden frame and almost clear glass stands beside you, and bands of light slide over it. When it catches a blow it flashes. A see-through golden figure runs out of it through the crowd and fades.

| Tier | Upgrade | What it does | How it looks |
|---|---|---|---|
| Uncommon | **In Kind** | Shots, cleaves and slams are reflected as themselves. | A returned shot is a streak of gold light, a returned cleave a pale slash with a large shield flash, and a returned slam two golden rings. |
| Rare | **Twin Mirrors** | A second mirror stands behind you. | A second mirror of the same kind stands on your other side, so you walk between two panes of light. |
| Rare | **Dark Glass** | One mirror. Its reflections are twice the size and throw light enemies aside. | The glass is nearly black inside its golden frame. The golden figures that run out of it are more than twice as tall as a man. |
| Epic | **The Other Side** | A mirror that is not used up stays standing for 4 seconds. Run through it to send your own reflection charging ahead. | The mirror stops following you and stands alone in the room. When you run through it, it flashes and a large golden figure dashes ahead of you. |
| Legendary | **Hall of Mirrors** | Four mirrors open around the thickest group. A reflection that reaches one comes out of another, up to three times. | Four tall mirrors stand in a ring around the crowd. A golden figure runs into one, a streak of light jumps across, and it comes running out of another. |

Fusion forms: Dead Reflection ([Afterlife](#afterlife-soul--aegis)), Frozen Likeness ([Hollow Ice](#hollow-ice-frost--aegis)), Polished Steel ([Shatterguard](#shatterguard-blade--aegis)).

### Aegis skills

You fire these by hand. A class brings them.

| Skill | From | What it does | How it looks |
|---|---|---|---|
| **Challenge** | Bulwark | Brand every enemy within 14 m and call them in. For 3 seconds your barrier cannot break. Then it breaks in one huge wave, stronger for each blow it took. | You roar. Two golden rings run far out, glowing shields light up on every chest, and the crowd breaks into a run. Three seconds later the barrier bursts into splinters. Golden rings and dust roll out, bodies fly, time stops for a blink and the camera shakes. |
| **Battering Ram** | Vanguard | Charge for 2 seconds behind a shield as wide as a doorway. Gather up to 30 bodies and crush them against a wall, or throw them at the end. | A shield of light as wide as a doorway grows in front of you as you run. Bodies pile up on it in rows. At a wall, blood splashes over the stone, golden splinters fly and time stops for a blink. In the open the bodies are flung ahead, tumbling. |
| **Shield Surf** (movement) | Both | Ride a shield over the heads of the crowd for 1.5 seconds. Everything you ride over is hurt and Branded. Jump to end it with a high leap. | A long kite shield of light lies under your feet and lifts you just above the heads of the crowd. A small shield flashes on each body you pass over. A gold ring marks a leap, a puff of dust a plain landing. |

**What the classes add later**

| Class | Tier | Upgrade | What it does | How it looks |
|---|---|---|---|---|
| Bulwark | Epic | **Still Standing** | Count of Five survives a break, and blows are answered even while you are Broken. | No effect of its own. The usual shield flash and golden rings now also appear while your barrier is gone, and nothing shows the running count. |
| Bulwark | Legendary | **Three Times Over** | Challenge's wave goes out three times, each one wider. | The wave repeats twice, about a third of a second apart. Each pair of golden rings runs out further, with new dust, flying bodies and another hard shake. |
| Bulwark | Mythic | **Human Shield** | While you are Broken, every second blow lands on the nearest Branded enemy and uses up its Brand. At most eight for each break. | A streak of gold light jumps from you to a Branded enemy, a large shield flashes against it, and the glowing mark on its chest goes out. |
| Vanguard | Epic | **No Way Around** | Bowl Over works whenever you have any barrier. Above half, it moves heavy enemies too. | The shield flash of Bowl Over now also appears with a weak barrier, and above half you see big enemies shoved aside as well. |
| Vanguard | Legendary | **Shield-Bearers** | Two shield-bearers of light run beside Battering Ram. It is three shields wide and gathers up to 60 bodies. | Two see-through golden figures run at your left and right, each behind a shield of its own. The three shields form one wide wall. |
| Vanguard | Mythic | **The Long Charge** | While you keep running, shields of light join the line beside you, one a second, up to nine. The line plows through normal enemies and costs no barrier. | Tall shields of light pop up beside you, right and left in turn, until a shallow wedge of nine runs with you. Bodies that meet it are thrown. |

**Ideas for a better look**

- Still Standing: show the count of five as small lights around your feet that stay lit when the barrier breaks.
- Challenge: let the barrier turn thick and white hot for its three seconds, brighter with each blow, so you can see that it holds and how big the wave will be.
- Mirror Ward and Skyfall: give the reflection the size, shape and weapon of whoever struck, and show the fifth shield leaving your hand and climbing out of sight.

## Common classes

Level 10 always offers these six. Each has one skill you fire by hand, and all share Dash.

| Skill | Class | What it does | How it looks |
|---|---|---|---|
| **Whirlwind** | Berserker | Spin with the blade out for a moment and a half. The crowd cannot push you. | Thin silver arcs race around you at chest height one after another for a moment and a half. Cut bodies fall apart and bleed. Your body does not spin, and no blade is shown. |
| **Shield Slam** | Guardian | A blast around you that throws enemies back. Nothing can hurt you for a moment after it. | A plain golden ring runs out from you with a blast and a shake, and light enemies fly back. No shield is shown, and nothing marks the moment in which you are safe. |
| **Arcane Burst** | Mage | The air folds in where you look, then bursts and throws everyone there. | A violet ring runs inward to the spot under a short violet light. A quarter of a second later a second violet ring runs out with a pale flash and a shake, and enemies are thrown up. |
| **Fan of Knives** | Rogue | Nine knives in a fan. Each cuts through four enemies. | Nine thin steel blades fly out in a wide fan at chest height. They cut the bodies they pass and end in sparks at a wall. |
| **Call the Fallen** | Summoner | Four skeletons climb up where you look and fight for twelve seconds. | The floor breaks open in four places with bone spears, dirt, loose bones and a ring of violet light, and throws up whoever stands there. Four skeletons with a violet shine climb out. When their time ends they fall apart into loose bones. |
| **Great Cleave** | Warrior | One wide cut through everything in front of you. | One thin silver arc sweeps across in front of you and is gone in a quarter of a second. Bodies fall in halves with blood, the game stops for a blink and the camera shakes. No weapon is shown. |
| **Dash** (movement) | All six | A short burst of speed through the crowd that cannot be hit. | You shoot forward with a rush of sound. Nothing is drawn: no trail, and no sign that you cannot be hit. |

## Fusions

A two-school class brings its Fusion, from Rare on. Each Fusion has:

- **A rule** that is always on.
- **One automatic move** of its own. For Hellfire, Thermal Shock and Red Ice you get it at Epic, by merging two moves.
- **One skill** you fire by hand.
- **New forms** of moves you already have.
- **Two or three upgrades** as the class climbs to Epic, Legendary and Mythic.

Each Fusion is listed once, under the first of its two schools.

### Thermal Shock: Fire + Frost

**Class:** Steamcaller. Make a cloud, fight from inside it, and move to the next before it fades.

**Rule:** Fire on ice, or ice on fire, ends both in a burst that leaves a cloud of steam for three seconds. Enemies in it lose sight of you and wander, up to 40 at once. Bosses see through it. At most eight clouds hang at once.

**How the rule looks:** Fire and ice go out in a ball of pale steam with a blue ring and splinters. A grey-white, see-through cloud of drifting puffs, about head high, hangs there for three seconds.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Geyser** | Automatic, by merging | Three columns of scalding water burst out of the floor under the crowd. They throw light enemies up and leave steam behind. Enemies already in steam are hit first. | The floor glows and steams in three places, then a pale column shoots up about twice your height and sinks back. A blue ring and a small shake go with it, light bodies fly up, and a cloud stays. The water itself is drawn as white steam. |
| **Pressure Jet** | By hand | Sucks in the steam within 15 m and fires it as one scalding jet where you aim. Up to five clouds make it longer and wider. Your hiding place is gone. With no steam near, it makes one cloud where you aim. | The steam nearby rushes to you in streaks, then shoots out as a long cone of pale streaks and puffs at chest height. Bodies are thrown along with it and the camera shakes. With no steam near, one cloud puffs up where you aim. |
| **Whiteout** | Changes [Flame Nova](#flame-nova) | The ring turns every Chilled or Frozen enemy it crosses into steam. A normal one left below 35% health boils away. | Puffs of steam ride along the curtain of flame. Each iced enemy leaves a cloud of steam, and weak ones vanish without a body. |
| **Boiling Fissure** | Changes [Glacier Breaker](#glacier-breaker) | The spikes stay standing for four seconds. When fire or a Burning enemy touches them, they shatter into scalding jets, one after the other along the row. | The spikes stay standing. When fire touches one it bursts into lumps of ice and a tall jet of steam, and the next ones follow. |
| **Frostfire** | Changes [Inferno](#inferno) | The field burns for a second, then freezes for a second, and so on. Each finds the victims of the other, so it makes steam by itself. | The flames sink away, and frost, circles of ice spikes and a blue ring take their place. A second later the flames leap up again. |
| **Long Breath** | Class, Epic | The jet leaves a cloud of steam where it ends. | A wide cloud of drifting steam stays at the far end of the jet for three seconds. |
| **Under Pressure** | Class, Legendary | Pressure Jet recovers 40% sooner. | No effect of its own. The jet is simply ready again sooner. |
| **Elemental Cataclysm** | Class, Mythic | A second after the jet, its whole path turns to ice. Whoever stands there is Frozen, and the floor stays iced for three seconds. | A second later the whole path turns to dark clear ice with small spikes along both edges. Everyone on it becomes a statue. |

### Hellfire: Fire + Blood

**Class:** Hellfire Mage. Bleed the crowd, lead it around, then light the trail.

**Rule:** Blood is fuel. Bleeding enemies drip an unbroken trail as they walk. Fire that touches the blood races along it, bursts every wound of each enemy it reaches and sets them burning. Each stretch of blood burns once.

**How the rule looks:** Once lit, tall dark red flames race along the line of red splats, lower ones burn on behind, and soot stays. Each wounded body they reach bursts in fire and blood.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Blood Sun** | Automatic, by merging | A sphere hangs over the thickest group and draws its blood upward. Once it is full it falls as burning rain. The more it drank, the more falls. | A ball of wet blood hangs high over the crowd. Strings and drops fly up into it. It swells past the height of a man, catches fire and grows a crown of flame. Then it shrinks away as a rain of burning drops that leave fires. |
| **Hellmouth** | By hand | The floor splits open where you aim. The spilled blood within 10 m pours in and carries the light enemies standing in it. After a second it all erupts in a column of burning blood. More blood makes a taller column, up to three times the size. | A long mouth with stone teeth tears open in the floor, glowing deep inside. Blood slides in from all sides and carries bodies along. Then a twisting column of dark red fire and blood shoots up, burning gouts rain around it, time stops for a blink and the camera shakes. |
| **Hell Lance** | Changes [Blood Lance](#blood-lance) | The lance burns and opens two wounds. An enemy that burns and bleeds is Cursed: the fire drains its life into you. | The lance itself has no flames. It casts firelight and drops sparks. Drops of blood fly to you from enemies that both burn and bleed. |
| **Hellfire** | Changes [Fireball](#fireball) | The burst splashes six lines of blood outward, like the spokes of a wheel, ready to be lit. They wound the enemies they splash. | Six lines of fresh blood shoot out over the floor from the burst like the spokes of a wheel, with drops spraying ahead. They stay wet for eight seconds. |
| **Bloodflame Nova** | Changes [Flame Nova](#flame-nova) | Enemies the ring kills spill burning blood where they fall. It sets off the Bleeding of all who stand in it. | Where the ring kills, a red splash opens and a patch of dark red fire spreads. Three burning gouts hop further outward and light small patches of their own. |
| **Crimson Inferno** | Changes [Inferno](#inferno) | The fire drinks. Each enemy that dies in it heals you. | Dark blood turns like a drain beneath the flames. When an enemy dies there, a string of blood runs into the fire and the flames leap up. |
| **Blood Downpour** | Class, Epic | What Hellmouth throws up comes down again. A moment after the column, wet blood rains on the floor around it and wounds who stands there. It is ready to be lit once more. | Large dark drops rise out of the top of the column and fall in a wide circle. Each lands with a red splash and leaves a fresh patch. |
| **Without Rest** | Class, Legendary | Hellmouth recovers 40% sooner. | No new effect. It is ready more often. |
| **Sovereign of the Burning Blood** | Class, Mythic | The fire no longer needs a trail. From each enemy it sets off, it leaps to the nearest Bleeding enemy within 8 m. | From each body that bursts, a burning gout of blood arcs to the next Bleeding enemy and lands in a splash and a small dark red fire. |

### Searing Edge: Fire + Blade

**Class:** Infernal Swordsman. Paint the room with cuts, then wait for the flash.

**Rule:** Every cut leaves a glowing line in the air. A second and a half after the first, all of them ignite together. One flash hurts an enemy through three lines at most.

**How the rule looks:** A thin red line glows in the air where each cut went and heats up to white. Then all lines burst into sheets of flame as tall as a man, with a blast and a shake that grow with their number.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Horizon Cut** | Automatic | One burning cut as wide as the whole view sweeps 20 m forward. Walls stop it. Its line then hangs across the room and ignites with the others. | A white-hot line of fire opens at waist height, as wide as the view, and sweeps forward with flames streaming behind it. Parts that meet a wall stop there. Bodies are cut off their legs, and the line stays in the air, glowing. |
| **Signature** | By hand | Stamps the pattern of your hanging lines again where you aim, at twice the size. The copy ignites at once. With nothing hanging it stamps a single cross. | The same pattern of glowing lines appears where you aim, twice as large, over a ring of fire on the floor. A moment later it bursts into sheets of flame, with a short freeze and a shake. With nothing hanging it is one large burning cross. |
| **Ring Left Behind** | Changes [Blade Orbit](#blade-orbit) | The lines of the blades join into one ring that stays where it was drawn. When it ignites it burns everyone inside. | A glowing ring at chest height stays behind when you move on, then bursts into a round wall of flame. Nothing burns in the middle. |
| **Split Sun** | Changes [Fireball](#fireball) | A hanging line cuts a fireball that crosses it in two, and both halves fly on. One fireball becomes eight at most. | A short pale line flashes where the fireball crosses, embers spill, and two slightly smaller fireballs fly on a little apart. |
| **Closing Walls** | Changes [Severing Slash](#severing-slash) | Each wave leaves a line along both sides of its path. When they ignite, the two walls of fire snap shut on whatever is between them. | Two glowing lines hang left and right of the crescent's path. When they ignite, two sheets of flame slam together in the middle. |
| **Falling Cinders** | Class, Epic | The lines do not go out. Once they have ignited they fall, and burn on the floor for two seconds. | After the flash, patches of fire drop to the floor along the lines and burn there for a while. |
| **Without Rest** | Class, Legendary | Signature recovers 40% sooner. | No new effect. It is ready more often. |
| **The Sun's Edge** | Class, Mythic | After the flash each line turns a quarter about its middle and ignites once more. | The burnt lines glow again, swing a quarter turn about their middle and burst into flame a second time. |

### Kinetic Inferno: Fire + Force

**Class:** Kinetic Pyre. Your fire has weight, and you decide where it falls.

**Rule:** Fire has weight. Wells drag burning floor and fireballs in with the bodies. A body that Force throws off burning floor takes the fire along, and whatever is thrown while Burning sets fire to where it lands.

**How the rule looks:** Patches of fire slide over the floor in a spiral toward a well, and fireballs bend to it. A body thrown off burning floor drags its fire along below it. A small round fire with sparks springs up where it lands.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Comet** | Automatic | Crushes a group into a burning ball that rolls away from you through the swarm. It picks up light enemies and grows, up to forty, then bursts at a wall. | The group is dragged into a churning ball of fire with bodies stuck all over it. It rolls off, grows taller than two men, and leaves burning floor and dark smoke. At a wall it bursts into a column of flame, throws every body out and shakes the camera hard. |
| **Firelift** | By hand | Rips the burning floor within 8 m up like a carpet, with up to 25 light enemies on it, and flings it where you aim. It lands still burning. With no fire near, it lights one patch and tears that up. | The burning floor peels up from your side as a sheet of stone tiles, with flames on it and the enemies standing in them. It ripples through the air and lands in a burst of fire with a hard shake. The floor burns on there. |
| **Orbiting Suns** | Changes [Fireball](#fireball) | Fireballs circle you and burn whom they touch. When six are gathered, they launch together at the thickest group. | Fireballs circle you at chest height and light the floor around you. When the ring is full, an orange ring opens at your feet and all of them shoot off at once. |
| **Furnace Heart** | Changes [Gravity Well](#gravity-well) | The well swallows burning floor and fireballs. When it closes its heart explodes, harder for every flame inside. | A ball of fire hangs in the middle of the well. Burning floor and fireballs stream into it until it is taller than a man. It goes off in a wide blast and a column of flame. |
| **Burning Hail** | Changes [Telekinetic Grasp](#telekinetic-grasp) | Bodies are set alight and thrown high. They come down as burning hail and burst into flame. It throws two more. | The bodies catch fire and fly much higher, each wrapped in a lump of flame. Each comes down in a small burst of orange fire that leaves soot on the floor. |
| **Rolling Fire** | Class, Epic | Where Firelift lands, the bodies it threw are crushed into a Comet that rolls on. | Where the sheet lands, a burning ball of bodies forms and rolls on the same way, with fire behind it. |
| **Without Rest** | Class, Legendary | Firelift recovers 40% sooner. | No new effect. It is ready more often. |
| **World Annihilator** | Class, Mythic | Firelift tears up all burning floor within 20 m, and three Comets roll on from where it lands. | A far larger sheet of burning tiles comes off the floor. Three burning balls roll on from its landing in a fan. |

### Infernal Legion: Fire + Necromancy

**Class:** Pyre Caller. What you burn gets up and fights for you.

**Rule:** An enemy that dies Burning gets up as a burning skeleton. It runs at the nearest crowd for up to six seconds, then explodes. At most 20 at once. Enemies killed by that explosion do not rise.

**How the rule looks:** A skeleton with fire in its chest and flames on its body claws out where the enemy died, in a ring of fire. It runs at the crowd and bursts in a ball of flame and bones.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Funeral Pyre** | Automatic | Lights a bonfire among the enemies, and two burning skeletons step out of it. Summons that die near it walk back out of the flames for free. | Charred logs, leaned together like a tent, stand in a tall orange flame, lit with a pillar of fire and a ring over the floor. A spark flies to it from each fallen summon, which climbs out beside it in a burst of flame. |
| **Tower of the Damned** | By hand | Every burning skeleton runs to you and climbs onto the others. The tower topples where you aim and explodes along its whole length. Each skeleton makes it longer, up to 20. With none alive, three climb out of the floor first. | The burning skeletons rush to you and climb onto each other into a tower of burning bodies. It topples where you aim. Explosions run from its foot to its head, bones fly, the camera shakes and the strip goes on burning. |
| **Open Grave** | Changes [Fire Pillar](#fire-pillar) | Three burning skeletons climb out of the crack of every pillar. | Three burning skeletons climb out around the pillar as it breaks out, each in a small ring of fire. |
| **Ember Guard** | Changes [Raise Dead](#raise-dead) | Warriors burn what they strike, and explode when they fall. | Each warrior has a fire in its chest and small flames on its body. When it falls, a ball of orange flame bursts from the spot and scorches the floor. |
| **Pyre Archers** | Changes [Shadow Archer](#shadow-archer) | Every third arrow burns. An arrow that hits a Burning enemy lights the ones beside it. | Every third arrow carries a small flame, and embers fly where it hits. If the victim already burns, a ring of fire runs out and those beside it catch fire. |
| **Ranks of Ash** | Class, Epic | Enemies that the tower kills get up as burning skeletons. | Burning skeletons claw out of the floor along the strip where the tower fell, each in a ring of fire. |
| **Without Rest** | Class, Legendary | Tower of the Damned recovers 40% sooner. | No new effect. It is ready more often. |
| **Emperor of Ash** | Class, Mythic | The tower lies down and sweeps once around you, throwing everyone out of its way. Then it rears up and topples. | The tower tips over almost flat and sweeps round you once, spitting embers and throwing bodies. It rears up again before it crashes down. |

### Plasma: Fire + Lightning

**Class:** Plasma Mage. Weave the web, plant the rod and run round it.

**Rule:** Enemies that are Burning and Shocked are joined by a beam. Anything that crosses a beam is cut by it.

**How the rule looks:** A wavering beam of orange and magenta with a white core hangs just over the heads between two enemies and moves as they move. Sparks fly from whoever it cuts.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Arc Furnace** | Automatic | Two orbs circle wide of you for six seconds, on opposite sides, with a beam between them. It turns like the hand of a clock with you at the center. What the orbs touch is left Burning and Shocked. | Two balls of fire circle wide around you on opposite sides, at chest height, with an orange and magenta beam stretched between them. Whoever a ball touches throws sparks and catches fire. At the end both go out in a puff of embers and sparks. |
| **Grounding Rod** | By hand | Plant a rod where you aim for six seconds. Every beam lets go of one end and joins the rod, and the web becomes a wheel. Circle it, and the enemies that follow you drag the spokes through the rest. With no beams, the rod lights and shocks the four nearest enemies. | A bolt from the sky plants a spear of light, taller than a man, in a ring of fire. All beams swing one end to its tip, so orange and magenta spokes spread over the crowd and move with the enemies. It ends in a gold ring and embers. |
| **Hot Wire** | Changes [Chain Lightning](#chain-lightning) | The chain stays for a second and a half as beams between the enemies it hit, and moves as they move. | Orange and magenta beams stay over the heads from one struck enemy to the next. Sparks fly from those who cross. |
| **Live Rail** | Changes [Cinder Trail](#cinder-trail) | A beam joins you to the far end of the trail. Run in a curve and it cuts across the inside of the bend. | An orange and magenta beam runs at waist height from your hand to the far end of the burning trail and moves with you. |
| **Tethered Sun** | Changes [Fireball](#fireball) | The fireball flies slowly and drags a beam back to your hand until it bursts. Run sideways to sweep it. | The fireball flies at half its speed, and an orange and magenta beam joins it to your hand until it bursts. |
| **Plasma Overlord** | Class, Epic | When the rod goes out it reels its spokes in. The light enemies on them are hauled through the other beams to the rod. | The spokes grow short, and the bodies at their ends are dragged low over the floor, through other beams, to the rod. |
| **Quick Ground** | Class, Legendary | Grounding Rod recovers 40% sooner. | No effect of its own. The rod is simply ready sooner. |
| **The Captive Star** | Class, Mythic | A star grows on the rod with every enemy a spoke cuts. At the end it bursts, up to 8 m wide, and leaves everyone Burning and Shocked. | A ball of fire on the rod swells as wide as a man is tall, then bursts with a huge bolt and a hard shake. |

### Riftfire: Fire + Void

**Class:** Hellgate Keeper. Stand by the near rift and burn the far side of the room.

**Rule:** A pair of rifts stays open: one near you, one at the furthest crowd. Fire that enters one leaves the other. Each flame crosses once.

**How the rule looks:** Two violet mouths like those of Rift Portal stand open and follow you. When fire touches one, the same flames or burst flare up at the other. The mouths themselves show no fire.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Hellgate** | Automatic | A great gate opens in the air above the thickest crowd and pours fire for four seconds. The curtain follows your movement: run left, and it sweeps left. One gate at a time. | A flat dark hole with a glowing orange rim opens high in the air with a shake. Sheets of fire pour from it to the floor in a curtain as wide as a room, and slide the way you run. The floor behind them keeps burning for a moment. |
| **Trapdoor** | By hand | The near rift drops flat onto the floor where you aim. Light enemies on it fall through and rain out of the far rift, on fire, onto the crowd there. At most 25 fall. Heavy enemies and bosses burn on its edge. | A wide dark pool with a violet rim lies on the floor where you aim, inside a ring of flames. Enemies on it blink out in slits of light. They drop burning from a flat mouth above the far crowd, with lumps of fire among them. |
| **Distant Footsteps** | Changes [Cinder Trail](#cinder-trail) | Your trail is also drawn around the far rift, step for step. Close a loop here, and one closes there. | The same low flames spring up around the far rift, one for each of your steps. A closed loop erupts there as well. |
| **Round Trip** | Changes [Fireball](#fireball) | The fireball goes through the near rift and bursts at the far crowd. Its flame then flies back to you and burns everything between. | The fireball flies into the near mouth and bursts at the far one. A ball of fire with a long tail then runs back to you low over the floor and ends in a puff of sparks. |
| **Furnace Cell** | Changes [Rift Prison](#rift-prison) | Fire that enters the prison cannot leave. It bounces from wall to wall until the prison ends, up to eight flames. | Balls of fire race to and fro inside the dark hole. Each bounce off the edge flashes as a small ring of fire, and the cell glows orange. |
| **Rift Pyrarch** | Class, Epic | When the Trapdoor shuts, a pillar of fire comes back up where it lay. Every enemy that fell makes it wider. | A pillar of fire, wider for each body, shoots up as high as a house with a ring, sparks and a shake. It leaves a scorch mark. |
| **Quick Hinges** | Class, Legendary | Trapdoor recovers 40% sooner. | No effect of its own. The skill is simply ready again sooner. |
| **Lord of the Burning Door** | Class, Mythic | While the Trapdoor is open, a Hellgate stands over the far rift and burns whoever lands there. | The curtain of fire pours down around the far mouth, so the falling bodies drop through flames. |

### Soulflame: Fire + Soul

**Class:** Soulflame Adept. Gather the lights of the dying. Then set them around the living.

**Rule:** Enemies that die Burning leave a blue wisp that follows you, up to 12. When a Soul ability fires, they all fly out and hunt, at most once every six seconds.

**How the rule looks:** A small blue flame leaps up from each burning enemy that dies and joins a string trailing behind you. When they hunt, they curve at enemies and burst into small blue flames.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Will-o'-Wisp** | Automatic | A great blue wisp circles 6 m from you and burns what it touches. It eats every small wisp it crosses and grows. After twelve it breaks into twelve that hunt. Turn sharply to swing your wisps into it. | A blue flame as big as a person sweeps in a circle around you with a long tail of smaller flames. A flame leaps up at each wisp it eats, and it grows. When full it bursts into hunting wisps with a ring, a blue flash and a shake. |
| **Vigil** | By hand | Your wisps stand in a circle where you look, like candles, and the circle burns inward. Every enemy that dies inside leaves a wisp. More wisps make a wider circle. With none it lights three small candles. | Your wisps arc over and stand in a circle as blue candle flames. A chest-high ring of blue fire closes from them to the middle and pushes light enemies ahead of it. It ends in one tall blue flame, a flash and a shake. |
| **Blue Hearth** | Changes [Inferno](#inferno) | Wisps born in the fire wait there, up to 18. When you run through it, they all rise and hunt. | Each death in the fire leaves a blue flame among the orange ones. When you run through, all rise at once with a blue flash. |
| **Drawn Flame** | Changes [Soul Drain](#soul-drain) | A drain pulls the fire out of a Burning enemy, which suffers the rest of it at once. The fire streams to you and burns everyone standing in between. | A chain of blue flames streams from the enemy to your chest and its own fire goes out. Blue flames leap up on everyone between. |
| **Torchbearers** | Changes [Soul Shards](#soul-shards) | A shard that passes through a Burning enemy catches its fire and carries it to one that does not burn. It can do so three times. | The pale green shard is wrapped in blue flame after a burning enemy. It bends toward a fresh one and sets off small blue flames. |
| **Kept Flame** | Class, Epic | When the circle has closed, its candles do not go out. They rise and hunt. | When the circle has closed, the candles leap up from their places and fly off as hunting wisps. |
| **Without Rest** | Class, Legendary | Vigil recovers 40% sooner. | No new effect. It is ready more often. |
| **Last Light** | Class, Mythic | When the circle has closed, a blue flame stands up out of every Burning enemy within 18 m, forty at most. It hurts everyone beside them and takes the Fading. | After a wide blue flash, a blue flame twice your height stands up from every burning enemy, from the middle outward, with a hard shake. |

### Dragon Fist: Fire + Ki

**Class:** Fist of the Sun. Let one enemy burn, line the others up behind it, then step in and hit it.

**Rule:** A heavy blow drives a Burning enemy's fire out of its back in a cone and puts it out. The longer it has burned, the longer the cone, up to 12 m.

**How the rule looks:** The flames on the enemy go out and a roaring cone of orange fire, taller than a man, shoots from its back. It dies in half a second and leaves a scorch mark.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Dragon's Breath** | Automatic | Every tenth punch from any Ki ability lets a dragon of flame go. It flies from one Burning enemy to the next, up to eight, and burns everyone along the way. | With a low roar a dragon of fire leaves you: a horned head with bright eyes and whiskers, and a long body of flame. It winds just over the heads of the crowd from one burning enemy to the next, then climbs and goes out. |
| **Dragon Rush** | By hand | Drive your fist into the first enemy ahead and carry it 12 m through the crowd, with fire roaring out of its back. You cannot be hurt on the way. A heavy enemy or boss stops you and takes the full blow. | You shoot forward with a roar, an enemy pinned on a white arm before you and a wedge of flame blowing out of its back. Bodies are flung to both sides. A last white punch throws it off in a full cone of fire, with a freeze and a shake. |
| **Coiled Dragon** | Changes [Flame Nova](#flame-nova) | The ring does not fade. It coils around you as a dragon of fire until your next heavy blow, then goes out along the punch. | A horned dragon of flame circles you at knee height, thicker with each nova. Your next heavy blow sends it flying out over the crowd. |
| **Bellows** | Changes [Flurry](#flurry) | Each light punch on a Burning enemy counts as one more second of burning, so the heavy blow that follows throws a longer cone. | Each light punch knocks a puff of sparks out of the burning enemy. Its flames do not grow. Only the longer cone shows the gain. |
| **Sleeping Sun** | Changes [Palm Strike](#palm-strike) | The palm seals the fire inside. The enemy walks on for two seconds, glowing. Then the cone leaves on the side that faces away from you. Run around it to aim. | The flames vanish and a small ball of fire swells and beats in the enemy's chest. Then the cone of fire bursts from its back. |
| **The Dragon Turns** | Class, Epic | Where Dragon Rush would end, it turns to where you look and carries on for another 9 m. | A ring of fire bursts on the floor at the turn, the camera shakes, and the flames go on ahead of you. |
| **Without Rest** | Class, Legendary | Dragon Rush recovers 40% sooner. | No new effect. It is ready more often. |
| **One Breath** | Class, Mythic | The last punch of Dragon Rush is felt by every Burning enemy within 10 m, twelve at most. The fire leaves all their backs at once, the same way. | Open blue hands slap onto all the burning enemies at once, and a cone of fire bursts from every back in the same direction. |

### Divine Flame: Fire + Aegis

**Class:** Flame Templar. Every blow is kindling.

**Rule:** Your barrier heats up with the damage it takes, up to twice its own size. When it breaks, that heat erupts as holy fire.

**How the rule looks:** Low flames of white and gold burn around the foot of your barrier and climb as it heats up. When it breaks, a ring of the same fire runs out with a shake.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Burning Halo** | Automatic | A wide ring of fire stands on the floor around you for 6 seconds. Enemies that cross it burn. While you are inside, your barrier refills, faster for each enemy that burns on the ring. One halo at a time. | Two knee-high curtains of white and gold flame stand in a wide circle for six seconds, after an orange ring marks the start. The circle stays where it was lit when you walk off. Nothing shows your barrier refilling. |
| **White Heat** | By hand | All the heat in your barrier leaps to the point you aim at and comes down as a pillar of white fire. More heat makes it wider. The barrier stays up, but cold. With no heat the pillar is thin. | A golden streak shoots up from you, and a column of white and gold fire as tall as a house drops on the spot. An orange ring, sparks and glowing floor go with it. Wider columns shake the camera harder. Then it narrows and fades. |
| **Crown of Dawn** | Changes [Flame Nova](#flame-nova) | The ring stops at its edge and comes back to you. Each enemy it burns on the way back adds heat to your barrier. | At its edge the orange curtain turns white and gold and closes back in on you, wherever you are by then. |
| **Lantern Shields** | Changes [Guardian Shields](#guardian-shields) | A shield no longer shatters. It stores the blows it catches. After three it flies at whoever struck it last and bursts. A new one takes longer to grow. | White and gold fire lights up in the shield and grows with each blow. Then it flies at the attacker and bursts in orange fire. |
| **Sunwheel** | Changes [Shield Throw](#shield-throw) | The shield flies as a burning wheel and takes your barrier's heat along. It spills some at every enemy it strikes, and brings the rest home. | The golden shield spins flat with a rim of white and gold flame. An orange ring and sparks spill out at each enemy it strikes. |
| **Walking Sun** | Class, Epic | The pillar does not go out. For 2.5 seconds it walks through the crowd toward the thickest group. | The white column stays up and walks through the crowd for a few seconds, then thins out. |
| **Without Rest** | Class, Legendary | White Heat recovers 40% sooner. | No new effect. It is ready more often. |
| **Every Brand Burns** | Class, Mythic | A smaller pillar also comes down on each Branded enemy within 20 m, up to twelve. | Smaller, dimmer columns of white fire, twice your height, drop on every Branded enemy at the same moment, each with an orange ring and sparks. |

### Red Ice: Frost + Blood

**Class:** Frostblood Knight. You retreat over your own spikes, and the crowd bleeds itself out behind you.

**Rule:** Blood dripped by a Chilled enemy freezes into spikes that wound whoever walks over them. They last six seconds and never hurt you.

**How the rule looks:** A small cluster of deep red ice spikes, about knee high, grows where a chilled, bleeding enemy drips. It stands for six seconds, then shrinks into the floor.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Crimson Glacier** | Automatic, by merging | All spilled blood nearby erupts as red ice. It throws light enemies up, and they come down on the spikes. With no blood near, it draws some from the closest crowd first. | A wave runs outward from you and every patch of spilled blood shoots up as chest-high spikes of red ice. Light enemies fly straight up. Splashes of blood, chips of ice and small shakes go with it. Knee-high red spikes stay for six seconds. |
| **Impaler's Row** | By hand | A 10 m row of long stakes leans out in front of you, and enemies do not steer around it. The first twenty to run onto it hang there. It breaks when it is full or after five seconds. Heavy enemies break through and take three wounds. | Long stakes of deep red ice, taller than you, shoot up from the middle outward and lean away from you. Bodies hang on them and spray blood. The row then shatters with a blue ring, a burst of blood and a shake, and the bodies fly off. |
| **Red Snow** | Changes [Blizzard](#blizzard) | Red snow falls. New spikes grow under the storm, and none there melt until it ends. | The snow and the falling ice splinters turn deep red. Clusters of red ice spikes keep sprouting from the floor under the storm. |
| **Red Icicle** | Changes [Blood Lance](#blood-lance) | Its line of blood freezes at once and leaves a row of spikes across the crowd. | Clusters of red ice spikes leap up in a row right behind the flying lance, then stand knee high across the crowd for six seconds. |
| **Red Rime** | Changes [Frost Nova](#frost-nova) | Bleeding enemies it freezes grow spikes of red ice. The next enemy to run into one takes three wounds and breaks them. | Bleeding statues grow four long red spikes from the shoulders and back. They break in ice chips and blood when an enemy runs into them. |
| **Flying Stakes** | Class, Epic | When the row breaks, its stakes fly on through the crowd and open two wounds in everyone they pass. | When the row breaks, about every second stake flies on, flat and fast, as a large red shard that goes through the whole crowd. |
| **Without Rest** | Class, Legendary | Impaler's Row recovers 40% sooner. | No new effect. It is ready more often. |
| **Red Winter** | Class, Mythic | The stakes stand in a ring around you and hold fifty. When the ring breaks, all spilled blood nearby erupts as red ice. | The stakes stand in a full circle around you. When it breaks, a wave of red spikes bursts out of the spilled blood nearby. |

### Cold Steel: Frost + Blade

**Class:** Frostblade. Pass through and cut, run a short loop, and come back when they are white.

**Rule:** A cut on a Chilled normal enemy lets the cold in. Two seconds later it is Frozen and white, and the next cut kills it at any health, up to eight a second. On a Brittle enemy, a cut on its open side counts twice in the ice.

**How the rule looks:** White cracks spread over the frosted body for two seconds until it stands still as white ice. The next cut shows as a long pale line, and the body breaks into frozen limbs and lumps that bounce and roll.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Pendulum** | Automatic | A blade of ice as long as the room is high swings through the enemies ahead of you, three times, always over the same 10 m. The first swing cuts and Chills. The next finds them white. | A broad blade of pale blue ice on a rod of ice grows out of the dark high above. A low line of ice spikes on the floor marks its path. It swings through fast, dust puffs up at the lowest point, and it waits high before it swings back. |
| **The Long Silence** | By hand | One flat cut crosses a half circle 14 m deep in front of you. For a second nothing happens. Then every normal enemy it touched below 60% health falls in two and the rest are Frozen. A tough enemy takes one heavy cut and turns Brittle. | A hair of pale light runs round the half circle at hip height. Then nothing moves for a second. With a heavy ring and a shake, the nearest first, bodies fall off their legs and the rest turn to ice. |
| **Frozen Axe** | Changes [Cleave](#cleave) | An axe of ice that Chills and strikes Brittle and Frozen enemies first. It stays stuck in the floor for three seconds and cuts whoever touches it. | After the arc an axe of pale ice, as tall as a man, chops into the floor and throws splinters. It stays there, then melts away. |
| **Row of Swords** | Changes [Glacier Breaker](#glacier-breaker) | The spikes are sword blades and stand for four seconds. Enemies squeezing between them are cut and Chilled. | Flat sword blades of ice, points up, shoot out of the floor in a row in place of crystals. They stand, then sink back. |
| **Icicle Swords** | Changes [Phantom Blades](#phantom-blades) | The sword stays in its enemy for three seconds and keeps it Chilled. Run past it again to pull the sword out, which is another cut. Up to twelve swords. | A sword of pale ice stays stuck in the body and moves with it. When you pull it out, a pale line flashes and splinters fly. |
| **White Silence** | Class, Epic | Whoever The Long Silence freezes is already white. The next cut kills them. | The frozen ones are covered in white cracks at once, where they would be plain ice. |
| **A Shorter Silence** | Class, Legendary | The Long Silence recovers 40% sooner. | No effect of its own. The skill is ready sooner. |
| **The Last Winter** | Class, Mythic | The Long Silence runs the full circle, and two seconds later it returns. | The hair of light runs the whole way round you. Two seconds later it flashes again from where you stand by then. |

### Glacial Cataclysm: Frost + Force

**Class:** Rime Adept. You break the crowd like the opening shot in pool, with frozen bodies for balls.

**Rule:** A Frozen enemy pushed by Force slides across the floor without slowing. Each Frozen enemy it strikes slides too, up to 20 for one push. A slider under half health shatters at the first wall.

**How the rule looks:** Frozen enemies glide over the floor like ice statues on a pool table, drawing pale blue scratches behind them. Ice splinters fly at each knock. At a wall there is a blue ring, and weak ones break into lumps of ice and frozen limbs.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Glacier Heart** | Automatic | Presses up to eight Frozen enemies into one block of ice and shoves it at the toughest enemy. The block breaks on it, and the eight slide on in every direction. With none Frozen near, it freezes a few first. | Frozen bodies are drawn into a clump, and ragged blocks of clear ice grow around them. The lump, taller than a man, skids off in cold mist. It breaks in a blue ring with a circle of ice spikes, and the bodies slide out like a star. |
| **Sheer Ice** | By hand | The floor turns to glass in a lane 14 m long where you look. Up to 30 normal enemies on it freeze, and a second later all of them shoot down the lane. Heavy enemies turn Brittle and stand in the way. | Dark clear ice with pale cracks covers the floor in a long lane, edged with short ice spikes. Everyone on it freezes where they stand. A second later they all shoot down the lane at once, leaving pale scratches, with a shake. |
| **The Rink** | Changes [Blizzard](#blizzard) | The storm leaves smooth ice for four seconds. Enemies on it slide when Force pushes them, Frozen or not. | Where the storm has passed, round sheets of dark, glassy ice with pale cracks and a frosted rim stay on the floor, then fade out. |
| **Break Shot** | Changes [Ice Shards](#ice-shards) | One shard of each volley picks a Frozen enemy and strikes it from the side that sends it into the most others. | One larger shard swings out in a curve around a Frozen enemy and hits it from the far side. A small blue ring and splinters mark the hit, and the statue slides off into the others. |
| **Bank Shot** | Changes [Psychic Bolt](#psychic-bolt) | Bodies it sets sliding bounce off two walls before they stop. | A sliding body bounces off the wall with a small blue ring and splinters. Its pale scratch on the floor bends at each wall like a drawn angle shot. |
| **Cold Collision** | Class, Epic | Whoever a body from Sheer Ice strikes is Frozen by the blow, and slides on with it. | Whoever is struck by a sliding body turns to ice on the spot and shoots off too. The pale scratches fan out into the crowd beyond the lane. |
| **Without Rest** | Class, Legendary | Sheer Ice recovers 40% sooner. | No new effect. It is ready more often. |
| **The Great Avalanche** | Class, Mythic | The lane is three times as wide and takes up to 60 enemies. An avalanche follows them down it and buries everyone left standing. | The ice lane is as wide as a hall. A low wall of tumbling blue-white blocks and snow mist rolls down it behind the bodies, knocks everyone flat and leaves grey patches of deep snow. |

### Frozen Legion: Frost + Necromancy

**Class:** Frostgrave Summoner. Your dead wear the ice of the fallen, and whatever strikes them freezes.

**Rule:** When a Frozen enemy dies near a summon, its ice becomes a plate on that summon. The next hit breaks the plate, does no damage, and freezes whoever struck.

**How the rule looks:** A lump of blue ice tumbles from the dead enemy to a summon and closes around it as jagged crystals. When it is hit, the ice breaks into splinters and the attacker freezes.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **The Ice Opens** | Automatic | Up to eight Frozen enemies below half health split down the middle. Each dies, and a dead soldier in a plate of ice steps out and fights for eight seconds. With none to open, it freezes a few first. | Frozen enemies split down the middle, one after another. Each half tips to its own side and sinks away with splinters and a cold ring. A dark skeleton stands in the gap, wearing jagged ice. |
| **Cold Embrace** | By hand | Every summon throws its arms around the nearest enemy and freezes together with it for three seconds, up to three on a tough one. When the ice breaks, the enemy is struck hard and the summon steps out in a plate of ice. With no army, four of the dead rise to do it. | A cold ring runs out from you. Every summon rushes at an enemy with its arms out, and spikes of ice grow up around both. After a few seconds the ice bursts into splinters and the summon steps out wearing jagged ice. |
| **March in White** | Changes [Blizzard](#blizzard) | The snow hides your summons. Inside the storm only bosses can hit them, and each one that walks out wears a plate of ice. | Nothing shows that the storm protects the summons inside it. When one walks out, jagged ice closes around its body. |
| **Glacier Colossus** | Changes [Bone Colossus](#bone-colossus) | Frozen enemies it touches stick to its body, up to eight. Each takes a blow for it, then falls off and dies. | Frozen enemies stick to the giant's trunk in two rows, facing outward, still in their ice. With every blow it takes, one drops off and is thrown aside dead. |
| **Cold Muster** | Changes [Frost Nova](#frost-nova) | The ring also comes from the army. Up to eight summons in a plate of ice send out a small ring of their own, and keep the plate. | Each summon in ice sends out a smaller ring of ice spikes of its own at the same time as yours. |
| **Winter Muster** | Class, Epic | Each embrace that breaks sends out a ring of cold, which hurts and freezes the enemies around it. | Rings of small ice spikes run outward over the floor from each embrace as it breaks, and the enemies they pass freeze. |
| **Without Rest** | Class, Legendary | Cold Embrace recovers 40% sooner. | No new effect. It is ready more often. |
| **The Iron Winter** | Class, Mythic | For ten seconds after Cold Embrace it snows, and every enemy that dies Frozen gets up in its own ice and fights for you. | Snow and splinters of ice drive down all around you. Where a frozen enemy dies, a dark skeleton in jagged ice stands at once. |

### Absolute Storm: Frost + Lightning

**Class:** Rimestorm Mage. One statue is enough. Every hit moves the ice one body further.

**Rule:** When a Frozen enemy is discharged, its arc freezes the enemy it reaches. Each hit moves the ice one body further. Heavy enemies and bosses turn Brittle. At most five a second.

**How the rule looks:** The arc that leaves a Frozen enemy is thick and icy blue. Where it lands a small ring of ice spikes shoots up around the feet, splinters fly and the body freezes over.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Frozen Sky** | Automatic | Pillars of ice lift up to ten Frozen enemies into the air. Lightning passes along them, then the pillars crack and they fall on the crowd. With nobody Frozen near, it freezes three first. | Pillars of blue ice push the frozen bodies up to well above head height. Pale blue lightning drops on the first and leaps from statue to statue. Then all pillars crack at once into lumps of ice, the camera shakes and the bodies drop on the crowd. |
| **White Thread** | By hand | For four seconds a thread of white lightning steps from body to body, up to twenty, always toward where you look. Each enemy it enters is Frozen and Shocked. | White lightning flickers from your hand to the first enemy, then steps on over the heads, body after body. Each one freezes in a ring of small ice spikes. A thin white line stays hanging over the crowd along the whole way. |
| **Pinball** | Changes [Ball Lightning](#ball-lightning) | A flying ball bounces off Frozen and Brittle enemies as if they were walls, up to ten times a flight. Each bounce sets off the one it hit. | The ball bounces off a statue in a ring of sparks and knocks ice from it. A pale blue bolt shows where it flies next. |
| **Storm Fence** | Changes [Glacier Breaker](#glacier-breaker) | The spikes stay standing for three seconds, and lightning runs along the row once a second. It strikes everyone between them and sets off the Frozen. | Once a second thick gold lightning zigzags from spike to spike along the row. Between times a thin ice-blue thread hangs there. |
| **Frozen Bolt** | Changes [Lightning Bolt](#lightning-bolt) | A bolt freezes as it lands and stands for three seconds as a tree of ice. The next bolt strikes the tree, and its branches hit the six nearest enemies. At most four trees. | A jagged tree of clear ice, taller than a man, stands where the bolt landed. The next bolt shatters it, and icy lightning forks out. |
| **Back Down the Line** | Class, Epic | When White Thread ends, lightning runs back along it to your hand and sets off everyone it entered. | After a short pause thick gold lightning runs back over the heads, body by body, to your hand, with sparks and arcs at each one. |
| **Without Rest** | Class, Legendary | White Thread recovers 40% sooner. | No new effect. It is ready more often. |
| **The Absolute Storm** | Class, Mythic | For eight seconds after you cast White Thread, every Frozen enemy is Shocked as well, and the ice can move to fifteen enemies a second. | No effect of its own. Every ice statue also flickers with yellow currents, and the icy arcs come more often. |

### Frozen Dimension: Frost + Void

**Class:** Stillwalker. Take the front rank and keep running. Whoever chases you is under it when it lands.

**Rule:** A Void hit on a Frozen normal enemy knocks it out of the world. Three seconds later it falls back where it stood, still Frozen, and hurts everything it lands on. If a Brittle enemy is near, it falls on that.

**How the rule looks:** The statue vanishes in a slit of violet light and a few lumps of ice. A dark spot with an icy blue rim grows on the floor. Then the statue drops stiffly out of the air and lands with a pale ring and splinters.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **The Inverted Hall** | Automatic | The air above the thickest group opens onto the same room, upside down and deep in winter. For four seconds, ten icicles as long as pillars drop out of it, one after another, at the toughest enemies below. | A wide round hole with an icy blue rim opens high above the crowd. Frozen pillars hang down through it, and snow falls. Icicles as long as pillars drop one by one, ram into the floor in a ring of ice spikes and a shake, stand for a moment and shatter. |
| **Step Outside** | By hand | The world stops, and you walk through it alone for two seconds. You pass through enemies and cannot be hurt. When the world starts again, up to 40 normal enemies you passed through are Frozen and Corrupted, and tough ones are Brittle. | The whole view turns cold and almost loses its colour, and frost creeps in from its edges. Everything hangs still in mid move. Ice crystals grow on everyone you walk through. Then colour returns with a pale burst around you, and they stand as statues. |
| **Oubliette** | Changes [Ice Prison](#ice-prison) | Up to twelve normal enemies around the prison freeze and sink through the floor. They then fall on the prisoner one at a time, four a second. | Those around the prison ice over and sink through the floor, each inside a small violet ring. Then they drop on the prisoner one by one as statues, with pale rings and splinters. |
| **Cold Door** | Changes [Rift Portal](#rift-portal) | The far mouth stands on the floor, and enemies step out of it Frozen. Your shots come through the same mouth and hit the statues before it. | The far mouth stands upright on the floor. Enemies come out of it as statues of ice with a spray of splinters. The mouths stay violet. |
| **Snow Globe** | Changes [Spatial Collapse](#spatial-collapse) | The folded group, up to 20, is shut inside a ball of ice for three seconds. Attacks can enter it and nothing can leave. Then it breaks, and the snow inside freezes everyone within 3 m. | A ball of clear ice closes over the pile, and snow whirls inside. Glowing cracks spread over it. It bursts into lumps, white mist and a ring of ice spikes. |
| **Keeper of the Frozen Dimension** | Class, Epic | The normal enemies you walked through leave the world when it starts again, up to 25. Three seconds later they fall back into it. | Those you walked through vanish in slits of light and lumps of ice. Dark spots with icy rims mark where they drop back as statues. |
| **Quick Exit** | Class, Legendary | Step Outside recovers 40% sooner. | No effect of its own. The skill is simply ready again sooner. |
| **The Still World** | Class, Mythic | The path you walked stays behind as ice for five seconds. Whoever steps on it freezes. | A ribbon of clear, cracked ice lies on the floor along your whole path. Those who step on it ice over. |

### Spirit of Winter: Frost + Soul

**Class:** Winter Huntsman. Keep the crowd between you and the wolf.

**Rule:** A Marked enemy that dies Frozen calls a great white wolf. It hunts on the far side of the crowd, Chills and Marks all it passes, and takes the Fading. Each further one makes it stay and grow.

**How the rule looks:** A great white wolf with ice blue eyes comes out of blown snow and gallops to and fro behind the crowd. It leaps on grey enemies with open jaws and lands in a burst of ice. Well fed, it stands as tall as a house.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Howl** | Automatic | The Spirit stops and howls toward you, 14 m through the crowd between you. Fading normal enemies die. The rest are Chilled and Marked. With no Spirit, a pale one comes for the howl. | The wolf stops, lifts its head and opens its jaws with a roar. Curved walls of white cold run from it to you, growing wider and higher. Grey enemies in them drop. Without a Spirit, a see-through wolf with a blue glow comes, howls and fades. |
| **Winter Ride** | By hand | The Spirit takes you on its back. For three seconds you ride where you look, at twice your run speed. Normal enemies in the way are Frozen and cannot hurt you. Tough ones turn Brittle, and can. | The wolf bounds over the crowd to you and lands in a burst of ice, and you are lifted onto its back. It gallops where you look. Everyone it runs over turns to ice in a spray of splinters. |
| **Fetch** | Changes [Ice Shards](#ice-shards) | Shards fly through the crowd to the Spirit, which catches them and throws them back to you. With no Spirit they turn back at the end of their flight. | The shards bend toward the wolf. Its jaws snap shut with a cold glint, and they fly back to you. Without a wolf they turn round in the air. |
| **Frozen Shackles** | Changes [Soul Chains](#soul-chains) | A shackled enemy that is Frozen is an anchor. Each one slows the tough enemy on the chain by 10%, up to 50%, or 30% for a boss. | The chain of a frozen prisoner grows almost twice as thick, and ice spikes grip the floor around its feet. |
| **Snow Pack** | Changes [Spirit Spiral](#spirit-spiral) | At the end of the spiral the spirits become small white wolves. They run with the Spirit for six seconds and bite what they pass, twelve at most. | Each spirit ends in a puff of ice splinters and becomes a small white wolf that runs in a wedge beside the Spirit. |
| **White Pack** | Class, Epic | Six small white wolves run beside you on the ride, bite all they pass, and stay with the Spirit afterwards. | Six white wolves, half the size, spring up on both sides in puffs of ice and run in a wedge behind the big one with open jaws. |
| **Without Rest** | Class, Legendary | Winter Ride recovers 40% sooner. | No new effect. It is ready more often. |
| **Long Night** | Class, Mythic | Where the ride ends, the Spirit howls all round. Within 18 m every Frozen enemy breaks and the Fading die. Then it hunts on at its full size. | A wall of white cold runs out in a full circle with a roar and a hard shake. Statues in it burst into lumps, and the wolf grows huge. |

### White Crane: Frost + Ki

**Class:** Frostfist. Read the crowd for the next white body, and cross the room on them.

**Rule:** Jump into a Frozen or Brittle enemy to kick off it: a heavy blow, and you fly up to 8 m where you look. Come down on another and you kick again, six times in a row at most. Then stay on the floor for two seconds.

**How the rule looks:** Two small wings of ice open on your back and beat while you fly. Each kick bursts in a frosty ring with splinters of ice, a white flash and a thud.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Snow Crane** | Automatic | A crane of ice glides 16 m where you look. The tips of its wings freeze up to 14 enemies, by turns left and right, each within one kick of the next. | A crane of clear ice crystals, with wings wider than a car is long, glides just over the crowd and beats its wings. Below its tips enemies turn to ice, left and right by turns, in splinters and small spikes. It climbs away and breaks into chips. |
| **Falling Crane** | By hand | Rise straight up and hang for a moment, then dive foot first where you look, up to 12 m away. Frozen enemies within 5 m take a heavy blow. The others freeze for two seconds. Your count of six kicks starts again. | Wings of ice open on your back and you shoot straight up in a frosty ring. You hang for a moment, a blue streak marks the way, then you drop. Two circles of ice spikes burst from the floor with cold mist, rings, a freeze and a shake. |
| **The Perch** | Changes [Ice Prison](#ice-prison) | The bars grow into a pillar. Land on top and stand there for two seconds, out of reach, while your punches hit the prisoner. Then it cracks, and leaping off it is not counted as a kick. | Six columns of ice shoot up around the prisoner with a flat slab on top, higher than a man. At the end it all cracks. |
| **White Feathers** | Changes [Ice Shards](#ice-shards) | Each kick off an enemy also throws a fan of shards at those below. | Each kick also throws a fan of ice shards down and ahead of you into the crowd below. |
| **Frozen Road** | Changes [Ki Wave](#ki-wave) | The wave freezes up to ten enemies standing, one every 3 m along its path. The rest are knocked down. It rolls 6 m further. | Every few steps along the wave one enemy stays upright as a statue of ice, with a spike beside it, while others fall. |
| **Never Down** | Class, Epic | Falling Crane does not end on the floor. If a Frozen enemy is there, the dive kicks off it and the chain runs on. | The spikes still burst up, but you bounce straight off a frozen enemy in a spray of ice and fly on with open wings. |
| **Without Rest** | Class, Legendary | Falling Crane recovers 40% sooner. | No new effect. It is ready more often. |
| **The Road Makes Itself** | Class, Mythic | Each kick freezes up to three enemies ahead of you, one behind the other the way you fly. | With each kick up to three enemies in a line ahead of you turn to statues, with ice crystals at their feet and backs. |

### Hollow Ice: Frost + Aegis

**Class:** Frostguard. They are still hitting the place where you were.

**Rule:** When your barrier breaks, it freezes into a hollow shell where you stood, for 3 seconds. Up to 20 normal enemies near go on striking the shell, and each one that does is Frozen to it. It shatters when your attack hits it, or when its time is up, and hurts all who are stuck.

**How the rule looks:** Your broken barrier becomes an empty, see-through figure of you in pale blue ice. Enemies crowd it and freeze. It trembles, then shatters into lumps with a blue ring and a shake.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Winter Guard** | Automatic | Five empty suits of ice armor stand up in a row between you and the crowd. Each grabs the first enemy to reach it and freezes with it. Two seconds later the pair shatters. A heavy enemy turns Brittle and is not held. | Five suits of jagged ice armor with horned helms rise in a slightly curved row, arms reaching out. Each turns to the enemy it grabs and glows while both are frozen, then bursts into lumps with a blue ring. Unused suits sink into mist. |
| **Shell Game** | By hand | Four hollow shells of you appear in a ring where you aim. For 3 seconds up to 40 normal enemies near turn on them instead and freeze to them. Then all four shatter. Your barrier is untouched. | Four see-through ice figures of you rise in a ring. Enemies turn away from you, crowd around them and freeze against them. The figures tremble, then all shatter at once with blue rings and a shake. |
| **Shared Sentence** | Changes [Ice Prison](#ice-prison) | The prisoner's ice also stores every answer your barrier gives, wherever you are. | Each time your barrier answers a blow, a golden streak flies from you to the prisoner. Splinters spray off its ice and the cracks spread. |
| **Icicle Fringe** | Changes [Ice Shards](#ice-shards) | Shards wait on your barrier, up to twelve. Each blow fires three of them through the attacker and into those behind. While you are Broken they fly at the nearest enemy as usual. | Up to twelve shards circle you slowly on the edge of the barrier, points outward. A blow sends three at the attacker. |
| **Frozen Likeness** | Changes [Mirror Ward](#mirror-ward) | Reflections are made of ice and stay standing where their charge ends, up to eight. The next blow the mirror catches sends them all charging again, once. | Reflections are pale blue ice and stop mid stride, spikes at their feet. Later a blue ring flashes under each and they charge again. |
| **Flying Splinters** | Class, Epic | Every shell that shatters throws eight long splinters outward. They go through everyone and leave them Chilled. | Each breaking figure throws eight extra long shards of ice outward in a circle through the crowd. |
| **Without Rest** | Class, Legendary | Shell Game recovers 40% sooner. | No new effect. It is ready more often. |
| **The Empty King** | Class, Mythic | A fifth shell stands in the middle, twice as tall and crowned. When it shatters, everyone within 8 m is hurt and Frozen. | A fifth ice figure stands in the middle, twice as tall, crowned with spikes. It breaks in two circles of spikes and a blue ring. |

### Crimson Edge: Blood + Blade

**Class:** Crimson Duelist. The blood from every cut becomes the next blade.

**Rule:** When a cut kills, the blood it throws hangs in the air for a moment. Then it flies as needles at the nearest enemies and wounds them. At most 40 needles fly at once, and the enemies they kill throw none.

**How the rule looks:** Thin glowing red needles burst out of the dead body, slow down and hang in the air. Then they shoot point first at enemies and end in a small spray of blood. The floor below is left wet.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Guillotine** | Automatic | The spilled blood nearby rises into one huge blade and drops on the toughest enemy. More blood makes a bigger blade that hits harder. It always finds an opening in heavy armor. | Blood streams up from the wet floor and forms a huge dark red blade over the target, with a ragged, dripping top and a bright slanted edge. It drops in a blink. Blood and dust burst up, the camera shakes, and it melts into a strip of blood. |
| **Red Draw** | By hand | Hold back one great cut for two seconds. Needles made in that time gather on the blade. Then it sweeps the way you face: 6 m long with no needles, 20 m with all forty. | A blade of blood with a bright edge is held back behind your right side, in a red glow. Needles line up around it and it grows. Then it sweeps from right to left in two bright red arcs, with sprays of blood, a short freeze and a shake. |
| **Blood Blades** | Changes [Blade Orbit](#blade-orbit) | Each enemy the circle kills adds a blade of its blood to the circle for five seconds, up to six. They open wounds. | A glowing red sword with a red trail joins the steel ones in the circle. In the end it falls as a spray and stains the floor. |
| **Thousand Needles** | Changes [Blood Lance](#blood-lance) | At the end of its flight the lance bursts into eight needles, which fly at the nearest enemies. | Where the lance ends it bursts in a spray of blood, and eight red needles scatter, hang for a blink and shoot off. |
| **Red Crescent** | Changes [Severing Slash](#severing-slash) | The wave is made of blood. It grows wider with every body it slices, up to three times as wide. | The crescent is bright red with dark red streaks behind it, and it spreads with each body it slices. |
| **Standing Blood** | Class, Epic | When you hold back Red Draw, the spilled blood within 8 m rises onto the blade as well, up to twenty needles of it. | Red needles rise from the blood on the floor around you and fly onto the blade. The floor they leave is dry. |
| **Without Rest** | Class, Legendary | Red Draw recovers 40% sooner. | No new effect. It is ready more often. |
| **The Red Severance** | Class, Mythic | Red Draw goes all the way round you. Every normal enemy that lives through it loses a leg. | The blade and its red arcs go the whole way round you. Legs fly off and the survivors crawl. |

### Bloodgrip: Blood + Force

**Class:** Blood Puppeteer. Their blood obeys you, and their bodies with it.

**Rule:** When Force hits a Bleeding enemy, that enemy is yanked into the nearest other Bleeding one. Both are hurt, and both then carry the wounds of the two together. An enemy is yanked once every two seconds. Bosses are not moved: light enemies are yanked into them.

**How the rule looks:** A taut, trembling red string snaps tight between two bleeding enemies, and one flies along it into the other. Both fall in a splash of blood that stays wet on the floor.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Marionette** | Automatic | Seizes the toughest heavy enemy near for five seconds and makes it fight for you. Its blows wound and throw. With nothing heavy near, it takes a normal one. | A red tendril leaps from you to a big enemy, and four thin red strings from high above hold its hands and shoulders. It hangs just off the floor, jerks along and throws its whole body into each blow. At the end it drops in a splash of blood. |
| **Curtain Call** | By hand | Lifts up to forty Bleeding enemies in view on strings, left half and right half, and claps them together on the line you aim at. Each pair adds its wounds together. With nothing Bleeding it takes the twelve nearest. | Bleeding enemies rise above head height on red strings from the ceiling and draw apart into two halves. Then both halves slam together along your line, pair by pair, in bursts of blood that wet the floor. The camera shakes. |
| **Beating Heart** | Changes [Gravity Well](#gravity-well) | The well pulses like a heart. Each beat opens a wound in everything it holds. | A glossy red heart as tall as a child hangs over the gold spiral. At each beat it swells with red light, a splash of blood runs over the floor and red strings flick to it from the bodies. |
| **Implode** | Changes [Hemorrhage](#hemorrhage) | The target is crushed inward and drags up to twelve neighbors with it. | A red mist opens around the target. Up to twelve neighbors are dragged in on red strings within a blink and pile up on it, and then it bursts in a wide splash of blood. |
| **Red Strings** | Changes [Telekinetic Grasp](#telekinetic-grasp) | Grabs a whole string of Bleeding enemies, up to eight, and whips it through the crowd. With fewer than three Bleeding near, it throws as before. | Up to eight bleeding bodies are threaded on one red string from your hand, like beads. The line cracks around in a wide arc like a whip, knocking the crowd aside, then all of them fly on. |
| **Encore** | Class, Epic | A second after Curtain Call, those who are still alive are lifted and clapped together again. | After a short pause the survivors go up on their red strings again and are slammed together a second time, in new blood. |
| **Without Rest** | Class, Legendary | Curtain Call recovers 40% sooner. | No new effect. It is ready more often. |
| **Tyrant of Flesh** | Class, Mythic | Curtain Call also puts strings on the three toughest heavy enemies in view. They fight for you for five seconds. | While the crowd is clapped together, up to three big enemies jerk about on four red strings each and beat those around them. |

### Bloodbound: Blood + Necromancy

**Class:** Bloodbinder. Your army bleeds so that you do not have to.

**Rule:** Red threads tie you to the army. A third of the damage you take goes to your summons instead. When Souls run out, summons are raised with your health.

**How the rule looks:** Thin, sagging threads of dark red run from your chest to every summon. When you are hit, the threads of those who bear it snap tight and bright, and a bead of blood runs along them.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Abomination** | Automatic | Stitches a giant from spilled blood and bodies. Its blows open wounds. It grows with every kill, up to twice its size, and falls apart after 20 seconds. | Strings of blood run together and a raw, wet giant climbs out, with extra arms, heads and chests sewn onto it. Its blows splash blood. It grows new limbs, leaves a bloody trail, and at the end bursts into limbs and red mist. |
| **Close Ranks** | By hand | The threads pull the whole army into a ring around you for five seconds. It moves with you and takes all of your damage. Then the survivors charge outward. With no army, three thralls rise. | Strings of blood snap from you to every summon and a red splash pushes the crowd back. The army stands in a ring around you, linked by bright red threads. Then it charges outward in a burst of blood, leaving dark red copies behind. |
| **Flesh Colossus** | Changes [Bone Colossus](#bone-colossus) | It drinks spilled blood to heal itself, and wades to the nearest blood when it is hurt. | The giant is soaked in dark, wet blood with a red fire in its chest. Strings of blood run up from the floor into it while it drinks, and it swells a little. |
| **Red Grave** | Changes [Crimson Pool](#crimson-pool) | For every ten enemies that die in your pools, a warrior climbs out and joins the army, up to 36 standing. | Each enemy that dies there sends a string of blood down into the pool. Then strings run to the middle, blood splashes up and a skeleton red from head to foot climbs out. |
| **Blood Thralls** | Changes [Raise Dead](#raise-dead) | Warriors are soaked in blood. Every strike opens a wound, and every kill heals you. | The skeletons are soaked in running blood, with red eyes. When one kills, a drop of blood flies from the victim to you. |
| **Woven Flesh** | Class, Epic | A summon that falls while the ranks are closed is sewn together again with spilled blood from inside the ring. Once each. | Three strings of blood run from the floor to the fallen summon, a red splash spreads beneath it, and it climbs out again on the same spot. |
| **Without Rest** | Class, Legendary | Close Ranks recovers 40% sooner. | No new effect. It is ready more often. |
| **The Red Host** | Class, Mythic | Enemies killed by the charge of Close Ranks get up as Blood Thralls for eight seconds, twelve at most. | A splash of blood spreads where an enemy died in the charge, and a skeleton soaked in blood climbs out with red light in its eyes. |

### Live Blood: Blood + Lightning

**Class:** Storm Sanguinist. Bleed them over one patch of floor. Then become the current in it.

**Rule:** Lightning that strikes an enemy standing in spilled blood strikes every enemy standing in blood within 8 m, up to twelve. What the blood carries is not carried again.

**How the rule looks:** Red lightning runs low over the wet floor from the one that was struck to every other enemy in blood, and a small gold bolt climbs up each body.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Heartstopper** | Automatic | Stops the heart of the toughest enemy near. It stands rigid for two seconds, then its wounds burst and shock everyone around. A heavy enemy or a boss walks at half speed instead. | A red bolt links you to the enemy, and a glossy red heart appears over its head. It beats slower and slower while small bolts run into the twitching body. Then it swells and bursts: blood sprays, red streams reach those around, and a gold ring crackles over the floor. |
| **Bloodstream** | By hand | Turn to lightning and race along the spilled blood you aim down, up to 25 m, striking every enemy on the way. Nothing can hurt you. With no blood underfoot it is a 6 m leap. | You vanish in a splash of blood and sparks. A thick gold bolt races along the trail of blood with red lightning on the floor below it, and sparks fly from everyone on the way. You step out in a gold ring with a flash and a shake. |
| **Copper Lance** | Changes [Blood Lance](#blood-lance) | The lance leaves a line of blood and stands for four seconds where it stops. Lightning you fire within 8 m strikes it first and runs down the line. | The dark red lance stands slanted in the floor. When lightning hits it, a red bolt runs down the shaft and along its blood. |
| **Red Conductor** | Changes [Chain Lightning](#chain-lightning) | The chain runs along the blood on the floor. While it has blood to follow, distance does not stop it, up to twenty enemies. | Between bodies that stand in blood, the chain drops to the floor and runs through the puddles as red lightning. |
| **Twitching Pool** | Changes [Crimson Pool](#crimson-pool) | Each time lightning strikes in the pool, everything in it jerks toward the middle. The pool counts as spilled blood. | With each strike red bolts run from the rim of the pool to its middle, and every body in it jerks and slides inward. |
| **Live Wire** | Class, Epic | The way you took with Bloodstream stays live for four seconds. Whoever stands in it is struck once a second. | Once a second thick gold lightning flashes along your way, close to the floor. Between times a thin red thread lies over the wet blood. |
| **Without Rest** | Class, Legendary | Bloodstream recovers 40% sooner. | No new effect. It is ready more often. |
| **The Living Current** | Class, Mythic | Where Bloodstream ends, lightning leaps out of all spilled blood within 12 m. It strikes up to thirty enemies standing in it and throws them into the air. | Blood splashes out around you, and tall red bolts shoot up under each enemy in blood. Bodies fly up and the camera shakes. |

### Open Vein: Blood + Void

**Class:** Riftblood Occultist. Wound somebody far away. Then throw the front rank out of them.

**Rule:** A Blood or Void attack that hits an enemy with five wounds also comes out of the furthest other one within 20 m. Each attack does this once, and what comes out goes into no other wound.

**How the rule looks:** A red tear with a black inside opens on the enemy that was hit, and a larger one on an enemy far away. Blood sprays from it. The attack itself is not seen coming out.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Heart of the Abyss** | Automatic | A black heart hangs over the thickest group for six seconds. With each beat it opens a wound in up to twenty Bleeding enemies across the room, and starts a few beneath it. | A wet black heart with a red sheen hangs above the crowd, over a dark swirl on the floor. With each beat it clenches and swells, strings of blood jump to bodies across the room, and a violet ring runs out below. It ends in a red splash. |
| **Exit Wound** | By hand | Drags up to thirty light enemies near you into a red tear and throws them out of the most wounded enemy in view. Each body hurts it. With nobody wounded they fall down 10 m away. | A red tear taller than you opens before you and the bodies around you slide into it. It swallows them with a red splash and a shake. They tumble out of a second tear on the wounded enemy, one after another, in all directions, with blood spraying. |
| **Burrowers** | Changes [Leech Swarm](#leech-swarm) | The leeches crawl into their host and come out of the furthest Bleeding enemy. Then they bite their way home across the whole crowd. | The leech shrinks into its host and a red tear opens there. A second tear opens on an enemy far off, and the leech shoots out in a spray of blood. |
| **Red Cell** | Changes [Rift Prison](#rift-prison) | Each second the rift pulls in the most wounded enemy in view, up to eight. It must have five wounds. Heavy enemies and bosses are not pulled. | The dark rift has a red edge, not a violet one. Each second a red tear takes a wounded enemy and another tear inside sets it down. |
| **Vein Runner** | Changes [Void Orb](#void-orb) | The orb goes into a Bleeding enemy it touches and comes out of the furthest other one, up to four times. Then it implodes. It does not use the rule of Open Vein. | The black orb slips into a Bleeding body through a red tear and comes out of another far away. Both ends get a red ring and fresh blood. |
| **Both Ends Open** | Class, Epic | The red tear of Exit Wound stays open for four seconds. Up to 15 more normal enemies that run into it are thrown out of the same wound. | Both red tears stay open. Enemies that run into the near one vanish with a small red ring and tumble out of the far one. |
| **Without Rest** | Class, Legendary | Exit Wound recovers 40% sooner. | No new effect. It is ready more often. |
| **The Wound in the World** | Class, Mythic | For eight seconds after Exit Wound every wound is a door: one is enough for Open Vein, and an attack that goes in comes out of three enemies at once. | With a blast and a shake, a red tear as wide as a house opens high in the air ahead of you. It drips blood, then closes like an eye. |

### Soul Reaver: Blood + Soul

**Class:** Soul Reaver. Drink until you overflow. Then pour it all out at once.

**Rule:** Healing above full health becomes Souls. When a Blood ability asks for health you cannot spare, Souls pay for it.

**How the rule looks:** At full health, a drop of blood rises into you and a small pale green ring opens at your feet. When Souls pay a price, a pale ring closes in and three threads of light twist out of you.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Sunder** | Automatic | Tears the soul of the toughest enemy near out of its body. Both stand there for five seconds, and what hurts the soul hurts the body. A boss walks at half speed instead. | A see-through pale green body is dragged out of the enemy with a red splash. It shivers beside the rigid flesh, tied to it by a chain of light. Blood sprays from the body when the soul is hurt. At the end the soul snaps back with a flash. |
| **The Spilled Cup** | By hand | Spends up to 30 Souls and pours them forward as a red flood. More Souls make it wider. The life it drains flows back to you, worth up to half of the Souls spent. | Pale threads fan out ahead of you. Then a curling wave of dark blood as high as a man, with a pale green glow on its crest, rolls through the crowd. Drops fly back from it into your chest, and the floor stays wet behind it. |
| **Wraith Leeches** | Changes [Leech Swarm](#leech-swarm) | The leeches turn to wraiths. They hunt half again as far, through walls, and each one that comes home brings a Soul. | Each leech is wrapped in pale green veils that drag behind it like a tail. When one comes home, a small pale ring opens at your feet. |
| **Feast of Two Cups** | Changes [Soul Devour](#soul-devour) | Each body you devour bursts and wounds those beside it. The blood flows to you and heals you. | The devoured bodies burst in red splashes and leave fresh pools. A row of fat drops flies to your chest beside the pale threads. |
| **Reaver's Kiss** | Changes [Soul Drain](#soul-drain) | Each drain also opens a wound, and hurts 12% more for each wound that is open. | With each drain a string of blood flashes along the pale thread and a drop flies down it into your chest. The victim grows redder each time. |
| **Ebb** | Class, Epic | The flood turns where it ends and runs back to you. It hits everyone again and drags them along. | Where the wave should collapse it splashes, turns round and rolls back at you faster, with light enemies swept along in front. |
| **Without Rest** | Class, Legendary | The Spilled Cup recovers 40% sooner. | No new effect. It is ready more often. |
| **The Bottomless Cup** | Class, Mythic | Where the flood ends, a whirlpool stays for four seconds. It drags the crowd in and drinks the Fading. Each one heals you. | A wide pool of dark blood spins fast like a drain. Pale green wisps sink in its middle, bodies are dragged in, and drops fly to you from each. |

### Heartbeat: Blood + Ki

**Class:** Crimson Fist. Stay hurt and stay close. Step in for the beat, and out between beats.

**Rule:** Your heart beats aloud. Each beat wounds up to 15 enemies within 3 m. It beats every 1.5 seconds at full health, and every half second at 30% health or less.

**How the rule looks:** With a dull thump a torn ring of dark blood splashes out over the floor around you and a red light flares on your chest. The lower your health, the faster it comes.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Hundred Pulse** | Automatic | Ten beats at once, each wider than the last, out to 8 m. The closer an enemy stands, the more of them it feels. | Red mist puffs up at your feet and ten rings of blood splash out in half a second, each wider than the last, until the floor around you is one red ripple. The thuds come like a drumroll and the camera shakes. |
| **Second Heart** | By hand | Punch the toughest enemy within 6 m. For six seconds its heart beats in time with yours, and every beat comes from both of you. Enemies between the two are hit twice. | A white arm lands with a spray of blood. A wet red heart, bigger than a head, then floats over the enemy. At each beat it squeezes and glows, rings of blood splash out around you both, and a string of blood snaps tight between you. |
| **Double Beat** | Changes [Blood Rite](#blood-rite) | The ring stops at its edge for a moment, then rushes back in. It hits those who ran in behind it. | The ring stops as a wet red hoop that trembles at shin height, then snaps back to the middle in a splash of blood. |
| **Racing Fists** | Changes [Flurry](#flurry) | Every beat of your heart turns the next punch into a heavy blow. | Right after a heartbeat a string of blood shoots from your chest to the enemy, and the punch that follows is the big white one. |
| **Drumroll** | Changes [Spirit Fists](#spirit-fists) | The fists wait in a circle around you, up to eight. Each beat of your heart sends one out, twice as strong. | Up to eight blue fists circle you slowly at chest height, pointing outward. They swell at each heartbeat, and one of them flies off. |
| **Passed On** | Class, Epic | When the enemy with the second heart dies, its heart leaps into the toughest enemy within 9 m, and beats at once as it lands. | The heart leaps in an arc from the dead body to the next enemy, along a string of blood, and beats as it arrives. |
| **Without Rest** | Class, Legendary | Second Heart recovers 40% sooner. | No new effect. It is ready more often. |
| **The Last Heartbeat** | Class, Mythic | When Second Heart ends, both hearts beat one last time, 9 m wide. Every wound it reaches bursts. | Two very wide rings of blood burst from you and from the heart, with spray, red light, a freeze and a strong shake. |

### Martyr: Blood + Aegis

**Class:** Blood Templar. Bleed first. Then let them break themselves on you.

**Rule:** Health you pay for Blood abilities becomes barrier, up to 10% of the full barrier a second. When your barrier breaks, it wounds everyone within 5 m, at most once every 4 seconds.

**How the rule looks:** A golden shield flashes in front of you when paid health becomes barrier. When the barrier breaks, strings of blood lash out to nearby enemies and a red ring runs out through the golden splinters.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Martyr's Ring** | Automatic | When five enemies are close and your barrier is up, you stand fast for half a second and take every blow into the barrier. It cannot break in that time. Everyone who struck it is wounded. A jump ends it. | A low ring of dark red thorns snaps up around your feet with a red splash, points leaning outward, while blows light up your barrier. Then strings of blood lash everyone who struck you, blood sprays from them, and the thorns flatten and vanish. |
| **Crown of Thorns** | By hand | Pays a quarter of your health. For 5 seconds thorns of blood grow from your barrier. Light enemies that touch them stick, up to twelve, and each takes one blow for you. At the end they fall and their wounds burst. | Long, dark red thorns shoot out around your waist and slowly turn. Enemies that touch them hang there in front and at your sides, feet off the floor. Each blow knocks one loose in a spray of blood. At the end the rest burst and fall. |
| **Penitent Rite** | Changes [Blood Rite](#blood-rite) | The ring starts at the edge of your barrier, so it reaches further. If the barrier breaks within 2 seconds, the ring goes out again, once. | The same red ring, about a meter wider and still drawn from your feet. If the barrier breaks, an equal ring runs out among the golden splinters. |
| **Font of Blood** | Changes [Crimson Pool](#crimson-pool) | While you stand in the pool it takes 2 health a second and turns it into barrier. It stops at 30% health, or when your barrier has no room. | While you stand in the pool, thin strings of blood climb from its surface to your waist about three times a second. |
| **Weeping Shields** | Changes [Guardian Shields](#guardian-shields) | A shield that catches a blow bleeds until it has grown back. You leave a trail of spilled blood behind you. | A thin string of blood runs down from the empty place where the shield was and leaves a wet red trail that circles you. |
| **Hurled Back** | Class, Epic | A body that takes a blow for you is torn off the crown and hurled at whoever struck. | The body that took the blow does not drop. It flies off the thorns in a tumbling arc and crashes into the enemy that struck. |
| **Without Rest** | Class, Legendary | Crown of Thorns recovers 40% sooner. | No new effect. It is ready more often. |
| **Hedge of Thorns** | Class, Mythic | When the crown ends, a hedge of thorns breaks out of the floor around you and runs outward for 11 m. It throws light enemies and bursts every wound it touches. | Rows of dark red thorns, waist high, break through the floor in a circle that rolls away from you. Bodies fly and burst, and the thorns sink back. |

### Sword Dominion: Blade + Force

**Class:** Sword Emperor. Swords obey without a hand on them, and every thrown body is a blade.

**Rule:** A thrown body slices what it flies through and what it lands on, up to six enemies. Orbiting blades fly to an open well, cut what it holds twice as fast, and return.

**How the rule looks:** A thin streak of pale steel follows each thrown body, and a pale slash flashes on everyone it passes. When a well is open, the circling swords leave you and circle the well.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Heaven Sword** | Automatic | A sword 10 m long hangs over you for eight seconds. It rises when you jump and falls edge first in front of you when you land, up to four times. It breaks marked walls. | A dark steel sword as long as a house, with a golden sheen, hangs across the air above you. A golden line on the floor shows where it will fall. When you land it slams down edge first with dust, sparks, a great pale arc and a hard shake. |
| **Ten Thousand Swords** | By hand | Forty swords rise behind you and fly as one flock for four seconds. The flock goes wherever you look. | Forty steel swords rise in a fan behind your back in a warm light. They stream off as one flock, winding round each other, each with a thin golden streak. They turn wherever you look and shrink to nothing at the end. |
| **Hovering Court** | Changes [Blade Orbit](#blade-orbit) | The blades stop circling. They hang at your shoulders and fly one after another at any enemy that lies on the floor, then return. They still answer an open well. | The swords hang in two fans at your shoulders, bobbing softly. One after another they shoot at fallen enemies and glide back. |
| **Thresher** | Changes [Gravity Well](#gravity-well) | The well turns. Everything light inside is swung around the middle, through the swords that wait there. | Long steel swords stand in the well like the spokes of a wheel. Floating bodies are swung through them with pale slashes and blood. |
| **Spinning Throw** | Changes [Telekinetic Grasp](#telekinetic-grasp) | Bodies are thrown flat and spinning, so each cuts a path 3 m wide. | The body lies flat in the air and spins like a saw, with two pale arcs of steel whirling around it. |
| **Second Flock** | Class, Epic | Ten Thousand Swords lasts two seconds longer, and its swords pin what they kill to the walls. | A body killed near a wall is carried back by a sword and nailed there through the chest, with sparks. Its limbs hang down. |
| **Without Rest** | Class, Legendary | Ten Thousand Swords recovers 40% sooner. | No new effect. It is ready more often. |
| **The Sword Throne** | Class, Mythic | When Ten Thousand Swords ends, the swords stay in the floor where they fell. Your next Blade ability calls them all back through the crowd. | The swords drop and stand crooked in the floor. At your next Blade ability they pull loose and fly to you with golden streaks. |

### Deathblade: Blade + Necromancy

**Class:** Deathblade. One cut, and the dead around you make the same cut.

**Rule:** Warriors carry spectral blades, and their kills slice. When a Blade ability cuts, the three nearest summons make the same cut from where they stand. A normal enemy cut from two sides within half a second loses its next limb.

**How the rule looks:** Each warrior holds a see-through sword of violet light. When you cut, the nearest summons swing too, and long violet lines flash from where they stand. A limb taken this way flies off under a violet cross.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Field of Swords** | Automatic | Eight swords stab into the floor in a wide ring around the thickest group. When you cut, dead hands reach up and swing every sword inward. Each swings twice. | Eight large swords of dark iron drop point first in a ring, one after the other, with sparks. When you cut, skeleton hands reach up, the swords swing over the top and chop inward in violet lines. After the second swing they sink. |
| **As One** | By hand | One long cut the way you look. Every summon standing makes the same cut at the same instant. With no army, four of the dead rise to swing. | You and every summon raise an arm together. Then a long cut flashes forward from you, and a violet line beside it from each of the dead, all the same way. Time stops for an instant, light glints and the camera shakes. |
| **Two Executioners** | Changes [Cleave](#cleave) | The summon opposite you steps up and strikes the same target with you. A heavy enemy or boss loses the armor on both sides in one blow. | A summon dashes to the far side of the target, leaving dark copies of itself behind. It chops down opposite you with its own arc and a slanted violet line. |
| **Crossing Swords** | Changes [Cross Slash](#cross-slash) | Two warriors dash through the group along the two cuts and stay on the far side, behind the crowd. | Two warriors race through the crowd along the lines of the cross, leaving dark copies behind. A violet line draws itself along each path, and they stop and turn on the far side. |
| **Blade in the Back** | Changes [Shadow Assassin](#shadow-assassin) | After its stab the assassin stays behind the target for two seconds and copies your cuts from there. | The smoke figure does not sink away. It stays on the far side of the target, moves round as you move, and strikes with a violet line and cross when you cut. |
| **Answering Cut** | Class, Epic | As One is followed a second later by the same cut in the opposite direction. | The same violet lines flash back from the far end a second later. Dark shadows of skeletons stand there for a moment and strike. |
| **Without Rest** | Class, Legendary | As One recovers 40% sooner. | No new effect. It is ready more often. |
| **A Thousand Silent Blades** | Class, Mythic | As One also raises every open grave to swing, and each of the dead cuts twice as far. | A dark skeleton claws out of every open grave in time for the cut, and the violet lines of the dead are twice as long. |

### Storm Edge: Blade + Lightning

**Class:** Thunder Executioner. Throw your sword into the worst of them and arrive with it.

**Rule:** A cut on a Shocked enemy repeats at the end of its arc: whoever the arc reaches is cut the same way, at 60% strength. It takes limbs and armor.

**How the rule looks:** A jagged, almost white bolt jumps from the enemy you cut to the next one. In the same moment a pale slash falls across that one, and limbs or armor fly.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Returning Thunder** | Automatic | A blade of lightning falls on the furthest enemy in reach and cuts its way back to you, body to body. Each is cut from behind. Run, and you bend its path. | A yellow bolt from the sky strikes the furthest enemy and burns the floor. A long pale sword with a yellow glow darts from body to body toward you, trailing jagged lightning. Each body gets a pale slash and sparks. It ends beside you in a yellow ring. |
| **Follow the Blade** | By hand | Throw your sword where you aim, up to 18 m. It sticks in the first tough enemy, or in the floor under the thickest group, and shocks everyone within 5 m. Half a second later you arrive as lightning and cut them all. Nothing can hurt you on the way. | A long glowing sword flies out trailing lightning and sticks at a slant. A thick bolt hits it and the floor around it crackles. You vanish in sparks and arrive along a broad bolt in three long crossing slashes, with a yellow ring, a shake and a short freeze. |
| **Thunder Verdict** | Changes [Cleave](#cleave) | The blade stays in its target for two seconds. Each time lightning strikes that enemy, the blade is driven in again, up to four times. | A long glowing sword stays stuck in the target. With each lightning strike a short bolt hits it, it sinks deeper, and sparks burst out. |
| **Dead Queue** | Changes [Cross Slash](#cross-slash) | The cross hangs there for four seconds. The first enemy to walk into the crossing is cut, and the cut runs back through those lined up behind it, up to five. | The cross hangs in the air. When someone steps in, a thick pale line with a white bolt jumps back from body to body. |
| **Swordfall** | Changes [Lightning Bolt](#lightning-bolt) | Each bolt is a falling sword. It cuts, then stands in the floor for four seconds, up to eight at once. Run past one and it flies at the closest enemy behind you. | A glowing sword falls with each bolt and stands crooked in the floor. When you run past, it shoots off behind you, trailing lightning. |
| **Heaven's Verdict** | Class, Epic | Six swords fall in a ring around the place where you arrive and stand there. Run out through them and they fly at whoever is behind you. | Six glowing swords drop in a ring around you and stand crooked in the floor. As you run past, each shoots off behind you, trailing lightning. |
| **The Blade Returns** | Class, Legendary | Follow the Blade recovers 40% sooner. | No effect of its own. The skill is ready sooner. |
| **The Edge of the Storm** | Class, Mythic | The sword throws itself on at the next tough enemy within 14 m, twice, and you follow it each time. | As soon as you land, the sword leaves again with its trail of lightning, another bolt strikes, and you flash after it. This happens twice. |

### World Cut: Blade + Void

**Class:** Riftblade. Cut the room in two and let them fall between the halves.

**Rule:** When one cut hits three Corrupted enemies, it cuts the room as well. A black line opens along the cut, the crowd on its left slides forward and the crowd on its right slides back. Whoever stands on the line is cut again. Once every 4 seconds.

**How the rule looks:** A black line with violet edges tears open along the floor, with a black crack standing over it for a blink. Pale streaks show the crowd sliding both ways. The camera shakes and the line closes like a zip.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **The Open Armory** | Automatic | Twelve tears open behind you and a sword flies out of each, at twelve different enemies. Normal ones are pinned to the floor for a second. Then every sword is pulled straight back to you, through whoever stands between. | Twelve small dark tears with violet rims open in an arch behind you, and a steel sword grows out of each. They shoot off one after another and stand steeply in the enemies they pin. A second later they are pulled straight back to you and end in small glints. |
| **The Divide** | By hand | One cut, 20 m straight ahead, splits the room. A black gap 3 m wide stays open for two seconds. Up to 40 normal enemies drop or run into it and hang there. Then it slams shut and cuts them in two. Heavy enemies and bosses stop at its edge and are cut as it closes. | A long pale line flashes ahead of you and a wide black gap with violet edges opens on the floor. Enemies hang tilted in it, sunk to the waist or deeper. It slams shut with dust, a blast and a hard shake, and bodies are cut off their legs. |
| **Two Circles** | Changes [Blade Orbit](#blade-orbit) | Each blade makes half a turn around you, vanishes, makes half a turn around the toughest enemy within 15 m and comes back. | A thin upright slit of violet light flashes where each sword vanishes at your side, and another where it appears beside the tough enemy. |
| **From Both Sides** | Changes [Severing Slash](#severing-slash) | As a wave leaves you, a second one at half strength comes out of a tear behind the crowd and flies home. They meet in the middle. | An upright dark tear with a violet rim opens behind the crowd. A second crescent of the same size comes out and flies toward you. |
| **Single File** | Changes [Spatial Collapse](#spatial-collapse) | The group is folded into a line that points at you, not onto a point. It holds for a second, and every cut that lands on one of them lands on all of them. | The group snaps into a line that points at you, with small violet rings closing on it. Each shared cut flashes as one long pale line. |
| **Crumbling Edge** | Class, Epic | While the gap is open, the floor within 5 m of it slides toward it and takes the normal enemies on it along. | No effect of its own. The floor looks the same and nothing breaks off. Only the enemies glide toward the black gap. |
| **Clean Break** | Class, Legendary | The Divide recovers 40% sooner. | No effect of its own. The skill is ready sooner. |
| **The Edge of the World** | Class, Mythic | As the gap slams shut, three more black lines cut across it. Each cuts whoever stands on it and lets the crowd slip along it. | Three more black lines with violet edges tear open straight across the first, one right after another, each with pale streaks and a shake. |

### Death Warrant: Blade + Soul

**Class:** Headtaker. Follow the blade through the crowd, one neck to the next.

**Rule:** One Marked enemy at a time is Condemned: a ghostly blade hangs over its neck. The first cut that lands on it takes its head, whatever its health, and the blade passes to another Marked enemy a few steps away. Each beheading in a row makes every cut 5% longer, up to half again as long. Five seconds without one end the row.

**How the rule looks:** A see-through sea-green sword hangs point down over one head. When you cut that enemy it drops, a pale line flashes and the head comes off. The next sword fades in over another enemy, a little larger.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Pale Rider** | Automatic | Every nine seconds a ghost on horseback charges from you to the Condemned enemy. It cuts and knocks aside everyone in between, but leaves the Condemned to you. The lane stays clear for a moment. Run down it. | With a low roar a ghost of pale green light appears ahead of you on a horse of bones, a curved scythe in hand. It gallops off and bodies are thrown to both sides. It fades in a green ring and leaves a faint green strip on the floor. |
| **Open Season** | By hand | Blades hang over up to 25 Marked enemies ahead of you for three seconds. All of them are Condemned: the next cut on each takes its head and adds to the row. With nobody Marked it Marks the nearest five first. | A pale green scythe stroke crosses the half circle in front of you, with a soft green light and a small shake. Sea-green swords fade in over every chosen head, a little smaller than the usual one. |
| **Next of Kin** | Changes [Cleave](#cleave) | Right after a beheading Cleave strikes the enemy that is Condemned next, if you are within 6 m of it. Not twice in a row. | Right after a head falls, the usual chop lands on the next enemy with a green sword over it, and that head falls too. |
| **Patient Swords** | Changes [Phantom Blades](#phantom-blades) | The sword does not stab the enemy you pass. It Marks it and hangs over its neck for six seconds. When that enemy starts Fading it drops and takes the head. Up to 15 hang at once. | A small blue ghost sword hangs over each enemy you pass. When the body turns grey the sword drops and the head comes off. |
| **Scythe Dance** | Changes [Spirit Spiral](#spirit-spiral) | The spirits carry scythes, and their hits are cuts. They take arms and legs, and behead the Condemned. | Each green spirit whirls a curved scythe of light flat around itself as it winds outward. Arms and legs come off where it passes. |
| **Two Necks** | Class, Epic | Two enemies are Condemned at a time. Choose which way to go. | Two sea-green swords hang over two heads at the same time. |
| **Year-Round** | Class, Legendary | Open Season recovers 40% sooner. | No effect of its own. The skill is ready sooner. |
| **The Blade Above Every Neck** | Class, Mythic | The tenth beheading in a row hangs a blade over every Marked enemy within 15 m for three seconds. Once for each row. | A wide, faint green ring runs outward from you with a ringing sound, and sea-green swords appear over all Marked heads near you. |

### Empty Sword: Blade + Ki

**Class:** Swordless Adept. Run far, strike once, and the cut goes as far as you ran.

**Rule:** Every heavy blow also sends a cut straight ahead. It is as long as the way you have run since the last one, from 3 m to 16 m. At most one a second. The cut is not a heavy blow itself.

**How the rule looks:** A pale steel crescent races from your fist and a thin white line flashes over the whole way. Bodies fall in halves. Nothing shows beforehand how long the cut will be.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **The Other Duelist** | Automatic | Every 12 seconds a shadow of you appears on the far side of the thickest group and waits. Run at it and it runs at you. When you pass each other, everything between the two places you started from is cut. | A copy of you in pale steel light stands beyond the crowd, with two thin lines on the floor between you. It runs when you run. After you pass, a long white line flashes down the lane and bodies fall in halves, with a freeze and a shake. |
| **One Stroke** | By hand | Stand with your hand at your hip for up to a second. Nothing can hurt you. The first enemy that strikes sets it off: one cut through everything within 9 m on that side. If nobody strikes, the cut goes where you look, half as long. Heavy enemies and bosses take its full damage. | You stand still in a glint of light and a thin pale ring on the floor shows your reach. Then three half circles of steel sweep out at chest height, a white line crosses every enemy and bodies part at the waist. The game freezes for a moment and shakes. |
| **Waiting Swordsman** | Changes [Afterimage](#afterimage) | The image does not punch. It waits with a hand at its hip until four enemies have come within 3 m, cuts them all down in one stroke and is gone. | The copy is pale steel and stands still. Then a wide arc of steel flashes round it, legs come off, and it fades. |
| **Bladed Hands** | Changes [Flurry](#flurry) | Your punches cut. They pass over the Felled and go for whoever still stands. The heavy blow sweeps low and finishes every Felled enemy in front of you. | A thin steel line flashes with each blue arm. The heavy blow adds a low arc of steel at shin height, and legs come off. |
| **Turned Wrist** | Changes [Phantom Blades](#phantom-blades) | As you pass, a phantom hand catches the enemy by the arm and turns its next strike onto its neighbor. With no neighbor near, a normal enemy loses the arm. Bosses are stabbed as before. | A small blue hand grips the enemy and an arm of light cuts its neighbor. Alone, it loses its own arm in a spray of blood. |
| **There and Back** | Class, Epic | A cut of 10 m or more turns at its end and comes back along the same line. | A moment after the crescent has gone out, another flies back to you along the same line. |
| **No Hurry** | Class, Legendary | One Stroke recovers 40% sooner. | No effect of its own. The skill is simply ready again sooner. |
| **The Way You Came** | Class, Mythic | After a run of 16 m your next heavy blow also cuts along the path you ran, every corner of it. | Short white cuts flash one after another back along the path you ran, round every corner, throwing sparks as they go. |

### Shatterguard: Blade + Aegis

**Class:** Oathblade. Wait for the barrier to break. Then go in.

**Rule:** When your barrier breaks, its pieces become swords: one for every ten points of its size, 4 to 16. They circle you and cut for as long as you are Broken. Then they fly together and become the barrier again. They block nothing.

**How the rule looks:** As the barrier breaks, a golden ring runs over the floor and glowing golden swords leap out of you. They circle, points outward. When the barrier returns they rush into you and vanish in a small golden ring.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Trial by Combat** | Automatic | Every 15 seconds a dueling ring, 10 m across, is drawn around the toughest enemy nearby for six seconds. Normal enemies that cross the line are cut once. While you stand inside, each blow the tough one lands on you opens its armor on your side. | A golden ring with teeth like battlements is drawn on the floor, and twelve golden swords rise on its line one after another. A pale line flashes on whoever crosses. When the tough enemy hits you, the ring flares and armor plates fly off it. |
| **Break the Vow** | By hand | Shatter your own barrier. Its pieces fly 15 m where you aim as swords, cut all they meet and come back to circle you. The fuller the barrier, the more swords. If you are already Broken, the circling swords are thrown. | Your barrier bursts into a fan of golden swords that fly side by side where you look. A golden ring runs from your feet and the camera shakes. The swords turn, fly back and circle you. |
| **Riposte** | Changes [Cleave](#cleave) | Cleave waits up to three seconds for a blow, then lands on whoever struck. Against a tough enemy it always finds an open side. | A golden sword waits, tilted, over your right shoulder. When you are struck, a long pale line joins you and the striker, and the chop lands. |
| **Sword and Shield** | Changes [Guardian Shields](#guardian-shields) | When a shield shatters, the sword behind it flies at the attacker and takes the arm that struck. A tough enemy loses armor on that side. | A golden sword sits behind each shield. When the shield bursts into splinters the sword flies at the attacker, and an arm or armor flies off. |
| **Polished Steel** | Changes [Mirror Ward](#mirror-ward) | The mirror is the flat of a huge sword. Reflections step out armed, and a normal enemy that survives their charge loses an arm. | The mirror is a huge sword blade with a golden rim, point down. Golden figures charge out of it, sword in front, and arms fly. |
| **Fallen Arms** | Class, Epic | Every third enemy your circling swords kill adds a sword to them, up to eight more. | A golden sword flies in from the fallen body and joins the circle. |
| **Sworn Again** | Class, Legendary | Break the Vow recovers 40% sooner. | No effect of its own. The skill is ready sooner. |
| **The Last Word** | Class, Mythic | Just before your barrier returns, each sword is driven into another enemy within 10 m and cuts its way back. | All swords dart out of the circle at once, each at another enemy, and fly back before they become the barrier. |

### Grave Tide: Force + Necromancy

**Class:** Grave Warlord. You throw your own army over the crowd, and it stands up on the other side.

**Rule:** The army charges into any open well. Force also throws your own summons. A thrown one bursts where it lands, and gets up there.

**How the rule looks:** Skeletons run into the spinning gold spiral along with the crowd. Thrown ones tumble through the air head over heels, burst into bones where they land, and climb out of the floor there again.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Arm of the Buried Giant** | Automatic | Every 14 s a skeletal arm as tall as the room breaks through the floor beside the thickest group. It takes a fistful of light enemies and slams them down on the toughest enemy near. | Clods fly and a bone arm as tall as the room breaks through the floor, with violet light in its cracks. The hand closes on a fistful of bodies, lifts them and slams them down in a violet flash, a gold ring and a hard shake. Then it sinks. |
| **Hurl the Host** | By hand | Every summon within 15 m rises above you as a wheel of bones. Then all of them land where you look, as one impact, and get up there. With no army, five of the dead are torn from the floor and thrown. | Your army rises and turns before you in the air as a wheel of skeletons in violet light. A violet disc fills on the floor, and they all crash onto it in a burst of bones and clods with a hard shake. Then they climb out again. |
| **Siege Giant** | Changes [Bone Colossus](#bone-colossus) | Every two seconds the Colossus picks up a light enemy or a warrior next to it and throws it at the toughest enemy near. | The Colossus lifts a body over its head with both arms and hurls it in an arc. A thrown warrior bursts into bones where it lands. |
| **Bone Belt** | Changes [Debris Storm](#debris-storm) | Run past an open grave and its bones join the circle in place of a stone. Turn sharply: the summon stands up where they land, for its usual Souls. With too few Souls the bones only hit. | A skull with a bundle of bones jumps out of the grave in a violet flash and circles you among the stones. Where it lands the bones scatter and a skeleton stands up. |
| **Break Ranks** | Changes [Kinetic Explosion](#kinetic-explosion) | The blast throws your nearest warriors out with the crowd. They land on their feet in a ring and hold the enemies that come down beside them. | Your warriors fly out upright with the crowd. They land on their feet in a ring in a spray of dirt and reach for the enemies beside them. |
| **Bone Rain** | Class, Epic | Hurl the Host throws the bones from every open grave along with the army. | Bones fly up out of every open grave. After the throw, large bones and skulls rain down in a ring around the landing. |
| **Without Rest** | Class, Legendary | Hurl the Host recovers 40% sooner. | No new effect. It is ready more often. |
| **The Grave Tide** | Class, Mythic | After Hurl the Host lands, the army rolls back to you as a wave of bodies and carries the crowd along. | The skeletons roll back over each other as a low, wide wave in dust, clods and violet flashes. Enemies ride on its front until it breaks just before you. |

### Skyhold: Force + Lightning

**Class:** Skybinder. Take the crowd up with you and rain it on the rest.

**Rule:** A Shocked enemy that is off the ground is a piece of thundercloud. Three times a second it strikes the enemy beneath it.

**How the rule looks:** Dark puffs of thundercloud wrap each Shocked body in the air. A puff lights up yellow from inside, and a gold bolt drops from it to the enemy below with a spray of sparks.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Anvil Cloud** | Automatic | Lifts the ten light enemies nearest you and packs them into a dark cloud high over the floor. For five seconds it drifts a few steps behind you and strikes whatever chases. Then it falls. | Enemies near you are pulled up into a lumpy black cloud as high as a house. It drifts behind you, lights up from inside and drops gold bolts. At the end a gold disc fills on the floor, and all the bodies fall on it together with a shake. |
| **Throne of Storms** | By hand | Rise 4 m for two and a half seconds with up to twenty light enemies circling below you. Steer by running. The ring rains lightning on the floor, and the swarm cannot reach you. Then you and the ring slam down together. | A huge bolt hits where you stand, and you rise on dark puffs of cloud while bodies circle below your feet and drop gold bolts. Then a gold disc marks the floor and all of you crash down: a shockwave, a great bolt, dust and a hard shake. |
| **Rising Ball** | Changes [Ball Lightning](#ball-lightning) | The ball sweeps up the light enemies it touches, up to six, and carries them over the crowd as it flies. They fall when it hits a wall. | Bodies wrapped in dark cloud circle high above the flying ball and drop gold bolts on the crowd. At a wall all of them fall. |
| **Hanging Stones** | Changes [Debris Storm](#debris-storm) | On a sharp turn the stones fly out, stop above the crowd and hang there for two seconds. They strike what is below. Then they drop. | The stones stop above the crowd and turn slowly, each in a dark puff that drops gold bolts. Then they crash down with dust. |
| **Updraft** | Changes [Kinetic Explosion](#kinetic-explosion) | The blast throws the crowd straight up. Up to fifteen light enemies hang above you for a second and a half, Shocked, and strike whoever runs into the gap. | Rings climb over a puff of dust, and the bodies shoot up. They hang high above you in dark cloud, dropping gold bolts, then fall. |
| **Storm Emperor** | Class, Epic | While you are up, each second five more light enemies beneath you are swept into the ring, up to thirty. | Each second a gold ring crackles on the floor below you and more bodies fly up. When there are many, they circle in two rings. |
| **The Throne Recalls** | Class, Legendary | Throne of Storms recovers 40% sooner. | No effect of its own. The throne is simply ready sooner. |
| **The Sky Itself** | Class, Mythic | You stay up for five seconds. Press again to bring the ring and yourself down on the place you aim at, up to 14 m away. | You hang in the air twice as long. On the second press you and the whole ring dive at a slant onto the gold disc. |

### Terminal Velocity: Force + Void

**Class:** Singularity Mage. Drop the crowd out of the room and fire it back at the rest.

**Rule:** A light body that Force throws does not stop where it lands. It drops through the floor or the wall, comes out 6 m above the toughest enemy within 15 m of you and falls again, half as hard again each time. After three falls it stays down. An armored body falls once more. 12 bodies at a time.

**How the rule looks:** A round black hole with a violet edge opens under the thrown body and swallows it. Another opens high above the toughest enemy, and the body drops out of it and crashes down in dust. The last time it lands in a small gold ring and stays down.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Bottomless Pillar** | Automatic | A stone pillar falls out of a rift onto the thickest group. It goes straight through the floor and falls on the next group, harder, four times. The fifth time it shatters. Heavy enemies and bosses are hit by it twice at most. | A violet disc fills on the floor and a black hole opens high above it. A grey stone column as tall as a house drops out, lands in a gold ring, dust and a shake, and sinks through a second hole. The last time it bursts into tumbling rocks. |
| **The Bottom Falls Out** | By hand | The floor opens under the crowd you aim at. Up to 25 light enemies fall out of sight. A second later they shoot out of the air beside you, the way you look, at the speed they fell. If nobody falls, a slab of stone comes out instead. The hole counts as a portal. | A wide dark pit with a glowing violet rim opens under the crowd in dust, with a shake, and they sink out of sight. A second later a tall violet tear opens beside you, and the bodies stream out of it, tumbling flat and fast ahead of you. |
| **Bent Space** | Changes [Gravity Well](#gravity-well) | The well shrinks to a black point that holds nobody. For six seconds your shots and thrown bodies that pass within 5 m swing around it and leave toward the toughest enemy, faster. Each is bent once. | A small black ball with a violet rim pulses at head height in place of the gold spiral. Shots and bodies whip around it in a tight curve and shoot off along thin violet lines. |
| **Vise** | Changes [Psychic Bolt](#psychic-bolt) | The push comes from the front and, through a tear, from the back at the same moment. A light target is crushed where it stands. A heavy one takes both pushes. | A tall violet tear opens behind the target. Two thick gold beams meet in its chest from both sides and a violet ring closes on it. A light body that dies comes apart on the spot. |
| **Cannon Mouth** | Changes [Rift Portal](#rift-portal) | Enemies that run into the near mouth are shot out of the far one at full speed. They fly as thrown bodies and mow down those in their way. | Violet rings burst from the far mouth with a light shake. Bodies shoot out of it tumbling in a narrow fan, each along a short violet line, and bowl over those in the way. |
| **The Endless Fall** | Class, Epic | Once everybody has been fired, the floor opens a second time by itself, under the thickest group within 18 m. A second later you fire again. | The same dark pit opens again by itself under another crowd, and the violet tear beside you fires a second stream of bodies. |
| **Free Fall** | Class, Legendary | The Bottom Falls Out recovers 40% sooner. | No effect of its own. The skill is simply ready sooner. |
| **Point of No Return** | Class, Mythic | Where the first body lands a black hole opens. For a second and a half it drags in everybody within 5 m, then it crushes them. | A black ball with a violet rim hangs at chest height over a wide dark whirl. Bodies slide in under it. It closes with a violet ring that runs inward and a strong shake. |

### Out of Body: Force + Soul

**Class:** Soulthrower. Knock the souls through the ranks behind, then slip between the empty bodies.

**Rule:** When Force pushes a Marked enemy, its soul flies and the body stays. The soul goes back up to 8 m, hurts and Marks everyone it passes through, then snaps home and hurts its own body. Until then the body stands empty: it cannot attack, and you can run through it. If the body dies first, the soul leaves as a loosed soul.

**How the rule looks:** A pale green, see-through copy of the enemy flies out on its back, tied to the body by a thin green cord. The body stays behind, grey and slumped. Then the ghost snaps home and a small green ring closes on it.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Soul Flail** | Automatic | Every ten seconds an unseen hand grips the soul of the toughest enemy by its cord and swings it around its own body for three seconds, through the crowd. Lead the swarm around that enemy. | The green ghost of the toughest enemy whirls around its own grey body on a green chain. Bright green crescents sweep through the air with it, and every light body it meets is thrown outward. |
| **Exorcism** | By hand | One great push, 12 m deep. It knocks the souls out of up to 40 enemies, Marked or not, and carries them twice as far. All of them come home at the same moment. | Five gold beams fan out ahead of you with a gold ring, a wide green crescent and a flash of green light. Dozens of green ghosts tear out of the crowd on their cords, and the grey bodies stand empty. Then all snap back at once. |
| **Ghost Stones** | Changes [Debris Storm](#debris-storm) | Up to ten souls that are out near you join the circling stones while you run. A sharp turn flings them, and they fly home to their bodies from wherever they land. | Green ghosts on long cords circle you just outside the stones. On a sharp turn they fly off flat in a narrow fan, then race home to their bodies. |
| **Straight Through** | Changes [Psychic Bolt](#psychic-bolt) | The bolt keeps going after it knocks out a soul. It takes the souls of up to six Marked enemies in one line before it bursts. | The bolt leaves a small green ring where each ghost is knocked out and flies on. Its gold burst comes only at the end. |
| **Loose Anchor** | Changes [Soul Chains](#soul-chains) | When the soul of the tough enemy is knocked out, the shackles hold on to the soul. It drags every shackled light enemy over the floor behind it, there and back. | The green chains now lead to the flying ghost. The shackled light enemies fall over and are dragged across the floor behind it, out and back. |
| **No One Home** | Class, Epic | Run through an empty body and its soul flies out once more, the way you run and twice as strong. | A green ring opens as you run through the grey body, and its ghost shoots out again the way you run. |
| **Deep Breath** | Class, Legendary | Exorcism recovers 40% sooner. | No effect of its own. The skill is simply ready sooner. |
| **The Hollowing** | Class, Mythic | An enemy that dies empty knocks the souls out of up to three enemies within 4 m, Marked or not. | Green threads flash from the dead body to the enemies beside it, and a ghost flies out of each. |

### Rebound: Force + Ki

**Class:** Rebound Fighter. Keep the ball in play. The crowd is the court.

**Rule:** A heavy blow turns a light enemy into a ball. It bounces off the first wall or heavy enemy and returns to where you stood. Be within 3 m and you strike it again by yourself, faster and harder. Miss it and it drops, Staggered. Three balls at once, five returns each. A return is not a heavy blow.

**How the rule looks:** The struck enemy spins through the air just above the crowd with a gold trail. A gold and a blue ring flash at each bounce, and back at your side a blue ghost fist knocks it off again. A missed one drops and lies on its back.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Backboard** | Automatic | Every eight seconds a pane of force stands behind the thickest group for four seconds. Balls and thrown bodies bounce off it toward you. Enemies walk through it. | A clear pane of bent air with a gold frame and thin gold bars unfolds behind the crowd, as wide as a room and twice as tall as a man. It flares up whenever a body bounces off it. At the end it folds down into the floor. |
| **Home Run** | By hand | Wind up for half a second and hit the nearest enemy where you look. A light one flies through everything and bounces off up to six walls. A heavy enemy or boss takes the whole blow, and the light enemies behind it are thrown instead. | You slow down while a blue ghost fist draws back beside you and grows. A white fist strikes, the game stops for a blink and the camera shakes hard. The enemy shoots off spinning with a gold trail, bats the crowd aside and flashes rings at every wall. |
| **Doubles Partner** | Changes [Afterimage](#afterimage) | An image strikes any ball that passes it and sends it on to you. That uses up one return. | The image of you throws a blue ghost fist at the passing ball. A gold and a blue ring flash, and the ball turns toward you. |
| **Smash** | Changes [Kinetic Explosion](#kinetic-explosion) | When it is ready it waits up to 3 seconds for a ball to come back, then drives it through the whole crowd in a straight line. That ends the rally. | A gold ring and a dome of bent air burst from you as the ball arrives. It shoots off much faster in a straight line. Nothing shows that the blast is waiting. |
| **Sparring Post** | Changes [Palm Strike](#palm-strike) | The heavy enemy or boss you strike becomes the wall for 5 seconds. Every ball flies at it and comes straight back to you. | A gold ring lies around the feet of the struck enemy. Every ball flies straight to it and back, with a gold and a blue ring at each hit. |
| **It Comes to You** | Class, Epic | Balls come to where you are now, and you strike them from up to 6 m away. | No effect of its own. The ball bends after you as you run, and your blue fist reaches it from further away. |
| **Next Pitch** | Class, Legendary | Home Run recovers 40% sooner. | No effect of its own. The skill is simply ready sooner. |
| **Mountains Move** | Class, Mythic | Your heavy blows make balls of heavy enemies too, one at a time. They fly slower and knock down everybody they pass. | A heavy enemy spins through the air like the others, only slower, with the same gold trail. Those it passes fall on their backs. |

### Recoil: Force + Aegis

**Class:** Recoil Knight. Take one more dent, or get out in time.

**Rule:** Each blow on your barrier leaves a dent, up to five. With two or more, your next jump fires you the way you run, 3 m for each dent, through the crowd and into a crater. Jump while standing and you go straight up and come down harder. One launch every three seconds.

**How the rule looks:** Small gold rings sit on your barrier where the blows landed. From two on they glow and pulse. Your jump bursts off in rings of light, you fly low through the crowd and land in a crater of broken slabs, with dust and a shake.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Springboard** | Automatic | Every 8 seconds a disc of force opens above the thickest group for four seconds. Jump or fly into it and you are fired again, as far as last time, and the disc is slammed down on the group. | A flat disc of bent air with two gold rims turns slowly above the group, on a faint shaft of gold light. When you touch it you are fired on, and the disc slams down on the crowd in a gold ring and a dome of bent air. |
| **Human Cannon** | By hand | Fires you 15 m where you aim, as if your barrier had five dents. Real dents are used up too, and each makes the crater wider. Half as far while Broken. | Rings of gold and pale light burst at your feet. You shoot off in a low arc and throw bodies to both sides. You land in a dark crater ringed with tilted floor slabs, in dust and a hard shake. The slabs sink away after a moment. |
| **Wingspan** | Changes [Guardian Shields](#guardian-shields) | While you are fired, your shields lock into two wings, 3 m to each side, and mow down what they meet. | Your circling shields of light snap out into two wings of large plates, with the tips trailing back, and bat bodies aside. After the landing they circle again. |
| **Back Blast** | Changes [Kinetic Explosion](#kinetic-explosion) | A launch throws everything behind you the other way, as hard as you were thrown forward. | Gold rings grow in a line behind you with a thick gold beam and dust, and the crowd there flies back. |
| **Long Drop** | Changes [Retribution](#retribution) | The hammers hang over you for up to three seconds. When you land from a launch they fall around the crater, the toughest enemy first. | Small see-through hammers of pale light turn slowly above your head. When you land, full-sized ones crash down around the crater one after another, each with a ring of light and a small shake. |
| **Battering Body** | Class, Epic | Your flight breaks marked walls and takes up to eight light enemies along. They land in the crater with you. | Cracked walls break into chunks as you hit them. Up to eight bodies are pushed along ahead of you in two rows and land in the crater. |
| **Reloaded** | Class, Legendary | Human Cannon recovers 40% sooner. | No effect of its own. The skill is simply ready sooner. |
| **Immovable** | Class, Mythic | While you carry five dents the crowd cannot push you, and each blow on your barrier throws back everyone within 5 m on that side. | At each blow a large shield of pale gold light flashes up on that side of you with a gold ring, and the enemies there fly back. |

### Storm Legion: Necromancy + Lightning

**Class:** Galvanist. Lead them back over the place where your army fell. Then let the sky wake it.

**Rule:** Lightning that strikes beside an open grave wakes it. The summon climbs out at once, for free, and is Galvanized for five seconds: it leaps at its next enemy, moves twice as fast and leaves what it hits Shocked. At most one grave every half second.

**How the rule looks:** A blue bolt stands up out of the grave and the summon climbs out, blue lightning crawling over its body. It leaps in an arc at enemies and lands in a burst of sparks.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Wild Hunt** | Automatic | Four riders of bone and lightning gallop to every open grave in turn, up to five, and back to you. They trample and Shock all in their way and wake the graves. With no graves they ride through the thickest group. | Four dark skeletons gallop out in two rows on horses of bone with blue glowing eyes, manes and tails. Blue lightning snaps from the hooves and bodies are thrown aside. Near you they fall apart into bones and sparks. |
| **Breath of Life** | By hand | One huge bolt where you aim. Up to eight normal enemies it kills sit up and fight for you for eight seconds, Galvanized. Every grave near is woken and every summon near is Galvanized. | Two thick yellow bolts strike the spot you aim at in the same instant, burn the floor and shake the camera. The dead leave no bodies. Dark skeletons climb out in their place, and blue lightning runs from the spot to each of them and to every summon near. |
| **Living Mast** | Changes [Bone Colossus](#bone-colossus) | Lightning Bolt strikes the Colossus while it holds somebody. It takes no harm, and the current runs down its arms into every enemy it holds. | Lightning strikes the giant, runs blue down its body and along its arms, and jumps from its hands in yellow arcs to every enemy it holds. Sparks fly from each. |
| **Thunder Knife** | Changes [Shadow Assassin](#shadow-assassin) | The assassin travels as a bolt. On its way to the toughest enemy it goes through up to four Shocked ones and stabs each. | A blue bolt runs from you through the shocked enemies to the target. At each stop a faint copy of the assassin stabs with a violet cross. It ends in a ring of sparks and a flash. |
| **Waking Storm** | Changes [Thunderstorm](#thunderstorm) | The storm opens over the most graves. Every second strike hits a grave and wakes it. | The cloud opens over the graves. Every second bolt hits one, and a blue bolt stands up from it as a summon climbs out crackling. |
| **Passed Along** | Class, Epic | A charge that ends in one summon jumps to the nearest one without a charge, up to three times. It strikes every enemy in between. | A blue bolt jumps from the summon that loses its charge to the next one, and blue lightning begins to crawl over that one. |
| **Without Rest** | Class, Legendary | Breath of Life recovers 40% sooner. | No new effect. It is ready more often. |
| **The Storm That Wakes the Dead** | Class, Mythic | For eight seconds after Breath of Life a storm goes with you. Every half second a bolt strikes, and normal enemies it kills sit up and fight for you. | A dark cloud hangs high over you and follows you with its shadow. Every half second a yellow bolt strikes beneath it, and dark skeletons climb out where it kills. |

### Rift Legion: Necromancy + Void

**Class:** Rift Summoner. Your army falls through the floor with the crowd in its arms and lands where you point.

**Rule:** Every open grave leads to every other. A summon with nobody to fight drops into the nearest grave and climbs out of the one closest to the thickest group. A warrior that holds an enemy beside a grave falls in backward and takes it along to the far side. Each summon travels once every 3 seconds.

**How the rule looks:** A dark violet hole opens over a grave and the summon sinks into it. It climbs out of another at the far grave. An enemy it held comes along and lies on the floor there.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **The Long March** | Automatic | A rift opens in one wall. Eight of the passing dead walk out in single file, trample through the thickest group and leave through the opposite wall. Each takes up to two normal enemies along, and nobody comes back. Needs room for all eight in your army. | A tall violet tear opens at one side of the room. Eight dark skeletons walk out in single file, knock the crowd aside and drag enemies along on both sides. One by one they vanish into a second tear across the room. |
| **Down Together** | By hand | Every summon grabs the nearest normal enemy and falls backward through the floor with it. A second later all of them drop out of the air where you aim, the enemies first and the dead on top. The landing hurts everything beneath. With fewer than three summons, passing dead join in. | Every summon lifts an enemy and tips over backward into a violet hole. A violet circle marks where you aim. A wide hole opens in the air above it, enemies drop out, then the dead land on their feet with earth, dust and a heavy shake. |
| **Buried Fist** | Changes [Bone Colossus](#bone-colossus) | The Colossus punches down into the floor. Its fist comes up through every open grave within 20 m as well, up to six. Each is a slam at half size. | A hole opens in front of the giant, and a huge skeleton fist, higher than a man, shoots up out of each grave with earth and a faint violet ring. It stands a moment and sinks back. |
| **Return Fare** | Changes [Rift Portal](#rift-portal) | For every five enemies that go into the near mouth, one of the passing dead walks back out of it and fights for you, up to four for each portal. | A violet ring flashes at the near mouth of the portal and a dark skeleton walks out of it. |
| **Arrows from Below** | Changes [Shadow Archer](#shadow-archer) | An archer with nobody in its line of fire shoots down into a grave. The arrow flies up out of the grave with the most enemies around it. | The archer turns and shoots a violet arrow down into a grave. A small dark hole opens over another grave and the arrow flies up out of it into an enemy. |
| **Hollow Roads** | Class, Epic | Three of the places where the army fell through stay open as graves, and three more open where it lands. Your summons travel between them. | Three graves lie open where the army fell and three more in a ring where it lands, dug holes with violet light like all others. |
| **Deep Roads** | Class, Legendary | Down Together recovers 40% sooner. | No effect of its own. The skill is simply ready sooner. |
| **Every Grave** | Class, Mythic | As the army lands, one of the passing dead climbs out of every open grave within 30 m, up to ten. They fight for 10 seconds. | As the army hits the floor, a dark violet hole opens over every grave near and a dark skeleton climbs out of each. |

### Death Dominion: Necromancy + Soul

**Class:** Wraithcaller. Lead a weakened crowd into your dead, and let them shed their bones.

**Rule:** Every fifth soul of a Marked enemy flies into a summon within 10 m and makes it a wraith for ten seconds. It is healed in full, walks through the crowd, Marks what it strikes and executes the Fading, but it holds nobody. With no summon near, the dead enemy stands up as a wraith itself. Eight at most.

**How the rule looks:** A pale green thread flashes from the dead enemy to a summon. Its bones burst off and a green ring closes in. What is left is dark smoke with a bright green edge and trailing wisps.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Long Shadow** | Automatic | Every 14 seconds your shadow stretches 12 m over the floor toward the thickest group, for five seconds. It turns as you run. Enemies in it are Marked, and every third soul taken there makes a wraith. | Your own shadow, black and shaped like a person, pours over the floor from your feet toward the crowd. A pale green seam shimmers along its edge. It swings round as you run and fades after a few seconds. |
| **Last Order** | By hand | The enemies that died within 15 m in the last five seconds stand up as shadows and march where you aim, striking all they meet for eight seconds. Up to 14 rise. With no recent dead, three do. | Black shadows with violet outlines claw out of the floor where enemies died. They walk the same way together and strike as they go. A green ring and a violet one run out from you with a flash, and the camera shakes. |
| **Open Mouths** | Changes [Grave Eruption](#grave-eruption) | Fading enemies that stand on a grave as it erupts are pulled under and executed. The next summon to climb out of that grave is a wraith. | Large skeleton hands and earth shoot up around each weakened enemy, and it is gone without a body. A green ring closes on the grave, which then looks like any other. |
| **Stolen Shadow** | Changes [Shadow Assassin](#shadow-assassin) | The stab cuts the shadow of its target loose. The shadow stands up and fights its owner for six seconds. One at a time. | A pale green ghost is pulled up out of the target and a green thread runs along the floor from its feet. There a black figure with a violet outline climbs out and turns on it. |
| **Chain Gang** | Changes [Soul Chains](#soul-chains) | A shackled enemy that dies gets up again, still shackled, and turns on the tough enemy it is chained to. Up to five for each chain, until the chain ends. | A green ring marks where a prisoner died, and a black shadow with a violet outline claws out there. A pale green chain ties its neck to the enemy it now attacks. |
| **Fed by the Fallen** | Class, Epic | Each enemy a wraith executes keeps it a wraith two seconds longer, up to 20. | No effect of its own. The wraith simply stays smoke and green light for longer. |
| **Standing Orders** | Class, Legendary | Last Order recovers 40% sooner. | No effect of its own. The skill is simply ready sooner. |
| **The Unburied Court** | Class, Mythic | When eight wraiths stand at once, every other summon but the Colossi turns too, for six seconds. Again after 30 seconds. | A wide green ring and a flash of light run out from you, the camera shakes, and the bones burst off every other summon at once. The whole army is smoke with green edges. |

### Hollow Fist: Necromancy + Ki

**Class:** Hollow Monk. Strike the dead out of the living and fight beside them.

**Rule:** A normal enemy killed by a heavy blow is knocked out of its skeleton. The body flies off. The skeleton stays, turns round and fights for you for 6 seconds. Up to three for each blow and ten at once. A heavy enemy leaves a bigger one that holds three. Bosses leave none.

**How the rule looks:** The body flies off in a spray of blood and its skeleton stays standing in a pale blue flash, see-through with a violet shine. At the end it falls apart.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Stiff Procession** | Automatic | Every 14 seconds four stiff corpses with paper seals on their brows rise and hop in step for six seconds, toward the last place you landed a heavy blow. Each landing knocks down the normal enemies within 2 m. | Four dark violet, see-through corpses with bright eyes climb out of the floor in two rows. A strip of yellow paper with red strokes hangs from each brow. They hop in step, and each landing throws up dirt, a blue ring and a thud. At last they fall to bones. |
| **Out of Their Skins** | By hand | An open palm at everything within 6 m in front of you. Up to 12 normal enemies under half health die at once and leave their skeletons standing. The others are knocked down. Heavy enemies and bosses take a heavy blow and are Ruptured. | An open hand of blue light, taller than you, slams the air ahead. A blue fan runs over the floor with a violet flash, a freeze and a shake. The bodies of the weak are blown away and their skeletons stay standing. The others fall flat. |
| **Bones at the Corner** | Changes [Afterimage](#afterimage) | You leave a skeleton at the corner in place of an image. It takes hold of the first two enemies that chase you round it. | A see-through skeleton with a violet shine stands there in place of the blue copy. It raises its arms to hold whoever runs past. |
| **Sparring Giant** | Changes [Bone Colossus](#bone-colossus) | Enemies you knock into the Colossus are swatted back to your feet and lie there. Up to six at a time, once every 2 seconds. | The giant raises its arms, a big blue hand flashes before it, and the bodies sail back and land in a row at your feet. |
| **Wake the Floor** | Changes [Ki Wave](#ki-wave) | Every open grave the wave rolls over sends up one of the dead, up to six. They run behind the wave, strike whoever it knocked down and crumble after 3 seconds. The graves stay open. | Each open grave flashes violet as the wave crosses it, and a see-through skeleton jumps up to run behind the crest and strike. |
| **Morning Drill** | Class, Epic | A heavy blow makes all hollow skeletons strike at once, in step with you. At most once a second. | Every skeleton throws the same arm of blue light in the same moment, with a blue ring under its feet and one hard thud. |
| **Second Skin** | Class, Legendary | Out of Their Skins recovers 40% sooner. | No effect of its own. The skill is simply ready again sooner. |
| **Passing the Fist** | Class, Mythic | When its time ends, a hollow skeleton lands a last heavy blow around it. Those it kills leave skeletons of their own, which do not pass it on. | As its time ends, a blue ring and a white flash burst from the skeleton and those around it fall. Then it drops to bones. |

### Deathwatch: Necromancy + Aegis

**Class:** Tomb Templar. Choose where to break, then run from shield to shield.

**Rule:** When your barrier breaks, each piece flies to a summon, up to eight, who plants itself as a shield-bearer. While you are Broken and within 2 m of one, it takes the blow for you. Each catches two blows, then falls and leaves a grave. With no army, three dead rise to carry them.

**How the rule looks:** When your barrier breaks, streaks of gold light run to the summons. Each plants itself behind a tall gold shield. The shield thins after one blow and bursts into splinters after the second.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Sarcophagus** | Automatic | Every 12 seconds a stone coffin slams shut around the toughest enemy within 10 m, or five normal ones, for three seconds. Each blow you take is dealt inside it as well. Then the lid flies off into the crowd. Heavy enemies break out sooner, and a boss is struck by the lid instead. | Two halves of a stone coffin, taller than a man, slam together around the victims in dust and violet light. It jolts with every blow you take. Then the front flies off, spinning flat through the crowd, and the rest sinks into the floor. |
| **Break the Oath** | By hand | Break your own barrier. Up to eight summons appear before you, lock shields and march 10 m where you aim, pushing up to 30 enemies. Then they plant themselves as shield-bearers. If you are already Broken, three passing dead march. | Your barrier breaks and a row of the dead stands before you at once, side by side behind tall shields of gold light. They march with the crowd piled up against them, then toss it ahead in a gold ring, dust and a shake. |
| **Mausoleum** | Changes [Bastion](#bastion) | Summons that fall inside the ring stand at its edge as stone statues, up to eight. When the ring ends they topple outward and leave their graves where they land. | A streak of gold light runs from the fallen summon to the edge of the ring, and a tall stone statue rises there. At the end the statues crash outward in dust and leave graves. |
| **Verdict of the Fallen** | Changes [Retribution](#retribution) | A hammer also falls for each summon that fell since last time, on the enemy nearest its grave. The usual limit holds. | A small violet ring flashes where a summon fell, and a streak of gold light runs from there to an enemy. A hammer of gold light then drops on it. |
| **Sworn Knife** | Changes [Shadow Assassin](#shadow-assassin) | It stops choosing the toughest enemy. It appears at once behind whoever strikes your barrier, at most once every two seconds. | The smoke figure stands up behind the enemy that struck you, right after your barrier is hit. The stab looks as before. |
| **Shield Bash** | Class, Epic | Each blow a shield-bearer catches throws back everyone in front of it. | A large shield of gold light flashes in front of the bearer as it catches a blow. Dust puffs up and everyone before it is thrown back. |
| **Second Oath** | Class, Legendary | Break the Oath recovers 40% sooner. | No effect of its own. The skill is simply ready sooner. |
| **Last Relief** | Class, Mythic | When your barrier returns, the shield-bearers still standing charge 8 m outward behind their shields. | The bearers dash outward from you with the gold shield held in front, leaving dark copies of themselves, and throw enemies aside. |

### Dimensional Storm: Lightning + Void

**Class:** Riftstorm Mage. Send the crowd away, so that the lightning has to cross everyone in between.

**Rule:** When Void relocates a Shocked enemy, a bolt runs from where it stood to where it appears and strikes up to ten enemies in between. Walls do not stop it. At most six bolts a second.

**How the rule looks:** The enemy vanishes in an upright slit of violet light and steps out of another. A violet bolt arches over the heads between the two, and a thin violet thread hangs there for a moment.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Crossed Skies** | Automatic | Up to eight normal enemies close to you trade places with eight from the far side of the crowd. All are Shocked, and a bolt runs between each two that trade. | One pair after another, enemies vanish in upright slits of violet light and stand in each other's place. A violet bolt arches over the crowd between each two, and the lines cross above the heads. |
| **Banishing Thunder** | By hand | Up to 20 normal enemies in front of you are Shocked and vanish. A second later they stand in a wide ring around the point you aim at, and a bolt runs to each. With nobody in front, one bolt runs to the point. | The enemies in front of you vanish, each in a slit of violet light with a short bolt. A dark violet whirl grows on the floor where you aim, inside a closing gold ring. Then they stand in a wide circle, violet bolts fan out and the camera shakes. |
| **Storm Door** | Changes [Rift Portal](#rift-portal) | The near mouth Shocks whoever runs into it. Lightning then chases each of them across the room to the far mouth. | Yellow currents jump across the rim of the near mouth. When enemies go through, a violet bolt arches over the room to the far mouth. |
| **Snapback** | Changes [Spatial Collapse](#spatial-collapse) | A second after the fold, up to 12 normal survivors are put back where they stood, six at a time. Lightning follows each one out. | A gold ring bursts from the heap, and six at a time the enemies are back in place. Violet bolts shoot out to them. |
| **Storm Below** | Changes [Thunderstorm](#thunderstorm) | Every bolt goes through the floor and comes up under the second thickest group at 70% strength. One storm strikes two crowds. | A dark violet whirl opens under the second crowd. With each strike a thick violet bolt shoots up out of it and leaves a scorch. |
| **The Ring Closes** | Class, Epic | A second and a half after they appear, the ring of Banishing Thunder folds in on its middle, and a great bolt strikes the heap. | The circle of enemies slides into one heap while a violet ring runs inward. Then a huge double bolt from the sky lands on it. |
| **Without Rest** | Class, Legendary | Banishing Thunder recovers 40% sooner. | No new effect. It is ready more often. |
| **Thunder Without a Sky** | Class, Mythic | The bolts of Banishing Thunder do not fade. For five seconds they hang in the ring as a turning wheel of lightning and strike whoever they sweep over, twice a second at most. | A small black ball with a violet rim floats in the middle, and six violet bolts turn slowly around it like spokes. |

### Spirit Storm: Lightning + Soul

**Class:** Stormshade. Kill your way toward the next crowd, and the lightning follows over the dead.

**Rule:** The soul of a Marked enemy that dies stands for three seconds before it flies to you, twenty at most. Lightning jumps over standing souls to the next enemy. They cost no jump, and each makes it 10% stronger, up to double.

**How the rule looks:** A sea-green, see-through ghost with a pale outline stands where the body fell, and thin green threads join ghosts that stand close. When lightning goes through one it flares up, and the bolt turns green.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Banshee** | Automatic | A woman of lightning runs from standing soul to standing soul, up to eight. At each she screams, and everything within 3 m is Shocked and Marked. With no souls she visits the three nearest enemies. | A pale woman of blue and cream light, with a long torn dress and streaming hair, races from ghost to ghost with green lightning behind her. At each stop she rears up, her hair spreads, and a green ring and gold lightning burst out around her. |
| **Last March** | By hand | Every standing soul turns and walks 12 m where you aim. Each strikes everyone it walks through, and stands for three more seconds where it stops. With none standing, three rise beside you. | A green ring runs out from you, and every green ghost flares, turns and strides off the same way through the crowd. Sparks fly from each enemy they walk through. Then they stand still again. |
| **Ghost Ball** | Changes [Ball Lightning](#ball-lightning) | The ball gathers up to six standing souls. Where it hits a wall it sets them down again, and their three seconds start over. | Ghosts shrink to less than half their size and circle the ball. At a wall they stand full size again in a green ring. |
| **Line of the Departed** | Changes [Chain Lightning](#chain-lightning) | The chain takes the souls it passes along with it. At the last enemy up to ten fly out, and each hunts one enemy nearby. | Each ghost the chain passes is pulled up and gone. At the end a green ring bursts, and drops of green light curve toward enemies. |
| **Held Hands** | Changes [Soul Drain](#soul-drain) | Threads also catch up to six standing souls. A soul on a thread stays for up to eight seconds and walks after you. | Thin green threads also run from you to standing ghosts, which walk after you in a loose row. |
| **Open Line** | Class, Epic | When Last March stops, a current runs from you through every soul in it and strikes everyone in between. | A thick green bolt leaps from you to the nearest ghost and on through all of them, and each one flares up with sparks. |
| **Without Rest** | Class, Legendary | Last March recovers 40% sooner. | No new effect. It is ready more often. |
| **Voice of the Silent Sky** | Class, Mythic | Then every standing soul calls a bolt from the sky on the toughest enemy near it, one after another. Whoever dies Marked stands up and calls one too, up to 30. | One ghost after another flares, a thin green thread runs from its head to an enemy, and a gold bolt from the sky lands there. |

### Galvanic Fist: Lightning + Ki

**Class:** Stormfist. Shock the crowd, pick your side, and let every row punch the next.

**Rule:** When you land a heavy blow, up to twelve Shocked enemies within 10 m throw the same punch the same way and hit whoever stands in front of them, for half the damage. It uses up their charge without an arc and leaves them numb. At most twice a second.

**How the rule looks:** The Shocked enemies turn, lean in and throw a big white fist of light the same way as you, with a yellow bolt along the arm. Then they turn blue and slump.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Thunder Kata** | Automatic | Up to 20 enemies near you are Shocked and made to perform a form together: a punch ahead, left, right and behind, half a second apart. Each hits whoever stands there. | A blue ring runs out from you and the enemies near you stand still, flickering yellow. Then all of them turn as one and throw a big white fist of light with a yellow bolt along the arm: ahead, left, right and behind. |
| **One-Inch Punch** | By hand | Touch the nearest enemy. A moment later the force runs from body to body where you aim, up to 20 m. The last one takes the blow, harder for each body before it, and twice as much for each Shocked one. | A small open hand of blue light touches the enemy, almost without a sound. A moment later blue streaks run from body to body and each one jerks. A big hand of light hits the last, which flies off in a blue ring, sparks and dust. |
| **Second Teacher** | Changes [Afterimage](#afterimage) | Once a second, up to six Shocked enemies within 5 m of an image copy the image's punch and not yours. | The Shocked enemies around the blue image turn and throw a big white fist the way it does, and a blue ring runs out. |
| **Speed Bag** | Changes [Ball Lightning](#ball-lightning) | The ball hangs at arm's length in front of you. Each of your punches knocks it 5 m into the crowd and it snaps back. It leaves everyone it passes Shocked and sets nobody off. | The ball floats just ahead of you. With each punch it darts into the crowd and back, and tiny bolts snap to everyone it passes. |
| **Call and Answer** | Changes [Thunderstorm](#thunderstorm) | The storm holds its strikes until you land a heavy blow. Then they fall as one on the biggest enemy beneath it, and that enemy throws a wide punch at everyone around it. At most once a second. | The cloud waits without a bolt until your heavy blow. One normal bolt hits the biggest enemy, and white fists shoot out on four sides. |
| **Passed Along** | Class, Epic | Everyone One-Inch Punch runs through throws a punch to the side as it goes by, left and right by turns. | As the force goes by, each body throws a white fist of light with a yellow bolt along the arm, left and right in turn. |
| **Without Rest** | Class, Legendary | One-Inch Punch recovers 40% sooner. | No new effect. It is ready more often. |
| **The Thousand-Fisted Storm** | Class, Mythic | Up to 24 enemies copy each heavy blow, and whoever they hit is left Shocked for the next one. | Up to twice as many white fists shoot out at once, and yellow currents start to flicker over everyone they hit. |

### Countercurrent: Lightning + Aegis

**Class:** Stormguard. The one who hit you is the way out.

**Rule:** The answer to a blow no longer knocks the attacker back. It leaves them and the two beside them Shocked and numb. Run through a numb enemy, and your barrier answers as if it had been struck, but loses nothing. At most three of these a second.

**How the rule looks:** Cold blue bolts run from the attacker to the two beside it, and all three turn blue, slump and twitch. Run through one and sparks fly as a shield of light strikes it.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Thunder Gate** | Automatic | Two tower shields slam down 8 m ahead of you and stand for 5 seconds. Run between them and the gate wakes. Each enemy that follows you through is struck and goes numb, up to 30. | Two tower shields of ivory and gold light, taller than a man, drop out of the air and slam down side by side with gold rings, dust and a shake. Run between them and a flash wakes the gate: cold blue bolts crackle between them until both fade. |
| **Take the Bolt** | By hand | You raise a shield and the sky strikes it. That costs a fifth of your full barrier. Up to 60 enemies within 12 m go numb for 2 seconds, and running through them is answered every time, up to 30 answers. While Broken it reaches half as far. | A kite shield of ivory light lies flat above your head, and a thick bolt from the sky crashes into it with a flash and a shake. A wide gold ring runs over the floor, and everyone it reaches turns blue, slumps and jerks. |
| **Rally** | Changes [Ball Lightning](#ball-lightning) | The ball comes back to you by itself and bounces off your barrier toward the thickest group, faster each time, up to six bounces. While you are Broken it flies past. | The ball flies back to you by itself. A small shield of light flashes at your barrier, and it shoots off again, faster each time. |
| **Second Pulse** | Changes [Electric Field](#electric-field) | Each time you run through a numb enemy, the field flashes to twice its size and strikes everything in it once. At most once a second. | The circle on the floor snaps to twice its size and shrinks back, and a gold ring with sparks runs to its edge. |
| **Thunder Hammer** | Changes [Retribution](#retribution) | A hammer also falls for each numb enemy you ran through. They land as lightning and leave the target Shocked. The limit on hammers holds. | The hammers of light look the same, but each one lands together with a bolt from the sky and leaves a black scorch. |
| **Struck in Passing** | Class, Epic | When the two seconds are over, a bolt falls on every enemy you ran through. | Bolts fall at the same moment on those you ran through, each with sparks and a small scorch, under one deep blast. |
| **Without Rest** | Class, Legendary | Take the Bolt recovers 40% sooner. | No new effect. It is ready more often. |
| **The Shield of Storms** | Class, Mythic | The raised shield hangs above you for 6 seconds. Each blow you take and each numb enemy you run through calls one more bolt into it, which strikes and numbs everyone within 5 m. At most one every 0.8 seconds. | The shield stays above you. Each call brings another thick bolt down on it, and a gold ring runs out around you. |

### Devouring Abyss: Void + Soul

**Class:** Hollow Reaper. Run so that everyone who follows must cross the hole behind you.

**Rule:** A hole in the floor drifts after you, behind the way you run. Souls torn near it pass through it and widen it, up to 5 m. Unfed, it shrinks. Fading normal enemies that touch it fall in and are executed, ten a second at most. Healthy ones run across and are Marked, and tough ones are bitten.

**How the rule looks:** A round pit with deep walls and a violet glow at the bottom slides over the floor behind you, inside a turning violet rim. Souls arc over the edge into it, and the rim flares. Grey enemies sink in and leave no body.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **The Thing Below** | Automatic | Something lives in the hole. It breaches like a whale, arcs over the crowd and dives into the thickest group within 12 m. It executes the Fading beneath it and hurts the rest. The hole is then where it dived. | A long wet black body with fins, violet eyes and a round mouth of pale teeth rises from the pit, arcs over the crowd and dives. Violet and green rings run out where it leaves and lands, and the camera shakes. Grey enemies beneath it sink away. |
| **By the Fingertips** | By hand | The hole jumps to where you aim and opens to its full width for three seconds. Up to 30 normal enemies drop and hang from the rim, Marked and harmless. Those that start Fading lose their grip. The rest climb out when it shrinks. | The pit opens wide where you aim, with a violet ring inward, a green ring outward and a shake. The crowd drops and clings all round the rim, with only heads and shoulders showing. Grey ones slip and sink. The rest climb out at the end. |
| **Far Breath** | Changes [Null Field](#null-field) | A second field sits on the hole and works the other way round. Each of its pulses moves up to ten normal enemies to the rim. | A second faint violet disc lies around the pit, its arms turning the other way. It brightens with each pulse, a ring runs inward, and enemies slide to the rim. |
| **Anchor Chain** | Changes [Soul Chains](#soul-chains) | The chain is bolted to the hole, which drags the shackled along the floor behind it. A heavy enemy or a boss is the anchor instead and holds the hole under its own feet. | The chains come up out of the pit instead of a neck, and the shackled are dragged over the floor after it. A big one holds the pit under its own feet. |
| **Loose Tooth** | Changes [Void Orb](#void-orb) | A small hole stays open for four seconds where the orb implodes. Lead the big one across it and the two become one at full width. One small hole at a time. | A small pit with the same violet glow stays where the orb implodes. When the big pit reaches it, rings flash, the camera shakes and the big one springs wide open. |
| **Lead the Pit** | Class, Epic | While it is held open, the hole follows your aim and takes the hanging along. Whoever it reaches drops in too, up to 30. | The pit glides over the floor to where you look, and the clinging crowd slides along with it while new ones drop in. |
| **Without Rest** | Class, Legendary | By the Fingertips recovers 40% sooner. | No new effect. It is ready more often. |
| **What the Pit Gives Back** | Class, Mythic | Those who still hang when it shrinks fall in. Two seconds later the hole throws them up again, Marked and Fading. | The last ones vanish into the pit and leave rising souls. Then they are shot up out of it, tumbling and grey, with violet and green rings and a shake. |

### Vanishing Blow: Void + Ki

**Class:** Voidfist. Punch the front rank out of the world, step back, and let the second rank walk into the gaps.

**Rule:** A heavy blow knocks normal enemies out of the world for two seconds, twelve at most. Their outlines stay. If somebody else stands in one when its owner snaps back, both die. Heavy enemies and bosses take the same blow again after two seconds, if they have not moved 2 m.

**How the rule looks:** The enemy is gone in a slit of violet light and its glowing outline hangs in the air. It flares just before the owner snaps back. On big enemies a violet fist hangs waiting.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Room of Fists** | Automatic | Twelve fists reach out of the air in a circle around the thickest group. They strike inward one after another, like the hours on a clock. The twelfth comes down from above and is a heavy blow. | Black holes with violet rims open in the air around the group, one after another like the hours on a clock, and a thick blue arm punches inward out of each. Then a huge white fist drops from above, with dust, a ring, a shake and a dark hand print. |
| **Shattered Air** | By hand | Punch the air and it cracks like glass, 10 m deep. Up to 30 normal enemies are knocked out of the world at once, and all of them come back two seconds later. Heavy enemies and bosses take the blow, and take it again. | A white arm hits the air and it cracks like a window. Crooked pale violet lines spread upright before you and far along the floor. Everyone in them blinks out and leaves a violet outline. The cracks stay faintly until they return. |
| **Open Corner** | Changes [Afterimage](#afterimage) | Each image is a hole in your shape. The first five normal enemies to run into it come out of the image before it, in front of its fists. With no image before it they come out in front of you. | The copy looks like any other. Enemies that touch it vanish in a slit of violet light and appear before the earlier one. |
| **Nobody Behind** | Changes [Null Field](#null-field) | The field no longer pushes. Each pulse moves up to ten normal enemies from behind you to the space in front of your fists. | With each violet pulse the enemies at your back vanish in slits of light and stand in a tight arc before you. |
| **Arm's Length** | Changes [Palm Strike](#palm-strike) | The palm goes into a hole in front of you and comes out in front of the toughest enemy within 15 m. | Your white arm goes into a small black hole with a violet rim. A bigger arm and hand come out before the far enemy. |
| **Left Standing** | Class, Epic | Each outline punches the first enemy that comes near it, once. | The violet outline turns toward an enemy that comes near and an arm of blue light shoots out of its chest. |
| **Without Rest** | Class, Legendary | Shattered Air recovers 40% sooner. | No new effect. It is ready more often. |
| **The Blow from Nowhere** | Class, Mythic | When those struck by Shattered Air come back, the same punch comes again out of the far end, toward you. | A black hole taller than a man opens at the far end and a giant white arm punches back toward you, with a shake. |

### Misdirection: Void + Aegis

**Class:** Riftguard. Hold still for the crowd, and let its blows land on somebody else.

**Rule:** When your barrier is struck, small rifts open around the toughest enemy you can see within 25 m. The blow comes out there, and one more from each enemy that touches you, up to five in all. Each hits as hard as your answer and Corrupts. Your barrier still takes the blow in full.

**How the rule looks:** A small dark violet whirl lies under your target. Small violet rifts open around it one after another, and a see-through golden arm shoots out of each and punches it. A slit of light flashes at each attacker.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Wrong Turn** | Automatic | A rift hangs in front of the toughest enemy near for 4 seconds, or 2 before a boss. Its blows and shots go in and come out in the middle of the thickest group. They cannot hurt you. | A tall violet mouth hangs between the big one and you and turns with you. Each blow it takes flashes as a dark line to the crowd, where a second rift opens. Out comes a golden shield, a violet arrow streak, a long steel slash or a slam with dust and a shake. |
| **Wrong Target** | By hand | Vanish and step out behind the enemy you aim at, up to 25 m away. Everyone within 4 m of where you stood finishes the swing, up to 20 of them, and every blow lands on that enemy. A boss loses at most 5% of its health this way. | You vanish through an upright violet tear and step out of another behind the target. A violet ring runs inward where you stood. Then golden fists shoot out of small rifts all around the target, as fast as a drum roll. |
| **Two Rings** | Changes [Bastion](#bastion) | A second ring opens under your target. While you stand in the first, each blow you take is answered against everyone in both. | A rift flashes above the target, and a second ring of golden light lies on the floor around it. Both rings flare up with each answer. |
| **Swing at Nothing** | Changes [Null Field](#null-field) | Enemies that the field pushes away swing once at the air. Up to five of those blows each pulse also land on your target. | Golden fists come out of rifts around the target with each pulse. The pushed enemies only show a slit of violet light. They are not seen swinging. |
| **Shield Door** | Changes [Rift Portal](#rift-portal) | The near mouth rides on your leading side and turns with you. Whoever runs into it comes out of the far mouth. | The near mouth hovers a step ahead of you, almost clear, and swings round with the way you run. Whoever touches it is gone in a slit of violet light. |
| **A Second Front** | Class, Epic | Each blow comes out twice: beside the toughest enemy you can see, and beside the second toughest. | A second dark whirl lies under another enemy, and rifts with golden fists open around both at the same time. |
| **Without Rest** | Class, Legendary | Wrong Target recovers 40% sooner. | No new effect. It is ready more often. |
| **The Hand from Nowhere** | Class, Mythic | Every fifteenth blow out of a rift is followed by a giant hand. It slams down on your target, hurts all within 4 m and throws the light ones. | A large rift opens in the air behind the target. A golden see-through hand as big as a cart slams flat on the floor, with gold and violet rings, dust and a hard shake. Light bodies fly. |

### Borrowed Strength: Soul + Ki

**Class:** Spirit Pugilist. Choose who to finish, because it decides your next blow.

**Rule:** A heavy blow executes a Fading enemy and bites a heavy one, and your fists take its strength for the next heavy blow. A crawler lunges, a chaser strikes three ways, a brute slams the ground, an exploding elite blasts a cone, and an adventurer or guardian strikes 15 m far.

**How the rule looks:** A pale green soul tears out of the body and flies to you. Glowing ghost arms close around your own, coloured by the kind of enemy, and go out with the blow.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **The Giant Within** | Automatic | A spirit three stories tall stands up around you for four seconds. Each time you punch, its fist comes down 6 m ahead of where you face, up to three times a second. | A see-through, sea green giant as tall as a house rises out of the floor around you and turns with you. When you punch, its arms swing and a blue arm as thick as a tree comes down ahead, with a ring, dust and a shake. |
| **Wear the Beast** | By hand | Leap into the enemy you aim at, within 15 m, and wear its body for five seconds. It takes the blows for you, up to 40% of your health, and strikes what it runs into. It bursts open at the end and you land a heavy blow. An adventurer or guardian only takes the blow. | You leap into the enemy and a glowing, see-through body in the colour of its kind closes around you, a little larger than you. It flashes when it is hit. At the end it bursts in a blue ring with a splash of blood, dust and a shake. |
| **Ancestors** | Changes [Afterimage](#afterimage) | Each image takes the shape of the last enemy whose strength you borrowed, and strikes once with that strength before it fades. | The copy is larger and glows in that enemy's colour, but it keeps your shape. Its first punch is a big white strike. |
| **Carried Off** | Changes [Ki Wave](#ki-wave) | Fading enemies the wave knocks down do not get up. They are executed, and each carries the wave 1 m further, up to 20 m. | Where the crest reaches a fading enemy, a pale green soul rips upward and the body is thrown on ahead of the wave. |
| **Short Leash** | Changes [Soul Drain](#soul-drain) | Each heavy blow pulls every threaded enemy one step closer, up to three steps. A heavy enemy or boss stays put, and you are drawn one step to it. | With each heavy blow the pale green threads flash and everyone on them jerks a step toward you. A heavy enemy pulls you instead. |
| **A Row of Ghosts** | Class, Epic | Your fists hold up to three strengths. Each heavy blow uses the oldest. | Up to three pairs of ghost arms in different colours sit around your own. Each heavy blow puts out the innermost pair. |
| **Without Rest** | Class, Legendary | Wear the Beast recovers 40% sooner. | No new effect. It is ready more often. |
| **The Borrowed God** | Class, Mythic | While you wear a body, every heavy blow has its strength, up to twice a second. | Each heavy blow also throws that enemy's own strike: a long white arm, three arms, a ring of dust or an orange blast. |

### Afterlife: Soul + Aegis

**Class:** Ghostguard. Let the barrier break on purpose, and take what is Fading while you are a ghost.

**Rule:** While you are Broken you are a ghost. You run through enemies, Mark all you touch and execute the Fading, up to 40 each time. Blows still hurt you. When your barrier returns you are solid again.

**How the rule looks:** When the barrier breaks, a pale green ring runs out and you become a see-through ghost with fainter copies trailing behind. Touched enemies get a pale outline. A ring that runs inward makes you solid again.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Locked Tomb** | Automatic | A tomb of pale light closes around the toughest enemy near and up to ten light ones beside it for 4 seconds. Each blow you take echoes inside and hurts them all. If your barrier breaks the doors burst open and the Fading inside are executed. | A small tomb of pale green light with pillars and a gabled roof sinks over the group and shuts its double door. It glows with each blow you take. If your barrier breaks, the doors are torn off and fly out, with dust, a flash and a shake. |
| **Give Up the Ghost** | By hand | Leave your barrier standing as an empty suit of light and fly 12 m out of it as a ghost. You are Broken from that moment. For 3 seconds the suit answers up to 30 enemies near it once a second, then it breaks like a full barrier. If you are Broken already you only make the flight. | You shoot forward as a pale ghost. Behind you stands a hollow golden figure in a golden bubble. Once a second it flares, a ring runs out and shields flash on the bodies near it. Cracks spread, then it bursts into splinters. |
| **Funeral Ring** | Changes [Bastion](#bastion) | If your barrier breaks inside the ring, it turns grey and stays until you are solid again. Marked normal enemies in it start Fading at half health. | When your barrier breaks, a pale ring runs out and the golden line on the floor turns grey green. It turns gold again once you are solid. |
| **Dead Reflection** | Changes [Mirror Ward](#mirror-ward) | The reflection is the attacker's own soul. It charges away and does not come back. A normal attacker is left Fading. A heavy one or a boss is only Marked. | The running figure is pale green, not gold. A stretched soul is pulled up out of the attacker, which turns ash grey with its ghost hanging half out of it. |
| **Parting Breath** | Changes [Soul Devour](#soul-devour) | Also devours at the moment your barrier breaks, and again when it returns. | As the barrier breaks and again as it returns, pale threads flash to the Fading and an extra pale green ring runs out. With no Marked enemy near, nothing shows. |
| **Sworn Twice** | Class, Epic | As you turn solid again, every Marked enemy within 10 m is answered as if it had struck you, up to 30. | As you turn solid, a golden shield flashes against every Marked enemy near you. A wide gold ring and a pale green one run out with a shake. |
| **Without Rest** | Class, Legendary | Give Up the Ghost recovers 40% sooner. | No new effect. It is ready more often. |
| **Outlived** | Class, Mythic | Every time your barrier breaks, an empty suit of light is left behind. The suit now walks at the thickest crowd. | The hollow golden figure now appears wherever your barrier breaks, and it walks on its own legs into the thickest crowd before it bursts. |

### Broken Guard: Ki + Aegis

**Class:** Gauntlet Knight. Break your own shell, and punch the pieces through the crowd.

**Rule:** When your barrier breaks, its pieces close around your fists as eight plates of light in place of flying out. Each heavy blow sends one plate 10 m through the crowd. It shoves light enemies ahead of it and Brands. Plates left over vanish when the barrier returns.

**How the rule looks:** Eight small golden shields rush in and circle your fists. With each heavy blow one flies out, wide and upright, pushing bodies ahead. It ends in golden splinters and a ring.

| Move | Kind | What it does | How it looks |
|---|---|---|---|
| **Iron Grip** | Automatic | A hand of light waits beside you for the next heavy enemy that strikes. It catches the blow and holds the arm for 2 seconds. Up to ten Branded enemies near feel half of every punch it takes. A boss is not held, but its next attack comes a second late. | An open hand of golden light floats beside your shoulder. When a heavy enemy strikes, it shoots over and closes into a big fist on its arm, with a ring, a short freeze and a shake. Golden streaks run from it to the others as you punch. |
| **Shell Breaker** | By hand | Punch your own barrier from the inside. What is left of it flies 14 m as one wall of light, up to 8 m wide. You are Broken then, with eight plates on your fists. If you are Broken already, throw every plate you have left at once in a fan, or one new plate if there is none. | A white arm strikes out and a row of tall golden shields, side by side like a wall, sweeps the crowd away from you. It breaks into a shower of golden splinters. If you are Broken already, a fan of single shields flies out instead. |
| **The Ring** | Changes [Bastion](#bastion) | Ropes of light stand around the edge. An enemy that is knocked into them from inside bounces back toward your fists, twice at most. Enemies walk in freely. | Three ropes of golden light hang between four posts, like a boxing ring. When a body hits them they tremble, flare and send it back. |
| **Punching Shields** | Changes [Guardian Shields](#guardian-shields) | A shield in the way of a heavy blow is punched out. It flies 12 m through the crowd and grows back in 4 seconds. | The circling shield in front of your fist shoots off through the crowd and breaks into golden splinters. A gap stays until it grows back. |
| **Collar Hands** | Changes [Spirit Fists](#spirit-fists) | The fists open. Up to three in each volley grab a Branded enemy at range and drag it within reach of your punches. Archers first. Heavy enemies and bosses are only hit. | Open golden hands on long arms reach from your shoulder, take hold of enemies and haul them in. A small ring marks each drop. |
| **There and Back** | Class, Epic | A plate turns round at the end of its flight and flies back to your fist. It hits again and drags light enemies toward you. | At the end of its flight the plate turns in a small golden ring and comes back to you, dragging bodies along. |
| **Without Rest** | Class, Legendary | Shell Breaker recovers 40% sooner. | No new effect. It is ready more often. |
| **The Unbroken Fist** | Class, Mythic | The last plate of each break leaves as one huge fist of light, 5 m wide. It flies 14 m and breaks marked walls. | The last plate is a golden fist taller than two men. It ploughs through the crowd and ends in dust, splinters and a strong shake. |

## Herald of Ruin

**Schools:** Fire, Frost and Blood. Mythic only, and the only class of three schools.

**What it does:** Fire, Blood and Frost at once. You hold all three Fusions: blood burns like a fuse, fire and frost blast into steam, and wounds freeze into spikes. You keep your hand-fired skill.

**Ruin:** An enemy that dies Burning, Bleeding and Chilled all at once goes off, and throws all three onto everyone near.

**How it looks:** The body tears apart in fire, a burst of blood and a blue ring. Enemies near it burn, bleed and turn pale with rime.

**Skill by hand:** none of its own. You keep the one you have.

## Looks to improve

These work, but have little or no look of their own today. Reading the effect code turned them up. This is the art to-do list.

| Section | Pieces |
|---|---|
| Fire | Melted Armor, Scorch, Kiln, Undying Flame |
| Frost | Ice Tomb |
| Blood | Returned in Kind, Deep Cut, Shared Pain, Feeding Pool, Arterial |
| Blade | Arrow Cutter, Razor Wind, Next in Line, Heavy Edge, Sheathe, Flash Step, The Unseen Edge |
| Force | Return Fire, Singularity, Pressure, Meteor, Third Step, Which Way Is Down |
| Necromancy | the state, Iron Fist, Titan, Death Guard, Blast Arrows, Rear Guard, Iron Grip, One Body |
| Lightning | Rebound, Least Resistance, Faraday Cage, Live Wire, Thunderclap, No Distance |
| Void | the state, Decay, Pitfall, Under the Giant, Unstable, The Long Yard |
| Soul | Open Shackle, Dragged Through, Tightening Grip, Tripwire, Splinters |
| Ki | Turn Away, Back Kick, The Last Punch, Death Touch, The Space Between Blows |
| Aegis | Still Standing |
| Common classes | Whirlwind, Shield Slam, Arcane Burst, Dash |
| Hellfire | Hell Lance |
| Searing Edge | Ring Left Behind |
| Riftfire | Riftfire |
| Dragon Fist | Bellows |
| Frozen Legion | March in White |
| Absolute Storm | The Absolute Storm |
| Martyr | Penitent Rite, Weeping Shields |
| World Cut | Crumbling Edge |
| Death Dominion | Fed by the Fallen |
| Vanishing Blow | Open Corner |
| Misdirection | Swing at Nothing |
| Borrowed Strength | Ancestors |

## Card texts to correct

In these five cases the card says one thing and the game does another. Each needs a choice: fix the text or fix the move.

| Card | It says | The game does |
|---|---|---|
| **Mass Hemorrhage** (Hemorrhage, Rare) | Bursts three enemies at once | Bursts four |
| **Raise Dead**, and its **Grave Wards** | A warrior holds one enemy, or two with a ward | It holds three, or four with a ward |
| **Conflagration** (Fire, merged) | The whirls grow with everyone who dies in them | They last longer, but stay the same size |
| **The Long March** (Rift Legion) | The rifts open in walls | They open at the last free floor within 16 m, so in a large room they stand in the open |
| **The Sun's Edge** (Searing Edge, Mythic) | Every line turns and ignites again | Closed rings do not, so Ring Left Behind gains nothing |
