class_name RaiseSummons
extends Ability
## Base script for the abilities that keep one kind of summon standing:
## Raise Warrior, Raise Archer, Raise Rogue and Bone Colossus.
##
## Values read from the data file:
##   unit      which summon (ArmySim.Unit)
##   count     how many the ability keeps alive
##   cooldown  seconds between raising one and raising the next
##   cost      Souls to raise one again after it falls
##   health, damage, rate, area   multipliers for this summon
##   targets   how many enemies one blow or arrow hits. 1 without upgrades
##
## New summons, from ranks, tiers, Vitality or a class, are free and come
## one straight after the other. Raising a fallen one costs Souls, waits
## for the cooldown and for its turn. See ArmyRecruiter.
##
## Switches that the army itself reads are named by _get_rules().
##
## Trait handled here:
##   master_of_the_dead   three more warriors, one each at levels 10, 15
##                        and 20. Raising costs half: see ArmyRecruiter

const _MASTER_LEVELS: Array[int] = [10, 15, 20]
## The abilities that take the extra summons, the first one owned.
const _BONUS_ORDER: Array[StringName] = [&"raise_warrior", &"raise_archer", &"raise_rogue"]

var army: ArmySim
## The cap when free summons were last given out.
var _granted: int = 0


func _activate() -> bool:
	if not _find_army():
		return false
	_report()
	var unit: ArmySim.Unit = get_unit()
	var is_free: bool = army.recruiter.free_raises[unit] > 0
	var summon: Summon = army.recruiter.try_raise(unit)
	# Returning false skips the cooldown, so free raises follow at once.
	return summon != null and not is_free


## How many of this summon the ability keeps alive right now.
func get_cap() -> int:
	var cap: int = int(value("count", 1.0))
	if _takes_bonus():
		cap += player.stats.get_summon_bonus()
		if player.traits.has(&"master_of_the_dead"):
			for level in _MASTER_LEVELS:
				if player.experience.level >= level:
					cap += 1
	return cap


func get_unit() -> ArmySim.Unit:
	return int(value("unit", 0.0)) as ArmySim.Unit


## Override: the switches of this ability's tiers that the army reads.
## See ArmySim.has_rule().
func _get_rules() -> Array[StringName]:
	return []


## Tells the army what the ability can do now. Done again every time, so
## that swapping an ability in the training menu leaves nothing behind.
func _report() -> void:
	var unit: ArmySim.Unit = get_unit()
	for rule in _get_rules():
		army.set_rule(rule, is_on(rule))
	army.set_scales(unit, value("health", 1.0), value("damage", 1.0), value("rate", 1.0), value("area", 1.0))
	army.target_counts[unit] = int(value("targets", 1.0))
	var cap: int = get_cap()
	army.recruiter.set_need(unit, cap, int(value("cost", 3.0)))
	if cap > _granted:
		army.add_free_raises(unit, cap - _granted)
	_granted = cap


func _on_upgraded() -> void:
	if is_inside_tree() and _find_army() and army.player != null:
		_report()


func _find_army() -> bool:
	if army == null:
		army = ArmySim.find(self)
	return army != null


## Its summons go when the ability does.
func _exit_tree() -> void:
	if army == null or not is_instance_valid(army) or not army.is_inside_tree():
		return
	var unit: ArmySim.Unit = get_unit()
	army.dismiss_unit(unit)
	army.recruiter.set_need(unit, 0, int(value("cost", 3.0)))
	army.recruiter.free_raises[unit] = 0
	army.target_counts[unit] = 1
	for rule in _get_rules():
		army.set_rule(rule, false)


## True for the one ability that Vitality and the class add summons to.
func _takes_bonus() -> bool:
	for id in _BONUS_ORDER:
		for ability in player.loadout.get_abilities():
			if ability.definition.id == id:
				return id == definition.id
	return false
