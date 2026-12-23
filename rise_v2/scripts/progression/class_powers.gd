class_name ClassPowers
extends RefCounted
## What a class does to the player's abilities:
##
##   lift      raises their tiers for free
##   big move  a class of one school turns a basic ability into its school's
##             big move: one at Uncommon, the other at Rare
##   remake    a class of two schools changes one ability from each
##   merge     from Epic on, those two can become a single ability
##
## EvolutionFlow asks the player where there is a choice, and calls these.


## The class's own abilities rise to its tier, the rest of its schools' to
## one tier below.
static func lift(player: PlayerController) -> void:
	var classes: PlayerClasses = player.classes
	if classes.current == null:
		return
	for ability in player.loadout.get_abilities():
		if ability.definition.school not in classes.current.schools:
			continue
		if is_own(ability):
			ability.lift_tier(classes.tier)
		else:
			ability.lift_tier(classes.tier - 1)


## True for a big move, a remade ability and a merged one.
static func is_own(ability: Ability) -> bool:
	return ability.definition.is_big_move or ability.definition.is_merged or not ability.new_name.is_empty()


## The big move the class still owes the player, or null.
static func get_owed_big_move(player: PlayerController) -> AbilityDefinition:
	var classes: PlayerClasses = player.classes
	if classes.current == null or classes.current.schools.size() != 1 or _owns_merged(player):
		return null
	var owed: int = clampi(classes.tier, 0, AbilityTier.Tier.RARE)
	var missing: Array[AbilityDefinition] = []
	for definition in get_big_moves(player):
		if player.loadout.find(definition) != null:
			owed -= 1
		else:
			missing.append(definition)
	if owed <= 0 or missing.is_empty():
		return null
	return missing[0]


## Both big moves of the class's school. The class's own comes first.
static func get_big_moves(player: PlayerController) -> Array[AbilityDefinition]:
	var current: ClassDefinition = player.classes.current
	var result: Array[AbilityDefinition] = []
	for definition in player.ability_pool.abilities:
		if definition.is_big_move and definition.school in current.schools:
			if definition.id == current.big_move:
				result.push_front(definition)
			else:
				result.append(definition)
	return result


## The abilities of a school that no class has changed yet, best first.
static func get_basics(player: PlayerController, school: int) -> Array[Ability]:
	return player.loadout.get_school_abilities(school).filter(func(ability: Ability) -> bool: return not is_own(ability))


## Gives a class of two schools its two abilities. Each is made from the
## ability it is named after. Without that one, the player's best basic of
## the school becomes it first. Once the two are merged there is nothing
## left to remake.
static func remake(player: PlayerController) -> void:
	if _owns_merged(player):
		return
	var current: ClassDefinition = player.classes.current
	for source_id: StringName in current.replaces:
		var source: AbilityDefinition = player.ability_pool.find(source_id)
		var form: AbilityMilestone = source.find_milestone(current.replaces[source_id])
		var ability: Ability = player.loadout.find(source)
		if ability == null:
			ability = _make_source(player, source)
		if ability == null or form in ability.get_milestones():
			continue
		ability.choose_milestone(form)
		ability.new_name = form.title
	player.loadout.changed.emit()


## The two abilities that can be merged, or an empty list.
static func get_merge_parts(player: PlayerController) -> Array[Ability]:
	var classes: PlayerClasses = player.classes
	var parts: Array[Ability] = []
	if classes.current == null or classes.tier < AbilityTier.Tier.EPIC or get_merged(player) == null or _owns_merged(player):
		return parts
	var sources: Array[AbilityDefinition] = []
	if classes.current.schools.size() == 1:
		sources = get_big_moves(player)
	else:
		for source_id: StringName in classes.current.replaces:
			sources.append(player.ability_pool.find(source_id))
	for source in sources:
		var ability: Ability = player.loadout.find(source)
		if ability != null:
			parts.append(ability)
	if parts.size() < 2:
		parts.clear()
	return parts


## The ability the player's class can merge two others into, or null.
static func get_merged(player: PlayerController) -> AbilityDefinition:
	return player.ability_pool.find(player.classes.current.merged_ability)


static func merge(player: PlayerController) -> void:
	var parts: Array[Ability] = get_merge_parts(player)
	if parts.size() == 2:
		player.loadout.merge(parts[0], parts[1], get_merged(player))
		lift(player)


## The ability that would be remade from `source`: that one, or else the
## player's best basic of its school. Null when a new one would be added.
static func find_source(player: PlayerController, source: AbilityDefinition) -> Ability:
	var owned: Ability = player.loadout.find(source)
	if owned != null:
		return owned
	var basics: Array[Ability] = get_basics(player, source.school)
	if basics.is_empty():
		return null
	return basics[0]


static func _owns_merged(player: PlayerController) -> bool:
	var merged: AbilityDefinition = get_merged(player)
	return merged != null and player.loadout.find(merged) != null


static func _make_source(player: PlayerController, source: AbilityDefinition) -> Ability:
	var basics: Array[Ability] = get_basics(player, source.school)
	if not basics.is_empty():
		return player.loadout.swap(basics[0], source)
	if player.loadout.has_free_slot():
		return player.loadout.add(source)
	return null
