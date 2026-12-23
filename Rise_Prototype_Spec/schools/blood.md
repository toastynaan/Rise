# BLOOD — Sacrifice

**Fantasy:** everything that bleeds belongs to you, including yourself.

**State: Bleeding.** Every Blood hit opens a **wound**, up to ten on one enemy. A wound does little by itself. At ten wounds the enemy bursts open for heavy damage. Some abilities burst the wounds early. Bosses hold twenty wounds, and bursting never kills them outright.

**Spilled blood.** Bleeding enemies drip as they walk, and burst ones leave a pool. Spilled blood stays for eight seconds and other Blood powers use it. (The build already draws blood on the floor. This makes it count. It is tracked by floor cell, not by drop, to stay fast.)

**Paying with health.** Two rules keep this from being a mana bar:
- Blood never takes the player below 30% health.
- When the player cannot pay, the ability still fires, at half strength.

**Healing.** Blood is the healing school. All Blood healing together is capped at 3% of maximum health a second (5% before bots were found to be nearly immortal).

**Strength:** tough enemies and long fights. Wounds add up on whatever survives.
**Weakness:** slow against fresh crowds of weak enemies, and paying health is dangerous late.
**Plays like:** wound the crowd, lead it over its own blood, then burst it.

## Blood abilities

| Ability | Covers | First pick | Costs health |
|---|---|---|---|
| Blood Lance | Range | Yes | No |
| Leech Swarm | Movement | Yes | No |
| Crimson Pool | Crowd | No | No |
| Hemorrhage | Tough enemies | No | No |
| Blood Rite | Near | No | Yes |

### Blood Lance

| Tier | What it does |
|---|---|
| Common | A lance at the nearest enemy. It passes through three and opens a wound in each. |
| Uncommon | It leaves a line of spilled blood behind it. |
| Rare | **Impale:** pins the toughest enemy to the floor or wall for two seconds. **Split Lance:** three thinner lances in a fan. |
| Epic | The lance flies back to the player, wounding again and healing a little for each enemy it passes. |
| Legendary | **Crimson Spear:** every fifth lance bursts all the wounds it touches. |
| Mythic | **Heartseeker:** that spear does not stop. It hunts from enemy to enemy for five seconds. |

Ranks raise: damage, cooldown, enemies passed through, lances, width.

### Leech Swarm

| Tier | What it does |
|---|---|
| Common | Three leeches fly out, latch on for two seconds and open wounds. Then they fly back, biting everything on the way, and each heals the player a little. |
| Uncommon | When a host dies, its leech jumps to another. |
| Rare | **Brood:** twice as many, smaller leeches. **Gorged:** fewer and fatter. Each heals much more. |
| Epic | Returned leeches circle the player and bite whatever comes close. |
| Legendary | **The Queen:** a huge leech latches onto the toughest enemy and births small ones until it dies. |

Ranks raise: leeches, damage, cooldown, time latched, healing.
Why it fits: the leeches return to where the player is now. By running, the player chooses who gets bitten.

### Crimson Pool

| Tier | What it does |
|---|---|
| Common | A pool under the thickest group. It slows enemies and opens a wound every second. |
| Uncommon | It drinks the spilled blood around it and grows. |
| Rare | **Deep Pool:** enemies sink and barely move. **Feeding Pool:** heals the player while they stand in it. |
| Epic | Hands of blood reach out and pull in enemies that pass near. |
| Legendary | **Red Tide:** when the pool ends, it rises as a wave and sweeps through the crowd. |

Ranks raise: size, damage, duration, cooldown, slow.

### Hemorrhage

| Tier | What it does |
|---|---|
| Common | Bursts every wound on the most wounded tough enemy nearby. If nothing is Bleeding, it opens three wounds instead. |
| Uncommon | The burst sprays wounds onto the enemies around it. |
| Rare | **Arterial:** hits twice as hard and leaves half the wounds open. **Mass Hemorrhage:** bursts three enemies at once. |
| Epic | A boss or heavy enemy it bursts keeps bleeding: it gains a wound every second for six seconds. |
| Legendary | **Bursting Heart:** a target it kills explodes and bursts the wounds of everything within 5 m. |

Ranks raise: damage for each wound, cooldown, reach, spray.

### Blood Rite

| Tier | What it does |
|---|---|
| Common | With enemies close, spends 4 health and releases a ring that wounds everything near. |
| Uncommon | Each enemy the ring kills gives 1 health back. |
| Rare | **Deep Cut:** costs twice as much and hits two and a half times as hard. **Shared Pain:** adds the damage the player took since the last rite. |
| Epic | Below half health the ring is twice as wide. |
| Legendary | **Blood Moon:** for four seconds after a rite, every wound counts double. |
| Mythic | **Red Communion:** during the Blood Moon, any damage the player takes is also dealt to every Bleeding enemy in the room. |

Ranks raise: ring size, damage, cooldown, wounds opened.

## Blood passive cards

| Passive | Effect |
|---|---|
| Open Wounds | Enemies with five wounds or more walk 25% slower and drip twice as much. |
| Red Footprints | Running through spilled blood heals the player and uses it up. |
| Blood Debt | Health paid to a Blood ability comes back over five seconds if the player kills something in that time. |

## Blood classes

**Movement skill for both: Blood Mist.** The player becomes a red mist for half a second, cannot be hurt, passes through enemies and wounds them all.

### Blood Reaper · Reaper

Lives on what others lose.

| | |
|---|---|
| Fixed points | Intelligence, Vitality |
| Hand-fired skill | **Exsanguinate:** tears the blood from every Bleeding enemy in view. Their wounds burst and the blood streams to the player as health. |
| Suits | Blood Lance, Leech Swarm, Hemorrhage |
| Core (level 10) | **Bloodthirst:** every enemy that bursts heals the player. |
| Synergy (25) | **Thin Blood:** enemies carrying another school's state take two wounds instead of one. |
| Specialization (50) | **Ripe:** a normal enemy at ten wounds dies at once and wounds those beside it. |
| Epic (75) | Healing above full health becomes a red shell that absorbs damage, up to 30% of health. |
| Legendary (100) | Exsanguinate's blood turns into lances and flies back out. |
| Mythic (125) | **The Red Harvest:** all spilled blood on the floor crawls toward the player, wounding what it passes. |

### Bloodrager · Berserker

Fights best when nearly dead.

| | |
|---|---|
| Fixed points | Vitality, Agility |
| Hand-fired skill | **Offering:** gives up a third of the player's current health. Everything within 7 m is thrown back, wounded, and hurt by several times that amount. |
| Suits | Blood Rite, Crimson Pool |
| Core (level 10) | **Red Haze:** the less health the player has, the faster they attack. |
| Synergy (25) | **Blood Price:** after the player pays health, their next ability from another school fires twice. |
| Specialization (50) | **Cornered:** below 40% health the crowd cannot push the player, and kills heal. |
| Epic (75) | Cornered also makes Blood abilities free. |
| Legendary (100) | If Offering kills ten enemies, all the health it cost comes back. |
| Mythic (125) | **Too Angry to Die:** at zero health the player fights on for five seconds. Thirty kills in that time bring them back at 30%. Once a floor. |

### Names as the class grows

| Line | Common | Uncommon, Rare | Epic, Legendary | Mythic |
|---|---|---|---|---|
| Blood, Reaper | Blood Reaper | Blood Reaper | Crimson Harvester | The Red Harvest |
| Blood, Berserker | Bloodrager | Bloodrager | Crimson Warlord | Avatar of Carnage |

## Blood Fusions

Hellfire is written out in `fire.md`. The other eleven are below.

**Marks:** everything here is new (N), except the abilities being transformed. Those are built (B) for Lightning, Frost Nova, Void, Ki, Blade, Force, Necromancy and Soul. Blizzard is from the vision pack (V). Abomination takes its name from the vision pack (V). The Blood, Aegis, Nature and Earth abilities are new (N).

**For every hand-fired skill:** it still works, in a weaker form, when nothing nearby is Bleeding.

| With | Fusion | The picture | How it changes play | Build |
|---|---|---|---|---|
| Fire | **Hellfire** | Fire races along spilled blood like a fuse. | Bleed them, lead them, light it | 1st |
| Blade | **Crimson Edge** | The blood from every cut becomes the next blade. | Never stop cutting: each body arms the next cut | 2nd |
| Force | **Bloodgrip** | Their blood obeys you. Bodies jerk on red strings. | Wound two groups, then snap them together | 3rd |
| Necromancy | **Bloodbound** | Red threads tie the player to the army. | Take hits on purpose, because the army shares them | 4th |
| Soul | **Soul Reaver** | Life and souls pour into one cup. | Stay full, so everything extra becomes power | 5th |
| Lightning | **Live Blood** | Spilled blood carries the current. | Soak the floor, then wait for the strike | Later |
| Frost | **Red Ice** | Dripping blood freezes into spikes. | The front rank becomes a wall of stakes for the next | Later |
| Void | **Open Vein** | Every wound is a door. | Wound far enemies to reach them from here | Later |
| Ki | **Heartbeat** | The player's pulse shakes the room. | Low health beats faster. Dance on the edge | Later |
| Nature | **Plague** | The sick infect the healthy. | Infect a few, then drive them into the crowd | With Nature |
| Aegis | **Martyr** | The player's own blood hardens into a shield. | Bleed now to be safe later | With Aegis |
| Earth | **Bloodstone** | Red crystal grows where enemies die. | Build a field of crystal, then break it | With Earth |

### Crimson Edge · Blood + Blade

**Rule.** When a cut kills, the blood it throws hangs in the air for a moment, then flies as needles at the nearest enemies and wounds them. At most 40 needles at once. Needle kills throw no needles.

| Piece | What it does |
|---|---|
| Severing Slash → Red Crescent | The wave grows wider with every body it slices |
| Blade Orbit → Blood Blades | Each kill adds a short-lived blood blade to the circle, up to six |
| Blood Lance → Thousand Needles | The lance bursts into needles at the end of its flight |
| New: **Guillotine** | Gathers the spilled blood nearby into one huge blade and drops it on the toughest enemy. More blood, bigger blade |
| Hand-fired skill: **Red Draw** | The player holds back one great cut for two seconds. Needles made in that time gather on the blade instead of flying. Then it sweeps the way the player faces, 6 m long with no needles and 20 m with all forty |

**Class line:** Crimson Duelist → Sanguine Executioner → The Red Severance.

### Bloodgrip · Blood + Force

**Rule.** When Force hits a Bleeding enemy, that enemy is yanked into the nearest other Bleeding one. Both are hurt, and their wounds are added together. An enemy can be yanked once every two seconds. Bosses are not moved, and light enemies are yanked into them.

| Piece | What it does |
|---|---|
| Telekinetic Grasp → Red Strings | Grabs a whole string of Bleeding enemies and whips it through the crowd |
| Gravity Well → Beating Heart | The well pulses like a heart. Each beat opens a wound in all it holds |
| Hemorrhage → Implode | The target is crushed inward, dragging its neighbors with it |
| New: **Marionette** | Seizes a heavy enemy for five seconds and makes it fight for the player |
| Hand-fired skill: **Curtain Call** | Up to forty Bleeding enemies in view are lifted on strings, left half and right half, and clapped together on the line the player aims at. Each pair adds its wounds together. Heavy enemies and bosses stay where they are, and the bodies nearest them are swung into them instead |

**Class line:** Blood Puppeteer → Marionette Master → Tyrant of Flesh.

### Bloodbound · Blood + Necromancy

**Rule.** A third of the damage the player takes goes to the summons instead. When Souls run out, summons are raised with health.

| Piece | What it does |
|---|---|
| Raise Dead → Blood Thralls | Their strikes open wounds, and their kills heal the player |
| Bone Colossus → Flesh Colossus | It drinks spilled blood to heal itself |
| Crimson Pool → Red Grave | For every ten enemies that die in the pool, a warrior climbs out, up to the army's limit |
| New: **Abomination** | A thing stitched from spilled blood and bodies. It grows with every kill, up to twice its size, and falls apart after twenty seconds |
| Hand-fired skill: **Close Ranks** | The threads pull the whole army into a ring around the player for five seconds. The ring moves with the player, and the army takes all of the player's damage, not a third. Then the survivors charge outward. With no army, three thralls rise for the five seconds |

**Class line:** Bloodbinder → Flesh Weaver → Lord of the Red Host.

### Soul Reaver · Blood + Soul

**Rule.** Healing above full health becomes Souls. When a Blood ability asks for health the player cannot spare, Souls pay for it.

| Piece | What it does |
|---|---|
| Soul Drain → Reaver's Kiss | Each drain also opens a wound, and drains harder for each wound |
| Leech Swarm → Wraith Leeches | They pass through walls and bring back Souls as well as health |
| Soul Devour → Feast of Two Cups | Devoured enemies burst, and their blood heals the player |
| New: **Sunder** | Tears a tough enemy's soul out of its body. Both stand there for five seconds, and hurting one hurts the other |
| Hand-fired skill: **The Spilled Cup** | Spends every Soul held, up to thirty, and pours them forward as a red flood. More Souls make it wider. Life drained from what it passes flows back over four seconds, so a player at full health gets Souls back, up to half of those spent |

**Class line:** Soul Reaver → Dread Reaver → Devourer of Life.

### Live Blood · Blood + Lightning

**Rule.** Lightning that strikes an enemy standing in spilled blood strikes every enemy standing in blood within 8 m, up to twelve. A strike carried by blood is not carried again.

**How it plays.** Run in loops so the crowd bleeds over one patch of floor. Then keep them on it until the lightning lands.

| Piece | What it does |
|---|---|
| Chain Lightning → Red Conductor | The chain runs along the blood on the floor. While it has blood to follow, distance does not stop it, up to twenty enemies |
| Blood Lance → Copper Lance | The lance stays standing where it stops for four seconds. Lightning that fires within 8 m strikes the rod first, and runs down the line of blood behind it |
| Crimson Pool → Twitching Pool | Each time lightning strikes in the pool, everything in it jerks toward the middle |
| New: **Heartstopper** | Stops a tough enemy's heart. It stands frozen for two seconds, then its wounds burst. A boss or heavy enemy is slowed by half instead, and the burst cannot kill a boss |
| Hand-fired skill: **Bloodstream** | The player turns to lightning and races along the spilled blood they are aiming down, up to 25 m, striking every enemy standing in it. They cannot be hurt on the way. With no blood underfoot, it is a 6 m leap |

**Class line:** Storm Sanguinist → Crimson Tempest → The Living Current.

### Red Ice · Blood + Frost

**Rule.** Blood dripped by a Chilled enemy freezes into spikes that wound whoever walks over them. Spikes last six seconds and never hurt the player. At most 60 patches stand at once, and one enemy is wounded by them once a second.

**How it plays.** Retreat in a straight line. The front rank bleeds and freezes the ground that the next rank must cross.

| Piece | What it does |
|---|---|
| Frost Nova → Red Rime | Bleeding enemies it freezes grow spikes on their backs. The next enemy to run into one takes three wounds and breaks the spikes |
| Blood Lance → Red Icicle | Its line of blood freezes at once, leaving a row of spikes across the crowd's path |
| Blizzard → Red Snow | Red snow falls. Spikes under the storm do not melt until it ends |
| New: **Crimson Glacier** | All spilled blood nearby erupts as red ice. It throws light enemies up, and they come down on the spikes |
| Hand-fired skill: **Impaler's Row** | A 10 m row of long stakes leans out in front of the player. Enemies do not steer around it. The first twenty to run onto it hang there, and the row breaks when it is full or after five seconds. Heavy enemies break through and take three wounds |

**Class line:** Frostblood Knight → Crimson Frostlord → Sovereign of Red Winter.

### Open Vein · Blood + Void

**Rule.** A Blood or Void attack that hits an enemy with five wounds also comes out of another one, the furthest within 20 m. Each attack does this once, and what comes out cannot enter another wound.

**How it plays.** Leave a few badly wounded enemies alive on the far side of the room. Then fight the near ones, and both sides are hit.

| Piece | What it does |
|---|---|
| Void Orb → Vein Runner | The orb goes into one wounded enemy and out of the next, up to four times, before it implodes. It replaces the rule for this ability |
| Rift Prison → Red Cell | Each second the prison pulls in one enemy with five wounds from anywhere in view, up to eight. Heavy enemies and bosses are not pulled |
| Leech Swarm → Burrowers | The leeches crawl into their host and come out of the furthest Bleeding enemy. They then bite their way home across the whole crowd |
| New: **Heart of the Abyss** | A black heart hangs over the thickest group for six seconds. Each second it beats and opens a wound in up to twenty Bleeding enemies across the room |
| Hand-fired skill: **Exit Wound** | Everything light within 5 m of the player, up to thirty enemies, is dragged into a red tear and thrown out of the most wounded enemy in view. That enemy is hurt by each body. A boss can be the way out, but this cannot kill it. With no wounded enemy in view, the tear drops them 10 m away |

**Class line:** Riftblood Occultist → Abyssal Hemomancer → The Wound in the World.

### Heartbeat · Blood + Ki

**Rule.** The player's heart beats aloud. Each beat wounds everything within 3 m, up to fifteen enemies. It beats every 1.5 seconds at full health and every half second at 30% health or less.

**How it plays.** Stay hurt and stay close. Step in for the beat and out between beats.

| Piece | What it does |
|---|---|
| Flurry → Racing Fists | Every heartbeat turns the next punch into a heavy blow |
| Spirit Fists → Drumroll | The fists wait in a circle around the player, up to eight. Each beat sends one out |
| Blood Rite → Double Beat | The ring goes out, stops at its edge for a moment, then rushes back in. Enemies that ran in behind it are hit on its return |
| New: **Hundred Pulse** | Ten beats at once, each wider than the last, out to 8 m. The crowd is hit from the inside outward |
| Hand-fired skill: **Second Heart** | The player punches the toughest enemy in reach, and its heart beats in time with theirs for six seconds. Every beat comes from both of them. Enemies caught between the two are hit twice. It works on bosses |

**Class line:** Crimson Fist → War Drum → The Last Heartbeat.

### Plague · Blood + Nature

**Rule.** An enemy both Bleeding and Poisoned becomes a carrier and infects those it touches, up to five. Bursting it spreads both states to the five nearest. At most 30 carriers exist at once. An enemy infected by a burst cannot be a carrier for three seconds.

**How it plays.** Make a few carriers, then run so that they have to push through healthy enemies to reach the player.

| Piece | What it does |
|---|---|
| Venom Darts → Dirty Needles | A dart passes through up to four enemies and gives each one the states of those before it |
| Spore Cloud → Red Miasma | The cloud clings to a carrier and walks with it. When the carrier dies, the cloud stays where it fell |
| Leech Swarm → Plague Ticks | Leeches feed on the sick, then jump only to the healthy and bring both states along |
| New: **Patient Zero** | Marks one tough enemy for ten seconds. While it lives, everything within 4 m of it sickens, so the player leads it around instead of killing it |
| Hand-fired skill: **Fever** | Up to twenty carriers in view break into a sprint at the player and infect everyone they shove past. Each one bursts 3 m short, without hurting the player. The player picks who gets infected by keeping the crowd in between. Heavy enemies and bosses do not sprint. With no carriers, the three nearest enemies become carriers first |

**Class line:** Plague Witch → Harbinger of Pestilence → The Red Death.

### Martyr · Blood + Aegis

**Rule.** Health paid to Blood abilities becomes barrier. This is the one exception to the shared refill limit of 3% a second: paid health may add up to 10% a second. It adds nothing while the player is Broken. When the barrier breaks, it wounds everyone within 5 m, at most once every four seconds.

**How it plays.** Bleed while the crowd is far away. Then walk in and let them break the barrier.

| Piece | What it does |
|---|---|
| Crimson Pool → Font of Blood | While the player stands in the pool it takes 2 health a second, and the rule turns it into barrier. It stops at 30% health |
| Guardian Shields → Weeping Shields | Each shield that blocks a hit bleeds on the floor, so the player leaves a trail of spilled blood while being attacked |
| Blood Rite → Penitent Rite | The ring starts at the edge of the barrier. If the barrier breaks within two seconds, the ring goes out again, once |
| New: **Martyr's Ring** | When five enemies are close and the barrier is up, the player roots for half a second and takes every hit into the barrier. Everyone who struck it is wounded. At most once every ten seconds, and a jump breaks it |
| Hand-fired skill: **Crown of Thorns** | The player pays a quarter of their current health, and thorns of blood grow from the barrier for five seconds. Light enemies that touch them stick, up to twelve, and are carried along. Each body takes one hit for the player. At the end they fall off and their wounds burst. Heavy enemies are wounded and do not stick. This is an exception to the Aegis rule that the next blow after a caught one goes through |

**Class line:** Blood Templar → Crimson Martyr → Saint of the Open Wound.

### Bloodstone · Blood + Earth

**Rule.** Spilled blood hardens into red crystal. Crystals shatter when something heavy lands near, and the shards wound everything within 3 m. Heavy things are boulders, quakes, a golem's foot and the player landing from a jump. At most 30 crystals stand, for twelve seconds each. Shards do not shatter other crystals. Crystals block nobody.

**How it plays.** Lead the crowd in circles until the floor is full of crystal. Then jump, or wait for the boulder.

| Piece | What it does |
|---|---|
| Stone Spikes → Red Garden | The spikes come up as crystal and stay standing, ready to be shattered |
| Quake → Rolling Shatter | The quake spreads as a slow ring and breaks each crystal as it arrives, so the player can run just ahead of it |
| Hemorrhage → Red Statue | A normal enemy it kills turns into a crystal statue whose shards fly twice as far. A tough enemy that survives grows a crystal on its back |
| New: **Blood Altar** | A stone altar stands for ten seconds and drinks up to twenty deaths within 6 m. It then heals the player and erupts, harder for each death |
| Hand-fired skill: **Red Obelisk** | A tall pillar of bloodstone rises beside the player and topples the way they aim. It crushes a line 14 m long and shatters every crystal along it. Four new crystals grow where it broke |

**Class line:** Bloodstone Warden → Crimson Geomancer → The Mountain That Bleeds.

## Blood: for the designer to review

- **Wounds that build up and burst.** This is the centre of the school.
- **Spilled blood as something that counts.** Hellfire, Guillotine, Red Ice and Live Blood all depend on it.
- **Two classes at opposite ends:** the Blood Reaper stays healthy, the Bloodrager stays nearly dead.
- **Marionette** makes an enemy fight for the player. Nothing else in the game does that yet.
- **Too few abilities cost health.** Only Blood Rite does, plus the Offering skill. Martyr and part of Soul Reaver depend on paying. Font of Blood and Crown of Thorns help Martyr. A second Blood ability with a cost would help both.
- **Limits added to the last seven Fusion rules.** The rules are the same as in the first draft. The caps, durations and ranges are new.
- **Martyr's Ring roots the player without being asked.** It is kept short, and a jump breaks it. Play will show whether it still annoys.
