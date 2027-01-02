class_name Status
extends RefCounted
## The status effects a hit can leave on an enemy. Each of the five
## elemental schools owns one or two, and Ki owns one.
##
##   Burning    Fire       Loses health every half second. When it dies
##                         the fire jumps to two enemies beside it, weaker.
##   Chilled    Frost      Walks slower.
##   Frozen     Frost      Cannot move or attack, and takes half again as
##                         much damage from every hit. Heavy enemies and
##                         bosses turn Brittle instead. See IceRules.
##   Shocked    Lightning  The current burns it, and holds it still at first.
##                         See Electrocution. Once the player's arcs are open,
##                         the next hit on it sends an arc to the nearest other
##                         enemy, which becomes Shocked in turn. See ShockRules.
##   Corrupted  Void       Takes more damage from every hit.
##   Marked     Soul       When it dies the player gains a Soul and a
##                         little health. Low on health it is Fading: grey,
##                         and Soul powers can execute it. See MarkRules.
##   Ruptured   Ki         When it dies it bursts and hurts everything
##                         near. The burst Ruptures one more enemy, weaker.
##                         A boss is a drum instead. See RuptureRules.
##   Bleeding   Blood      Holds up to ten wounds, which burst together.
##                         It lasts until they do. See Wounds.
##   Branded    Aegis      Feels half of every blow that strikes the player's
##                         barrier. See AegisRules.
##
## An enemy can hold several at once, Burning and Frozen too. Only the
## Thermal Shock Fusion makes those two end each other. See ThermalShockRule.
##
## A hit carries one status (HitInfo.status). An ability names its status
## in its data file, and Ability.make_hit() puts it on every hit.
## HordeStatus applies the rules to swarm enemies, BossStatus to bosses.
## Passives change some of the numbers. See StatusRules.

enum Kind { NONE = -1, BURNING, CHILLED, FROZEN, SHOCKED, CORRUPTED, MARKED, RUPTURED, BLEEDING, BRANDED }

const COUNT: int = 9
const NAMES: Array[String] = ["Burning", "Chilled", "Frozen", "Shocked", "Corrupted", "Marked", "Ruptured", "Bleeding", "Branded"]
const COLORS: Array[Color] = [Color("ff7a2e"), Color("9fdcf5"), Color("d8f4ff"), Color("6f9dff"), Color("a34be0"), Color("63e0b0"), Color("6fb0ff"), Color("c0122c"), Color("fff0c2")]
## The order statuses are shown in when an enemy has several: the first
## one it has gives it its colour. Bleeding is not here: it shows as blood
## on the body.
const SHOW_ORDER: Array[int] = [Kind.FROZEN, Kind.BURNING, Kind.CHILLED, Kind.SHOCKED, Kind.CORRUPTED, Kind.RUPTURED, Kind.MARKED, Kind.BRANDED]


## The bit that stands for `kind` in a set of status flags.
static func flag(kind: int) -> int:
	return 1 << kind


## True for a status whose power is damage, which grows with the player's
## damage bonus. The others hold a share or a fixed amount.
static func scales_with_damage(kind: int) -> bool:
	return kind == Kind.BURNING or kind == Kind.SHOCKED or kind == Kind.RUPTURED


static func is_fire(kind: int) -> bool:
	return kind == Kind.BURNING


static func is_frost(kind: int) -> bool:
	return kind == Kind.CHILLED or kind == Kind.FROZEN
