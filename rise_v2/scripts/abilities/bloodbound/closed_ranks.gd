class_name ClosedRanks
extends ArmyOrder
## The army's part of Close Ranks. Everyone runs into a ring around the
## player and moves with it. When the time is up they charge outward.
##
##   ClosedRanks.of(army).close(5.0, make_hit, 8.0)
##
## While is_closed(), BloodboundRule lets the army bear all of the player's
## damage.
##
## Traits handled here:
##   woven_flesh  a summon that falls in the ring is sewn together again
##                with the spilled blood inside it. Once each
##   red_host     enemies that the charge kills get up as Blood Thralls

const _PLACE_TICKS: int = 10
## In the first moment the threads pull them in faster than they can run.
const _PULL_TIME: float = 0.6
const _PULL_PACE: float = 2.6
const _PACE: float = 1.7
const _MOST_INSIDE: int = 16
const _SPACING: float = 0.95
const _LEAST_RADIUS: float = 2.2
const _MOST_RADIUS: float = 3.1
const _ROW_GAP: float = 1.5
## Bigger bodies than this stand outside the ring, on the side the camera
## looks at, so that they never hide the player.
const _GIANT: float = 1.4
const _GIANT_ARC: float = 2.4
const _GIANT_GAP: float = 1.6
const _IN_PLACE: float = 0.8
const _BRACE: float = 0.2

const _CHARGE_SPEED: float = 17.0
const _CHARGE_TIME: float = 1.0
## Meters between two blows of one charging summon, and their reach.
const _BLOW_GAP: float = 1.3
const _BLOW_REACH: float = 1.15
const _SHADOW_COLOR: Color = Color(0.12, 0.0, 0.01)

const _SEW_REACH: float = 5.0
const _SEW_CELLS: int = 3
const _SEW_HEALTH: float = 0.5
const _HOST_LIFE: float = 8.0
const _MOST_HOST: int = 12

## Called with a summon. Returns the hit of its charge.
var _make_hit: Callable
var _source: StringName = &""
var _length: float = 8.0
var _time_left: float = 0.0
var _charge_left: float = 0.0
var _age: float = 0.0
var _tick: int = 0
## Everyone in the ring, in the order they stand, and each one's place seen
## from the player.
var _ring: Array[Summon] = []
var _places: Dictionary = {}
var _sewn: Dictionary = {}
## Where slain enemies are about to get up, and how many have.
var _host: PackedVector3Array = PackedVector3Array()
var _host_count: int = 0


## The army's own ClosedRanks. No order is more important.
static func of(owner_army: ArmySim) -> ClosedRanks:
	for order in owner_army.orders:
		if order is ClosedRanks:
			return order as ClosedRanks
	var made: ClosedRanks = ClosedRanks.new(owner_army)
	owner_army.orders.insert(0, made)
	owner_army.horde.agent_killed.connect(made._on_killed)
	return made


## `make_hit` is called with each summon that charges, and `source` is the
## name its hits carry.
func close(seconds: float, make_hit: Callable, source: StringName, charge_length: float) -> void:
	_time_left = seconds
	_make_hit = make_hit
	_source = source
	_length = charge_length
	_age = 0.0
	_sewn.clear()
	_find_places()


func is_closed() -> bool:
	return _time_left > 0.0


func is_active() -> bool:
	return is_closed()


func get_ring() -> Array[Summon]:
	return _ring


func get_pace() -> float:
	return _PULL_PACE if _age < _PULL_TIME else _PACE


## They keep up with the player even while they strike.
func is_strict() -> bool:
	return true


func get_place(summon: Summon) -> Vector3:
	if not _places.has(summon):
		return Vector3.INF
	var origin: Vector3 = army.player.global_position
	var offset: Vector3 = _places[summon]
	# Beside a wall the ring is dented.
	for share: float in [1.0, 0.7, 0.4]:
		if army.horde.nav.is_walkable_at(origin + offset * share):
			return origin + offset * share
	return origin


func step(delta: float) -> void:
	_charge_left -= delta
	_raise_host()
	if not is_closed():
		return
	_tick += 1
	_age += delta
	_time_left -= delta
	if _time_left <= 0.0:
		_charge()
	elif _tick % _PLACE_TICKS == 0:
		_find_places()
		for summon in _ring:
			var is_in_place: bool = summon.position.distance_to(get_place(summon)) < _IN_PLACE
			summon.body.brace = _BRACE if is_in_place else 0.0


func catches_fall(summon: Summon) -> bool:
	if not is_closed() or _sewn.has(summon) or not army.has_trait(&"woven_flesh"):
		return false
	var blood: SpilledBlood = SpilledBlood.of(army)
	var places: PackedVector3Array = blood.get_places(army.player.global_position, _SEW_REACH)
	if places.size() < _SEW_CELLS:
		return false
	for n in _SEW_CELLS:
		BloodFx.tendril(army, places[n], summon.position + Vector3.UP * summon.size, 0.12)
		blood.drink(places[n], 0.1, 1)
	_sewn[summon] = true
	summon.health = summon.max_health * _SEW_HEALTH
	summon.grips.clear()
	summon.rise(summon.position)
	summon.state_age = Summon.RISE_TIME * 0.4
	BloodFx.ring(army, summon.position, 1.2 * summon.size)
	return true


## Everyone gets the place on the ring nearest to where they stand: sorted
## by the angle at which they stand around the player.
func _find_places() -> void:
	_release()
	var origin: Vector3 = army.player.global_position
	var inner: Array[Summon] = []
	var outer: Array[Summon] = []
	var giants: Array[Summon] = []
	for summon in army.summons:
		if summon.state == Summon.State.HIDDEN or summon.state == Summon.State.THROWN or summon.is_led:
			continue
		if summon.size > _GIANT:
			giants.append(summon)
		elif inner.size() >= _MOST_INSIDE:
			outer.append(summon)
		else:
			inner.append(summon)
	var radius: float = clampf(inner.size() * _SPACING / TAU, _LEAST_RADIUS, _MOST_RADIUS)
	_spread(inner, radius, origin)
	_spread(outer, maxf(radius + _ROW_GAP, outer.size() * _SPACING / TAU), origin)
	_spread_in_front(giants, radius + _GIANT_GAP)
	_ring = inner if inner.size() > 1 else giants


func _spread(row: Array[Summon], radius: float, origin: Vector3) -> void:
	var angles: Dictionary = {}
	for summon in row:
		angles[summon] = atan2(summon.position.z - origin.z, summon.position.x - origin.x)
	row.sort_custom(func(a: Summon, b: Summon) -> bool: return angles[a] < angles[b])
	for n in row.size():
		var angle: float = TAU * (n + 0.5) / row.size() - PI
		_places[row[n]] = Vector3(cos(angle), 0.0, sin(angle)) * radius


func _spread_in_front(row: Array[Summon], radius: float) -> void:
	var camera: Camera3D = army.get_viewport().get_camera_3d()
	var way: Vector3 = Vector3.FORWARD if camera == null else -camera.global_basis.z
	way = way.slide(Vector3.UP).normalized()
	for n in row.size():
		var angle: float = _GIANT_ARC * ((n + 0.5) / row.size() - 0.5)
		if row.size() == 1:
			angle = _GIANT_ARC * 0.3
		_places[row[n]] = way.rotated(Vector3.UP, angle) * (radius + row[n].size * 0.5)


func _release() -> void:
	for summon: Summon in _places:
		summon.body.brace = 0.0
	_places.clear()


func _charge() -> void:
	var origin: Vector3 = army.player.global_position
	_time_left = 0.0
	_charge_left = _CHARGE_TIME
	_host_count = 0
	for summon: Summon in _places:
		# The skill that called them may be gone by now, with a change of class.
		if _make_hit.is_valid() and summon.is_up() and army.summons.has(summon) and not summon.is_led:
			_send(summon, origin)
	_release()
	_ring = []
	BloodFx.burst(army, origin, 4.5)
	BloodFx.mist(army, origin + Vector3.UP, 1.4)
	GameEvents.camera_shake_requested.emit(0.4)
	Sfx.play(&"boss_roar", -7.0)


func _send(summon: Summon, origin: Vector3) -> void:
	var way: Vector3 = summon.position - origin
	way.y = 0.0
	way = way.normalized() if way.length() > 0.1 else summon.get_forward()
	var end: Vector3 = summon.position
	for n in int(_length):
		if not army.horde.nav.is_walkable_at(end + way):
			break
		end += way
	var hit: HitInfo = _make_hit.call(summon)
	var reach: float = _BLOW_REACH * sqrt(summon.size)
	# The first blows of the ring are spread over a few ticks.
	var walked: Array[float] = [randf() * _BLOW_GAP]
	var dash: SummonDash = SummonDash.send(army, summon, PackedVector3Array([end]), _CHARGE_SPEED)
	dash.shadow_look = SummonLooks.Look.THRALL
	dash.shadow_color = _SHADOW_COLOR
	dash.moved = func(from: Vector3, to: Vector3) -> void:
		walked[0] += from.distance_to(to)
		if walked[0] >= _BLOW_GAP:
			walked[0] -= _BLOW_GAP
			Hits.circle(army, to + way * 0.5, reach, hit)


func _on_killed(death: DeathInfo) -> void:
	if _charge_left > 0.0 and death.source == _source and _host_count < _MOST_HOST and army.has_trait(&"red_host"):
		_host_count += 1
		_host.append(death.position)


## Not at once: an enemy may die while the army is busy with its list.
func _raise_host() -> void:
	for place in _host:
		var thrall: Summon = army.raise_passing(place, _HOST_LIFE, _source)
		if thrall != null:
			thrall.fill_with_blood()
			BloodFx.ring(army, place, 1.2)
	_host.clear()
