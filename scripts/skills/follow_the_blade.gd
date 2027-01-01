extends ManualSkill
## Follow the Blade, the class skill of the Storm Edge line. The player
## throws a sword the way they aim. It sticks in the first heavy enemy or
## boss on its way, or in the floor under the thickest group, and Shocks everyone around it. Half a second
## later the player arrives as lightning and cuts them all. Nothing can hurt
## them on the way.
##
## Values read from the data file: cooldown, damage, range, radius, wait,
## status_time, status_power (of the shock).
##
## Traits of the class line:
##   heavens_verdict    six swords fall in a ring around the arrival and
##                      stand there. See StandingSwords
##   edge_of_the_storm  the sword throws itself on at the toughest enemy in
##                      reach, twice, and the player follows

enum _State { READY, FLYING, STUCK, RIDING }

const _SPEED: float = 60.0
const _HEIGHT: Vector3 = Vector3(0.0, 1.2, 0.0)
const _SWORD_SIZE: float = 2.1
const _TOUCH: float = 1.0
const _FORCE: float = 5.0
const _LEAST_THROW: float = 3.0
const _REACH_STEP: float = 1.5
const _RIDE_TICKS: int = 5
const _GRACE: float = 0.4
const _BESIDE: float = 1.3
## The player steps out at about their run speed.
const _END_SPEED: float = 7.0
const _RING: int = 6
const _RING_RADIUS: float = 3.2
const _RING_TIME: float = 5.0
const _RING_SHARE: float = 0.6
const _MORE_THROWS: int = 2
const _NEXT_REACH: float = 14.0
const _NEXT_WAIT: float = 0.18

var _state: _State = _State.READY
var _sword: MeshInstance3D
var _place: Vector3
var _way: Vector3
var _goal: Vector3
var _left: float = 0.0
var _stuck_in: Foe
var _wait: float = 0.0
var _ticks_left: int = 0
## True for one tick, to take the speed of the ride away.
var _has_landed: bool = false
var _ride_from: Vector3
var _throws_left: int = 0
var _visited: Dictionary = {}


func _on_pressed() -> void:
	if _state != _State.READY or HordeSim.find(self) == null:
		return
	var way: Vector3 = SkillAim.get_flat_direction(player)
	way *= _find_reach(way, value("range", 18.0))
	_visited.clear()
	_throws_left = _MORE_THROWS if player.traits.has(&"edge_of_the_storm") else 0
	_throw(way)
	start_cooldown()


func _exit_tree() -> void:
	if _state == _State.RIDING:
		_show_player(true)
	if _sword != null:
		_sword.queue_free()


func ignores_crowd() -> bool:
	return _state == _State.RIDING


func blocks_jump() -> bool:
	return _state == _State.RIDING


## The sword comes down in the thickest group along the way. At full reach
## if there is nobody.
func _find_reach(way: Vector3, most: float) -> float:
	var horde: HordeSim = HordeSim.find(self)
	var radius: float = _get_radius()
	var best: float = most
	var best_count: int = 0
	var reach: float = _LEAST_THROW
	while reach <= most:
		var spot: Vector3 = player.global_position + way * reach
		if not horde.nav.has_clear_line(player.global_position, spot):
			break
		var count: int = horde.query_circle(spot, radius).size() + horde.query_circle(spot, radius * 0.5).size()
		if count > best_count:
			best_count = count
			best = reach
		reach += _REACH_STEP
	return best


func _throw(way: Vector3) -> void:
	_state = _State.FLYING
	_way = way.normalized()
	_left = way.length()
	_place = player.global_position
	_stuck_in = null
	if _sword == null:
		_sword = StormSteel.make_sword()
		_sword.top_level = true
		_sword.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		player.add_child(_sword)
	_sword.show()
	Sfx.play(&"slash", -2.0)


func _physics_process(delta: float) -> void:
	super(delta)
	if _state == _State.FLYING:
		_fly(delta)
	elif _state == _State.STUCK:
		_wait -= delta
		if _stuck_in != null:
			_place = _stuck_in.get_position()
		if _wait <= 0.0:
			_ride()
	if _state != _State.READY and _sword != null:
		_show_sword()


func _fly(delta: float) -> void:
	var nav: NavGrid = HordeSim.find(self).nav
	var from: Vector3 = _place
	var to: Vector3 = from + _way * minf(_SPEED * delta, _left)
	_left -= _SPEED * delta
	var is_blocked: bool = not nav.has_clear_line(from, to)
	if not is_blocked:
		to.y = nav.height_at(to)
		_place = to
	LightningBolts.draw(self, from + _HEIGHT, _place + _HEIGHT, 0.3, 0.24, 0.3)
	_stuck_in = _find_tough(from, _place)
	if _stuck_in != null:
		_place = _stuck_in.get_position()
	if _stuck_in != null or is_blocked or _left <= 0.0:
		_stick()


func _find_tough(from: Vector3, to: Vector3) -> Foe:
	var horde: HordeSim = HordeSim.find(self)
	for foe in LightningTargets.along(self, from, to, _TOUCH, _visited.duplicate()):
		if foe.get_index() == -1 or horde.is_agent_heavy(foe.get_index()):
			return foe
	return null


func _stick() -> void:
	_state = _State.STUCK
	_wait = value("wait", 0.5)
	if not _visited.is_empty():
		_wait = _NEXT_WAIT
	_visited[_stuck_in.get_key() if _stuck_in != null else 0] = true
	var radius: float = _get_radius()
	var shock: ShockRules = ShockRules.find(self)
	var sample: HitInfo = make_hit(HitInfo.Kind.CUT, 0.0, 0.0)
	player.offense.add_status(sample, Status.Kind.SHOCKED, value("status_time", 4.0), value("status_power", 8.0))
	for foe in LightningTargets.around(self, _place, radius):
		shock.shock_foe(foe, sample.status_time, sample.status_power)
	LightningFx.strike(self, _place, radius, 1.5)
	FloorCharges.of(self).mark(_place, radius, _wait)
	GameEvents.camera_shake_requested.emit(0.2)
	Sfx.play(&"bolt", -3.0)


func _ride() -> void:
	_state = _State.RIDING
	_ticks_left = _RIDE_TICKS
	_ride_from = player.global_position
	_goal = _find_landing()
	_show_player(false)
	player.health.block_damage_for(_RIDE_TICKS * get_physics_process_delta_time() + _GRACE)
	LightningFx.burst(self, _ride_from, 1.4)
	Sfx.play(&"dash")


## Beside a tough enemy, not inside it.
func _find_landing() -> Vector3:
	var nav: NavGrid = HordeSim.find(self).nav
	var goal: Vector3 = _place
	if _stuck_in != null:
		var back: Vector3 = player.global_position - _place
		back.y = 0.0
		var gap: float = _BESIDE
		if _stuck_in.get_boss() != null:
			gap += _stuck_in.get_boss().radius
		goal += back.normalized() * minf(gap, back.length())
	if not nav.is_walkable_at(goal):
		goal = _place
	goal.y = nav.height_at(goal)
	return goal


func adjust_velocity(velocity: Vector3, _on_floor: bool, delta: float) -> Vector3:
	if _has_landed:
		_has_landed = false
		return _way * _END_SPEED
	if _state != _State.RIDING:
		return velocity
	return (_goal - player.global_position) / (_ticks_left * delta)


func after_move(_on_floor: bool) -> void:
	if _state != _State.RIDING:
		return
	_ticks_left -= 1
	if _ticks_left <= 0:
		_arrive()


func _arrive() -> void:
	_show_player(true)
	_state = _State.READY
	_has_landed = true
	_sword.hide()
	var here: Vector3 = player.global_position
	var radius: float = _get_radius()
	player.health.block_damage_for(_GRACE)
	LightningBolts.draw(self, _ride_from + _HEIGHT, here + _HEIGHT, 0.6, 0.32, 0.8)
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage"), _FORCE)
	Hits.circle(self, _place, radius, hit)
	SearingEdgeRule.leave(self, _place + _HEIGHT - _way * radius, _place + _HEIGHT + _way * radius, hit)
	_show_cut(radius)
	player.offense.report_cut(_way)
	if player.traits.has(&"heavens_verdict") and _throws_left == 0:
		_drop_ring()
	if _throws_left > 0:
		_throw_on()


func _show_cut(radius: float) -> void:
	var level: Node = Level.of(self)
	for n in 3:
		var way: Vector3 = _way.rotated(Vector3.UP, (n - 1) * 1.05)
		SlashFlash.along(level, _place + _HEIGHT + Vector3.UP * 0.12 * n, way + Vector3.UP * randf_range(-0.08, 0.08), radius * 2.0, 0.14, Schools.School.LIGHTNING)
	LightningFx.burst(self, _place, radius)
	SteelSparks.glint(self, _place + _HEIGHT * 1.4, 2.0, 7.0)
	GameEvents.camera_shake_requested.emit(0.4)
	HitStop.stop(0.04)
	Sfx.play(&"cleave")


## Heaven's Verdict.
func _drop_ring() -> void:
	var nav: NavGrid = HordeSim.find(self).nav
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage") * _RING_SHARE, _FORCE)
	for n in _RING:
		var spot: Vector3 = _place + Vector3.FORWARD.rotated(Vector3.UP, TAU * n / _RING) * _RING_RADIUS
		if nav.is_walkable_at(spot):
			spot.y = nav.height_at(spot)
			StandingSwords.of(self).drop(spot, hit, _RING_TIME * player.stats.get_duration_multiplier())
			LightningFx.sparks(self, spot)


## The Edge of the Storm. The next sword leaves at once.
func _throw_on() -> void:
	_throws_left -= 1
	var skip: Dictionary = _visited.duplicate()
	var nav: NavGrid = HordeSim.find(self).nav
	for n in 4:
		var next: Foe = LightningTargets.toughest(self, player.global_position, _NEXT_REACH, skip)
		if next == null:
			break
		skip[next.get_key()] = true
		var way: Vector3 = next.get_position() - player.global_position
		way.y = 0.0
		if way.length() >= _LEAST_THROW and nav.has_clear_line(player.global_position, next.get_position()):
			_throw(way)
			return
	_throws_left = 0
	if player.traits.has(&"heavens_verdict"):
		_drop_ring()


func _show_sword() -> void:
	var way: Vector3 = _way
	var at: Vector3 = _place + _HEIGHT
	if _state != _State.FLYING:
		way = (_way + Vector3.DOWN * 1.6).normalized()
		at = _place - way * 1.1 + Vector3.UP * (0.9 if _stuck_in != null else 0.0)
	_sword.global_transform = StormSteel.aim(way, at, _SWORD_SIZE)


func _show_player(is_shown: bool) -> void:
	(player.get_node("VisualRoot") as Node3D).visible = is_shown


func _get_radius() -> float:
	return value("radius", 5.0) * player.stats.get_area_multiplier()
