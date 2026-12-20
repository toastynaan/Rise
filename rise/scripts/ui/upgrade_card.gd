class_name UpgradeCard
extends Button
## One upgrade choice on the level-up screen. Click it to take the upgrade.
##
## Scene: scenes/ui/upgrade_card.tscn. The level-up screen creates one card
## per choice and calls setup().

signal chosen(upgrade: UpgradeDefinition)

## Border color for each rarity, in the order of UpgradeDefinition.Rarity.
@export var rarity_colors: Array[Color] = [
	Color("#9aa7b5"), Color("#5fd38a"), Color("#5aa9ff"), Color("#c07bff"), Color("#ffc24a"),
]

var _upgrade: UpgradeDefinition

@onready var _name_label: Label = %NameLabel
@onready var _detail_label: Label = %DetailLabel
@onready var _description_label: Label = %DescriptionLabel


func _ready() -> void:
	pressed.connect(_on_pressed)


## Fills the card. `stacks` is how many times the player already has it.
func setup(upgrade: UpgradeDefinition, stacks: int) -> void:
	_upgrade = upgrade
	_name_label.text = upgrade.display_name
	_description_label.text = upgrade.description
	_detail_label.text = "%s  ·  %s  ·  %d / %d" % [
		_get_rarity_name(upgrade.rarity), ", ".join(upgrade.tags).capitalize(), stacks, upgrade.max_stacks,
	]
	_name_label.add_theme_color_override("font_color", rarity_colors[upgrade.rarity])


func _get_rarity_name(rarity: UpgradeDefinition.Rarity) -> String:
	var rarity_name: String = UpgradeDefinition.Rarity.keys()[rarity]
	return rarity_name.capitalize()


func _on_pressed() -> void:
	chosen.emit(_upgrade)
