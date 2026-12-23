extends ManualSkill
## Throne of Storms, the class skill of the Skyhold line. The player rises
## with the light enemies near them circling below their feet, and steers by
## running. The ring strikes the floor beneath by the rule of the Fusion.
## The swarm cannot reach the player, shots can. Then the ring and the
## player slam down together. With nobody light near, the player rises alone
## and four bolts strike below.
##
## Values read from the data file: cooldown, damage (of the slam), height,
## duration, bodies, reach (who is lifted), radius (of the slam), bolt (the
## damage of one bolt), status_time, status_power.
##
## Traits of the class line:
##   storm_emperor    each second up to five more are swept into the ring
##   the_sky_itself   it lasts five seconds, and a second press brings
##                    everything down on the aimed place

enum _State { READY, ALOFT, FALLING }

const _RING: float = 3.5
const _RING_DROP: float = 1.7
const _CARRY_SPEED: float = 18.0
const _TURN: float = 1.5
const _LIFT_RATE: float = 6.0
const _MOST_RISE: float = 14.0
const _FALL_TICKS: int = 16
const _FALL_LIMIT: int = 60
const _FALL_SPEED: float = 24.0
const _FORCE: float = 12.0
## What each body of the ring adds to the slam.
const _BODY_SHARE: float = 0.08
const _GRACE: float = 0.35
const _BOLTS: int = 4
const _BOLT_RADIUS: float = 1.6
const _BOLT_REACH: float = 3.0
const _SWEEP_GAP: float = 1.0
const _SWEEP: int = 5
const _MOST_SWEPT: int = 30
const _LONG_TIME: float = 5.0
const _LEAP: float = 14.0
const _PUFF_KEYS: int = -40

var _state: _State = _State.READY
var _bodies: LiftedBodies
var _time_left: float = 0.0
var _turned: float = 0.0
var _sweep_wait: float = 0.0
var _bolts_left: int = 0
var _bolt_wait: float = 0.0
var _target: Vector3
var _fall_ticks: int = 0
## True for one tick, to take the speed of the fall away.
var _has_landed: bool = false


func is_aloft() -> bool:
	return _state == _State.ALOFT


func get_ring_size() -> int:
	return _bodies.size() if _bodies != null else 0


## The Sky Itself. The press that ends it comes during the cooldown.
func press() -> void:
	if _state == _State.ALOFT and player.traits.has(&"the_sky_itself"):
		_come_down(_find_aim())
		return
	super()


func _on_pressed() -> void:
	if _state != _State.READY or HordeSim.find(self) == null:
		return
	_state = _State.ALOFT
	_time_left = value("duration", 2.5)
	if player.traits.has(&"the_sky_itself"):
		_time_left = _LONG_TIME
	_time_left *= player.stats.get_duration_multiplier()
	_sweep_wait = _SWEEP_GAP
	_bodies = LiftedBodies.new(self)
	_bodies.take(player.global_position, _get_reach(), int(value("bodies", 20.0)))
	_bolts_left = 0
	if _bodies.size() == 0:
		_bolts_left = _BOLTS
		_bolt_wait = 0.3
	LightningFx.strike(self, player.global_position, 2.0, 1.4)
	DustClouds.puff(self, player.global_position + Vector3.UP * 0.3, 1.6)
	GameEvents.camera_shake_requested.emit(0.25)
	Sfx.play(&"grasp")
	start_cooldown()


func ignores_crowd() -> bool:
	return _state != _State.READY


func blocks_jump() -> bool:
	return _state != _State.READY


func _physics_process(delta: float) -> void:
	super(delta)
	if _state != _State.ALOFT:
		return
	_time_left -= delta
	_turned += _TURN * delta
	if player.traits.has(&"storm_emperor"):
		_sweep(delta)
	_bodies.carry(_find_slot, _CARRY_SPEED)
	_show_cloud()
	if _bolts_left > 0:
		_rain(delta)
	if _time_left <= 0.0:
		_come_down(player.global_position)


func _find_slot(n: int, total: int) -> Vector3:
	var angle: float = _turned + TAU * n / total
	var out: float = _RING * player.stats.get_area_multiplier()
	# Two rings when there are many.
	if total > 14 and n % 2 == 1:
		out *= 0.7
	return player.global_position + Vector3(cos(angle) * out, -_RING_DROP + 0.4 * sin(_turned * 2.0 + n), sin(angle) * out)


func _show_cloud() -> void:
	var puffs: StormPuffs = StormPuffs.of(self)
	for n in 5:
		var angle: float = TAU * n / 5.0 - _turned * 0.6
		puffs.show_at(_PUFF_KEYS - n, player.global_position + Vector3(cos(angle), -0.55, sin(angle) * 1.0), 1.7)


## Storm Emperor.
func _sweep(delta: float) -> void:
	_sweep_wait -= delta
	if _sweep_wait > 0.0:
		return
	_sweep_wait = _SWEEP_GAP
	var below: Vector3 = _get_floor(player.global_position)
	if _bodies.take(below, _get_reach(), mini(_SWEEP, _MOST_SWEPT - _bodies.size())) > 0:
		LightningFx.burst(self, below, 2.4)
		Sfx.play(&"grasp", -8.0)


## The player is up there alone.
func _rain(delta: float) -> void:
	_bolt_wait -= delta
	if _bolt_wait > 0.0:
		return
	_bolts_left -= 1
	_bolt_wait = 0.5
	var foe: Foe = LightningTargets.nearest(self, player.global_position, _BOLT_REACH * 2.0)
	var place: Vector3 = _get_floor(player.global_position + Vector3.FORWARD.rotated(Vector3.UP, _bolts_left * 2.4) * _BOLT_REACH * 0.6)
	if foe != null:
		place = foe.get_position()
	Hits.circle(self, place, _BOLT_RADIUS, make_hit(HitInfo.Kind.BLUNT, value("bolt"), 3.0))
	LightningBolts.draw(self, player.global_position, place, 0.6, 0.25, 0.8)
	LightningFx.burst(self, place, _BOLT_RADIUS)
	Sfx.play(&"bolt", -5.0)


func _find_aim() -> Vector3:
	var nav: NavGrid = HordeSim.find(self).nav
	var here: Vector3 = _get_floor(player.global_position)
	var goal: Vector3 = SkillAim.get_ground_point(player, _LEAP)
	for n in 6:
		if nav.is_walkable_at(goal) and nav.has_clear_line(here, goal):
			return goal
		goal = goal.lerp(here, 0.3)
	return here


## `target` is where the player and the ring come down.
func _come_down(target: Vector3) -> void:
	_state = _State.FALLING
	_target = _get_floor(target)
	_fall_ticks = 0
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _BODY_SHARE, _FORCE)
	_bodies.fall_on(_target, _RING * 0.8, hit, _get_radius(), _FALL_TICKS / float(Engine.physics_ticks_per_second))
	Telegraph.circle(Level.of(self), _target, _get_radius(), 0.27, Schools.color_of(Schools.School.LIGHTNING))
	Sfx.play(&"dash")


func adjust_velocity(velocity: Vector3, _on_floor: bool, delta: float) -> Vector3:
	if _has_landed:
		_has_landed = false
		return Vector3.ZERO
	if _state == _State.ALOFT:
		return _hover(velocity)
	if _state == _State.FALLING:
		var gap: Vector3 = _target - player.global_position
		var ticks: int = maxi(_FALL_TICKS - _fall_ticks, 1)
		var pace: Vector3 = Vector3(gap.x, 0.0, gap.z) / (ticks * delta)
		return Vector3(pace.x, -_FALL_SPEED, pace.z)
	return velocity


## Up to the height of the throne. The player steers, but not over a wall.
func _hover(velocity: Vector3) -> Vector3:
	var nav: NavGrid = HordeSim.find(self).nav
	var here: Vector3 = player.global_position
	var goal: float = nav.height_at(here) + value("height", 4.0)
	velocity.y = clampf((goal - here.y) * _LIFT_RATE, -_MOST_RISE, _MOST_RISE)
	if not nav.is_walkable_at(here + Vector3(velocity.x * 0.12 + signf(velocity.x) * 0.5, 0.0, 0.0)):
		velocity.x = 0.0
	if not nav.is_walkable_at(here + Vector3(0.0, 0.0, velocity.z * 0.12 + signf(velocity.z) * 0.5)):
		velocity.z = 0.0
	return velocity


func after_move(on_floor: bool) -> void:
	if _state != _State.FALLING:
		return
	_fall_ticks += 1
	if on_floor or _fall_ticks >= _FALL_LIMIT:
		_slam()


func _slam() -> void:
	_state = _State.READY
	_has_landed = true
	var here: Vector3 = player.global_position
	var radius: float = _get_radius()
	player.health.block_damage_for(_GRACE)
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), _FORCE)
	hit.throws = true
	hit.lift = 0.5
	hit.impact_damage = hit.damage * 0.4
	Hits.circle(self, here, radius, hit)
	Destruction.blast(get_tree(), here, radius, _FORCE)
	ForceFx.burst(self, here, radius)
	LightningFx.strike(self, here, radius, 1.6)
	for n in 6:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / 6.0 + randf() * 0.5)
		LightningBolts.draw(self, here + Vector3.UP * 0.4, here + way * radius + Vector3.UP * 0.1, 0.4, 0.3, 0.7)
	DustClouds.puff(self, here + Vector3.UP * 0.3, 2.4)
	GameEvents.camera_shake_requested.emit(0.6)
	HitStop.stop(0.05)
	Sfx.play(&"blast")


func _get_floor(place: Vector3) -> Vector3:
	place.y = HordeSim.find(self).nav.height_at(place)
	return place


func _get_reach() -> float:
	return value("reach", 5.0) * player.stats.get_area_multiplier()


func _get_radius() -> float:
	return value("radius", 5.0) * player.stats.get_area_multiplier()
