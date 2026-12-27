# 09 — Class Ladder

**Date:** 23 December 2026 · **Status:** approved by the designer. First pass built (Fire, Blood, Frost)

**Changed on 26 December 2026:** `11_BUILD_SYSTEM.md` replaces the rules here for stats, passives, evolution ranks, the level of the Mythic evolution and experience. It is not built yet.

Where this disagrees with `06_CORE_SYSTEM.md`, this one wins: class tiers, ability tiers, passives, Fusion unlocks and the experience curve. Only Fire, Blood and Frost follow it so far. The other eight schools stay in the training arena until they are converted.

**Goal:** every run gets a class at level 10. Classes evolve, bring the passives, and turn small abilities into powerful ones.

## Rules to build

**Evolutions**
- Levels 10, 25, 50, 100, 150. Highest rarity at each: Uncommon, Rare, Epic, Legendary, Mythic.
- Each evolution moves up one rarity. A strong build moves up two, never past that level's highest.
- Level 10 always offers all six Common classes. With 6 cards in one school, it also offers that school's two classes.
- Strong build at 25: 10 cards in each of two schools, or 17 in one. From 50 on: 80% of all cards in the class's two schools, or 55% in its single one.
- I tune those numbers until about a third of casual runs pass.
- You can switch to any class of the offered rarity from schools you hold. Earlier classes never block later ones.

**Abilities**
- Basics, dealt from level 1: Fireball, Flame Nova, Fire Pillar; Blood Lance, Leech Swarm, Crimson Pool; Ice Shards, Frost Nova, Glacier Breaker.
- Big moves: Inferno (Pyromancer), Cinder Trail (Ashwalker), Hemorrhage (Blood Reaper), Blood Rite (Bloodrager), Blizzard (Cryomancer), Ice Prison (Icebreaker).
- An Uncommon class turns one basic you choose into its big move. At Rare, a second basic becomes the school's other big move. Ranks are kept.
- From level 25, a school's big moves can also appear as cards once you hold 8 cards in it.
- A class lifts its own abilities to its rarity, and the rest of its schools to one tier below. Tier cards already bought come back as free ranks.
- Cards alone reach Legendary at most. Mythic needs a Mythic class.
- If a lift owes you several form choices, they are asked one per level, not all at once.

**Two-school classes (Rare)**
- Hellfire Mage: Fireball → Hellfire, Blood Lance → Hell Lance (new). Enemies both Burning and Bleeding are Cursed, and their burning heals you, within the existing 3% a second limit.
- Steamcaller: Flame Nova → Whiteout, Glacier Breaker → Boiling Fissure.
- Frostblood Knight: Blood Lance → Red Icicle, Frost Nova → Red Rime.
- The Fusion rule comes with the class, no longer from card counts.
- If you lack the named ability, your highest-ranked one from that school takes its place.

**Merging (Epic)**
- Choose: merge the two abilities, or keep both. If you keep both, you are asked again at each later evolution.
- The merged ability adds both ranks together, up to 50. The free slot can hold any school, even a fourth.
- Pairs build on what exists: Blood Sun, Geyser, Crimson Glacier.
- Single schools get new ones: Conflagration (Fire), Crimson Eclipse (Blood), White Grave (Frost).

**Passives**
- Common 1, Uncommon 2, Rare 3, then one upgrade each at Epic, Legendary and Mythic. You choose every time.
- These counts sit in one small list, so trying more than 3 later is a one-line change.
- School passive cards leave the deck. Each single-school class offers its own 3 plus its school's old 3.
- Legendary still improves the hand-fired skill, and Mythic still adds its special rule.

**Common classes** (each has one simple hand-fired skill, and all share a dash)
- Warrior (Might, Vitality): Front Line, more damage up close. Second Wind, kill streaks heal.
- Mage (Intelligence, Wisdom): Double Cast, every eighth cast fires twice. Lingering, states last longer.
- Rogue (Agility, Might): First Cut, double damage to unhurt enemies. Light Feet, faster while running.
- Guardian (Fortitude, Vitality): Brace, halves one blow every 6 seconds. Hold Ground, tougher in a crowd.
- Berserker (Vitality, Agility): Rage, faster attacks as health drops. Bloodied, more damage when badly hurt.
- Summoner (Wisdom, Vitality): Grave Call, every 40 kills raises a skeleton. Pack Leader, one skeleton always follows you.

**One three-school class (Mythic):** Herald of Ruin. All three Fusion rules at once. Needs 30 cards in each school.

**Stats and pacing**
- First class: 10 points at once. Every class then gives at least 2 fixed points and 1 free point a level.
- A card every level to 100, then every second level. The levels between give stat points without pausing.
- XP cost stays as it is to level 45, then holds near 950 a level. Enemies on floors 2 and 3 are worth more each, so those floors scale experience by 0.8 and 0.35. Target: 45, 95 and 145 at the end of floors 1, 2 and 3.

## Order of work
1. **Save point:** the commit, then this spec goes into the project as `09_CLASS_LADDER.md`, and doc 06 points to it.
2. **Ladder:** new `evolution_rules.gd`. Rewrite offers in `player_classes.gd`. Fusions unlock by class in `fusions.gd`.
3. **Abilities:** class lift, replace and merge in `ability.gd` and `ability_loadout.gd`. Basics, big moves and the Legendary cap in `card_dealer.gd`.
4. **Passives:** a passive resource, picks and upgrades, and old cards moved into class pools.
5. **Classes:** six Common, then the six single-school, three two-school and one three-school class.
6. **New attacks:** Hell Lance and six merged abilities, with blood, limbs and thrown bodies.
7. **Screens:** a two-row class screen, merge and passive choices, status window. The training arena can start at any class and level.
8. **Carrying over:** passives, merges and class history survive the climb in `player_snapshot.gd`.
9. **Balance:** basics land at 10–20 damage a second at rank 1, and big moves at least double that. Weak ones such as Ice Prison and Hemorrhage go up.

Scripts stay small, with one job each. Each step ends with the game playable.

## How I'll check it
- Simulated runs: a class at level 10 in 100% of them, and about a third count as strong at each evolution.
- A few new tests for the ladder, lift, replace, merge and carry-over. I rerun only the areas I changed.
- Bot runs over three floors for levels, deaths and damage share, for good and bad starts.
- One benchmark with 400 enemies (target 120 fps), and screenshots of the class screen and each new attack.

## Not in this pass
- Title screen, three save slots, Fire-only start and school quests. These come next.
- Ascended, floors 4 and 5, the Endless Swarm, items, and the other eight schools.
- Runs end near level 145 to 160, so Mythic comes in the last minutes of floor 3 at best. Try it out in the training arena until floors 4 and 5 exist.
