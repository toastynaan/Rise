extends Node
## Gives the player a ready-made build in the sandbox arena, so abilities
## can be tried without playing a run.
##
## Add anywhere in a sandbox level. Not used on a real floor, where the
## core and level-up cards give abilities.

## Ability ids from resources/abilities/. Each is added at `rank`.
@export var abilities: Array[StringName] = [&"severing_slash", &"psychic_bolt"]
@export_range(1, 5) var rank: int = 2
@export var primary_skill: StringName = &"kinetic_slam"
@export var secondary_skill: StringName = &"judgement_cut"
@export var movement_skill: StringName = &"flash_step"


func _ready() -> void:
	_give.call_deferred()


func _give() -> void:
	var player: PlayerController = get_tree().get_first_node_in_group("player") as PlayerController
	if player == null:
		return
	var pool: AbilityPool = player.classes.ability_pool
	for id in abilities:
		var definition: AbilityDefinition = pool.find(id)
		if definition != null:
			player.loadout.add(definition).set_rank(rank)
	_equip(player, pool, SkillSlots.Slot.PRIMARY, primary_skill)
	_equip(player, pool, SkillSlots.Slot.SECONDARY, secondary_skill)
	_equip(player, pool, SkillSlots.Slot.MOVEMENT, movement_skill)


func _equip(player: PlayerController, pool: AbilityPool, slot: SkillSlots.Slot, id: StringName) -> void:
	var definition: AbilityDefinition = pool.find(id)
	if definition != null:
		player.skills.equip(slot, definition)
