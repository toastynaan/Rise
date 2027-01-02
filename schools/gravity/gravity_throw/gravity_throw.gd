extends Ability
## Gravity Throw (Gravity). Picks up the nearest light enemies, alive, and
## hurls them at the thickest group. A body and everything it lands on is hurt.
##
##   gravity_throw.tres   its numbers, upgrades and forms
##
## Values read from the data file: cooldown, count, damage, radius, range,
## chunks (1: throws loose wall chunks too, at the toughest enemy), heavy
## (1: also throws one armored enemy, half as far), ball (1: Wrecking
## Ball), moons (1: Twin Moons), ball_cooldown, flat_throw (1: Spinning
## Throw, bodies go flat and spinning. Needs Sword Dominion, see FlightCuts),
## strings (Red Strings: whips up to this many Bleeding enemies around. Needs
## Bloodgrip, see StringWhip), hail (Burning Hail: bodies are lit, thrown
## high and burst into flame where they come down. Needs Kinetic Inferno.
## The number is the damage of that burst).
##
## With the "grave_tide" trait it also throws the player's own summons,
## half as many as the enemies it can lift. See SummonThrows.

const _MAX_COUNT: int = 12
const _GROUP_RADIUS: float = 3.5
const _AIM_RANGE: float = 18.0
## Roughly how fast a crowd walks, and how long a throw is in the air.
const _CROWD_SPEED: float = 4.0
const _LEAD_TIME: float = 0.55
const _MAX_CHUNKS: int = 3
const _CHUNK_SPEED: float = 24.0
const _CHUNK_WEIGHT: float = 4.0
## An armored enemy flies this share of the way.
const _HEAVY_DISTANCE: float = 0.5
const _BALL_BODIES: int = 10
const _MIN_BALL_BODIES: int = 5
const _BALL_DAMAGE: float = 0.7
const _BALL_FORCE: float = 14.0
const _BALL_TIME: float = 3.0
const _MOON_REST: float = 1.0
const _STRING_REACH: float = 13.0
const _LEAST_STRUNG: int = 3
const _WHIP_DAMAGE: float = 0.8
const _WHIP_FORCE: float = 13.0
## Hail stays longer in the air, so it falls from higher up.
const _HAIL_TIME: float = 1.05
const _HAIL_BURN_TIME: float = 4.0
const _HAIL_BURN: float = 4.0
const _HAIL_RADIUS: float = 1.7

## The balls in the air: one, or two with Twin Moons.
var _balls: Array[WreckingBall] = [null, null]
var _ball_waits: Array[float] = [1.0, 1.5]


func _physics_process(delta: float) -> void:
	super(delta)
	if not is_on("ball"):
		return
	var wanted: int = 1
	if is_on("moons"):
		wanted = 2
	for n in wanted:
		if is_instance_valid(_balls[n]):
			continue
		_ball_waits[n] -= delta * get_rate()
		if _ball_waits[n] <= 0.0:
			_ball_waits[n] = 0.3
			_start_ball(n)


func _exit_tree() -> void:
	for ball in _balls:
		if is_instance_valid(ball):
			ball.queue_free()


## Extra projectiles are further bodies.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return false
	if is_on("flat_throw"):
		horde.bodies.force.flight.flat_source = definition.id
	elif horde.bodies.force.flight.flat_source == definition.id:
		horde.bodies.force.flight.flat_source = &""
	if value("strings") >= 1.0 and _whip(horde):
		return true
	var reach: float = value("range", 9.0)
	var own: int = mini(int(value("count", 1.0)), _MAX_COUNT)
	var count: int = mini(own + get_extra_count(), _MAX_COUNT)
	var target: Vector3 = Targeting.densest(self, global_position, _AIM_RANGE, _GROUP_RADIUS)
	if not Targeting.found(target):
		return false
	if not Targeting.found(Targeting.find_well(self, global_position, _AIM_RANGE)):
		target = _lead(target)

	var has_thrown: bool = is_on("chunks") and _throw_chunks(reach)
	has_thrown = _throw_light(horde, reach, own, count, target) or has_thrown
	has_thrown = (is_on("heavy") and _throw_heavy(horde, reach, target)) or has_thrown
	has_thrown = _throw_summons(ceili(own * 0.5), reach, target) or has_thrown
	if has_thrown:
		Sfx.play(&"grasp")
	return has_thrown


## Strings the Bleeding enemies near on one line and swings it at the
## thickest group. False with fewer than three to string.
func _whip(horde: HordeSim) -> bool:
	var bodies: Array[int] = []
	for serial in horde.bodies.force.pick_light(global_position, _STRING_REACH, horde.get_count()):
		if bodies.size() >= int(value("strings")):
			break
		if horde.agents.wounds[horde.agents.find(serial)] > 0:
			bodies.append(serial)
	if bodies.size() < _LEAST_STRUNG:
		return false
	var target: Vector3 = Targeting.densest(self, global_position, _STRING_REACH, _GROUP_RADIUS)
	if not Targeting.found(target):
		target = horde.get_agent_position(horde.agents.find(bodies[0]))
	var whip: StringWhip = StringWhip.new()
	whip.player = player
	whip.bodies = bodies
	whip.aim = atan2(target.z - global_position.z, target.x - global_position.x)
	whip.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _WHIP_DAMAGE, _WHIP_FORCE)
	whip.hit.wounds = 1
	whip.hit.impact_damage = whip.hit.damage * 0.4
	whip.landing_damage = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0).damage
	Level.of(self).add_child(whip)
	Sfx.play(&"grasp")
	return true


func _throw_light(horde: HordeSim, reach: float, own: int, count: int, target: Vector3) -> bool:
	var grabbed: Array[int] = horde.bodies.force.pick_light(global_position, reach, count)
	var radius: float = scaled_area(value("radius", 2.0))
	for n in grabbed.size():
		set_share(n, own)
		var damage: float = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0).damage
		var spot: Vector3 = target
		if n > 0:
			# The first body lands on the group, the rest around it.
			spot += Vector3.FORWARD.rotated(Vector3.UP, n * 2.4) * radius * 0.7
		_throw(horde, horde.agents.find(grabbed[n]), spot, damage, radius)
	shot_share = 1.0
	return not grabbed.is_empty()


## Lifts the armored enemy nearest to the player.
func _throw_heavy(horde: HordeSim, reach: float, target: Vector3) -> bool:
	var index: int = _find_heavy(horde, reach, false)
	if index == -1:
		return false
	var start: Vector3 = horde.get_agent_position(index)
	var damage: float = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0).damage
	var spot: Vector3 = start.lerp(target, _HEAVY_DISTANCE)
	if spot.distance_to(start) < 4.0:
		var away: Vector3 = start - global_position
		away.y = 0.0
		spot = start + away.normalized() * 6.0
	_throw(horde, index, spot, damage, scaled_area(value("radius", 2.0)) * 1.4)
	return true


func _throw(horde: HordeSim, index: int, target: Vector3, damage: float, radius: float) -> void:
	var start: Vector3 = horde.get_agent_position(index)
	if value("hail", 0.0) > 0.0:
		_throw_hail(horde, index, target, damage, radius)
	else:
		horde.bodies.force.hurl(index, target, damage, radius, definition.id)
	ForceFx.beam(self, global_position + Vector3.UP * 1.3, start + Vector3.UP, 0.14)
	ImpactFx.pop(self, start + Vector3.UP, Schools.School.FORCE, 0.9, false)
	AirRings.open(self, start + Vector3.UP, target - start, 1.1, 0.3, 0.28, 0.8)


## Sets a body alight and lobs it high. An ember flies the same arc and
## bursts where the body lands.
func _throw_hail(horde: HordeSim, index: int, target: Vector3, damage: float, radius: float) -> void:
	var start: Vector3 = horde.get_agent_position(index)
	var hit: HitInfo = make_other_hit(Schools.School.FIRE, HitInfo.Kind.BLUNT, value("hail"), 5.0)
	add_status(hit, Status.Kind.BURNING, _HAIL_BURN_TIME, _HAIL_BURN)
	_light_body(horde, index)
	FireFx.embers(self, start + Vector3.UP)
	horde.bodies.force.lob(index, target, damage, radius, definition.id, _HAIL_TIME)
	FlyingEmbers.toss(self, start + Vector3.UP * 0.7, target, _HAIL_TIME, hit, scaled_area(_HAIL_RADIUS), 0.42)


func _light_body(horde: HordeSim, index: int) -> void:
	var power: float = _HAIL_BURN * player.stats.get_over_time_multiplier()
	horde.status.burn.ignite(index, _HAIL_BURN_TIME * player.stats.get_duration_multiplier(), power, definition.id)


## The nearest armored enemy in reach, or the one with the most health. -1
## if there is none. Bosses are not swarm enemies, so it never finds one.
func _find_heavy(horde: HordeSim, reach: float, want_toughest: bool) -> int:
	var best: int = -1
	var best_score: float = -INF
	for index in horde.query_circle(global_position, reach):
		if not horde.is_agent_heavy(index) or horde.agents.throw_marks[index] & ForceThrows.Mark.CARRIED:
			continue
		if horde.bodies.has(index, HordeBodies.Flag.FLYING):
			continue
		var score: float = -global_position.distance_to(horde.get_agent_position(index))
		if want_toughest:
			score = horde.get_agent_health(index)
		if score > best_score:
			best_score = score
			best = index
	return best


## A group that is not held in a well keeps walking at the player while
## the body is in the air. Aim where the group will be.
func _lead(target: Vector3) -> Vector3:
	var to_player: Vector3 = global_position - target
	to_player.y = 0.0
	var walked: float = minf(_CROWD_SPEED * _LEAD_TIME, maxf(to_player.length() - 2.0, 0.0))
	return target + to_player.normalized() * walked


## Sends loose wall chunks near the player flying at the toughest enemy.
func _throw_chunks(reach: float) -> bool:
	var target: Vector3 = Targeting.toughest(self, global_position, _AIM_RANGE)
	if not Targeting.found(target):
		return false
	var thrown: int = 0
	for chunk in ChunkFlight.find_loose(self, global_position, reach):
		if thrown >= _MAX_CHUNKS:
			break
		thrown += 1
		var gap: Vector3 = target + Vector3.UP - chunk.global_position
		var time: float = maxf(gap.length() / _CHUNK_SPEED, 0.15)
		var velocity: Vector3 = gap / time + Vector3.UP * 9.8 * time * 0.5
		var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _CHUNK_WEIGHT, 14.0)
		hit.throws = true
		ChunkFlight.hurl(chunk, velocity, hit)
		ForceFx.beam(self, global_position + Vector3.UP * 1.3, chunk.global_position, 0.08)
	return thrown > 0


## Seizes something for ball `n`: the heaviest enemy it can lift, or ten
## light ones.
func _start_ball(n: int) -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return
	var reach: float = value("range", 9.0) + 2.0
	var bodies: Array[int] = []
	var heavy: int = _find_heavy(horde, reach, true)
	if heavy != -1:
		bodies.append(horde.agents.serials[heavy])
	else:
		bodies = horde.bodies.force.pick_light(global_position, reach, _BALL_BODIES)
		if bodies.size() < _MIN_BALL_BODIES:
			return
	if value("hail", 0.0) > 0.0:
		for serial in bodies:
			_light_body(horde, horde.agents.find(serial))
	var ball: WreckingBall = WreckingBall.new()
	ball.player = player
	ball.bodies = bodies
	ball.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _BALL_DAMAGE, _BALL_FORCE)
	ball.hit.impact_damage = ball.hit.damage * 0.5
	ball.landing_damage = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0).damage
	ball.landing_radius = scaled_area(value("radius", 2.0)) * 1.3
	ball.time_left = _BALL_TIME
	_ball_waits[n] = value("ball_cooldown", 7.0)
	if is_on("moons"):
		ball.time_left = INF
		_ball_waits[n] = _MOON_REST
	# The two moons start on opposite sides and pass each other.
	var other: WreckingBall = _balls[1 - n]
	if is_instance_valid(other):
		ball.spin = -other.spin
		ball.angle = other.angle + PI
	else:
		var start: Vector3 = horde.get_agent_position(horde.agents.find(bodies[0])) - global_position
		ball.angle = atan2(start.z, start.x)
	Level.of(self).add_child(ball)
	_balls[n] = ball


## Throws the player's own summons over the group. They burst on its far
## side and climb out of the floor there. See SummonThrows.
func _throw_summons(count: int, reach: float, target: Vector3) -> bool:
	var army: ArmySim = ArmySim.find(self)
	if army == null or not player.traits.has(&"grave_tide"):
		return false
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * SummonThrows.BURST_SCALE, 10.0)
	var thrown: Array[Summon] = army.throws.throw_over(global_position, reach, count, target, hit, scaled_area(value("radius", 2.4)))
	for summon in thrown:
		ForceFx.beam(self, global_position + Vector3.UP * 1.3, summon.position + Vector3.UP, 0.05)
	return not thrown.is_empty()
