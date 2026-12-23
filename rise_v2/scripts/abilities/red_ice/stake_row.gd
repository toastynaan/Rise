class_name StakeRow
extends Node3D
## The stakes of Impaler's Row. Normal enemies that run onto a stake hang on
## it. A heavy enemy or boss breaks through, takes three wounds and breaks
## the stakes in its way. The row shatters when it is full or its time is up.
##
##   var row: StakeRow = StakeRow.new()
##   row.hit = make_hit(...)          and heavy_hit and break_hit
##   row.stand_in_line(self, middle, way, 10.0)
##   row.stand_in_ring(self, center, 4.0)
##   row.shatter()

## The row is gone. Every stake that still stood, and the way it leaned.
signal broke(places: Array[Vector3], ways: Array[Vector3])

const _GAP: float = 0.45
const _LENGTH: float = 2.5
const _WIDTH: float = 0.34
const _LEAN: float = 0.95
const _RISE_TIME: float = 0.18
## How near its line an enemy is caught, in meters.
const _REACH: float = 0.75
## Where a stake is taken, the enemy is dragged onto a free one this near.
const _DRAG_REACH: float = 12.0
## How far out along a stake a body hangs, and how high.
const _HANG_OUT: float = 0.75
const _HANG_HEIGHT: float = 0.55
const _CARRY_SPEED: float = 15.0
const _SMOOTH: float = 0.35


class Stake:
	var place: Vector3
	var way: Vector3
	var is_broken: bool = false
	## The enemy that hangs on it. -1 for none.
	var body: int = -1
	var look_seed: float = randf()


## Dealt to whoever hangs, whoever breaks through, and to all that hang when
## the row shatters.
var hit: HitInfo
var heavy_hit: HitInfo
var break_hit: HitInfo
var most: int = 20
var time_left: float = 5.0
## Everyone it has caught.
var caught: int = 0

var _stakes: Array[Stake] = []
var _middle: Vector3
var _reach: float = 0.0
var _age: float = 0.0
var _horde: HordeSim
var _batch: MultiMesh
## Heavy ones that have broken through.
var _passed: Dictionary = {}
var _is_done: bool = false


func stand_in_line(source: Node, middle: Vector3, way: Vector3, length: float) -> void:
	_horde = HordeSim.find(source)
	var side: Vector3 = way.cross(Vector3.UP)
	var count: int = roundi(length / _GAP)
	for n in count:
		var along: float = (n - (count - 1) * 0.5) * _GAP
		_plant(middle + side * along, (way + side * along * 0.03).normalized())
	_start(source, middle, length * 0.5)


## The enemies inside are pushed out onto the stakes.
func stand_in_ring(source: Node, center: Vector3, radius: float) -> void:
	_horde = HordeSim.find(source)
	var count: int = roundi(TAU * radius / _GAP)
	for n in count:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / count)
		_plant(center + way * radius, way)
	_start(source, center, radius)
	for index in _horde.query_circle(center, radius - 0.3):
		if not _horde.is_agent_heavy(index) and caught < most:
			var stake: Stake = _find_free(_horde.agents.positions[index], INF)
			if stake != null:
				_hang(index, stake)


func count_hanging() -> int:
	var total: int = 0
	for stake in _stakes:
		if stake.body != -1:
			total += 1
	return total


func _plant(place: Vector3, way: Vector3) -> void:
	if not _horde.nav.is_walkable_at(place):
		return
	var stake: Stake = Stake.new()
	stake.place = Vector3(place.x, _horde.nav.height_at(place), place.z)
	stake.way = way
	_stakes.append(stake)


func _start(source: Node, middle: Vector3, reach: float) -> void:
	_middle = middle
	_reach = reach + _REACH + 0.3
	Level.of(source).add_child(self)
	FrostFx.glint(self, middle, reach + 1.0)
	BloodFx.ring(self, middle, 2.0)
	Sfx.play(&"spell", -1.0)
	Sfx.play(&"impact", -6.0)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_batch = PooledBatch.add_to(self, FrostLook.get_spike(), FrostLook.ice(), maxi(_stakes.size() * 2, 1), true)


func _physics_process(delta: float) -> void:
	_age += delta
	time_left -= delta
	_catch()
	_carry()
	if time_left <= 0.0 or caught >= most and _age > _RISE_TIME + _SMOOTH:
		shatter()


func _catch() -> void:
	var agents: HordeAgents = _horde.agents
	for index in _horde.query_circle(_middle, _reach):
		if agents.throw_marks[index] & ForceThrows.Mark.CARRIED or agents.healths[index] <= 0.0:
			continue
		if not _touches(agents.positions[index], _REACH):
			continue
		if _horde.is_agent_heavy(index):
			_break_through(agents.serials[index], Foe.from_swarm(_horde, index), agents.radii[index])
		elif caught < most:
			var stake: Stake = _find_free(agents.positions[index], _DRAG_REACH)
			if stake != null:
				_hang(index, stake)
	for enemy in Hits.get_big_enemies(self):
		if _touches(enemy.global_position, enemy.radius + _REACH * 0.5):
			_break_through(-enemy.get_instance_id(), Foe.from_boss(enemy), enemy.radius)


func _touches(place: Vector3, reach: float) -> bool:
	for stake in _stakes:
		if not stake.is_broken and Vector2(stake.place.x - place.x, stake.place.z - place.z).length() < reach:
			return true
	return false


## The nearest standing stake with nobody on it within `reach`.
func _find_free(place: Vector3, reach: float) -> Stake:
	var best: Stake = null
	var best_distance: float = reach
	for stake in _stakes:
		var distance: float = Vector2(stake.place.x - place.x, stake.place.z - place.z).length()
		if distance < best_distance and stake.body == -1 and not stake.is_broken:
			best_distance = distance
			best = stake
	return best


func _hang(index: int, stake: Stake) -> void:
	caught += 1
	var place: Vector3 = _horde.agents.positions[index]
	var serial: int = _horde.agents.serials[index]
	_horde.damage_agent(index, hit, -stake.way)
	BloodFx.spray(self, place + Vector3.UP, stake.way + Vector3.UP * 0.5, 0.9)
	SpilledBlood.of(self).spill(place, 0.0)
	Sfx.play(&"kill", -9.0)
	if _horde.agents.healths[index] > 0.0:
		stake.body = serial


func _break_through(key: int, foe: Foe, radius: float) -> void:
	if _passed.has(key):
		return
	_passed[key] = true
	foe.strike(heavy_hit, Vector3.ZERO)
	var place: Vector3 = foe.get_position()
	for stake in _stakes:
		if stake.body == -1 and stake.place.distance_to(place) < radius + 0.7:
			stake.is_broken = true
			FrostFx.chips(self, stake.place + Vector3.UP * 0.8)
	Sfx.play(&"impact", -4.0)


func _carry() -> void:
	var agents: HordeAgents = _horde.agents
	for stake in _stakes:
		if stake.body == -1:
			continue
		var index: int = agents.find(stake.body)
		if index == -1:
			stake.body = -1
			continue
		_horde.bodies.carry(index, stake.place + stake.way * _HANG_OUT + Vector3.UP * _HANG_HEIGHT, _CARRY_SPEED)
		agents.spins[index] = 0.0
		agents.tilts[index] = 0.35
		agents.yaws[index] = atan2(stake.way.x, stake.way.z)


## Everyone who hangs falls off, and the stakes burst.
func shatter() -> void:
	if _is_done:
		return
	_is_done = true
	var places: Array[Vector3] = []
	var ways: Array[Vector3] = []
	var spikes: RedSpikes = RedSpikes.of(self)
	for n in _stakes.size():
		var stake: Stake = _stakes[n]
		if stake.is_broken:
			continue
		places.append(stake.place)
		ways.append(stake.way)
		if n % 3 == 0:
			FrostFx.chips(self, stake.place + Vector3.UP)
			if spikes != null:
				spikes.grow(stake.place + stake.way * 0.5, 0.6)
		var index: int = _horde.agents.find(stake.body) if stake.body != -1 else -1
		if index != -1:
			_horde.agents.throw_marks[index] &= ~ForceThrows.Mark.CARRIED
			_horde.damage_agent(index, break_hit, stake.way)
	FrostFx.ring(self, _middle, _reach)
	BloodFx.burst(self, _middle, 2.5)
	GameEvents.camera_shake_requested.emit(0.4)
	HitStop.stop(0.04)
	Sfx.play(&"blast", -4.0)
	broke.emit(places, ways)
	queue_free()


func _process(_delta: float) -> void:
	var shown: int = 0
	for stake in _stakes:
		if stake.is_broken:
			continue
		# They shoot up one after the other, outward from the middle.
		var wait: float = stake.place.distance_to(_middle) * 0.02
		var grown: float = smoothstep(0.0, _RISE_TIME, _age - wait)
		var long: float = _LENGTH * (0.8 + 0.3 * stake.look_seed)
		_write(shown, stake.place, stake.way * _LEAN, Vector2(_WIDTH, long * grown), stake.look_seed)
		_write(shown + 1, stake.place - stake.way * 0.12, stake.way * 0.3, Vector2(_WIDTH * 1.5, 0.55 * grown), stake.look_seed + 0.5)
		shown += 2
	_batch.visible_instance_count = shown


func _write(slot: int, place: Vector3, lean: Vector3, size: Vector2, look_seed: float) -> void:
	var turn: Basis = Basis(Quaternion(Vector3.UP, (Vector3.UP + lean).normalized()))
	_batch.set_instance_transform(slot, Transform3D(turn.scaled_local(Vector3(size.x, maxf(size.y, 0.01), size.x)), place + Vector3.DOWN * 0.05))
	_batch.set_instance_color(slot, FrostLook.RED_TINT)
	_batch.set_instance_custom_data(slot, Color(look_seed, 0.2 + 0.6 * (1.0 - smoothstep(0.0, 0.4, _age)), 0.0, 0.0))
