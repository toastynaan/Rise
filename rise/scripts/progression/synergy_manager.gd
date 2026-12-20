class_name SynergyManager
extends Node
## Unlocks synergies when the build meets their requirements.
##
## Add as a child of Player, named "Synergies". Set `upgrades` and fill the
## `synergies` list.
##
## Every time the player takes an upgrade, this node checks each synergy
## that is not active yet. A synergy unlocks once and stays active for the
## rest of the run. Its effects are applied once, at that moment.

signal synergy_activated(synergy: SynergyDefinition)

@export var upgrades: UpgradeManager
@export var synergies: Array[SynergyDefinition] = []

var _active: Array[SynergyDefinition] = []

@onready var _player: Node = get_parent()


func _ready() -> void:
	upgrades.upgrade_acquired.connect(_on_upgrade_acquired)


func is_active(synergy: SynergyDefinition) -> bool:
	return _active.has(synergy)


## True when the build has enough of every tag the synergy needs.
func is_met(synergy: SynergyDefinition) -> bool:
	for tag: StringName in synergy.required_tags:
		if upgrades.get_tag_count(tag) < synergy.required_tags[tag]:
			return false
	return true


func _on_upgrade_acquired(_upgrade: UpgradeDefinition, _stacks: int) -> void:
	for synergy: SynergyDefinition in synergies:
		if not is_active(synergy) and is_met(synergy):
			_activate(synergy)


func _activate(synergy: SynergyDefinition) -> void:
	_active.append(synergy)
	for effect: UpgradeEffect in synergy.effects:
		effect.apply(_player)
	synergy_activated.emit(synergy)
