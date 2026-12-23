extends "res://scripts/abilities/frost/blizzard.gd"
## White Grave (Frost): Blizzard and Ice Prison in one. The storm never ends.
## Every few seconds it buries the toughest enemies near in tombs of ice, and
## what each tomb stored strikes everyone around it when it breaks.
##
## Values read from the data file: those of Blizzard, and tombs (how many at
## once), tomb_damage, hold, reach, store (share of damage a tomb stores).

const _BAR_SHARE: float = 0.6
const _TOMB_CHILL: float = 0.5
const _LOOKED_AT: int = 6


func _activate() -> bool:
	var is_storming: bool = super()
	var ice: IceRules = IceRules.find(self)
	var left: int = int(value("tombs", 3.0))
	for foe in Foe.toughest(self, global_position, value("range", 16.0), left + _LOOKED_AT):
		if left > 0 and ice != null and ice.can_ice(foe):
			left -= 1
			_bury(foe)
	return is_storming


func _bury(foe: Foe) -> void:
	var tomb: IcePrison = IcePrison.new()
	tomb.foe = foe
	tomb.size = 1.0
	tomb.hit = _make_cold(value("tomb_damage"), 0.0)
	tomb.bar_hit = _make_cold(value("tomb_damage") * _BAR_SHARE, 5.0)
	tomb.hold_time = value("hold", 3.0) * player.stats.get_duration_multiplier()
	tomb.reach = scaled_area(value("reach", 2.0))
	tomb.store_share = value("store", 0.6)
	tomb.is_coffin = true
	tomb.release(self)


func _make_cold(damage: float, force: float) -> HitInfo:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, damage, force)
	hit.status = Status.Kind.CHILLED
	hit.status_power = _TOMB_CHILL
	return hit
