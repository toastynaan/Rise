# NATURE — Growth

> **Not built, and older than the build system.** This is a draft of 22 December 2026 that the designer has not reviewed. Before building it, bring it up to today: grades for each move, plain passives, and classes that change moves. `../GAME.md` says how builds work now. An unfinished build of it from the same day is kept outside this repo.

**Status:** draft for the designer to review. Nothing here is built. The five ability names come from the roster. Everything else is new (N). All numbers are starting values.

**Fantasy:** the dungeon is dead stone. You make it grow, and what grows is hungry.

**State: Poisoned.** Every Nature hit adds one **stack**, unless the ability says more.

| Rule | Value |
|---|---|
| What a stack does | 1 magical damage a second. Ranks and Intelligence raise it. The strongest poison on the enemy sets the rate for all its stacks. |
| Most stacks | 20 on swarm and heavy enemies, 40 on bosses. Some powers go higher. Nothing ever holds more than 100. |
| Ten stacks or more | The enemy is **Sick**. It turns green and stops to retch for half a second every three seconds. Bosses can be Sick but never retch. |
| How it ends | A new stack resets a five-second timer. When the timer runs out, two stacks fall off each second. |
| When the enemy dies | The poison dies with it. |

Poison damage is not a hit, so it adds no stacks. Hits from other schools add none either.

**Hold: Rooted.** The feet are caught. The enemy cannot walk, but it still bites and strikes anything in reach. It takes no extra damage.

- Knockback does not move a Rooted enemy. Being lifted, thrown, pulled or teleported tears it free and ends the hold.
- Heavy enemies are held for half the time.
- Bosses are never held. They walk 30% slower while roots have them.

**Plants.** Vines, briar patches, root patches, blooms, mushrooms and seedlings are plants. Darts and clouds are not.

| Rule | Value |
|---|---|
| Life | 12 seconds, unless the ability says otherwise. Then they wither. |
| How many | 12 at once, from all sources. A new one replaces the oldest. A root patch counts as one. |
| Can enemies destroy them? | No. Enemies ignore plants and walk through them. Only time, the limit or the player's own powers remove a plant. |
| Do they block? | No. They never change the path of the swarm. |
| Do they move? | No, unless an ability says so. |
| Are they summons? | No. They use Intelligence, cost no Souls and do not count toward the army. Wisdom's duration bonus applies. |
| What they hit | A plant's hit is a Nature hit and adds a stack. |

**Strength:** ground the player comes back to, and tough enemies that stay poisoned.
**Weakness:** slow to start, and plants stay behind when the player runs. Being driven out of the garden hurts.
**Plays like:** plant a corner of the room, lead the swarm away, then circle back through it.

### How it stays different

| Compared with | The difference |
|---|---|
| Burning | Burning jumps when its victim dies. Poison never jumps, so it rewards staying on a target. |
| Bleeding | Ten wounds burst. Poison never bursts. It keeps climbing for as long as the player keeps hitting. |
| Frozen | A Frozen enemy is helpless, takes more damage and thaws soon. A Rooted enemy is still dangerous up close, takes normal damage and is held longer. |
| Summons | Skeletons go to the enemy. Plants wait for the player to bring the enemy to them. |

## Nature abilities

| Ability | Covers | First pick | Plant |
|---|---|---|---|
| Venom Darts | Range | Yes | No |
| Thorn Vines | Near | Yes | Yes |
| Spore Cloud | Movement | No | Its mushrooms |
| Entangling Roots | Crowd | No | Yes |
| Toxic Bloom | Tough enemies | No | Yes |

### Venom Darts

| Tier | What it does |
|---|---|
| Common | Three darts at the nearest enemies every 1.2 s. Each adds two stacks. |
| Uncommon | A dart stays in the body and pumps in one more stack a second for three seconds. |
| Rare | **Needle Fan:** seven darts in a wide fan. **Heartseed:** one heavy dart at the toughest enemy. It adds six stacks. |
| Epic | A dart that hits a Sick enemy passes through and flies on to the next. |
| Legendary | **Forking Venom:** in every fifth volley, each dart splits in two when it hits. It can split three times. |
| Mythic | **Living Quiver:** one tough enemy becomes a nest of darts. Every second it shoots one at a neighbor for every five stacks it carries, up to eight. Only one nest at a time. |

Ranks raise: darts, damage, cooldown, poison strength, range.

### Thorn Vines

| Tier | What it does |
|---|---|
| Common | With enemies close, a vine grows beside the player every 3 s. It whips one enemy within 3.5 m each second. |
| Uncommon | The whip curls around a light enemy and drags it to the foot of the vine. |
| Rare | **Briar Patch:** grows low and wide, and tears at everything that walks over it. **Whipvine:** grows tall, reaches twice as far and sweeps through everyone in its arc, but strikes half as often. |
| Epic | Every fifth enemy a vine kills makes it send out a shoot. A new vine rises 3 m closer to the crowd. Vines grown this way send no shoots. |
| Legendary | **Strangling Grove:** when three vines can reach the same tough enemy, they wrap it together and squeeze for four seconds, harder for every stack. A boss is slowed by a third, not held. Once every eight seconds for each enemy. |

Ranks raise: damage, reach, time between whips, cooldown, poison strength.
A Briar Patch cannot drag, so its thorns slow light enemies instead. It joins the Strangling Grove if the enemy is standing on it.
Why it fits: a vine costs nothing to plant and is worth nothing if the player leaves. The player chooses where to make a stand.

### Spore Cloud

| Tier | What it does |
|---|---|
| Common | The player breathes out a cloud every 7 s. For five seconds it drifts after them at walking pace. Enemies inside gain a stack each second. |
| Uncommon | Where the cloud settles it leaves a mushroom. The first enemy to step on it sets off a puff that adds three stacks to everyone within 2.5 m. |
| Rare | **Heavy Spores:** slower and denser, two stacks each second. **Long Tail:** faster, and stretched into a trail 8 m long. |
| Epic | Running back through the cloud coats the player in spores. For four seconds every enemy within 2.5 m is poisoned as the player passes. |
| Legendary | **Rot Front:** running through the cloud also sends it off as a wall of rot, 8 m wide. It rolls the way the player was running, for five seconds. One at a time. |

Ranks raise: size, duration, cooldown, poison strength, damage.
Why it fits: the swarm is always strung out behind the player, and that is where the cloud is. Turning back through it is the risk that pays.

### Entangling Roots

| Tier | What it does |
|---|---|
| Common | Roots break out under the thickest group every 7 s, 3 m wide. Enemies there are Rooted for three seconds and gain a stack each second. |
| Uncommon | Enemies that run into a Rooted one trip and fall for a second. Each enemy trips at most once every four seconds. Heavy enemies and bosses do not trip. |
| Rare | **Deep Roots:** holds twice as long. **Tangle Line:** the roots rise in a band 12 m long between the player and the crowd. |
| Epic | The roots stay for six seconds after they let go, and catch the next enemies to step there. Each patch holds an enemy only once. |
| Legendary | **Buried Garden:** normal enemies that die Rooted are pulled under, and a thorn vine grows in their place. At most three vines from each cast. |

Ranks raise: size, time held, cooldown, damage, poison strength.
How it plays: stand just out of reach and let everything else hit them.

### Toxic Bloom

| Tier | What it does |
|---|---|
| Common | Every 8 s a bud takes root on the back of the toughest enemy nearby and adds a stack each second. When the host is Sick, the bud opens. Its pollen adds a stack each second to everyone within 3 m of the host. When the host dies, the flower takes root where it fell. |
| Uncommon | While a flower is open, the poison in its host works twice as fast. |
| Rare | **Corpse Flower:** one huge bloom. Its pollen reaches twice as far. **Seedhead:** a dying host drops three small blooms, not one. |
| Epic | A flower on the ground eats. Every three seconds it snaps shut on one Sick normal enemy within 2 m and swallows it. |
| Legendary | **Mother Bloom:** every fifth bloom falls as a giant flower that lives 20 seconds. No plant within 12 m of it withers while it stands. One at a time. |
| Mythic | **Eden Walks:** the Mother Bloom pulls up its roots and walks after the player at half their speed. Small blooms open in its footprints, one every two seconds. |

Ranks raise: poison strength, pollen reach, cooldown, damage, number of buds.
A bud lives as long as its host. The 12 seconds start when it touches the ground. If the host dies early, the bud opens there.
How it plays: the Brute in the middle of the crowd becomes the weapon. Keep it alive and surrounded for a while, then choose where it falls.

## Nature passive cards

| Passive | Effect |
|---|---|
| Chronic | The first ten stacks on an enemy never fall off. |
| Fertile Dead | An enemy that dies Sick leaves a seedling, a small vine that lives six seconds. At most one a second. Enemies killed by seedlings leave none. |
| Tending | Running past a plant makes it attack at once and live four seconds longer. Each plant can be tended every three seconds, up to 24 seconds of life in all. |

A plant with no attack, such as a root patch or a mushroom, only gains the extra life.

## Nature classes

**Movement skill for both: Vine Swing.** A vine catches the ceiling and swings the player 10 m over the crowd, the way they are running. Where they take off, roots hold the nearest enemies for two seconds. The swing stops at walls.

### Grovekeeper · Druid

Makes a place in the room that belongs to them.

| | |
|---|---|
| Fixed points | Intelligence, Wisdom |
| Hand-fired skill | **Overgrowth:** for five seconds every plant doubles in size and reach and attacks twice as fast. With fewer than three plants, thorn vines grow around the player first to make up three. |
| Suits | Thorn Vines, Entangling Roots, Toxic Bloom |
| Core (level 10) | **Green Wake:** every fifteenth kill grows a thorn vine where the enemy fell. Kills by these vines do not count. |
| Synergy (25) | **Grafting:** a plant that hits an enemy carrying another school's state takes on that state. From then on it gives it to everything it hits, at half strength. One state for each plant. A plant that touches a Frozen enemy gives Chilled. |
| Specialization (50) | **Grove:** three plants within 5 m of each other form a grove. An enemy that walks into it is Rooted for a second and a half, at most once every six seconds. |
| Epic (75) | A grove does not wither while the player is within 10 m. The limit of 12 plants still holds. |
| Legendary (100) | Overgrowth first pulls the whole garden underground and raises it again around the player. Flowers on living hosts stay where they are. |
| Mythic (125) | **The Forest Remembers:** every plant that withers leaves a seed for the rest of the floor. When the player comes within 8 m, the seed grows again. At most 30 seeds, and each plant that grows still counts toward the 12. |

### Venomancer · Assassin

Slips through the crowd and lets the poison do the killing.

| | |
|---|---|
| Fixed points | Agility, Intelligence |
| Hand-fired skill | **Distill:** green threads pull the poison out of every enemy in view and into the toughest one. It can hold up to 100 stacks for six seconds. The rest of the crowd is left clean. |
| Suits | Venom Darts, Spore Cloud |
| Core (level 10) | **Brush Past:** running within 2 m of an enemy adds two stacks, once every three seconds for each enemy. |
| Synergy (25) | **Catalyst:** a hit from another school makes a Sick enemy retch at once and lose its attack. Once every four seconds for each enemy. |
| Specialization (50) | **Nerve Toxin:** the first strike a Sick enemy makes at the player misses, and the player runs 15% faster for two seconds. Each enemy can miss once every five seconds. The speed does not stack. |
| Epic (75) | A strike that misses this way lands on another enemy beside the player. |
| Legendary (100) | When the target of Distill dies, its poison flies back out as darts, one for every five stacks. Each adds five. |
| Mythic (125) | **No Antidote:** poison on heavy enemies and bosses never falls off, and they can always hold 100 stacks. |

Bosses never retch, so Catalyst does nothing to them. Nerve Toxin works on a boss's touch, not on its marked attacks.
**Why Distill matters:** it is a trade. The crowd stops dying so the big one can.

### Names as the class grows

| Line | Common | Uncommon, Rare | Epic, Legendary | Mythic |
|---|---|---|---|---|
| Nature, Druid | Grovekeeper | Grovekeeper | Briar Sovereign | The First Forest |
| Nature, Assassin | Venomancer | Venomancer | Nightshade | The Last Breath |

## Nature: for the designer to review

- **Poison has no payoff burst.** Its reward is Sick at ten stacks, and tough enemies that stay poisoned.
- **Enemies cannot destroy plants.** This keeps enemies hunting only the player. The limit of 12 and the short life do the balancing.
- **Toxic Bloom grows on a living enemy.** The flower rides its host through the crowd.
- **Two classes at opposite ends:** the Grovekeeper holds ground, the Venomancer never stops moving.
- **No healing and no beasts,** as doc 06 asks. Eden Walks is a walking plant and the closest thing to a creature here.

## Nature Fusions

Everything in this section is new (N), except the name and image of Eternal Winter, which are the designer's. The limit of 12 plants holds in all five.

**For every hand-fired skill:** it still works, in a weaker form, with no plants or Poisoned enemies near.

| With | Fusion | The picture | How it changes play |
|---|---|---|---|
| Frost | **Eternal Winter** | White roots creep from one frozen body to the next. | Leave the frozen alive and the winter grows. Break them and it stops |
| Lightning | **Nerve Storm** | The sick lose control of their legs and run the wrong way. | Steer the enemies by how you run |
| Void | **Deepwood** | Three plants make a forest that is bigger inside than outside. | Set the corners, then stand behind the wood |
| Soul | **Reincarnation** | Every soul comes back as a plant, and what it was decides what grows. | Choose who dies, and where |
| Earth | **Rootstone** | The garden grows on rocks, and the rocks roll. | Build a garden here, then knock it into the next crowd |

### Eternal Winter · Nature + Frost

**Rule.** Roots freeze what they hold. An enemy that has been Rooted for one second is Frozen for two. When it thaws, white roots creep out of it and catch the two nearest enemies within 3 m, and the same happens to them. A Frozen enemy that is killed passes nothing on.

**Limit.** The roots go four steps from where they started and hold at most 40 enemies at once. The thaw rules of Frost hold, including the limit of 100, so an enemy that has just thawed is passed over. Heavy enemies and bosses turn Brittle and pass nothing on.

**How it plays.** Catch the front rank and wait. The winter walks backward through the crowd by itself. Then choose the moment to stop waiting and break it.

| Piece | What it does |
|---|---|
| Entangling Roots → Winter Roots | The patch no longer has a shape. It branches across the floor like frost on a window, reaching toward the crowd for four seconds, up to 10 m |
| Thorn Vines → Icewood | The vine whips Frozen enemies across the floor like blocks of ice. They stay Frozen as they slide, and leave everyone they knock into Chilled. Heavy enemies do not slide |
| Ice Prison → Living Cage | The bars are frozen roots, and they keep growing. Each second they reach 1 m further and hold the light enemies they meet, up to ten. Killing the prisoner stops the growth |
| New: **Winter Orchard** | Every 14 s, three bare white trees rise in a row between the player and the crowd. Each grows one ice fruit a second, up to five. A fruit drops on the next enemy to pass beneath and freezes it. The longer the trees are left alone, the more they carry |
| Hand-fired skill: **The Long Winter** | For four seconds, white roots grow across the floor wherever the player looks, like drawing with a brush. The line is 3 m wide and up to 20 m long. It roots and freezes what it crosses, up to 40 enemies |

**Class line:** Rimewarden → Keeper of the White Forest → The Eternal Winter.

### Nerve Storm · Nature + Lightning

**Rule.** When a Sick enemy is discharged, its nerves **misfire** for two seconds. It runs in the opposite direction to the player and knocks down the light enemies it runs into. Run away from the crowd, and it charges back into the crowd. If the player stands still, it spins on the spot.

**Limit.** At most 25 enemies misfire at once, and one enemy can do so once every eight seconds. An enemy that was knocked down cannot be knocked down again for four seconds. A heavy enemy misfires for one second. Bosses do not misfire. They stumble and lose the attack they were winding up, once every ten seconds.

**How it plays.** Poison the front rank, set it off, and turn sharply. Every turn sends the misfiring ones another way.

| Piece | What it does |
|---|---|
| Thunderstorm → Green Rain | The storm rains poison, one stack a second. Plants under it do not wither until it ends |
| Lightning Bolt → Kneejerk | A bolt that hits a misfiring enemy makes its legs kick. It leaps 5 m the way it was running and lands on whoever is there |
| Spore Cloud → Static Spores | The cloud crackles while the player runs, and everyone in it is Shocked. When the player stops, it goes quiet |
| New: **Tarantella** | Every 12 s the toughest enemy nearby starts to dance. For five seconds it whirls in circles with its arms out and hits every enemy it reaches with its own strength. A boss does not dance. It moves in jerks, a fifth slower, for the same time |
| Hand-fired skill: **Nerve Command** | Up to 40 Sick enemies in view turn and run to the spot the player aims at, for three seconds. They trample each other there, harder for each one that arrives, up to 25. Bosses and heavy enemies stay where they are, so aim at one. With nobody Sick, the ten nearest enemies obey |

**Class line:** Nervebinder → Nervelord → The Mind of the Swarm.

### Deepwood · Nature + Void

**Rule.** Three plants, each within 8 m of the others, fold the ground between them into a **deepwood**. A normal enemy that tries to walk out on the player's side comes back in on the far side instead, Corrupted. It gets out on the third try. Every plant in the wood hits it again on each trip.

**Limit.** One deepwood at a time, around the largest three. It turns back at most 40 enemies at once. The rest walk straight through, and enemies outside it come around as always. Void's rule of one move every two seconds holds. An enemy that got out cannot be caught again for eight seconds. Heavy enemies and bosses walk through and are Corrupted by a further 10%.

**How it plays.** Plants are now corners. Place three of them wide apart, then keep the wood between yourself and the crowd.

| Piece | What it does |
|---|---|
| Thorn Vines → Whip from Below | A vine with nothing in reach strikes through the floor. Its whip comes up beside another plant within 20 m and hits an enemy there |
| Rift Portal → Hollow Trees | The two mouths open inside two hollow trees. The trees count as plants, so they can be corners. Whoever goes through comes out with five stacks |
| Null Field → Clearing | Each pulse sends up to eight normal enemies into the deepwood, or to the nearest plant if there is none. It pushes the others as usual |
| New: **Pitcher Plant** | A pitcher as tall as a Brute grows in the crowd's path. Normal enemies that touch it fall in, up to 25. Inside, they gain two stacks a second. After eight seconds it withers and spills out whoever is still alive, facing away from the player. Heavy enemies and bosses are splashed with five stacks. One at a time |
| Hand-fired skill: **Close the Wood** | The plants sink and rise again in a ring 6 m wide where the player aims. For four seconds no normal enemy inside can leave, up to 40. With fewer than three plants, vines grow to make up three |

**Class line:** Mazekeeper → Lord of the Hollow Wood → The Wood Without End.
**Portals:** Hollow Trees keep every rule in `scripts/void/portals.gd`. The deepwood and the Pitcher Plant are not portals, and shots do not pass through them.

### Reincarnation · Nature + Soul

**Rule.** When an enemy that is both Marked and Poisoned dies, its soul goes into the ground and comes back as a plant. What it was decides what grows.

| Who died | What grows |
|---|---|
| Swarm enemy | **Grave Lily:** closes on the feet of the first enemy to step on it and holds it for two seconds, then opens again |
| Chaser | **Creeper:** the only one that moves. It runs along the floor after the nearest enemy and trips it |
| Heavy enemy | **Fist Oak:** a thick tree that swings two heavy branches at everything within 4 m |
| Exploding elite | **Puffball:** swells for three seconds and goes off with the elite's own blast. It does not hurt the player |

**Limit.** One rebirth a second, and the rarest kind goes first. At most four Grave Lilies at once, so they do not crowd out the rest. A soul that grows does not go to the player. Enemies killed by a reborn plant are not reborn. Bosses and adventurers are not reborn.

**How it plays.** Lead the Brute to the place that needs an oak, then finish it there.

| Piece | What it does |
|---|---|
| Soul Chains → Family Tree | When a shackled enemy dies, its soul climbs into the next one on the chain. That one comes back one kind higher: swarm, chaser, heavy, elite. The chain ends with something big |
| Spirit Spiral → Voices in the Garden | The spirits also rise from up to four reborn plants and spiral out from there |
| Toxic Bloom → Two Lives | The flower remembers its host. When it falls, it takes root as the host's own plant with the open flower on top |
| New: **Ancestor Tree** | A pale tree stands for 15 seconds. Each enemy that dies within 8 m becomes a face in its bark, up to ten. The faces scream in turn at the crowd, and each scream hurts and Marks everyone in a cone 8 m long. More faces scream more often. One at a time |
| Hand-fired skill: **Next Life** | Executes up to 20 Fading normal enemies within 6 m of where the player aims. Three of them are reborn at once, one kind higher than they were. A heavy enemy or boss there is bitten. With nobody Fading, it hurts and Marks them all and grows one Grave Lily |

**Class line:** Soul Gardener → Keeper of the Ancestors → The Turning Wheel.

### Rootstone · Nature + Earth

**Rule.** A plant that grows within 2 m of a loose stone grips it, and the two become one **rootstone**. When an Earth attack hits it, the stone is not used up. It rolls 10 m away from the blow with the plant on top, attacking everything it passes, and takes root again where it stops.

**Limit.** One plant to a stone. A rootstone can roll once every two seconds. The stone does not crumble while its plant lives. It counts toward both limits: 12 plants and 30 stones. It is hit and driven like any loose stone, but never blocks the way.

**How it plays.** Neither school could take its work along. Now the player builds a garden, stands behind it and lands from a jump or waits for the quake.

| Piece | What it does |
|---|---|
| Thorn Vines → Flail Vine | A vine on a rootstone wraps its end around another loose stone and swings it like a flail. It reaches 2 m further and knocks light enemies down, each at most once every two seconds |
| Stone Golem → Moss Giant | Up to three plants climb onto the golem's back and ride along. They attack from its shoulders while it holds its enemy. When it falls, they take root there |
| Rampart → Living Hedge | Thorns cover the wall, and up to three vines on top of it whip whoever walks around. The wall itself keeps every Rampart rule |
| New: **Creeping Hill** | A low, grassy mound rises under the crowd every 16 s and creeps toward the next one for eight seconds. Light enemies lose their feet as it passes under them, and trip once each. Plants and stones it meets climb on, up to six, and fight from the top. It never blocks the way. Heavy enemies and bosses are hurt and keep their feet |
| Hand-fired skill: **Take the Ground** | The floor within 5 m of the player tears loose, with every plant and stone on it, and slides 14 m where they aim. The player rides in the middle. Light enemies in front go under it, up to 30. A heavy enemy, a boss or a wall stops it hard and takes the whole blow. With nothing growing there, three vines come up on stones first |

**Class line:** Hillwalker → Lord of the Walking Hills → The Land Itself.

### The other seven

Their full designs are in git: `git show b7853ee:Rise_Prototype_Spec/schools/<old file>`.

| Pair | Fusion | In one sentence | Old file |
|---|---|---|---|
| Fire + Nature | **Blightfire** | Burn the forest and it grows back thicker. | `fire.md` |
| Blood + Nature | **Plague** | The sick infect the healthy. | `blood.md` |
| Necromancy + Nature | **Gravebloom** | The garden grows on the backs of the dead and walks with you. | `necromancy.md` |
| Blade + Nature | **Grim Orchard** | What you cut off takes root. | `blade.md` |
| Force + Nature | **Maneater** | The garden opens its mouths, and Force throws the food. | `force.md` |
| Ki + Nature | **Poison Hand** | Poison climbs the body. A punch shuts off whatever it has reached. | `ki.md` |
| Aegis + Nature | **Briarheart** | Strike the gardener and the whole garden strikes back. | `aegis.md` |
