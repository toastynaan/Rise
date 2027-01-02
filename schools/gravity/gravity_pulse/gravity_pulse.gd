extends Ability
## Pulse (Gravity). Waits until an enemy is close to the player, then throws
## everyone near outward and hurts them.
##
##   gravity_pulse.tres   its numbers, upgrades and forms
##
## Values read from the data file: damage, cooldown, radius, force,
## crowd (how many enemies must press in), packed (extra throw for each
## enemy caught), double (1: a second, wider blast), directed (1: the
## whole blast goes at the thickest group), on_landing (1: landing from a
## jump sets it off too), cradle (1: the blow passes from body to body
## through a packed crowd), ranks (1: Break Ranks, a Grave Tide
## transformation. See _throw_ranks()), updraft (seconds: Updraft, a
## Skyhold transformation. The crowd goes straight up. See Updraft), smash
## (seconds: Smash, a Rebound transformation. It waits so long for a ball to
## come back and drives that through the crowd. See ReboundRule),
## back_blast (1: a Recoil transformation. See BackBlast).

const _CHEST: Vector3 = Vector3(0.0, 1.0, 0.0)
const _PRESS_RADIUS: float = 2.5
const _LIFT: float = 0.45
const _IMPACT_SHARE: float = 0.7
## The most extra throw a packed crowd gives, as a share.
const _MAX_PACKED: float = 0.7
const _SECOND_DELAY: float = 0.32
const _SECOND_SCALE: float = 1.5
## The blast of an extra projectile is wider and pushes less, so that it
## reaches those who have just been thrown and keeps them in reach.
const _REPEAT_WIDTH: float = 2.4
const _REPEAT_PUSH: float = 0.35
## Flying this much faster goes twice as far.
const _TWICE_AS_FAR: float = 1.41
const _FRONT_RANK_SHARE: float = 0.35
const _LANDING_GAP: float = 3.0
## Break Ranks: how far away warriors are taken along, how far they fly at
## least and at most, and how far apart they land in a row.
const _RANK_REACH: float = 5.0
const _RANK_NEAR: float = 5.0
const _RANK_FAR: float = 9.0
const _RANK_MIN_TIME: float = 0.3
const _RANK_MAX_TIME: float = 0.6
const _RANK_GAP: float = 1.8
const _RANK_FORCE: float = 7.0
const _RANK_RADIUS: float = 1.6
## A fall shorter than this does not count as a jump, in meters.
const _MIN_FALL: float = 0.8
const _RADIUS_PER_METER: float = 0.35
const _MAX_FALL_BONUS: float = 3.0
## Updraft: how far a directed one goes, how much of the push is left, and
## how much further out it lifts than it hits.
const _UPDRAFT_REACH: float = 6.0
const _UPDRAFT_PUSH: float = 0.3
const _UPDRAFT_WIDTH: float = 1.3
## Smash: its damage in blasts, and its half width in radii of the blast.
const _SMASH_WORTH: float = 3.0
const _SMASH_WIDTH: float = 0.75

var _radius: float = 0.0
var _second_left: float = 0.0
var _second_radius: float = 0.0
## Break Ranks waits for the second blast, if one follows.
var _holds_ranks: bool = false
var _landing_wait: float = 0.0
var _peak: float = 0.0
var _was_on_floor: bool = true
## Smash: seconds it still waits for a ball. INF while it waits for none.
var _ball_wait: float = INF
var _back: BackBlast = BackBlast.new()


func _physics_process(delta: float) -> void:
	super(delta)
	_landing_wait -= delta
	if _second_left > 0.0:
		_second_left -= delta
		if _second_left <= 0.0:
			_holds_ranks = false
			_blast(_second_radius, 1.0)
	_watch_landing()
	if is_on("back_blast") and get_parent() == player.loadout:
		_back.step(self, scaled_area(value("radius", 3.0)))


func _activate() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or _waits_for_ball():
		return false
	var pressing: int = horde.query_circle(global_position, _PRESS_RADIUS).size()
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(global_position) <= _PRESS_RADIUS + enemy.radius:
			pressing = 99
	if pressing < int(value("crowd", 4.0)):
		return false
	_set_off(scaled_area(value("radius", 3.0)))
	return true


## Smash. True while a ball is in play that may still come back.
func _waits_for_ball() -> bool:
	var rally: ReboundRule = ReboundRule.find(self)
	if not is_on("smash") or rally == null or get_parent() != player.loadout:
		return false
	if rally.get_ball_count() == 0:
		rally.smash = Callable()
		_ball_wait = INF
		return false
	if _ball_wait == INF:
		_ball_wait = value("smash")
		rally.smash = _smash
	_ball_wait -= get_physics_process_delta_time()
	if _ball_wait > 0.0:
		return true
	rally.smash = Callable()
	return false


## The ball is back. Everything in the lane is thrown out of it.
func _smash(ball: ReboundBall) -> void:
	_ball_wait = INF
	_cooldown_left = value("cooldown", 3.4)
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _SMASH_WORTH, value("force", 11.0) * _TWICE_AS_FAR)
	hit.throws = true
	hit.lift = _LIFT
	hit.impact_damage = value("damage") * _IMPACT_SHARE
	ReboundRule.find(self).drive(ball, hit, scaled_area(value("radius", 3.0)) * _SMASH_WIDTH)
	ForceFx.burst(self, global_position, 2.5)


## Sets the blast off when the player comes down from a jump.
func _watch_landing() -> void:
	var on_floor: bool = player.is_on_floor()
	var height: float = player.global_position.y
	if on_floor and not _was_on_floor and is_on("on_landing") and _landing_wait <= 0.0:
		var fall: float = _peak - height
		if fall >= _MIN_FALL:
			_landing_wait = _LANDING_GAP
			_set_off(scaled_area(value("radius", 3.0)) + minf(fall * _RADIUS_PER_METER, _MAX_FALL_BONUS))
	_was_on_floor = on_floor
	if on_floor:
		_peak = height
	else:
		_peak = maxf(_peak, height)


## An extra projectile is one more blast, just after. The crowd is in the air
## by then, so it does not wait for enemies to press in.
func _repeat() -> void:
	_holds_ranks = true
	_blast(_radius * _REPEAT_WIDTH, _REPEAT_PUSH)


func _set_off(radius: float) -> void:
	_radius = radius
	var strength: float = 1.0
	# When the blow passes through the crowd the front rank only drops.
	if is_on("cradle") and _start_cradle() and not is_on("directed"):
		strength = _FRONT_RANK_SHARE
	_holds_ranks = is_on("double")
	_blast(radius, strength)
	if is_on("double"):
		_second_left = _SECOND_DELAY
		_second_radius = radius * _SECOND_SCALE


func _blast(radius: float, strength: float) -> void:
	var horde: HordeSim = HordeSim.find(self)
	var caught: int = horde.query_circle(global_position, radius).size()
	var force: float = value("force", 11.0) * strength
	force *= 1.0 + minf(value("packed", 0.0) * caught, _MAX_PACKED)
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), force)
	hit.throws = true
	hit.lift = _LIFT
	hit.impact_damage = hit.damage * _IMPACT_SHARE
	if is_on("updraft"):
		_blast_up(radius, hit)
	elif is_on("directed"):
		_blast_one_way(radius, hit)
	else:
		Hits.circle(self, global_position, radius, hit)
		ForceFx.burst(self, global_position, radius)
		AirRings.open(self, global_position + Vector3.UP * 0.5, Vector3.UP, radius * 0.2, radius * 1.1, 0.34)
		AirRings.open(self, global_position + Vector3.UP * 1.3, Vector3.UP, radius * 0.1, radius * 0.75, 0.26, 0.8)
		_throw_ranks(radius, hit, Vector3.ZERO)
	GameEvents.camera_shake_requested.emit(0.25)
	Sfx.play(&"blast", -4.0)


## Updraft. The light ones go up and stay there for a moment. The rest are
## only hit. Directed Blast hangs them over the thickest group.
func _blast_up(radius: float, hit: HitInfo) -> void:
	var center: Vector3 = global_position
	if is_on("directed"):
		var target: Vector3 = Targeting.densest(self, global_position, _UPDRAFT_REACH, 3.0)
		if Targeting.found(target):
			center = target
	hit.throws = false
	hit.force *= _UPDRAFT_PUSH
	Hits.circle(self, global_position, radius, hit)
	Updraft.raise(self, player, center, radius * _UPDRAFT_WIDTH, value("updraft") * player.stats.get_duration_multiplier(), hit.impact_damage, definition.id)
	ForceFx.burst(self, center, radius)
	for n in 4:
		ForceFx.ring(self, center + Vector3.UP * (0.6 + 1.4 * n), radius * (0.9 - 0.12 * n))
	DustClouds.puff(self, center + Vector3.UP * 0.4, 1.8)
	_throw_ranks(radius, hit, Vector3.ZERO)


## Directed Blast. Everything near, and everything in a lane toward the
## thickest group, goes that way.
func _blast_one_way(radius: float, hit: HitInfo) -> void:
	var target: Vector3 = Targeting.densest(self, global_position, 14.0, 3.0)
	var direction: Vector3 = target - global_position
	direction.y = 0.0
	if not Targeting.found(target) or direction.length_squared() < 0.01:
		direction = player.get_facing_direction()
	direction = direction.normalized()
	hit.force *= _TWICE_AS_FAR
	var from: Vector3 = global_position
	Hits.strip(self, from, from + direction * radius * 1.6, radius, hit, direction)
	ForceFx.burst(self, from, radius)
	for n in range(1, 5):
		ForceFx.ring(self, from + direction * radius * 0.7 * n, radius * (0.4 + 0.18 * n))
	ForceFx.beam(self, from + _CHEST, from + _CHEST + direction * radius * 2.6, 0.5)
	Destruction.blast(get_tree(), from + direction * radius, radius, hit.force)
	_throw_ranks(radius, hit, direction)


## Break Ranks. The nearest warriors fly out with the crowd and land on
## their feet, in a ring where the crowd comes down. A blast that goes one
## way puts them in a row there.
func _throw_ranks(radius: float, hit: HitInfo, direction: Vector3) -> void:
	var army: ArmySim = ArmySim.find(self)
	if army == null or _holds_ranks or not is_on("ranks"):
		return
	# As far as a body flies that the blast throws at this force.
	var flight: float = 2.0 * hit.force * hit.force * hit.lift / GibSim.GRAVITY
	var distance: float = clampf(radius * 0.6 + flight, _RANK_NEAR, _RANK_FAR)
	var ranks: Array[Summon] = army.throws.pick(global_position, radius + _RANK_REACH, SummonThrows.MAX_IN_AIR)
	# They keep pace with the crowd, so they are there to catch it.
	var time: float = clampf(distance / hit.force, _RANK_MIN_TIME, _RANK_MAX_TIME)
	ranks.sort_custom(func(a: Summon, b: Summon) -> bool: return _angle_to(a) < _angle_to(b))
	for n in ranks.size():
		var way: Vector3 = direction
		var aside: Vector3 = Vector3.ZERO
		if direction == Vector3.ZERO:
			var angle: float = _angle_to(ranks[0]) + TAU * n / ranks.size()
			way = Vector3(cos(angle), 0.0, sin(angle))
		else:
			aside = direction.cross(Vector3.UP) * (n - (ranks.size() - 1) * 0.5) * _RANK_GAP
		var landing: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * SummonThrows.BURST_SCALE, _RANK_FORCE)
		army.throws.throw_to(ranks[n], global_position + way * distance + aside, landing, _RANK_RADIUS, SummonThrows.Landing.ON_FEET, time)


func _angle_to(summon: Summon) -> float:
	return atan2(summon.position.z - global_position.z, summon.position.x - global_position.x)


## Returns false if the crowd is too thin to pass the blow on.
func _start_cradle() -> bool:
	var wave: CradleWave = CradleWave.new()
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 11.0) * _TWICE_AS_FAR * 1.2)
	hit.lift = 0.5
	hit.impact_damage = hit.damage
	wave.hit = hit
	Level.of(self).add_child(wave)
	wave.global_position = global_position
	return wave.reach_out()
