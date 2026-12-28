class_name SummonLooks
extends RefCounted
## How each kind of dead is told apart. They all wear the ordinary
## mannequin. Only colour, light and size differ:
##
##   SKELETON   pale bone with dark gaps painted between the ribs
##   WARDED     the same behind a violet ward. Warriors with shields.
##   ARCHER     a shadow with a violet edge, arms raised to shoot
##   COLOSSUS   old bone, twice as tall, a violet fire in its chest
##   ASSASSIN   black smoke with bright eyes that frays toward the floor
##   KNIGHT     dark iron with a violet edge
##   COMMANDER  a giant of dark iron and gold light
##   CHAMPION   an enemy risen as a shadow: black, with a violet outline
##   THRALL     bone soaked in blood, with red light (Bloodbound)
##   FLESH      a colossus soaked in blood, with a red fire in its chest
##   ABOMINATION  raw and wet from head to foot. AbominationBody adds to it
##   EMBER      bone with fire in its chest, and in flames (Infernal
##              Legion). BurningDead draws the flames
##   WRAITH     no bones, only smoke with a pale green edge (Death Dominion)
##
## The colour is `tint` in the summon's type and the size `body_scale`.
## The numbers below are uniforms of shaders/summon.gdshader.

enum Look { SKELETON, WARDED, ARCHER, COLOSSUS, ASSASSIN, KNIGHT, COMMANDER, CHAMPION, THRALL, FLESH, ABOMINATION, EMBER, WRAITH }

const COUNT: int = 13
const GLOW: Color = Color(0.72, 0.38, 1.0)
const FIRE_GLOW: Color = Color(1.0, 0.36, 0.06)
const SOUL_GLOW: Color = Color(0.36, 0.95, 0.7)
## What a wraith is made of, in place of the colour of its type.
const WRAITH_TINT: Color = Color(0.05, 0.13, 0.12)
const SHADOW_TINT: Color = Color(0.06, 0.03, 0.1)
const BLOOD_GLOW: Color = Color(1.0, 0.1, 0.08)

const UNIFORMS: Array[Dictionary] = [
	{"ribs": 1.0, "eye_glow": 0.8},
	{"ribs": 1.0, "eye_glow": 0.8, "left_swing": 0.2},
	{"ribs": 0.0, "eye_glow": 1.4, "rim": 0.6, "smoke": 0.6, "aims": 1.0, "left_swing": 0.4},
	{"ribs": 1.0, "eye_glow": 1.4, "core_glow": 1.0, "left_strike": 1.0, "swing_angle": 0.45, "rim": 0.25},
	{"eye_glow": 1.6, "rim": 0.75, "smoke": 1.0, "left_strike": 1.0, "left_swing": 0.3, "right_swing": 0.3},
	{"eye_glow": 1.2, "rim": 0.6, "core_glow": 0.35, "left_swing": 0.2},
	{"eye_glow": 1.6, "rim": 0.8, "core_glow": 0.8, "glow_color": Color(1.0, 0.68, 0.28)},
	{"eye_glow": 1.6, "rim": 1.2, "smoke": 0.35, "left_strike": 1.0},
	{"ribs": 1.0, "eye_glow": 1.2, "left_swing": 0.2, "rim": 0.16, "blood": 0.62, "glow_color": BLOOD_GLOW},
	{"ribs": 1.0, "eye_glow": 1.4, "core_glow": 1.0, "left_strike": 1.0, "swing_angle": 0.45, "rim": 0.16, "blood": 0.65, "glow_color": BLOOD_GLOW},
	{"ribs": 0.6, "eye_glow": 1.0, "core_glow": 0.5, "left_strike": 1.0, "swing_angle": 0.55, "rim": 0.12, "blood": 0.72, "glow_color": BLOOD_GLOW},
	{"ribs": 1.0, "eye_glow": 1.8, "core_glow": 1.1, "left_strike": 1.0, "rim": 0.45, "glow_color": FIRE_GLOW},
	{"eye_glow": 2.0, "rim": 1.5, "smoke": 1.0, "left_strike": 1.0, "core_glow": 0.5, "glow_color": SOUL_GLOW},
]


## The colour of a look's light.
static func get_glow(look: Look) -> Color:
	return UNIFORMS[look].get("glow_color", GLOW)
