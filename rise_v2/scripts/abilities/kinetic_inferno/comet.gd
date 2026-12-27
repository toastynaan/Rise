extends Ability
## Comet (Fire + Force). Crushes a group into a burning ball that rolls away
## from the player, through the swarm. See RollingComet.
##
## Values read from the data file: damage (of the burst), cooldown, range,
## gather (radius of the group it starts with), bodies (the most it holds),
## ground (seconds the fire behind it burns).

const _ROLL_SHARE: float = 0.5
const _GROUND_SHARE: float = 0.12
const _ROLL_FORCE: float = 9.0
const _BURST_FORCE: float = 13.0
const _GROUP_RADIUS: float = 3.0
## It looks for a group close ahead of the camera first, so that it rolls
## through the crowd in full view. Both in meters.
const _AHEAD: float = 4.0
const _AHEAD_REACH: float = 4.0
## A way that ends sooner than this at a wall is not taken, in meters.
const _SHORTEST: float = 6.0
const _STEP: float = 1.0


func _activate() -> bool:
	var reach: float = value("range", 13.0)
	var ahead: Vector3 = SkillAim.get_flat_direction(player)
	var target: Vector3 = Targeting.densest(self, global_position + ahead * _AHEAD, _AHEAD_REACH, _GROUP_RADIUS)
	if not Targeting.found(target):
		target = Targeting.densest(self, global_position, reach, _GROUP_RADIUS)
	if not Targeting.found(target):
		return false
	var way: Vector3 = target - global_position
	way.y = 0.0
	way = way.normalized() if way.length() > 0.5 else ahead
	var comet: RollingComet = RollingComet.new()
	comet.direction = _find_way(target, way)
	comet.gather_radius = scaled_area(value("gather", 2.6))
	comet.capacity = int(value("bodies", 40.0))
	comet.roll_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _ROLL_SHARE, _ROLL_FORCE)
	comet.burst_hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), _BURST_FORCE)
	comet.ground_hit = make_lasting_hit(HitInfo.Kind.BLUNT, value("damage") * _GROUND_SHARE, 0.0)
	comet.ground_time = value("ground", 2.5) * player.stats.get_duration_multiplier()
	comet.roll(self, target)
	return true


## The way nearest to `way` with some open floor before the first wall.
func _find_way(from: Vector3, way: Vector3) -> Vector3:
	var nav: NavGrid = HordeSim.find(self).nav
	var best: Vector3 = way
	var best_length: float = 0.0
	for angle: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.3, -1.3]:
		var turned: Vector3 = way.rotated(Vector3.UP, angle)
		var length: float = 0.0
		while length < _SHORTEST and nav.is_walkable_at(from + turned * (length + _STEP)):
			length += _STEP
		if length >= _SHORTEST:
			return turned
		if length > best_length:
			best_length = length
			best = turned
	return best
