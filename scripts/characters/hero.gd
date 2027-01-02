class_name Hero
extends Resource
## A character the player can choose: how it looks and the small edge it has.
##
## One file each in resources/characters/. hero_roster.tres lists them in the
## order of the character screen. Heroes (autoload) knows the chosen one.

@export var id: StringName
@export var display_name: String
## What the character screen calls its gift, and two short lines under it.
@export var gift_name: String
@export_multiline var gift_text: String
## The body it has in the game, from scenes/player/. Its root is a RisenBody.
@export var body: PackedScene
## Its school as a number of Schools.School. -1 for none: no school is favoured.
@export var school: int = -1

@export_group("Gift")
## Extra damage of every hit of its school. 0.2 is 20% more.
@export var school_damage: float = 0.0
## Bonuses it has from the start, as PlayerStats.Bonus to amount.
@export var bonuses: Dictionary[int, float] = {}

## The colour of the light around it on the character screen.
@export var light: Color = Color("8a4dff")

@export_group("Portrait")
## Where the small portrait looks, from the head bone, and how much further
## away its camera stands.
@export var face: Vector3 = Vector3(0.0, 0.055, 0.02)
@export var face_distance: float = 1.0
## How bright its two lamps are. A white face needs much less than a dark one.
@export var face_light: float = 1.0


func has_school() -> bool:
	return school >= 0


## The gift as lines of text, for the character screen.
func describe_gift() -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	if has_school() and school_damage > 0.0:
		lines.append("+%d%% %s damage" % [roundi(school_damage * 100.0), Schools.name_of(school)])
	for kind in bonuses:
		lines.append("+%d%% %s" % [roundi(bonuses[kind] * 100.0), _NAMES.get(kind, "")])
	if has_school():
		lines.append("The first choice always has a %s move" % Schools.name_of(school))
	if lines.is_empty():
		lines.append("No school is closer to him than another")
	return lines


## Only the kinds that are shares. Add a name here when a hero gets another one.
const _NAMES: Dictionary[int, String] = {
	PlayerStats.Bonus.HIT_DAMAGE: "hit damage",
	PlayerStats.Bonus.ATTACK_SPEED: "attack speed",
	PlayerStats.Bonus.OVER_TIME: "damage over time",
	PlayerStats.Bonus.SIZE: "area",
	PlayerStats.Bonus.DURATION: "duration",
	PlayerStats.Bonus.RUN_SPEED: "run speed",
}
