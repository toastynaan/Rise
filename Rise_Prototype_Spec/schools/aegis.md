# AEGIS — Protection

**Status:** draft for the designer to review. Nothing here is built. Every piece is N (new) unless marked. The barrier grew out of Psychic Barrier in the vision pack (V).

**Fantasy:** every blow meant for you lands on them.

**State: Branded.** An enemy that strikes the barrier is Branded for six seconds. Some shields Brand from a distance. Each time the barrier is struck, every Branded enemy nearby feels that blow too. One Crawler hits the player and twenty enemies flinch.

**Strength:** being surrounded. The harder the crowd presses, the more it hurts itself.
**Weakness:** the five seconds after the barrier breaks. It is also weak against enemies that never come close.
**Plays like:** Brand the crowd, dive in, let it hit you, get out before the barrier breaks, and go again.

## The barrier

These rules hold for the whole game. Every number is a starting value.

| Rule | Value |
|---|---|
| Who has one | Any player with at least one Aegis ability. There is only ever one barrier. |
| Size | 30, +2 for each Aegis mastery, +1 for each point of Fortitude. Never more than the player's maximum health. |
| What it takes | Every kind of damage, after armor, before health. If a blow is bigger than what is left, the rest reaches health. |
| Grace period | A blow on the barrier gives the normal 0.3 s in which nothing can hurt the player. |
| Smallest blow | Every blow removes at least 5% of the full barrier, however weak the enemy. |
| Refill | After two seconds without being hit, it fills completely in two more. |
| Other refills | All abilities, passives, items and Fusions together restore at most 3% of the full barrier a second. |

### The answer

When the barrier is struck, it **answers**:
- The attacker takes 10 damage, +1 for each Aegis mastery. It is knocked back a step and Branded, even if it is an Archer across the room.
- Every other Branded enemy within 12 m takes half of that, up to the 20 nearest.
- Answers are side effects. They set off no other side effects, and the shared half does not Brand anyone.
- The grace period limits blows to about three a second, so it also limits answers.

### The break

- When the barrier reaches zero it **breaks**. The pieces fly out, deal the answer's damage to everything within 4 m, Brand it and throw light enemies back.
- The player is then **Broken** for five seconds. Nothing can restore the barrier in that time, and blows are not answered.
- After five seconds it returns at one third, even in the middle of a crowd.
- Nothing may shorten Broken below three seconds.

### Why the player cannot be safe forever

- Twenty blows always break a full barrier. In constant contact that takes about six seconds, or eight with the most refilling allowed.
- Guardian Shields and Mirror Ward can catch a blow before it reaches the barrier. After either one catches a blow, the next always goes through. With both, a barrier in constant contact lasts about 20 seconds at most.
- Broken cannot be skipped. The player earns the full refill by leaving the crowd.

### Fortitude

Each point gives armor and less crowd pushing (doc 06), +1 barrier, and +1.5% Aegis damage. The damage is lower than the +2% from Might because the same point also protects.

### Words used below

- **Blow:** any hit the player takes, on the barrier or on health, and any hit caught by a Guardian Shield or a mirror. A caught blow is answered like a blow on the barrier, unless the player is Broken.
- **Bosses and heavy enemies** can be Branded and take answers in full. They are not thrown.
- Enemies walk through every Aegis shape. None of them block paths or change how the swarm moves.

## Aegis abilities

| Ability | Covers | First pick | |
|---|---|---|---|
| Shield Throw | Range | Yes | N |
| Guardian Shields | Near | Yes | N |
| Bastion | Crowd | No | N |
| Retribution | Tough enemies | No | N |
| Mirror Ward | Movement | No | N |

Either first pick can carry the first minute. A Crawler has 8 health. One shield hit kills it, and so does one answer.

### Shield Throw

| Tier | What it does |
|---|---|
| Common | Every 1.4 s a shield flies at the nearest enemy, bounces to two more and returns to the player. 10 damage. It Brands what it hits. |
| Uncommon | On its way back it strikes everything between it and the player. |
| Rare | **Ricochet:** it bounces twice as often, and off walls too. **Great Shield:** one wide shield that flies straight and carries a row of bodies ahead of it. |
| Epic | The shield remembers. Each blow taken since the last throw makes the next shield bigger, up to three times the size. |
| Legendary | **Skyfall:** every fifth shield goes up instead. It lands as a tower-sized shield on the toughest enemy, Brands everything within 5 m and breaks marked walls. |

Ranks raise: damage, cooldown, bounces, shields, size.
Why it fits: the shield returns to where the player is now. Running around the crowd drags it through the middle.

### Guardian Shields

| Tier | What it does |
|---|---|
| Common | Two shields circle the player and bash what they meet. 9 damage and a short shove. A shield can catch a blow. It then shatters, its shards fly at the enemies in front of it, and it regrows in four seconds. |
| Uncommon | Shards Brand what they hit. |
| Rare | **Phalanx:** the shields stop circling. They lock together in front of the running player and plow the way open. **Satellites:** bigger shields that circle far out, at 5 m. |
| Epic | Landing from a jump drives every shield into the ground and sends out a ring that throws light enemies. |
| Legendary | **Closing Ring:** every eight seconds the shields fly out to 8 m, then rush back in and sweep the crowd to the player's feet. |

Ranks raise: shields (at most six), damage, turning speed, size, time to regrow.
Kept apart from Blade Orbit: blades cut and never stop. Shields shove, break and are launched.

### Bastion

| Tier | What it does |
|---|---|
| Common | Every nine seconds a great shield slams down at the player's feet for 14 damage and leaves a 4 m ring of light for four seconds. While the player stands in the ring, each blow is answered against every enemy in it, up to 30. |
| Uncommon | Enemies that step over the line are Branded. |
| Rare | **Citadel:** the ring is far larger, and enemies inside walk slower. **Marching Order:** a smaller ring that moves with the player. |
| Epic | Each blow taken in the ring raises a tower shield at its edge, up to eight. When the ring ends they topple outward and crush whatever they fall on. |
| Legendary | **Falling Keep:** a shadow follows the player for one second, then a keep of light drops on that spot. It crushes everything within 7 m, leaves the player unharmed and breaks marked walls. |
| Mythic | **Walking Fortress:** the ring never ends and moves with the player. The towers topple every time eight have risen, and a keep falls every fourth time. |

Ranks raise: ring size, damage, duration, cooldown, answer damage inside.
Why it is not a safe zone: the ring protects nothing. It pays the player to stand where the crowd is thickest, and the barrier drains as fast as ever.

### Retribution

| Tier | What it does |
|---|---|
| Common | Every four seconds a hammer of light falls on the toughest enemy within 10 m for 20 damage. It falls once more for each blow the player took since last time, up to five more. |
| Uncommon | Each hammer Brands the enemies around its target. |
| Rare | **Eye for an Eye:** all the hammers become one, which hits half again as hard as they would together. **Judgment:** the hammers fall on different Branded enemies and hit everything within 2 m. |
| Epic | A blow from a heavy enemy, elite or boss counts as three. The limit rises to eight. |
| Legendary | **The Sentence:** every twelve seconds a hammer appears above the toughest enemy. For five seconds it grows with each blow the player takes. Then it falls. |
| Mythic | **Day of Reckoning:** when the barrier breaks, a hammer falls on every Branded enemy in the room, up to 30. At most once every 20 seconds. |

Ranks raise: damage, cooldown, reach, width, most hammers.
**Limit:** The Sentence never takes more than 10% of a boss's health.

### Mirror Ward

| Tier | What it does |
|---|---|
| Common | Every five seconds a tall mirror appears on the player's side nearest the crowd and stays with them for three seconds. It catches up to three blows from that side. Each time, the attacker's reflection steps out and charges back through the crowd, hitting everything for 8 m. |
| Uncommon | Shots, cleaves and slams are reflected as themselves: an arrow flies back as an arrow, and a Knight's cleave comes back as a cleave. |
| Rare | **Twin Mirrors:** a second mirror behind the player. **Dark Glass:** one mirror, and its reflections are twice the size and throw light enemies aside. |
| Epic | A mirror that is not used up stays standing where it ends, for four seconds. Running through it sends the player's own reflection charging ahead. |
| Legendary | **Hall of Mirrors:** four mirrors open around the thickest group. A reflection that reaches one comes out of another, up to three times. |

Ranks raise: damage, cooldown, blows caught, reach, time it lasts.
**Limits:** at most eight reflections at once. A reflection hits harder when its owner is bigger: normal 1, heavy or elite 3, boss 6. It uses Aegis damage, not the enemy's own numbers.
Why it works on touch damage: the mirror copies the attacker, not only the projectile. The player aims it by choosing which side to turn to the crowd, and a Brute makes a better reflection than a Crawler.

## Aegis passive cards

| Passive | Effect |
|---|---|
| Friendly Fire | When a Branded enemy strikes the player, its blow also hits every enemy within 2 m of it. |
| First Blow | The first blow on a full barrier is answered with a ring of light that throws light enemies within 6 m. |
| Through the Gap | For two seconds after the barrier breaks, the player runs straight through enemies. Everything they pass is Branded. The player can still be hurt. |

## Aegis classes

**Movement skill for both: Shield Surf.** The player jumps onto a shield and rides it over the heads of the crowd for 1.5 seconds, steering as they go. Everything ridden over is hurt and Branded. Pressing jump ends the ride early with a high leap. The player can still be shot. Cooldown 6 s.

### Bulwark · Guardian

Stands in the middle and dares them.

| | |
|---|---|
| Fixed points | Fortitude, Vitality |
| Hand-fired skill | **Challenge:** Brands every enemy within 14 m, and normal enemies rush the player at double speed. For three seconds the barrier drains but cannot break. Then it always breaks, in one huge wave that is stronger for each blow it took. If the player is Broken, the call still works and the wave is half as strong. Cooldown 14 s. |
| Suits | Bastion, Retribution |
| Core (level 10) | **Count of Five:** every fifth blow without a three-second pause is answered with a wave that hits everything within 5 m. A break resets the count. |
| Synergy (25) | **Shared Verdict:** when an ability from another school hits a Branded enemy, that enemy is answered as if it had struck the barrier. At most five times a second. |
| Specialization (50) | **Stand Fast:** while the player stands still the crowd cannot push them, and each blow is answered against everyone touching them. |
| Epic (75) | Count of Five survives a break, and blows are answered even while Broken. |
| Legendary (100) | Challenge's wave goes out three times, each one wider. |
| Mythic (125) | **Human Shield:** while Broken, every second blow lands on the nearest Branded enemy instead of the player and uses up its Brand. At most eight for each break. |

### Vanguard · Warrior

Never stops moving, and goes through instead of around.

| | |
|---|---|
| Fixed points | Fortitude, Agility |
| Hand-fired skill | **Battering Ram:** for two seconds the player charges behind a shield as wide as a doorway, steered with the camera. It gathers up to 30 bodies and crushes them against the first wall it meets, or throws them at the end. It breaks marked walls. Heavy enemies are pushed slowly. A boss stops it and takes the whole hit. Cooldown 9 s. |
| Suits | Shield Throw, Guardian Shields, Mirror Ward |
| Core (level 10) | **Bowl Over:** while the barrier is above half, running into a normal enemy knocks it aside, hurts it and Brands it. Each body costs 1% of the barrier. At most eight a second. |
| Synergy (25) | **Fresh Guard:** when the barrier fills up, every ability from the player's other schools fires at once. At most every eight seconds. |
| Specialization (50) | **Headlong:** landing on an enemy hurts it and bounces the player up again. Each bounce hits a wider circle, up to five in a row. |
| Epic (75) | Bowl Over works whenever the player has any barrier. Above half, it moves heavy enemies too. |
| Legendary (100) | Two shield-bearers of light run beside Battering Ram, making it three shields wide. It gathers up to 60 bodies. |
| Mythic (125) | **The Long Charge:** while the player keeps running, shields of light join the line beside them, one a second, up to nine. The line plows through normal enemies and costs no barrier. Stopping or breaking ends it. |

### Names as the class grows

| Line | Common | Uncommon, Rare | Epic, Legendary | Mythic |
|---|---|---|---|---|
| Aegis, Guardian | Bulwark | Bulwark | Living Citadel | The Last Wall |
| Aegis, Warrior | Vanguard | Vanguard | Siegebreaker | The Long Charge |

## For anyone designing an Aegis Fusion

- **Moments to use:** a blow lands, the barrier answers, the barrier breaks, the barrier fills up, the player is Broken.
- **State to use:** Branded.
- **Do not add** a second barrier, a way to skip Broken, or refilling above the shared 3% a second. Divine Flame's Burning Halo and Martyr's paid health should both count toward that 3%.

## Aegis: for the designer to review

- **Being hit is the trigger.** This is the centre of the school. It has to feel like an attack and not a mistake.
- **Barrier strength.** Five seconds Broken and the 5% smallest blow are what keep the school dangerous. Test these two first.
- **Fortitude would raise Aegis damage.** Doc 06 lists Fortitude as the damage type but gives no number.
- **The Blood Reaper's red shell** (Epic) also absorbs damage. If the player has Aegis, it should fill the barrier under the 3% rule. Otherwise it is a second barrier.
- **Red Communion** (Blood Rite, Mythic) is close to Branded. It lasts four seconds and uses damage to health, so both can stay.

## Aegis Fusions

Everything here is new (N), except the abilities being transformed that are already built. "Answer", "blow", "Branded" and "Broken" mean what the barrier section says. Nothing here adds a second barrier, refills it past 3% a second or shortens Broken.

| With | Fusion | The picture | How it changes play |
|---|---|---|---|
| Nature | **Briarheart** | Strike the gardener and the whole garden strikes back. | Plant first, then get hit within sight of the garden |
| Earth | **Monolith** | Stone climbs onto the player, plate by plate. | Sweep the floor for stone, then wade in |
| Frost | **Hollow Ice** | The player steps out of their own frozen shell and leaves it in the crowd. | Choose where to break, run, then come back for the ones stuck to it |
| Lightning | **Countercurrent** | The one who hit you is the way out. | Take a hit, then run through whoever gave it |
| Void | **Misdirection** | The crowd punches you, and their fists come out beside the boss. | Let the weak ones surround you while you keep the big one in view |

### Briarheart · Aegis + Nature

**Rule.** When the barrier is struck, every plant within 15 m of the player answers too. It lashes everything within 2.5 m of itself and adds a stack of poison. One blow hurts each enemy once, however many plants reach it. The normal limit of 12 plants holds.

**How it plays.** Grow the garden along the path the crowd will take. Then stop at the end of it and be hit.

| Piece | What it does |
|---|---|
| Thorn Vines → Hedge Knights | A vine within 3 m of the player leans over and catches a blow for them, then withers. It follows the rule for caught blows: the next one goes through |
| Entangling Roots → Kept Close | The roots rise around the player instead of under the crowd. The light enemies touching the player are Rooted there. Rooted enemies still bite, so the player keeps the weak ones close and the blows coming. At most eight |
| Shield Throw → Seed Shield | At the far end of its flight the shield drops a seed, and a thorn vine grows there. At most one every four seconds |
| New: **Old Oak** | Every 16 s a tree grows where the player stands and lives for ten seconds. Each blow the player takes within 8 m shakes it, and three heavy acorns drop on enemies beneath. A blow from a boss or heavy enemy shakes loose ten. It counts as one plant |
| Hand-fired skill: **Full Bloom** | A thorn flower opens on the back of every Branded enemy in view for six seconds, up to 20. Each flower answers like a plant, so the crowd becomes the garden. Flowers do not count toward the 12. With nobody Branded, it Brands the five nearest first. Cooldown 14 s |

**Class line:** Thornguard → Oaken Warden → The Garden at War.

### Monolith · Aegis + Earth

**Rule.** Loose stone the player runs over climbs onto them as armor plates, up to six. Each blow on the barrier knocks one plate off, and it flies through up to three enemies on that side. Each plate also makes the player 3% slower. With all six on, the crowd cannot push them. Plates do not reduce the damage of a blow. They fall off when the barrier breaks, and running over stone does nothing until it returns.

**How it plays.** Run a lap through the statues to dress for the fight, then walk into the crowd and let them hit the stone off.

| Piece | What it does |
|---|---|
| Stone Golem → Squire | Between holds, the golem picks up loose stone and claps it onto the player, one plate every two seconds |
| Retribution → Headstones | The hammers become stone slabs. They stay standing where they fall, as loose stone |
| Rampart → Drawbridge | When the player runs through the wall, it drops flat on the crowd in front and they charge across it. It counts as the wall falling, so it costs nothing extra |
| New: **Gargoyle** | A gargoyle sits on the player's back, asleep. Every fifth blow wakes it. It leaps on the attacker, drags it through the crowd for 8 m, then flies back and sleeps. It rides on heavy enemies and bosses for three seconds instead, clawing. It is not a summon |
| Hand-fired skill: **Giant's Skin** | All loose stone within 10 m, up to 12 pieces, climbs onto the player. For six seconds they are a stone giant, up to 4 m tall with all 12. Each step crushes light enemies and each landing shakes the floor. The barrier drains as usual, and a break ends it. With no stone near, four pieces rise first. Cooldown 20 s |

**Class line:** Stone Guardian → Walking Monolith → The Mountain Awake.
**Stone Guardian** is the designer's own example.

### Hollow Ice · Aegis + Frost

**Rule.** When the barrier breaks, it does not fly apart. It freezes into a hollow shell where the player stood, for three seconds. Up to 20 normal enemies within 4 m go on striking the shell, and each one that does is Frozen to it. Heavy enemies that touch it turn Brittle and go on after the player, and so do bosses. The shell shatters when the player's attack hits it, or when its time is up, and hurts everything stuck to it.

**How it plays.** The break is now the trap. Pick the thickest spot to break in, get out while they beat on an empty shell, then turn around and shatter it. The player is still Broken and everyone else is still coming.

| Piece | What it does |
|---|---|
| Ice Shards → Icicle Fringe | Shards wait on the barrier, up to 12. Each blow fires three of them through the attacker and into those behind. While the player is Broken, they fly at the nearest enemy as usual |
| Ice Prison → Shared Sentence | The prisoner's ice also stores every answer the barrier gives, wherever the player is. The limits on a break of Brittle ice still hold |
| Mirror Ward → Frozen Likeness | Reflections are made of ice and stay standing where their charge ends, up to eight. The next blow the mirror catches sends them all charging again, once |
| New: **Winter Guard** | Every 10 s, five empty suits of ice armor stand up in a row between the player and the crowd. Each grabs the first enemy to reach it and freezes with it. Two seconds later the pair shatters. Everyone else walks past. A suit makes a heavy enemy Brittle and does not hold it |
| Hand-fired skill: **Shell Game** | Four hollow shells of the player appear in a ring where they aim. For three seconds up to 40 normal enemies within 12 m of it turn on the shells instead and freeze to them. Then all four shatter. The barrier is untouched. Cooldown 16 s |

**Class line:** Frostguard → Knight of the Hollow Ice → The Empty King.
**Limits:** Frozen enemies follow Frost's thaw rules and its limit of 100. Enemies that cannot be Frozen yet ignore the shells. This is the only place where enemies attack something other than the player.

### Countercurrent · Aegis + Lightning

**Rule.** The answer no longer knocks the attacker back. It leaves the attacker Shocked and numb, along with the two enemies beside it. When the player runs through a numb enemy, the barrier answers as if it had been struck, but loses nothing. At most three of these a second. Each enemy can go numb once every three seconds, as always.

**How it plays.** A hit points to the way out. Run through the one who gave it, come out the other side, and turn back in.

| Piece | What it does |
|---|---|
| Ball Lightning → Rally | The ball comes back to the player by itself and bounces off the barrier toward the thickest group, faster each time, up to six bounces. While the player is Broken it flies past |
| Electric Field → Second Pulse | Each time the player runs through a numb enemy, the field flashes to twice its size and strikes everything in it once. At most once a second |
| Retribution → Thunder Hammer | A hammer also falls for each numb enemy the player ran through. It lands as lightning and leaves the target Shocked. The limit on hammers holds |
| New: **Thunder Gate** | Every 10 s two tower shields slam down 8 m ahead of the player, 4 m apart, and stand for five seconds. If the player runs between them, the gate wakes. Each enemy that follows through it is struck and goes numb, up to 30 |
| Hand-fired skill: **Take the Bolt** | The player raises a shield and the sky strikes it. The bolt costs a fifth of the full barrier and runs out through the floor. Up to 60 enemies within 12 m go numb for two seconds, Shocked or not. In that time the limit of three a second is lifted, up to 30 answers in all. While Broken, it reaches half as far. Cooldown 14 s |

**Class line:** Stormguard → Thunder Templar → The Shield of Storms.
**Limits:** heavy enemies still block the way when numb. Bosses never go numb and are only Shocked.

### Misdirection · Aegis + Void

**Rule.** When the barrier is struck, small rifts open around the **target**: the toughest enemy the player can see within 25 m. The attacker's blow comes out there, and so does one from each other enemy touching the player, up to five in all. Each lands for the answer's damage and leaves the target Corrupted. The barrier still takes the attacker's blow in full. The rifts are too small for anything else and do not count as portals.

**How it plays.** Bosses usually make the player clear the small ones first. Here the small ones are the weapon. Let them close in, keep the big one in view, and leave before the barrier breaks.

| Piece | What it does |
|---|---|
| Null Field → Swing at Nothing | Enemies the field pushes away swing once at the empty air. Those blows also land on the target, up to five each pulse |
| Rift Portal → Shield Door | The near mouth rides on the player's leading side like a shield, and turns with them. Whoever runs into it comes out at the far mouth. This changes one portal rule: the near mouth no longer stays where it opened. The limits on enemies still hold |
| Bastion → Two Rings | A second ring opens under the target. While the player stands in the first, enemies in both are answered |
| New: **Wrong Turn** | Every 12 s a rift hangs in front of the toughest enemy nearby for four seconds. Its blows and shots go in and come out in the middle of the thickest group, and cannot hurt the player. Around a boss it lasts two seconds. Only its near attacks and shots go in, not rings on the floor or a charge |
| Hand-fired skill: **Wrong Target** | The player vanishes and steps out behind the enemy they aim at, up to 25 m away. Everything within 4 m of where they stood, up to 20 enemies, finishes its swing, and all of those blows land on that enemy. A boss takes at most 5% of its health this way. Cooldown 12 s |

**Class line:** Riftguard → Void Templar → The Hand from Nowhere.

The other Aegis Fusions: Fire is in `fire.md`, Blood in `blood.md`, Soul in `soul.md`, Necromancy in `necromancy.md`, Blade in `blade.md`, Force in `force.md` and Ki in `ki.md`.
