extends WaterMove
## Blizzard: a storm of ice and snow that blows sideways over the ground, back and
## forth through the enemies. The storm itself is BlizzardStorm. An extra projectile is
## a small storm that crosses further off.
##
## Values read from the data file: damage (each half second), cooldown, radius,
## duration, range, iced and status_power (the slow, see WaterMove), and
##   freeze    seconds an enemy is Frozen that was in the storm for long enough
##   blocks    huge blocks that the wind throws at the toughest at once
##   drift     seconds that deep snow stays
##   closes    1 if the storm closes around a player who stands still
##   endless   1 if it never stops
##   rink      seconds that smooth ice stays (Glacial Cataclysm)
##   march     1 if it hides the army (Frozen Legion). See IcePlates
##   red_snow  1 if spikes of red ice in it last (Red Ice)
##   winter    meters around the player in which the wind blows over everything

const _BLOCK_SHARE: float = 5.0
const _BLOCK_FORCE: float = 7.0
const _WINTER_SHARE: float = 0.6
const _MOST_SMALL: int = 3
const _SMALL_SIZE: float = 0.55
## Meters between the lines of two small storms.
const _SMALL_GAP: float = 3.0

var _storm: BlizzardStorm
var _small_storms: Array[BlizzardStorm] = []


func _exit_tree() -> void:
	if is_instance_valid(_storm):
		_storm.queue_free()
	for small in _small_storms:
		if is_instance_valid(small):
			small.queue_free()


func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	if is_instance_valid(_storm) and _storm.is_endless:
		_tell(_storm)
		_send_small_storms()
		return true
	if not is_on("endless") and not Targeting.found(Targeting.nearest(self, global_position, value("range", 16.0))):
		return false
	_storm = _release(true)
	_small_storms.clear()
	_send_small_storms()
	Sfx.play(&"well", -8.0)
	return true


func _on_upgraded() -> void:
	if is_instance_valid(_storm):
		_tell(_storm)
		_send_small_storms()
	if is_on("endless"):
		_cooldown_left = 0.0


func _release(from_left: bool) -> BlizzardStorm:
	var storm: BlizzardStorm = BlizzardStorm.new()
	storm.player = player
	_tell(storm)
	storm.release(self, from_left)
	return storm


## Makes the small storms that are missing, and tells all of them the numbers of the
## big one. They start on the other side by turns, so the winds cross.
func _send_small_storms() -> void:
	for n in get_extra_count(_MOST_SMALL):
		set_share(n, 0, _MOST_SMALL)
		if n >= _small_storms.size():
			_small_storms.append(_release(n % 2 == 1))
		if is_instance_valid(_small_storms[n]):
			_tell(_small_storms[n])
			_shrink(_small_storms[n], n)
	shot_share = 1.0


func _shrink(storm: BlizzardStorm, n: int) -> void:
	storm.radius *= _SMALL_SIZE
	storm.path.deeper = _SMALL_GAP * (n + 1)
	storm.blocks = 0
	storm.winter_radius = 0.0
	storm.finds_the_still = false


func _tell(storm: BlizzardStorm) -> void:
	storm.time_left = value("duration", 6.0) * player.stats.get_duration_multiplier()
	storm.is_endless = is_on("endless")
	storm.radius = scaled_area(value("radius", 3.5))
	storm.reach = value("range", 16.0)
	storm.hit = make_lasting_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	storm.freeze_time = value("freeze") * get_hold_scale()
	storm.blocks = int(value("blocks"))
	if storm.blocks > 0:
		storm.block_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _BLOCK_SHARE, _BLOCK_FORCE)
	storm.trail.drift_time = value("drift")
	storm.trail.rink_time = value("rink")
	storm.hides_army = is_on("march")
	storm.is_red = is_on("red_snow")
	storm.finds_the_still = is_on("closes")
	storm.winter_radius = value("winter")
	storm.winter_hit = make_lasting_hit(HitInfo.Kind.BLUNT, value("damage") * _WINTER_SHARE, 0.0)
