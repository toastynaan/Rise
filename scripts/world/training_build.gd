class_name TrainingBuild
extends RefCounted
## Gives the player any part of a build at once, at any tier. The training
## menu, the sandbox arena and the tests use it. A real run never does.

## Tests turn this on, so that the class rules that runs leave out for now
## stay tested. See ClassStep.is_resting.
static var gives_resting_rules: bool = false


## Gives an ability at `tier`. `form` (0, 1 or 2) answers every choice it owes, the
## school's own Epic too.
## `rank` below 1 means the highest rank of that tier. An ability the
## player already has is replaced. With `take_fusion` a Fusion
## transformation is preferred over the school's own Epic. `transformation`
## names one to add on top, held or not.
static func set_ability(player: PlayerController, id: StringName, tier: int = 0, form: int = 0, rank: int = 0, take_fusion: bool = false, transformation: StringName = &"") -> Ability:
	var definition: AbilityDefinition = player.ability_pool.find(id)
	if definition == null:
		return null
	remove_ability(player, id)
	if not player.loadout.has_free_slot():
		return null
	var ability: Ability = player.loadout.add(definition)
	ability.set_tier(tier)
	while not ability.get_owed_options().is_empty():
		var options: Array[AbilityMilestone] = ability.get_owed_options()
		var pick: AbilityMilestone = options[mini(form, options.size() - 1)]
		if options[0].tier == AbilityTier.Tier.EPIC:
			pick = _pick_epic(options, form, take_fusion)
		ability.choose_milestone(pick)
	if transformation != &"" and tier >= AbilityTier.Tier.EPIC:
		ability.choose_milestone(definition.find_milestone(transformation))
	if rank < 1:
		rank = ability.get_max_rank()
	ability.upgrade_evenly(rank - 1)
	player.loadout.changed.emit()
	return ability


static func _pick_epic(options: Array[AbilityMilestone], form: int, take_fusion: bool) -> AbilityMilestone:
	var own: Array[AbilityMilestone] = options.filter(func(option: AbilityMilestone) -> bool: return option.fusion == &"")
	var fused: Array[AbilityMilestone] = options.filter(func(option: AbilityMilestone) -> bool: return option.fusion != &"")
	if take_fusion and not fused.is_empty():
		return fused[-1]
	if own.is_empty():
		return options[0]
	return own[mini(form, own.size() - 1)]


static func remove_ability(player: PlayerController, id: StringName) -> void:
	var owned: Ability = player.loadout.find(player.ability_pool.find(id))
	if owned != null:
		player.loadout.remove(owned)


## Makes the player this class at `tier`, in place of the one they had. A
## Fusion class needs a starter class of one of its schools underneath.
static func set_class(player: PlayerController, id: StringName, tier: int, starter_id: StringName = &"") -> void:
	clear_class(player)
	var definition: ClassDefinition = player.classes.catalog.find(id)
	if definition.is_fusion_class():
		unlock_fusion(player, definition.fusion)
		var starter: ClassDefinition = player.classes.catalog.find(starter_id)
		if starter == null:
			starter = _find_starter(player, definition.schools[0])
		player.classes.adopt(starter, tier)
		_add_resting_rules(player, starter, tier)
	player.classes.adopt(definition, tier)
	_add_resting_rules(player, definition, tier)
	# No evolution may take the class away again.
	player.classes.evolutions = EvolutionRules.LEVELS.size()


static func _add_resting_rules(player: PlayerController, definition: ClassDefinition, tier: int) -> void:
	if not gives_resting_rules:
		return
	for step in definition.steps:
		if step.is_resting and step.tier <= tier:
			player.traits.add(step.trait_name)


static func clear_class(player: PlayerController) -> void:
	for definition in player.classes.catalog.classes:
		for step in definition.steps:
			player.traits.remove(step.trait_name)
	player.passives.clear()
	player.classes.clear()


static func unlock_fusion(player: PlayerController, id: StringName) -> void:
	player.fusions.unlock(Fusions.find_definition(id))


static func _find_starter(player: PlayerController, school: int) -> ClassDefinition:
	for definition in player.classes.catalog.classes:
		if not definition.is_fusion_class() and definition.schools.size() == 1 and definition.schools[0] == school:
			return definition
	return null
