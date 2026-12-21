class_name Schools
extends RefCounted
## The schools of power. An ability, passive, skill or class belongs to one
## or more of these.
##
## M1 has Blade and Force. Necromancy arrives in M2. The other five schools
## of the vision pack are added after the prototype.

enum School { BLADE, FORCE, NECROMANCY }

const NAMES: Array[String] = ["Blade", "Force", "Necromancy"]
const COLORS: Array[Color] = [Color("d7dce8"), Color("d9b96e"), Color("8b6bcb")]


static func name_of(school: int) -> String:
	return NAMES[school]


static func color_of(school: int) -> Color:
	return COLORS[school]
