class_name HuntRide
extends Node3D
## One ride of the Wild Hunt: up to four passing dead on horses of bone.
## They gallop from the player to every stop and back, trample and Shock
## all in their way, and wake the graves they reach. Set the values, add it
## to the level and call begin(). Frees itself.

const _SPEED: float = 14.0
const _START_TIME: float = 0.45
const _LONGEST: float = 12.0
const _SADDLE: float = 0.62
const _ROW_GAP: float = 2.3
const _SIDE_GAP: float = 0.95
const _TURN: float = 9.0
const _WAKE_REACH: float = 1.8
const _HOME_REACH: float = 5.0
## They start this far ahead of the player, or they would hide them.
const _START_AHEAD: float = 4.0
## The same enemy is trampled again only after this many seconds.
const _AGAIN: float = 1.2
const _MOST_PER_TICK: int = 12
const _HOOF_TICKS: int = 5

var army: ArmySim
var stops: Array[Vector3] = []
var hit: HitInfo
var half_width: float = 1.0
var most_riders: int = 4
## Counted for tests.
var trampled_count: int = 0

var _riders: Array[Summon] = []
var _seats: Array[Vector2] = []
var _age: float = 0.0
var _lead: Vector3
var _way: Vector3 = Vector3.FORWARD
var _is_going_home: bool = false
## The second from which each enemy can be trampled again, by key.
var _rests: Dictionary = {}
var _horses: BoneHorses


## False if the army has no room for a single rider.
func begin() -> bool:
	_lead = army.player.global_position
	_way = (stops[0] - _lead).slide(Vector3.UP).normalized()
	if _way == Vector3.ZERO:
		_way = Vector3.FORWARD
	var start: Vector3 = _lead + _way * minf(_START_AHEAD, _lead.distance_to(stops[0]))
	if army.horde.nav.has_clear_line(_lead, start):
		_lead = start
	for n in most_riders:
		if army.get_count() >= ArmySim.MAX_BODIES:
			break
		var seat: Vector2 = Vector2(_SIDE_GAP * (1.0 if n % 2 == 0 else -1.0), floorf(n / 2.0) * _ROW_GAP)
		var rider: Summon = army.raise_passing(_get_place(seat), _LONGEST + 2.0, hit.source)
		if rider == null:
			break
		rider.is_led = true
		_riders.append(rider)
		_seats.append(seat)
	if _riders.is_empty():
		queue_free()
		return false
	_horses = BoneHorses.new()
	add_child(_horses)
	LightningFx.burst(self, _lead, 2.2)
	return true


func _physics_process(delta: float) -> void:
	_age += delta
	_drop_fallen()
	if _riders.is_empty() or _age >= _LONGEST:
		_end()
		return
	if _age < _START_TIME:
		_place_riders(1.0)
		return
	var goal: Vector3 = army.player.global_position if _is_going_home else stops[0]
	var gap: Vector3 = (goal - _lead).slide(Vector3.UP)
	_way = _way.slerp(gap.normalized(), minf(_TURN * delta, 1.0)).normalized() if gap.length() > 0.1 and _way.dot(gap) > -0.99 * gap.length() else gap.normalized()
	var next: Vector3 = _lead + gap.normalized() * minf(_SPEED * delta, gap.length())
	if not army.horde.nav.is_walkable_at(next):
		_end()
		return
	_lead = next
	_lead.y = army.horde.nav.height_at(_lead)
	_place_riders(minf(8.0 * delta, 1.0))
	_trample()
	if gap.length() <= (_HOME_REACH if _is_going_home else _SPEED * delta * 1.5):
		_reach_stop()


func _reach_stop() -> void:
	if _is_going_home:
		_end()
		return
	var rule: StormLegionRule = StormLegionRule.of(self)
	var grave: Grave = army.graves.find_nearest(stops[0], _WAKE_REACH)
	if rule != null and grave != null:
		rule.wake(grave)
	army.bones.dirt(stops[0], 10, 6.0, 1.2)
	stops.remove_at(0)
	_is_going_home = stops.is_empty()


func _place_riders(share: float) -> void:
	for n in _riders.size():
		var rider: Summon = _riders[n]
		var place: Vector3 = _get_place(_seats[n])
		place.y += _SADDLE * smoothstep(0.0, _START_TIME, _age)
		rider.position = rider.position.lerp(place, share) if share < 1.0 else place
		rider.face(_way, minf(share * 2.0, 1.0))
		rider.arms = 0.42 + 0.1 * sin(_age * 9.0 + n)
		if Engine.get_physics_frames() % _HOOF_TICKS == n % _HOOF_TICKS and _age > _START_TIME:
			var foot: Vector3 = rider.position - Vector3.UP * _SADDLE
			LightningBolts.draw(self, foot + Vector3.UP * 0.1, foot - _way * 2.0 + Vector3(randf_range(-0.6, 0.6), 0.08, randf_range(-0.6, 0.6)), 0.34, 0.3, 0.7, LightningBolts.COLD)
			LightningBolts.draw(self, foot + Vector3.UP * 0.5, rider.position + Vector3.UP * 1.9 + _way * 0.7, 0.22, 0.16, 0.7, LightningBolts.COLD)


## The second row rides behind the first. Beside a wall a rider keeps to the
## middle.
func _get_place(seat: Vector2) -> Vector3:
	var place: Vector3 = _lead - _way * seat.y + _way.cross(Vector3.UP) * seat.x
	var nav: NavGrid = army.horde.nav
	if not nav.is_walkable_at(place):
		place = _lead
	place.y = nav.height_at(place)
	return place


func _trample() -> void:
	var done: int = 0
	for n in _riders.size():
		var rider: Summon = _riders[n]
		var here: Vector3 = rider.position - Vector3.UP * _SADDLE
		for foe in LightningTargets.along(self, here - _way * 0.5, here + _way * 1.1, half_width, {}):
			if done >= _MOST_PER_TICK:
				return
			if float(_rests.get(foe.get_key(), 0.0)) > _age:
				continue
			_rests[foe.get_key()] = _age + _AGAIN
			done += 1
			trampled_count += 1
			var side: Vector3 = (foe.get_position() - here).slide(Vector3.UP).normalized() * 0.6
			LightningFx.sparks(self, foe.get_position() + Vector3.UP * 0.8)
			foe.strike(hit, (_way + side).normalized())


func _drop_fallen() -> void:
	for n in range(_riders.size() - 1, -1, -1):
		if not _riders[n].is_alive() or not army.summons.has(_riders[n]):
			_riders.remove_at(n)
			_seats.remove_at(n)


func _end() -> void:
	for rider in _riders:
		army.bones.burst(rider.position, 16, _way * 5.0 + Vector3.UP * 4.0, 1.2)
		LightningFx.burst(self, rider.position - Vector3.UP * _SADDLE, 1.3)
		army.dismiss(rider)
	_riders.clear()
	queue_free()


func _exit_tree() -> void:
	for rider in _riders:
		army.dismiss(rider)


func _process(_delta: float) -> void:
	if _horses == null:
		return
	var ahead: float = Engine.get_physics_interpolation_fraction()
	_horses.clear()
	for n in _riders.size():
		var rider: Summon = _riders[n]
		var place: Vector3 = rider.previous_position.lerp(rider.position, ahead) - Vector3.UP * _SADDLE
		_horses.add(place, rider.yaw, _age * 17.0 + n * 1.3, 1.0 - rider.get_depth())
	_horses.show_all()
