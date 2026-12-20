class_name UpgradeCard
extends Button
## One upgrade choice on the level-up screen. Click it to take the upgrade.
##
## Scene: scenes/ui/upgrade_card.tscn. The level-up screen creates one card
## per choice and calls setup().

signal chosen(upgrade: UpgradeDefinition)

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
		BuildStyle.get_rarity_name(upgrade.rarity), BuildStyle.get_tag_names(upgrade.tags), stacks, upgrade.max_stacks,
	]
	_name_label.add_theme_color_override("font_color", BuildStyle.get_rarity_color(upgrade.rarity))


func _on_pressed() -> void:
	chosen.emit(_upgrade)
