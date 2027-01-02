class_name Schools
extends RefCounted
## The schools of power. An ability, passive, skill or class belongs to one
## or more of these.
##
## The eight schools of the vision pack, then Ki, Blood and Aegis. New schools go at the
## end: data files store a school as its number.
##
## FORCE is the Gravity school and FROST the Water school. Both were renamed on
## 2027-01-01. Only their names in the code are still the old ones.

enum School { BLADE, FORCE, NECROMANCY, FIRE, FROST, LIGHTNING, VOID, SOUL, KI, BLOOD, AEGIS }

const NAMES: Array[String] = ["Blade", "Gravity", "Necromancy", "Fire", "Water", "Lightning", "Void", "Soul", "Ki", "Blood", "Aegis"]
const COLORS: Array[Color] = [Color("d7dce8"), Color("7484ff"), Color("16c568"), Color("f0672b"), Color("35c3f0"), Color("4f7bff"), Color("b04ae0"), Color("63e0b0"), Color("5aa0ff"), Color("e0324a"), Color("fff0c2")]


static func name_of(school: int) -> String:
	return NAMES[school]


static func color_of(school: int) -> Color:
	return COLORS[school]
