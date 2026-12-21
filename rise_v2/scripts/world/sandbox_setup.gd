extends Node
## Gives the player a ready-made build in the sandbox arena, so abilities
## can be tried without playing a run.
##
## Add anywhere in a sandbox level. Not used on a real floor, where the
## core and level-up cards give abilities.

## Ability ids from resources/abilities/. Each is added at `level`, with
## its upgrade steps spread evenly. Level 1 is a fresh pick, about 8 is
## the end of the first floor, and 20 or more is a late build.
@export var abilities: Array[StringName] = [&"severing_slash", &"psychic_bolt", &"raise_dead"]
@export_range(1, 30) var level: int = 6
@export var primary_skill: StringName = &"kinetic_slam"
@export var secondary_skill: StringName = &"judgement_cut"
@export var movement_skill: StringName = &"flash_step"


func _ready() -> void:
	_give.call_deferred()


func _give() -> void:
	var player: PlayerController = PlayerController.find(self)
	if player == null:
		return
	var pool: AbilityPool = player.ability_pool
	for id in abilities:
		var definition: AbilityDefinition = pool.find(id)
		if definition != null:
			player.loadout.add(definition).upgrade_evenly(level - 1)
	_equip(player, pool, SkillSlots.Slot.PRIMARY, primary_skill)
	_equip(player, pool, SkillSlots.Slot.SECONDARY, secondary_skill)
	_equip(player, pool, SkillSlots.Slot.MOVEMENT, movement_skill)


func _equip(player: PlayerController, pool: AbilityPool, slot: SkillSlots.Slot, id: StringName) -> void:
	var definition: AbilityDefinition = pool.find(id)
	if definition != null:
		player.skills.equip(slot, definition)
