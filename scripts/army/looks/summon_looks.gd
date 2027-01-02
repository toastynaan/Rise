class_name SummonLooks
extends RefCounted
## How each kind of dead is told apart. Most wear one of the three bodies of the
## Necromancy school (RaisedBodies): black bone and iron with green fire in the gaps.
##
##   SKELETON   the warrior of bare bones
##   WARDED     the same behind a green ward. Warriors with shields
##   ARCHER     the hooded archer
##   ASSASSIN   the rogue with a burning face
##   KNIGHT     a taller warrior with a bright edge
##   COMMANDER  a giant of a warrior, its fire nearly white
##   THRALL     a warrior soaked in blood, with red fire (Bloodbound)
##   EMBER      a warrior with real fire in its chest, and in flames (Infernal
##              Legion). BurningDead draws the flames
##   CORVANE, URGAN, VESK, OSSIAN   the four with a name. See NamedDead
##
## The others still wear the plain mannequin, painted by shaders/summon.gdshader:
##
##   COLOSSUS   black bone, twice as tall, a green fire in its chest
##   CHAMPION   an enemy risen as a shadow: black, with a green outline
##   FLESH      a colossus soaked in blood, with a red fire in its chest
##   ABOMINATION  raw and wet from head to foot. AbominationBody adds to it
##   WRAITH     no bones, only smoke with a pale green edge (Death Dominion)
##
## The size is `body_scale` in the summon's type. Its `tint` is laid over the paint:
## white for the bodies that have their own.

enum Look { SKELETON, WARDED, ARCHER, COLOSSUS, ASSASSIN, KNIGHT, COMMANDER, CHAMPION, THRALL, FLESH, ABOMINATION, EMBER, WRAITH, CORVANE, URGAN, VESK, OSSIAN }

const COUNT: int = 17
const GLOW: Color = Color("14e078")
const FIRE_GLOW: Color = Color(1.0, 0.36, 0.06)
const SOUL_GLOW: Color = Color(0.36, 0.95, 0.7)
## What a wraith is made of, in place of the colour of its type.
const WRAITH_TINT: Color = Color(0.05, 0.13, 0.12)
const SHADOW_TINT: Color = Color(0.03, 0.06, 0.055)
const BLOOD_GLOW: Color = Color(1.0, 0.1, 0.08)

const COMMANDER_GLOW: Color = Color("6dffc0")

const _WARRIOR: RaisedBodies.Body = RaisedBodies.Body.WARRIOR
const _MANNEQUIN: RaisedBodies.Body = RaisedBodies.Body.NONE
## The body of each look.
const BODIES: Array[RaisedBodies.Body] = [
	_WARRIOR, _WARRIOR, RaisedBodies.Body.ARCHER, _MANNEQUIN, RaisedBodies.Body.ROGUE, _WARRIOR, _WARRIOR,
	_MANNEQUIN, _WARRIOR, _MANNEQUIN, _MANNEQUIN, _WARRIOR, _MANNEQUIN,
	RaisedBodies.Body.KNIGHT, RaisedBodies.Body.BARBARIAN, RaisedBodies.Body.BLADE, RaisedBodies.Body.MAGE,
]
## Uniforms of raised_body.gdshader or, for a mannequin, of summon.gdshader.
## "glow_color" is the colour of the fire in both.
const UNIFORMS: Array[Dictionary] = [
	{},
	{"left_bend": 1.3},
	{"rim": 0.65},
	{"ribs": 1.0, "eye_glow": 1.4, "core_glow": 1.0, "left_strike": 1.0, "swing_angle": 0.45, "rim": 0.3},
	{"rim": 0.85},
	{"left_bend": 1.3, "rim": 1.0},
	{"rim": 1.3, "fire_strength": 1.5, "glow_color": COMMANDER_GLOW},
	{"eye_glow": 1.6, "rim": 1.2, "smoke": 0.35, "left_strike": 1.0},
	{"blood": 0.62, "glow_color": BLOOD_GLOW},
	{"ribs": 1.0, "eye_glow": 1.4, "core_glow": 1.0, "left_strike": 1.0, "swing_angle": 0.45, "rim": 0.16, "blood": 0.65, "glow_color": BLOOD_GLOW},
	{"ribs": 0.6, "eye_glow": 1.0, "core_glow": 0.5, "left_strike": 1.0, "swing_angle": 0.55, "rim": 0.12, "blood": 0.72, "glow_color": BLOOD_GLOW},
	{"rim": 0.8, "fire_strength": 1.4, "glow_color": FIRE_GLOW},
	{"eye_glow": 2.0, "rim": 1.5, "smoke": 1.0, "left_strike": 1.0, "core_glow": 0.5, "glow_color": SOUL_GLOW},
	{"rim": 0.8},
	{"rim": 0.8},
	{"rim": 0.9},
	{"rim": 0.8},
]


## The colour of a look's light.
static func get_glow(look: Look) -> Color:
	return UNIFORMS[look].get("glow_color", GLOW)
