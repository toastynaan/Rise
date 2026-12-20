class_name BuildStyle
extends RefCounted
## Shared names and colors for showing upgrades: rarity and tags.
##
## The level-up cards and the build summary both use this, so an upgrade
## looks the same on every screen.

## Color for each rarity, in the order of UpgradeDefinition.Rarity.
const RARITY_COLORS: Array[Color] = [
	Color("#9aa7b5"), Color("#5fd38a"), Color("#5aa9ff"), Color("#c07bff"), Color("#ffc24a"),
]


static func get_rarity_color(rarity: UpgradeDefinition.Rarity) -> Color:
	return RARITY_COLORS[rarity]


## "COMMON" becomes "Common".
static func get_rarity_name(rarity: UpgradeDefinition.Rarity) -> String:
	var rarity_name: String = UpgradeDefinition.Rarity.keys()[rarity]
	return rarity_name.capitalize()


## "martial" becomes "Martial".
static func get_tag_name(tag: StringName) -> String:
	return String(tag).capitalize()


## ["blood", "martial"] becomes "Blood, Martial".
static func get_tag_names(tags: Array[StringName]) -> String:
	var names: PackedStringArray = []
	for tag: StringName in tags:
		names.append(get_tag_name(tag))
	return ", ".join(names)
