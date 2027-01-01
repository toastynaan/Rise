class_name ClassOfferText
extends RefCounted
## Writes what a class card says: what the player would gain from the class
## that they do not have yet. One short line for each thing, so that ten
## cards fit on the screen.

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
	_add_rules(lines, player, definition, tier)
	_add_passives(lines, definition)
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


## The Fusion's rule for a class of two schools, and the class's own rules.
static func _add_rules(lines: PackedStringArray, player: PlayerController, definition: ClassDefinition, tier: int) -> void:
	for id in definition.get_fusions():
		if not player.fusions.has(id):
			var fusion: FusionDefinition = Fusions.find_definition(id)
			lines.append("RULE  %s: %s" % [fusion.display_name, get_brief(fusion.rule)])
	for rule in definition.get_rules(tier):
		if not player.traits.has(rule.trait_name):
			lines.append("RULE  %s: %s" % [rule.title, get_brief(rule.text)])


static func _add_passives(lines: PackedStringArray, definition: ClassDefinition) -> void:
	var names: PackedStringArray = PackedStringArray()
	for id in definition.passives:
		names.append(PlayerPassives.POOL.find(id).title)
	lines.append("PASSIVES  " + ", ".join(names))
