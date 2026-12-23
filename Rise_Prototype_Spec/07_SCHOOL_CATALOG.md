# 07 — School Catalog

**Started:** 22 December 2026 · **Status:** in progress. Fire is agreed. The rest are drafts for the designer to review. What is built is listed in `08_BUILD_WAVES.md`.

Each school has its own file in `schools/`. This file holds the shared rules, the roster and the progress table.

The rules are in `06_CORE_SYSTEM.md`. This document fills them with content, one school at a time.

Marks: **B** built · **V** from the designer's vision pack · **N** new, proposed by the developer agent.

## 1. What every school gets

| Piece | How many | Notes |
|---|---:|---|
| Automatic abilities | 5 | As in the vision pack |
| Passive cards | 3 | Each changes how the school's state works |
| Starter classes | 2 | Two ways to play the school, so level 10 is a real choice |
| Hand-fired skills | 2 | One for each starter class |
| Movement skill | 1 | Shared by both starter classes |
| Fusions | 1 with each other school | All 78 are designed in full. They are built in waves, Hellfire first |

**The five abilities must cover:** something near the player, something at range, something for a crowd, something for a tough enemy, and one that rewards how the player moves or positions.

**Total:** 65 abilities (30 built), 26 starter classes (9 built in a simple form), 26 hand-fired skills (9 built), 13 movement skills (2 built).

### What every Fusion gets

| Piece | How many |
|---|---:|
| Rule that changes how the player plays | 1 |
| New automatic ability | 1 |
| New hand-fired skill, for the Fusion's class | 1 |
| Transformations of abilities from the two schools | 3 |
| Class line | 3 names: Uncommon and Rare, Epic and Legendary, Mythic |

Only one new automatic ability, because the player has six slots and most are taken when a Fusion unlocks. Transformations take no slot.

### The test for a Fusion

1. **It has one picture.** The player can describe it in a sentence.
2. **It changes how the player moves or what they wait for.** "More things burst" fails.
3. **Neither school could do it alone.**
4. **It has a limit,** so it cannot run away or cover the screen.

## 2. Progress

| School | Abilities, passives, classes | Fusions |
|---|---|---|
| Fire | Agreed | Rules and new abilities agreed. Class skills and later transformations to review |
| Blood | Seen by the designer | Eleven to review |
| The other eleven | To review | To review |

Fire and Blood were designed with the designer. The other schools and 55 Fusions were drafted by separate agents working to one brief, then checked against each other for repeated names and clashing rules.

## 3. Ability roster

Every ability is described in its school's file.

| School | Built | To add |
|---|---|---|
| Fire | Fireball, Flame Nova, Inferno | Fire Pillar (V), Cinder Trail (N) |
| Blood | | Blood Lance (named by the designer), Leech Swarm, Crimson Pool, Hemorrhage, Blood Rite (N) |
| Frost | Ice Shards, Frost Nova, Glacier Breaker | Ice Prison (V), Blizzard (V) |
| Lightning | Lightning Bolt, Chain Lightning, Thunderstorm, Electric Field | Ball Lightning (N) |
| Void | Void Orb, Spatial Collapse, Rift Prison, Null Field | Rift Portal (V) |
| Soul | Soul Drain, Soul Shards, Soul Devour, Spirit Spiral | Soul Chains (V) |
| Necromancy | Raise Dead, Shadow Archer, Bone Colossus | Shadow Assassin (V), Grave Eruption (V) |
| Blade | Severing Slash, Blade Orbit, Cleave | Cross Slash (V), Phantom Blades (N) |
| Force | Psychic Bolt, Gravity Well, Telekinetic Grasp | Kinetic Explosion (V), Debris Storm (N) |
| Ki | Flurry, Palm Strike, Spirit Fists | Ki Wave (N), Afterimage (N) |
| Aegis | | Bastion, Shield Throw, Mirror Ward, Guardian Shields, Retribution (N) |
| Nature | | Venom Darts, Spore Cloud, Entangling Roots, Thorn Vines, Toxic Bloom (N) |
| Earth | | Stone Spikes, Boulder, Quake, Stone Golem, Rampart (N) |

Moved from the vision pack: Meteor, Thunder Spear, Black Hole and Judgement Cut are hand-fired class skills. Psychic Barrier goes to Aegis. Spirit Doppelganger is kept for a Soul class.

## 4. Limits every school shares

One list, so that schools stay fair to each other and to the frame rate. The file named holds the full rule.

| What | Limit | File |
|---|---|---|
| Enemies Frozen by automatic abilities | 100 at once. A thawed enemy cannot refreeze for 4 s | `frost.md` |
| Light enemies off the ground | 40 at once | `force.md`, `lightning.md` |
| Relocating one enemy | Once every 2 s, normal enemies only | `void.md` |
| Portals | Two pairs at once | `void.md` |
| Army | 36 standing, 50 bodies in all | `necromancy.md` |
| Plants | 12 at once | `nature.md` |
| Loose stone | 30 pieces | `earth.md` |
| Barrier | One. Other refills add at most 3% a second. Broken cannot be skipped | `aegis.md` |
| Blood healing | 5% of maximum health a second | `blood.md` |
| Soul healing | 1% a second | `soul.md` |
| Extra damage taken, from Void | 60% | `void.md` |
| Wounds | 10 on an enemy, 20 on a boss | `blood.md` |

**Exceptions, each on purpose**

| Fusion | Exception |
|---|---|
| Blightfire | 24 plants |
| Martyr | Paid health refills the barrier up to 10% a second. Crown of Thorns catches up to 12 blows |
| Terminal Velocity | Relocates one body up to three times in quick succession |
| Rebound, Glacial Cataclysm | An impact may cause another throw, to a stated limit |
| Broken Guard, Deathwatch, Shatterguard | The pieces of the broken barrier do something else than hurt what is near |
| Nerve Storm, Hollow Ice, Thermal Shock | A limited number of enemies stop hunting the player for two or three seconds |
| Frozen Dimension | Its class skill, Step Outside, pauses the whole game for two seconds, bosses and clock included |

The designer approved the last two rows on 22 December 2026.

## 5. What must be tested before it is built on

| Need | Who depends on it |
|---|---|
| Living swarm enemies that lose limbs and crawl, inside the one draw call | Blade's Maimed, Deathblade, Grim Orchard |
| Swarm enemies with a short strike, not only touch damage | Ki's Slip, Empty Sword |
| Summons that hold an enemy for a moment | Necromancy, and everything built on its army |
| Running through a numb enemy | Lightning |
| Spilled blood tracked on the floor | Blood, Hellfire |
| A player-made wall that reroutes the swarm | Earth's Rampart |

## 6. All 78 Fusions

| Schools | Fusion | The picture | New ability | Class skill | File |
|---|---|---|---|---|---|
| Fire + Blood | **Hellfire** | Blood is fuel. Fire races along it like a fuse. | Blood Sun | Hellmouth | `fire.md` |
| Fire + Necromancy | **Infernal Legion** | The burning dead get up and run at their friends. | Funeral Pyre | Tower of the Damned | `fire.md` |
| Fire + Force | **Kinetic Inferno** | A burning ball of bodies that rolls and grows. | Comet | Firelift | `fire.md` |
| Fire + Frost | **Thermal Shock** | Ice and fire meet, and the room fills with steam. | Geyser | Pressure Jet | `fire.md` |
| Fire + Void | **Riftfire** | Fire goes in one gate and out of another. | Hellgate | Trapdoor | `fire.md` |
| Fire + Blade | **Searing Edge** | Cuts hang in the air, glowing, then all ignite. | Horizon Cut | Signature | `fire.md` |
| Fire + Soul | **Soulflame** | Blue wisps gather behind the player, then fly. | Will-o'-Wisp | Vigil | `fire.md` |
| Fire + Lightning | **Plasma** | Burning enemies are joined by beams. | Arc Furnace | Grounding Rod | `fire.md` |
| Fire + Ki | **Dragon Fist** | A punch drives the fire out through the target's back. | Dragon's Breath | Dragon Rush | `fire.md` |
| Fire + Aegis | **Divine Flame** | The barrier glows hotter with every hit, then erupts. | Burning Halo | White Heat | `fire.md` |
| Fire + Nature | **Blightfire** | Burn the forest and it grows back thicker. | Wildwood | Brushfire | `fire.md` |
| Fire + Earth | **Magma** | Stone melts to lava. Lava cools to stone. | Caldera | Break the Banks | `fire.md` |
| Blood + Blade | **Crimson Edge** | The blood from every cut becomes the next blade. | Guillotine | Red Draw | `blood.md` |
| Blood + Force | **Bloodgrip** | Their blood obeys you. Bodies jerk on red strings. | Marionette | Curtain Call | `blood.md` |
| Blood + Necromancy | **Bloodbound** | Red threads tie the player to the army. | Abomination | Close Ranks | `blood.md` |
| Blood + Soul | **Soul Reaver** | Life and souls pour into one cup. | Sunder | The Spilled Cup | `blood.md` |
| Blood + Lightning | **Live Blood** | Spilled blood carries the current. | Heartstopper | Bloodstream | `blood.md` |
| Blood + Frost | **Red Ice** | Dripping blood freezes into spikes. | Crimson Glacier | Impaler's Row | `blood.md` |
| Blood + Void | **Open Vein** | Every wound is a door. | Heart of the Abyss | Exit Wound | `blood.md` |
| Blood + Ki | **Heartbeat** | The player's pulse shakes the room. | Hundred Pulse | Second Heart | `blood.md` |
| Blood + Nature | **Plague** | The sick infect the healthy. | Patient Zero | Fever | `blood.md` |
| Blood + Aegis | **Martyr** | The player's own blood hardens into a shield. | Martyr's Ring | Crown of Thorns | `blood.md` |
| Blood + Earth | **Bloodstone** | Red crystal grows where enemies die. | Blood Altar | Red Obelisk | `blood.md` |
| Frost + Lightning | **Absolute Storm** | Lightning steps from body to body and leaves statues. | Frozen Sky | White Thread | `frost.md` |
| Frost + Void | **Frozen Dimension** | The front rank vanishes. Three seconds later it falls out of a cold sky onto those who followed. | The Inverted Hall | Step Outside | `frost.md` |
| Frost + Soul | **Spirit of Winter** | A great white wolf hunts on the far side of the crowd. | Howl | Winter Ride | `frost.md` |
| Frost + Necromancy | **Frozen Legion** | The dead wear ice, and whatever strikes it freezes. | The Ice Opens | Cold Embrace | `frost.md` |
| Frost + Blade | **Cold Steel** | The cold gets in through the cut. | Pendulum | The Long Silence | `frost.md` |
| Lightning + Void | **Dimensional Storm** | An enemy vanishes, and the lightning chases it to where it went. | Crossed Skies | Banishing Thunder | `lightning.md` |
| Lightning + Soul | **Spirit Storm** | The dead stand a moment longer and pass the lightning on. | Banshee | Last March | `lightning.md` |
| Lightning + Necromancy | **Storm Legion** | Lightning is what wakes the dead. | Wild Hunt | Breath of Life | `lightning.md` |
| Lightning + Blade | **Storm Edge** | One cut, and the enemy behind falls apart too. | Returning Thunder | Follow the Blade | `lightning.md` |
| Lightning + Force | **Skyhold** | The crowd, held overhead, is the thundercloud. | Anvil Cloud | Throne of Storms | `lightning.md` |
| Void + Soul | **Devouring Abyss** | A hungry hole in the floor follows the player and grows on souls. | The Thing Below | By the Fingertips | `void.md` |
| Void + Necromancy | **Rift Legion** | Every grave is a door to every other grave. | The Long March | Down Together | `void.md` |
| Void + Blade | **World Cut** | One cut splits the room, and the two halves slip past each other. | The Open Armory | The Divide | `void.md` |
| Void + Force | **Terminal Velocity** | Thrown bodies fall through the floor and out of the ceiling, faster each time. | Bottomless Pillar | The Bottom Falls Out | `void.md` |
| Void + Ki | **Vanishing Blow** | A punch knocks the enemy out of the world and leaves its outline in the air. | Room of Fists | Shattered Air | `void.md` |
| Soul + Necromancy | **Death Dominion** | A soul flies into a skeleton, and a black wraith steps out of the bones. | Long Shadow | Last Order | `soul.md` |
| Soul + Blade | **Death Warrant** | A ghostly blade hangs over one neck in the crowd. | Pale Rider | Open Season | `soul.md` |
| Soul + Force | **Out of Body** | The punch throws the soul. The body stays standing, empty. | Soul Flail | Exorcism | `soul.md` |
| Soul + Ki | **Borrowed Strength** | The fist takes a soul and hits the way its owner did. | The Giant Within | Wear the Beast | `soul.md` |
| Soul + Aegis | **Afterlife** | The shield breaks, and a ghost steps out. | Locked Tomb | Give Up the Ghost | `soul.md` |
| Necromancy + Blade | **Deathblade** | One cut, and the dead around you make the same cut. | Field of Swords | As One | `necromancy.md` |
| Necromancy + Force | **Grave Tide** | You throw your own army over the crowd, and it stands up on the other side. | Arm of the Buried Giant | Hurl the Host | `necromancy.md` |
| Necromancy + Ki | **Hollow Fist** | The punch sends the body flying. The skeleton stays where it stood. | Stiff Procession | Out of Their Skins | `necromancy.md` |
| Necromancy + Aegis | **Deathwatch** | Your barrier breaks, and the dead pick up the pieces. | Sarcophagus | Break the Oath | `necromancy.md` |
| Necromancy + Nature | **Gravebloom** | The garden grows on the backs of the dead and walks with you. | Gallows Tree | Lie in Wait | `necromancy.md` |
| Blade + Force | **Sword Dominion** | Swords obey without a hand on them, and every thrown body is a blade. | Heaven Sword | Ten Thousand Swords | `blade.md` |
| Blade + Ki | **Empty Sword** | No sword at all. The run-up becomes the blade. | The Other Duelist | One Stroke | `blade.md` |
| Blade + Aegis | **Shatterguard** | The shield breaks, and its pieces are swords. | Trial by Combat | Break the Vow | `blade.md` |
| Blade + Nature | **Grim Orchard** | What you cut off takes root. | Sword Grass | First Harvest | `blade.md` |
| Blade + Earth | **Swordstone** | There is a sword in every stone. | The Buried Sword | Six Swords | `blade.md` |
| Force + Ki | **Rebound** | A game of squash, and the ball is a Crawler. | Backboard | Home Run | `force.md` |
| Force + Aegis | **Recoil** | Blows dent the barrier. The next jump fires the player like a cannonball. | Springboard | Human Cannon | `force.md` |
| Force + Nature | **Maneater** | The garden opens its mouths, and Force throws the food. | Flytrap | Dinner Bell | `force.md` |
| Force + Earth | **Seismic** | The floor cracks where bodies land, then caves in under the crowd. | Pile Driver | Epicenter | `force.md` |
| Force + Frost | **Glacial Cataclysm** | The opening break in pool, played with frozen bodies. | Glacier Heart | Sheer Ice | `force.md` |
| Ki + Aegis | **Broken Guard** | The barrier shatters, and the pieces close around the player's fists. | Iron Grip | Shell Breaker | `ki.md` |
| Ki + Nature | **Poison Hand** | Poison climbs the body. A punch shuts off whatever it has reached. | Lotus Steps | Bent Bow | `ki.md` |
| Ki + Earth | **Piledriver** | Fists hammer the crowd into the floor like nails. | Left and Right | Drop the Floor | `ki.md` |
| Ki + Frost | **White Crane** | The player leaps from one frozen body to the next. | Snow Crane | Falling Crane | `ki.md` |
| Ki + Lightning | **Galvanic Fist** | The current jerks their arms, and the whole crowd throws your punch. | Thunder Kata | One-Inch Punch | `ki.md` |
| Aegis + Nature | **Briarheart** | Strike the gardener and the whole garden strikes back. | Old Oak | Full Bloom | `aegis.md` |
| Aegis + Earth | **Monolith** | Stone climbs onto the player, plate by plate. | Gargoyle | Giant's Skin | `aegis.md` |
| Aegis + Frost | **Hollow Ice** | The player steps out of their own frozen shell and leaves it in the crowd. | Winter Guard | Shell Game | `aegis.md` |
| Aegis + Lightning | **Countercurrent** | The one who hit you is the way out. | Thunder Gate | Take the Bolt | `aegis.md` |
| Aegis + Void | **Misdirection** | The crowd punches you, and their fists come out beside the boss. | Wrong Turn | Wrong Target | `aegis.md` |
| Nature + Frost | **Eternal Winter** | White roots creep from one frozen body to the next. | Winter Orchard | The Long Winter | `nature.md` |
| Nature + Lightning | **Nerve Storm** | The sick lose control of their legs and run the wrong way. | Tarantella | Nerve Command | `nature.md` |
| Nature + Void | **Deepwood** | Three plants make a forest that is bigger inside than outside. | Pitcher Plant | Close the Wood | `nature.md` |
| Nature + Soul | **Reincarnation** | Every soul comes back as a plant, and what it was decides what grows. | Ancestor Tree | Next Life | `nature.md` |
| Nature + Earth | **Rootstone** | The garden grows on rocks, and the rocks roll. | Creeping Hill | Take the Ground | `nature.md` |
| Earth + Frost | **Glacial Drift** | Stones skate across the room and bounce off frozen bodies, like pinball. | Wandering Stone | Polished Floor | `earth.md` |
| Earth + Lightning | **Ironstorm** | Shocked enemies are magnets, and the stones fly to them. | Stone Rail | Swap the Poles | `earth.md` |
| Earth + Void | **Shifting Halls** | An enemy reaches for the player and finds a stone in its place. | Missing Floor | Turn the Room | `earth.md` |
| Earth + Soul | **Graven Host** | The statues move when nobody is looking. | Great Idol | Blink | `earth.md` |
| Earth + Necromancy | **Necropolis** | The dead build a city from the stone. | Pallbearers | Street of the Dead | `earth.md` |
