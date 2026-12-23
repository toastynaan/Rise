class_name ClassOfferText
extends RefCounted
## Writes what a class card says: what the player would gain from the class
## that they do not have yet. One short line for each thing, so that ten
## cards fit on the screen.

## A longer list of passives is only counted.
const _MOST_NAMES: int = 4


static func write(player: PlayerController, definition: ClassDefinition, tier: int) -> String:
	var pool: AbilityPool = player.ability_pool
	var lines: PackedStringArray = PackedStringArray()
	lines.append(definition.get_points_text())
	if definition != player.classes.current:
		lines[0] = definition.summary + "\n" + definition.get_points_text()
		var skill: AbilityDefinition = pool.find(definition.primary_skill)
		if skill != null:
			lines.append("LEFT MOUSE  %s: %s" % [skill.display_name, get_brief(skill.summary)])
	var move: AbilityDefinition = pool.find(definition.big_move)
	if move != null and player.loadout.find(move) == null:
		lines.append("BIG MOVE  %s: %s" % [move.display_name, get_brief(move.summary)])
	_add_remade(lines, player, definition)
	for step in definition.steps:
		if step.tier <= tier and PlayerClasses.comes_by_itself(step) and not player.traits.has(step.trait_name):
			lines.append("%s: %s" % [step.title, get_brief(step.text)])
	_add_passives(lines, player, definition, tier)
	return "\n\n".join(lines)


## The first sentence of a text.
static func get_brief(text: String) -> String:
	return text.get_slice(". ", 0).trim_suffix(".") + "."


## The abilities a class of two schools remakes, unless that is done.
static func _add_remade(lines: PackedStringArray, player: PlayerController, definition: ClassDefinition) -> void:
	if player.loadout.find(player.ability_pool.find(definition.merged_ability)) != null:
		return
	for source_id: StringName in definition.replaces:
		var source: AbilityDefinition = player.ability_pool.find(source_id)
		var form: AbilityMilestone = source.find_milestone(definition.replaces[source_id])
		var from: Ability = ClassPowers.find_source(player, source)
		if from == null:
			lines.append("NEW  %s: %s" % [form.title, get_brief(form.text)])
		elif form not in from.get_milestones():
			lines.append("%s becomes %s: %s" % [from.get_display_name(), form.title, get_brief(form.text)])


static func _add_passives(lines: PackedStringArray, player: PlayerController, definition: ClassDefinition, tier: int) -> void:
	var owed: int = EvolutionRules.PASSIVE_COUNTS[tier] - player.passives.get_held().size()
	var names: PackedStringArray = PackedStringArray()
	for passive in PassivePool.get_passives(definition, player.classes.catalog, player.ability_pool):
		if not player.traits.has(passive.id):
			names.append(passive.title)
	var gains: PackedStringArray = PackedStringArray()
	if owed > 0 and names.size() <= _MOST_NAMES:
		gains.append("choose %d: %s" % [owed, ", ".join(names)])
	elif owed > 0:
		gains.append("choose %d of %d" % [owed, names.size()])
	var upgrades: int = EvolutionRules.UPGRADE_COUNTS[tier] - player.passives.get_upgraded().size()
	if upgrades > 0:
		gains.append("improve %d" % upgrades)
	if not gains.is_empty():
		lines.append("PASSIVES  " + ", and ".join(gains))
