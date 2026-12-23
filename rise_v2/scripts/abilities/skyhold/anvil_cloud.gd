extends Ability
## Anvil Cloud (Skyhold: Lightning + Force). Lifts the light enemies nearest
## the player and packs them into a dark cloud that drifts a few steps
## behind, over whatever chases. Its bodies strike by the rule of the
## Fusion. Then it falls. The cloud is a DriftingCloud.
##
## Values read from the data file: damage (of the fall, for each body),
## cooldown, bodies, duration, range, burst (radius of the fall),
## status_time, status_power.

const _FEWEST: int = 3
const _FORCE: float = 9.0


func _activate() -> bool:
	var bodies: LiftedBodies = LiftedBodies.new(self)
	var horde: HordeSim = HordeSim.find(self)
	var reach: float = value("range", 9.0)
	if horde.bodies.force.pick_light(global_position, reach, _FEWEST).size() < _FEWEST:
		return false
	if bodies.take(global_position, reach, int(value("bodies", 10.0))) == 0:
		return false
	var cloud: DriftingCloud = DriftingCloud.new()
	cloud.player = player
	cloud.bodies = bodies
	cloud.time_left = value("duration", 5.0) * player.stats.get_duration_multiplier()
	cloud.radius = scaled_area(value("burst", 3.0))
	cloud.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), _FORCE)
	cloud.hit.throws = true
	cloud.hit.lift = 0.4
	Level.of(self).add_child(cloud)
	cloud.global_position = global_position
	Sfx.play(&"grasp", -3.0)
	return true
