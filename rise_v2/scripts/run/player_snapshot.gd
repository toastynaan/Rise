class_name PlayerSnapshot
extends RefCounted
## Copies a player's build out of one floor and into the next.
##
## Used by Ascent. A new floor is a new scene with a new Player node, so
## everything the run has earned is written down here and given back:
## level, attributes, abilities with their upgrades and forms, passives,
## trophies, shrine gifts, class, hand-fired skills, Souls, rerolls and the
## damage totals.
##
## Summons are not carried. The raise abilities bring the army back for
## free when the floor starts.
##
## When the player gains a new kind of progress, add it to both functions.


static func save(player: PlayerController) -> Dictionary:
	var abilities: Array[Dictionary] = []
	for ability in player.loadout.get_abilities():
		abilities.append({
			"definition": ability.definition,
			"steps": ability.get_steps().duplicate(),
			"milestones": ability.get_milestones().duplicate(),
			"tier": ability.tier,
			"extra_ranks": ability.extra_ranks,
			"bought_tiers": ability.bought_tiers,
			"new_name": ability.new_name,
			"grade_raises": ability.get_raises().duplicate(),
			"inherited_grades": ability.get_inherited_grades().duplicate(),
		})
	var skills: Array[AbilityDefinition] = []
	for slot in SkillSlots.SLOT_COUNT:
		var skill: ManualSkill = player.skills.get_skill(slot)
		if skill == null:
			skills.append(null)
		else:
			skills.append(skill.definition)
	return {
		"level": player.experience.level,
		"xp": player.experience.current_xp,
		"points": player.stats.points.duplicate(),
		"free_points": player.stats.free_points,
		"traits": player.traits.get_all(),
		"abilities": abilities,
		"school_cards": player.loadout.get_all_school_cards(),
		"skills": skills,
		"class": player.classes.current,
		"starter_class": player.classes.starter,
		"class_tier": player.classes.tier,
		"evolutions": player.classes.evolutions,
		"fusions": player.fusions.get_held().duplicate(),
		"passives": player.passives.get_held().duplicate(),
		"passive_upgrades": player.passives.get_upgraded().duplicate(),
		"trophies": player.trophies.get_counts().duplicate(),
		"gifts": player.rewards.gifts.get_counts().duplicate(),
		"merges": player.loadout.merge_count,
		"merged_away": player.loadout.merged_away.duplicate(),
		"souls": player.souls.current,
		"damage": player.damage_log.get_totals(),
		"rerolls": player.level_up.rerolls,
		"banishes": player.level_up.banishes,
		"banished": player.level_up.dealer.get_banished(),
		"owed": player.level_up.get_owed(),
		"extra_slots": player.loadout.extra_slots,
		"open_schools": player.level_up.dealer.open_schools,
		"max_schools": player.level_up.dealer.max_schools,
	}


static func restore(player: PlayerController, data: Dictionary) -> void:
	for trait_name: StringName in data["traits"]:
		player.traits.add(trait_name)
	# The Fusions come first: the abilities' transformations need them.
	player.fusions.restore(data["fusions"])
	player.loadout.merge_count = data["merges"]
	player.loadout.extra_slots = data["extra_slots"]
	player.level_up.dealer.open_schools = data["open_schools"]
	player.level_up.dealer.max_schools = data["max_schools"]
	player.loadout.merged_away = data["merged_away"]
	for entry: Dictionary in data["abilities"]:
		var ability: Ability = player.loadout.add(entry["definition"])
		var milestones: Array[AbilityMilestone] = []
		milestones.assign(entry["milestones"])
		ability.restore(entry["steps"], milestones, entry["tier"])
		ability.bought_tiers = entry["bought_tiers"]
		ability.extra_ranks = entry["extra_ranks"]
		ability.new_name = entry["new_name"]
		ability.set_grades(entry["grade_raises"], entry["inherited_grades"])
	# Adding the abilities counted a card each. The real counts go on top.
	player.loadout.set_all_school_cards(data["school_cards"])
	var skills: Array = data["skills"]
	for slot in skills.size():
		if skills[slot] != null:
			player.skills.equip(slot, skills[slot])
	player.classes.restore(data["class"], data["starter_class"], data["class_tier"], data["evolutions"])
	player.stats.restore(data["points"], data["free_points"])
	player.experience.restore(data["level"], data["xp"])
	# After the level: most passives grow with it.
	player.passives.restore(data["passives"], data["passive_upgrades"])
	player.trophies.restore(data["trophies"])
	player.rewards.gifts.restore(data["gifts"])
	player.souls.add(data["souls"])
	player.damage_log.set_totals(data["damage"])
	player.level_up.rerolls = data["rerolls"]
	player.level_up.banishes = data["banishes"]
	player.level_up.dealer.set_banished(data["banished"])
	player.level_up.set_owed(data["owed"])
	# A new floor starts at full health.
	player.health.heal(player.health.max_health)
