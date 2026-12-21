extends Ability
## Raises one kind of summon and keeps its numbers up. Raise Dead, Shadow
## Archer and Bone Colossus all use this script with different data.
##
## Values read from the data file:
##   unit      which summon (ArmySim.Unit: 0 warrior, 1 archer, 2 colossus)
##   count     how many the ability keeps alive
##   cooldown  seconds between raising one and raising the next
##   cost      Souls to raise one again after it dies
##   health, damage, rate, area   multipliers for this summon
##
## Summons added by an upgrade are raised for free, one straight after the
## other. Replacing a dead one costs Souls and waits for the cooldown.
## With no Souls the army stays small until kills refill them.
##
## Traits handled here:
##   army_cap_bonus  three more warriors
##   cheap_reraise   raising again costs half

const _NECROMANCER_BONUS: int = 3

var _army: ArmySim
var _granted: int = 0


func _activate() -> bool:
	if _army == null:
		_army = ArmySim.find(self)
		if _army == null:
			return false
		_apply_upgrades()
	var unit: ArmySim.Unit = _get_unit()
	if _army.count_of(unit) >= get_cap():
		return false
	var is_free: bool = _army.take_free_raise(unit)
	if not is_free and not player.souls.spend(_get_cost()):
		return false
	if not _army.raise(unit, _pick_spot()):
		return false
	Sfx.play(&"raise", -6.0)
	# Returning false skips the cooldown, so free raises follow at once.
	return not is_free


## How many of this summon the ability keeps alive right now.
func get_cap() -> int:
	var cap: int = int(value("count", 1.0))
	if _get_unit() == ArmySim.Unit.WARRIOR:
		cap += player.stats.get_summon_bonus()
		if player.traits.has(&"army_cap_bonus"):
			cap += _NECROMANCER_BONUS
	return cap


func _on_upgraded() -> void:
	if _army != null:
		_apply_upgrades()


## Passes the ability's numbers to the army and gives the summons an
## upgrade added for free.
func _apply_upgrades() -> void:
	var unit: ArmySim.Unit = _get_unit()
	_army.health_scales[unit] = value("health", 1.0)
	_army.damage_scales[unit] = value("damage", 1.0)
	_army.rate_scales[unit] = value("rate", 1.0)
	_army.area_scales[unit] = value("area", 1.0)
	var count: int = int(value("count", 1.0))
	_army.add_free_raises(unit, count - _granted)
	_granted = count


func _get_unit() -> ArmySim.Unit:
	return int(value("unit", 0.0)) as ArmySim.Unit


func _get_cost() -> int:
	var cost: float = value("cost", 3.0)
	if player.traits.has(&"cheap_reraise"):
		cost *= 0.5
	return ceili(cost)


## Open ground a few steps from the player.
func _pick_spot() -> Vector3:
	var horde: HordeSim = HordeSim.find(self)
	for attempt in 5:
		var angle: float = randf() * TAU
		var spot: Vector3 = global_position + Vector3(cos(angle), 0.0, sin(angle)) * randf_range(2.0, 4.0)
		if horde != null and horde.nav.is_walkable_at(spot):
			spot.y = horde.nav.height_at(spot)
			return spot
	return global_position
