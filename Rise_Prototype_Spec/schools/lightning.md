# LIGHTNING — Overload

**Fantasy:** the living storm. The crowd is the wire, and the player is the fastest thing in it.

**State: Shocked.** The next hit on a Shocked enemy, from any school, **discharges** it: an arc jumps to the nearest other enemy within 4 m, hurts it and leaves it Shocked. (B) An arc never discharges the enemy it hits, so one hit makes one jump.

Two new rules complete it:

- **Numb.** (N) A discharged enemy goes numb for 0.8 seconds. Its touch does no harm and the player can run straight through it. It keeps walking and is not pushed. An enemy can go numb once every three seconds. A heavy enemy that goes numb still blocks the way, and its touch hurts half as much. Bosses never go numb.
- **Earthing.** (N) When a heavy enemy or a boss is discharged with nobody in reach, the arc strikes that enemy instead, at most once a second. Today Shocked does nothing to a boss.

**Strength:** packed crowds, and getting out of them. Every body is a wire and a possible way through.
**Weakness:** it never holds a crowd back. The gap closes in under a second, and a player who stands still is buried.
**Plays like:** shock the front rank, set it off, and run through the gap before it closes.

### How Lightning survives

In bot runs Lightning died most on floors 2 and 3. Enemies hurt by touch, and their bodies box the player in. Force pushes them away and Frost stops them. Lightning makes them harmless for a moment, so a closing ring has a door in it.

- At base run speed, 0.8 seconds is about 6 m. That is enough to cross a ring, and not enough to rest in one.
- Electric Field opens the way ahead of the player.
- Lightning Step is the way out when nothing is numb.

The bot runs away from crowds, so it will not show whether this works. It needs a bot that runs through numb enemies, or a person.

## Lightning abilities

| Ability | Covers | First pick | |
|---|---|---|---|
| Lightning Bolt | Range | Yes | B |
| Chain Lightning | Crowd | Yes | B |
| Thunderstorm | Tough enemies | No | B |
| Electric Field | Near | No | B |
| Ball Lightning | Movement | No | N |

### Lightning Bolt

| Tier | What it does |
|---|---|
| Common | A bolt from the sky strikes the nearest enemy and leaves it Shocked. |
| Uncommon | The floor stays live for a second where it lands. Whoever steps on it is Shocked. |
| Rare | **Forked:** twice as many strikes, each weaker. **Thunderclap:** strikes more than twice as wide and harder, but slower. |
| Epic | **Strikes Twice:** each bolt leaves a glowing mark. A second later another bolt hits the same spot, so the player leads the crowd over the marks. The second bolt leaves no mark. |
| Legendary | **Walking Bolt:** every fifth bolt stays lit and walks through the crowd for three seconds, like a leg of light. One at a time. |

Ranks raise: strikes, damage, cooldown, strike size, arc damage.

### Chain Lightning

| Tier | What it does |
|---|---|
| Common | Strikes the nearest enemy, then jumps to three more. Each jump is a little weaker. |
| Uncommon | It looks for Shocked enemies first, and jumping to one does not use up a jump. At most twice its normal number of jumps. |
| Rare | **Overload:** grows stronger with each jump, up to three times the first strike. **Twin Chain:** a second chain starts from another enemy. |
| Epic | **Full Circuit:** when the chain runs out it leaps back to the player, then out again at the enemies on the other side. Once a cast. |
| Legendary | **Living Current:** the chain does not run out. It races from body to body while a fresh enemy is in reach, up to 40. The player keeps the crowd tight to keep it alive. |
| Mythic | **The Grid:** every enemy the current passed stays joined to the next by a thin thread. When the current ends, the whole line is struck from the sky at once. |

Ranks raise: jumps, damage, cooldown, jump distance, arc damage.
Limits: a chain never hits the same enemy twice, except with The Grid's last strike. From Legendary, a jump rank raises the limit of 40 by two, and Twin Chain shares that limit between its chains.

### Thunderstorm

| Tier | What it does |
|---|---|
| Common | A storm over the thickest group. It strikes the enemies beneath it again and again, and every third strike hits the biggest one. |
| Uncommon | **Rod:** when it strikes a heavy enemy or a boss, the current also runs to three enemies at its feet. |
| Rare | **Tempest:** strikes twice as often, each weaker. **Eye of the Storm:** the storm is smaller, and stays over the player. |
| Epic | **Downpour:** the storm rains. Arcs jump twice as far from wet enemies, and they stay wet for four seconds after leaving it. |
| Legendary | **Hammer of the Sky:** the cloud darkens for its last second, then drops one huge bolt on the biggest enemy beneath it. The bolt breaks marked walls. |

Ranks raise: damage, duration, time between strikes, storm size, cooldown.
Change from the build: every strike picks a random enemy today. Lightning finding the tallest thing is what makes this the answer to tough enemies.

### Electric Field

| Tier | What it does |
|---|---|
| Common | A field around the player. Arcs strike three enemies inside it again and again. It strikes those in the player's path first, and Shocked ones before fresh ones. |
| Uncommon | An enemy that touches the player is Shocked at once, even between strikes. |
| Rare | **Faraday Cage:** strikes twice as many enemies, each weaker. **Live Wire:** hits and arcs much harder, in a smaller field. |
| Epic | **Slipstream:** while the player runs, the field stretches into a long wedge ahead of them. Standing still, it is a circle again. |
| Legendary | **Trip Switch:** when enemies close in on every side, all Shocked enemies in the field discharge together and the ring goes numb. At most once every eight seconds. |

Ranks raise: enemies struck, damage, field size, time between strikes, arc damage.
Change from the build: it strikes at random today, so it seldom hits one enemy twice and seldom discharges anything. The small knockback is removed, because Numb does its job.

### Ball Lightning

| Tier | What it does |
|---|---|
| Common | A ball of lightning appears a few steps ahead, hangs there for six seconds and strikes enemies near it. If the player runs into it, it flies off the way they were running, shocks all it passes and bounces off walls. |
| Uncommon | Each bounce makes it faster and stronger, up to five bounces. |
| Rare | **Scatter:** three small balls that fly apart when hit. **Great Ball:** one slow, heavy ball that lasts twice as long and rolls through everything. |
| Epic | A flying ball that meets a heavy enemy or a boss circles it, striking, until it fades or the player knocks it loose. |
| Legendary | **Keep It Alive:** each time the player hits the ball, it starts its time again and grows, up to three sizes. |
| Mythic | **Storm Heart:** hit a full-sized ball once more and it shoots up and becomes a thunderhead. For five seconds it strikes every Shocked enemy in the chamber once a second. |

Ranks raise: damage, cooldown, time it lasts, reach of its strikes, speed.
Limits: two balls at once, or six small ones. Each ball strikes three enemies at a time. A ball can be hit once a second, and lasts 20 seconds at most.
Why it fits: the crowd is always behind the player. Knock the ball at a wall and it comes back through everything that follows.

## Lightning passive cards

| Passive | Effect | |
|---|---|---|
| Conductor | A shock arc strikes two enemies, not one. | B |
| Slip Through | Running through a numb enemy makes the player 25% faster for a second. It does not add up. | N |
| Last Spark | An enemy that dies Shocked throws its charge at the toughest enemy within 8 m. One enemy can be hit by five sparks a second. | N |

## Lightning classes

**Movement skill for both: Lightning Step.** The player becomes a bolt and appears up to 9 m ahead. They pass through enemies, not walls, and cannot be hurt on the way. Fresh enemies they pass are Shocked, and Shocked ones discharge. Half a second later, thunder strikes the spot they left, where the crowd was closing in. (N)

### Stormcaller · Mage

Places the storm, stays far from it, and stretches the crowd out.

| | |
|---|---|
| Fixed points | Intelligence, Wisdom |
| Hand-fired skill | **Thunder Spear** (B) |
| Suits | Lightning Bolt, Chain Lightning, Thunderstorm |
| Core (level 10) | **Long Arc:** shock arcs reach 8 m and jump to the farthest enemy, not the nearest. The longer the jump, the harder the hit, up to double. |
| Synergy (25) | **Conduction:** an arc carries one other state from the enemy it leaves to the enemy it hits, at half strength. Frozen arrives as Chilled. A carried state is not carried again. |
| Specialization (50) | **Lightning Rod:** the spear stays standing in the last tough enemy it hits, or where it lands. For five seconds bolts, chains and storms go to the spear, not to the nearest enemy. |
| Epic (75) | Up to three spears can stand at once. Each strike goes to the next spear in turn. |
| Legendary (100) | Thunder Spear forks at each enemy it goes through and throws a smaller spear to each side. At most twelve, and they do not fork. |
| Mythic (125) | **No Distance:** arcs reach any enemy the player can see. At most 40 arcs a second. |

### Stormrunner · Assassin

Never stops, and goes through the crowd instead of around it.

| | |
|---|---|
| Fixed points | Agility, Intelligence |
| Hand-fired skill | **Ride the Lightning:** the player becomes the current and leaps from body to body through up to eight enemies ahead, Shocked ones first. Each is struck and discharged. The player steps out behind the last one and cannot be hurt on the way. (N) |
| Suits | Electric Field, Ball Lightning |
| Core (level 10) | **Thunder at Your Heels:** for every 10 m the player runs, lightning strikes the closest enemy behind them. Skills and jumps do not count. |
| Synergy (25) | **Two Places at Once:** after Lightning Step or Ride the Lightning, the next ability from another school fires twice: from where the player left and from where they arrived. |
| Specialization (50) | **Too Fast to Touch:** while the player keeps running, the enemy in their way goes numb just before it touches them. One enemy every half second. It stops working when the crowd stops the player. |
| Epic (75) | An enemy numbed that way is also struck, and its arc jumps to the next one in the player's path. |
| Legendary (100) | The path of Ride the Lightning stays lit. A second later thunder strikes along all of it, in order. |
| Mythic (125) | **Become the Storm:** after two seconds of running without a stop, the player is lightning. They pass through normal enemies unharmed and strike each one. Stopping, or being hit by anything else, ends it. |

Nothing is stored or spent. Thunder at Your Heels fires by itself, and Become the Storm starts when the player keeps running.

### Names as the class grows

| Line | Common | Uncommon, Rare | Epic, Legendary | Mythic |
|---|---|---|---|---|
| Lightning, Mage | Stormcaller | Stormcaller | Tempest Magus | The Endless Storm |
| Lightning, Assassin | Stormrunner | Stormrunner | Thunderstrider | The Living Bolt |

## Lightning: for the designer to review

- **Numb.** The new center of the school, and the answer to how it survives.
- **Shocked now works on heavy enemies and bosses,** through Earthing.
- **Ball Lightning is something the player runs into.** No other ability works like that.
- **Stormcaller's fixed points** become Intelligence and Wisdom. The build gives Might and Agility.
- **Conduction carries other schools' states.** It needs watching in Fusions that spread a state themselves.

## Lightning Fusions

Everything in this section is new (N). Two names and ideas come from the designer: Storm Edge and its rule, and the vision pack's Dimensional Storm, Spirit Storm, Storm Legion, Storm Emperor and Thunder Executioner.

In every entry, lightning made by the Fusion's rule is a side effect. It discharges nobody and sets off no other rule. Every hand-fired skill still works, in a weaker form, when nothing nearby is ready for it.

| With | Fusion | The picture | How it changes play |
|---|---|---|---|
| Void | **Dimensional Storm** | An enemy vanishes, and the lightning chases it to where it went. | Send enemies away so that the crowd stands in between |
| Soul | **Spirit Storm** | The dead stand a moment longer and pass the lightning on. | Kill your way toward the next crowd, and the lightning follows |
| Necromancy | **Storm Legion** | Lightning is what wakes the dead. | Fight over your graves, so the strikes land on them |
| Blade | **Storm Edge** | One cut, and the enemy behind falls apart too. | Pick who to cut by who stands beside them |
| Force | **Skyhold** | The crowd, held overhead, is the thundercloud. | Lift the first rank and let the next one walk under it |

### Dimensional Storm · Lightning + Void

**Rule.** When Void relocates a Shocked enemy, lightning goes after it: a bolt runs from the spot it left to the spot where it arrives, and strikes everyone in between. Walls do not stop it. At most six bolts a second, and ten enemies struck by each.
**Play.** The two ends of a relocation aim the bolt. Stand so that the thickest part of the crowd lies between them.

| Piece | What it does |
|---|---|
| Rift Portal → Storm Door | The near mouth Shocks whoever runs into it. Each of them then draws a bolt across the room to the far mouth, so the door fires for as long as the crowd keeps coming |
| Spatial Collapse → Snapback | A second after the fold, up to 12 normal survivors are put back where they stood. Lightning follows each one out, in a star |
| Thunderstorm → Storm Below | Every bolt goes through the floor and comes up under the second thickest group. One storm strikes two crowds, one from above and one from beneath |
| New: **Crossed Skies** | Every 10 s, up to eight normal enemies close to the player trade places with eight from the far side of the crowd. All of them are Shocked first, so the bolts cross in the middle |
| Class skill: **Banishing Thunder** | Up to 20 normal enemies in front of the player are Shocked and vanish. A second later they stand in a wide ring around the point the player aims at, and a bolt runs to each. This fan of bolts ignores the limit of six. With nobody in front, one bolt runs to the point |

**Class line:** Riftstorm Mage → Dimensional Stormlord → Thunder Without a Sky.
**Limit:** heavy enemies and bosses are not relocated, but bolts strike them on the way. The portal rules stay as they are. The Void rule that changes is that a relocation touches nothing in between.

### Spirit Storm · Lightning + Soul

**Rule.** When a Marked enemy dies, its soul stays standing where it fell for three seconds before it flies to the player. Lightning can jump to a standing soul as if it were a body, and on from there. A soul does not use up a jump, and each one makes the lightning 10% stronger, up to double. At most 20 souls stand, and one lightning strike uses each soul once.
**Play.** The dead are a bridge. Kill along the way to the next crowd, then let the lightning run across.

| Piece | What it does |
|---|---|
| Chain Lightning → Line of the Departed | The chain takes the souls it passes along with it. At the last enemy they fly out as loosed souls, up to ten |
| Soul Drain → Held Hands | Threads also catch standing souls. A soul on a thread stays standing for up to eight seconds, and walks after the player |
| Ball Lightning → Ghost Ball | The ball gathers up to six standing souls. Where it hits a wall it sets them down again, and their three seconds start over |
| New: **Banshee** | Every 9 s a woman of lightning runs from soul to soul, up to eight. At each one she screams, and everything within 3 m is Shocked and Marked. With no souls standing, she visits the three nearest enemies |
| Class skill: **Last March** | Every standing soul turns and walks 12 m where the player aims. Each strikes everyone it walks through, once, and stands for three more seconds where it stops. The bridge now leads there. With none standing, three souls rise beside the player |

**Class line:** Stormshade → Thunder Medium → Voice of the Silent Sky.
**Limit:** a standing soul still gives its Soul only once, when it reaches the player, within Soul's usual limit for each second.

### Storm Legion · Lightning + Necromancy

**Rule.** Lightning that strikes within 2 m of an open grave wakes it. The summon climbs out at once, for free, and is **Galvanized** for five seconds: it leaps up to 8 m at its next enemy, moves twice as fast and leaves what it hits Shocked. At most one grave every half second. A free summon still needs room in the army.
**Play.** Lightning strikes enemies, so the enemies must stand on the graves. Run back over the place where the army fell.

| Piece | What it does |
|---|---|
| Thunderstorm → Waking Storm | The storm opens over the most graves, not the most enemies. Every second strike hits a grave |
| Bone Colossus → Living Mast | Lightning Bolt strikes the Colossus when it is in reach. It takes no harm, and the current runs down its arms into all the enemies it is holding |
| Shadow Assassin → Thunder Knife | The assassin travels as a bolt. On its way to the toughest enemy it goes through up to four Shocked ones and stabs each |
| New: **Wild Hunt** | Every 14 s, four riders of bone and lightning gallop from the player to each open grave in turn, up to five, and back. They trample and Shock all in their way, and their hooves wake the graves they reach. They count as passing dead. With no graves, they ride once through the thickest group |
| Class skill: **Breath of Life** | One huge bolt where the player aims. Up to eight normal enemies it kills sit up as Galvanized passing dead for eight seconds. Every grave and summon within 6 m is woken or Galvanized with them, past the usual half second |

**Class line:** Galvanist → Thunder Marshal → The Storm That Wakes the Dead.
**Limit:** the army keeps its 36 standing and 50 bodies in all. Enemies killed by Galvanized dead do not rise.

### Storm Edge · Lightning + Blade

**Rule.** Every cut on a Shocked enemy repeats along the arc: the enemy the arc reaches is cut the same way, at 60% strength. The repeated cut takes arms, legs and armor like any other. It does not repeat again. At most 20 repeated cuts a second.
**Play.** The arc goes to the nearest neighbor. Cut the Crawler beside the Brute, and the Brute loses its armor. On a heavy enemy or boss, a repeated cut always lands on an open side if there is one.

| Piece | What it does |
|---|---|
| Lightning Bolt → Swordfall | Each bolt is a falling sword. It cuts, then stays standing in the floor for four seconds, up to eight at once. Run past one and it flies at the closest enemy behind the player |
| Cleave → Thunder Verdict | The blade stays in its target for two seconds. Each time lightning strikes that enemy, the blade is driven in again as another cut, up to four |
| Cross Slash → Dead Queue | The first enemy to walk into the crossing is cut, and the cut runs back through those lined up behind it, up to five |
| New: **Returning Thunder** | Every 8 s, a blade of lightning starts at the furthest enemy in reach and cuts its way back to the player, body to body, up to 15. Each is cut from behind. By running, the player bends the path it takes home |
| Class skill: **Follow the Blade** | The player throws their sword where they aim. It sticks in the first heavy enemy or boss, or in the floor up to 18 m away, and Shocks all within 5 m. Half a second later the player arrives as lightning and cuts them all. They cannot be hurt on the way |

**Class line:** Thunder Executioner → Heaven's Verdict → The Edge of the Storm.
**Limit:** repeated cuts never execute, and kill a boss only as normal damage would. With Conductor the cut repeats on both enemies, inside the limit of 20.

### Skyhold · Lightning + Force

**Rule.** A Shocked enemy that is off the ground, held or thrown, becomes a piece of thundercloud. Three times a second it strikes the enemy beneath it. At most 12 bodies strike at once, and one enemy is struck at most three times a second.
**Play.** The front rank is a weapon against the second. Lift it, stay where the rest must run underneath, and wait before throwing again.

| Piece | What it does |
|---|---|
| Kinetic Explosion → Updraft | The blast throws the crowd straight up, not outward. Up to 15 light enemies hang above the player for a second and a half, Shocked, and strike whoever runs into the gap |
| Debris Storm → Hanging Stones | On a sharp turn the stones fly out, stop above the crowd and hang there for two seconds. They strike like bodies and count toward the 12. Then they drop |
| Ball Lightning → Rising Ball | The ball sweeps up light enemies it touches, up to six, and carries them over the crowd as it flies. They fall when it hits a wall |
| New: **Anvil Cloud** | Every 14 s, ten light enemies nearest the player are lifted and packed into a dark cloud 5 m up. For five seconds it drifts a few steps behind the player, over whatever is chasing them. Then it falls |
| Class skill: **Throne of Storms** | The player rises 4 m into the air for two and a half seconds, with up to 20 light enemies circling around them. They steer by moving, and the whole ring rains lightning below. The swarm cannot reach them, but shots can. Then the ring and the player slam down together. With nobody light near, the player rises alone and four bolts strike below |

**Class line:** Skybinder → Storm Emperor → The Sky Itself.
**Limit:** no more than 40 light enemies are off the ground at once, from all sources, so the ranks behind keep coming. Heavy enemies and bosses are never lifted by these pieces. They are struck from above and hit by what falls.

**The school's other Fusions:** Plasma is in `fire.md`, Live Blood in `blood.md`, and Absolute Storm in `frost.md`. The pairs with Ki, Aegis, Nature and Earth are in `ki.md`, `aegis.md`, `nature.md` and `earth.md`.
