extends Ability
## Blizzard (Frost). A storm of ice and snow that follows the player on a
## long rope. The storm itself is BlizzardStorm.
##
## Values read from the data file: damage (each half second), cooldown,
## radius, duration, rope, status_power (the slow), and
##   freeze    seconds an enemy is Frozen after two seconds in the storm
##   blocks    huge blocks that fall at the toughest at once
##   drift     seconds that deep snow stays
##   closes    1 if the storm closes around a player who stands still
##   endless   1 if it never stops
##   rink      seconds that smooth ice stays (Glacial Cataclysm)
##   march     1 if it hides the army (Frozen Legion). See IcePlates
##   red_snow  1 if spikes of red ice under it last (Red Ice)
##   winter    meters around the player in which snow falls on everything

const _BLOCK_SHARE: float = 5.0
const _WINTER_SHARE: float = 0.6

var _storm: BlizzardStorm


func _exit_tree() -> void:
	if is_instance_valid(_storm):
		_storm.queue_free()


func _activate() -> bool:
	if is_instance_valid(_storm) and _storm.is_endless:
		_tell(_storm)
		return true
	if not is_on("endless") and not Targeting.found(Targeting.nearest(self, global_position, value("range", 16.0))):
		return false
	_storm = BlizzardStorm.new()
	_storm.player = player
	_tell(_storm)
	_storm.release(self, global_position - player.get_facing_direction() * value("rope", 7.0))
	Sfx.play(&"well", -8.0)
	return true


func _on_upgraded() -> void:
	if is_instance_valid(_storm):
		_tell(_storm)
	if is_on("endless"):
		_cooldown_left = 0.0


func _tell(storm: BlizzardStorm) -> void:
	storm.time_left = value("duration", 6.0) * player.stats.get_duration_multiplier()
	storm.is_endless = is_on("endless")
	storm.radius = scaled_area(value("radius", 3.5))
	storm.rope = value("rope", 7.0)
	storm.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	storm.freeze_time = value("freeze") * player.stats.get_duration_multiplier()
	storm.blocks = int(value("blocks"))
	if storm.blocks > 0:
		storm.block_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _BLOCK_SHARE, 7.0)
	storm.drift_time = value("drift")
	storm.rink_time = value("rink")
	storm.hides_army = is_on("march")
	storm.is_red = is_on("red_snow")
	storm.finds_the_still = is_on("closes")
	storm.winter_radius = value("winter")
	storm.winter_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _WINTER_SHARE, 0.0)
