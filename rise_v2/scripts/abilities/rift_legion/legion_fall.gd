class_name LegionFall
extends Node3D
## One use of Down Together: the dead take hold of enemies, all fall through
## the floor and drop out of the air a second later.
##
## Made by down_together.gd: set the values, then add it to the level. If it
## is cut short, everybody is put back on the floor.

enum Step { GRABBING, SINKING, GONE, DROPPING, DONE }

const _TIMES: Array[float] = [0.16, 0.28, 0.7, 0.2, 1.5]
const _GRAB_REACH: float = 7.0
const _MOST_ENEMIES: int = 25
const _HAND: float = 0.75
const _DEPTH: float = 2.6
const _HEIGHT: float = 7.0
const _DEAD_HEIGHT: float = 9.0
const _DROP_TIME: float = 0.42
const _SPACING: float = 0.6
const _FALL_SPEED: float = 7.0
const _LEAN: float = 1.25
const _IMPACT_RADIUS: float = 1.2
const _MOST_HOLES: int = 14
const _MOST_GRAVES: int = 3
const _MOST_WOKEN: int = 10


var army: ArmySim
var host: Array[Summon] = []
var range_limit: float = 22.0
var radius: float = 3.6
var hit: HitInfo
var fall_damage: float = 12.0
var source: StringName
## Marshal of the Hollow Roads.
var leaves_graves: bool = false
## Emperor of Every Grave: how long those stay who climb out of the graves.
## 0 without it.
var wake_time: float = 0.0

## Enemies that fell along, and dead that climbed out of graves.
var taken_count: int = 0
var woken_count: int = 0

var _step: Step = Step.GRABBING
var _age: float = 0.0
var _starts: Array[Vector3] = []
## The enemy each summon holds, by its place in `host`. -1 for none.
var _held: Array[int] = []
var _store: RiftStore
var _target: Vector3


func _ready() -> void:
	_store = RiftStore.new(army.horde)
	var claimed: Dictionary = {}
	for summon in host:
		_starts.append(summon.position)
		_held.append(_find_enemy(summon.position, claimed))
	Sfx.play(&"grasp", -2.0)


func _exit_tree() -> void:
	if not is_instance_valid(army) or not is_instance_valid(army.horde):
		return
	for serial in _held:
		var index: int = army.horde.agents.find(serial) if serial != -1 else -1
		if index != -1:
			army.horde.bodies.set_on_floor(index)
	_store.let_out(army.player.global_position if is_instance_valid(army.player) else _target)


func _physics_process(delta: float) -> void:
	_age += delta
	var share: float = clampf(_age / _TIMES[_step], 0.0, 1.0)
	match _step:
		Step.GRABBING:
			_hold(0.0)
		Step.SINKING:
			_hold(share)
		# The dead stay below until it is their turn.
		Step.GONE, Step.DROPPING:
			_hold(1.0)
	if share < 1.0:
		return
	_age = 0.0
	match _step:
		Step.GRABBING:
			_open_floor()
		Step.SINKING:
			_swallow()
		Step.GONE:
			_drop_enemies()
		Step.DROPPING:
			_drop_dead()
		Step.DONE:
			if _store.get_count() > 0:
				_store.spill(_target)
			queue_free()
			return
	_step = (_step + 1) as Step


func _find_enemy(place: Vector3, claimed: Dictionary) -> int:
	if claimed.size() >= _MOST_ENEMIES:
		return -1
	var agents: HordeAgents = army.horde.agents
	var best: int = -1
	var best_distance: float = INF
	for index in army.horde.query_circle(place, _GRAB_REACH):
		var distance: float = place.distance_squared_to(agents.positions[index])
		if distance < best_distance and not claimed.has(agents.serials[index]) and army.horde.status.rift.can_relocate(index):
			best_distance = distance
			best = agents.serials[index]
	if best != -1:
		claimed[best] = true
	return best


## Each stands with its enemy in its arms, or falls backward with it.
func _hold(share: float) -> void:
	for n in host.size():
		var summon: Summon = host[n]
		var depth: float = _DEPTH * share * share * summon.size
		army.throws.carry(summon, _starts[n] + Vector3.DOWN * depth, Basis(Vector3.RIGHT, _LEAN * share))
		if _held[n] == -1 or _step != Step.GRABBING:
			continue
		var index: int = army.horde.agents.find(_held[n])
		if index != -1:
			var place: Vector3 = _starts[n] + summon.get_forward() * _HAND
			if not army.horde.nav.is_walkable_at(place):
				place = _starts[n]
			army.horde.bodies.carry(index, place + Vector3.UP * 0.2, 45.0)


func _open_floor() -> void:
	for n in host.size():
		if n < _MOST_HOLES:
			RiftHoles.open(self, _starts[n], 1.1 * host[n].size, _TIMES[Step.SINKING])
		var index: int = army.horde.agents.find(_held[n]) if _held[n] != -1 else -1
		if index != -1:
			army.horde.bodies.set_on_floor(index)
			army.horde.bodies.hang(index, -_DEPTH, _TIMES[Step.SINKING] + 0.3)
	Sfx.play(&"well", -3.0)
	GameEvents.camera_shake_requested.emit(0.25)


func _swallow() -> void:
	for n in _held.size():
		var index: int = army.horde.agents.find(_held[n]) if _held[n] != -1 else -1
		if index != -1:
			army.horde.bodies.set_on_floor(index)
			taken_count += int(_store.take(index))
		_held[n] = -1
	if leaves_graves:
		for n in mini(host.size(), _MOST_GRAVES):
			army.graves.add(_starts[n * host.size() / mini(host.size(), _MOST_GRAVES)])


## Where the player aims now.
func _drop_enemies() -> void:
	_target = RiftSpots.find_open(army.horde, SkillAim.get_ground_point(army.player, range_limit), 5.0)
	if not _target.is_finite():
		_target = army.player.global_position
	Telegraph.circle(Level.of(self), _target, radius, _TIMES[Step.DROPPING] + _DROP_TIME, SummonLooks.GLOW)
	RiftHoles.open(self, _target + Vector3.UP * (_HEIGHT + 1.0), radius * 0.8, _TIMES[Step.DROPPING] + 0.25)
	var agents: HordeAgents = army.horde.agents
	for serial in _store.spill(_target, _MOST_ENEMIES, _SPACING):
		var index: int = agents.find(serial)
		if index == -1:
			continue
		army.horde.bodies.toss(index, Vector3.ZERO, fall_damage, source)
		agents.impact_radii[index] = _IMPACT_RADIUS
		agents.fall_speeds[index] = -_FALL_SPEED
		agents.positions[index].y += _HEIGHT + randf_range(0.0, 1.5)
		agents.previous_positions[index] = agents.positions[index]


func _drop_dead() -> void:
	hit.throws = false
	hit.lift = 0.0
	army.player.impacts.schedule(_target, _DROP_TIME, hit, radius)
	for n in host.size():
		var summon: Summon = host[n]
		if summon not in army.summons:
			continue
		var place: Vector3 = _target + RiftSpots.slot(n, clampf(radius * 1.6 / sqrt(float(host.size())), 0.5, 1.2))
		var spot: Vector3 = RiftSpots.find_open(army.horde, place, 2.0)
		if not spot.is_finite():
			spot = _target
		army.throws.carry(summon, spot + Vector3.UP * _DEAD_HEIGHT, Basis.IDENTITY)
		summon.previous_position = summon.position
		army.throws.throw_to(summon, spot, null, 0.0, SummonThrows.Landing.ON_FEET, _DROP_TIME, true)
	_land.call_deferred()


## Runs with the landing.
func _land() -> void:
	await get_tree().create_timer(_DROP_TIME, false, true).timeout
	if not is_inside_tree():
		return
	for index in army.horde.query_circle(_target, radius):
		if not army.horde.is_agent_heavy(index):
			army.horde.bodies.put_down(index)
	GraveFlash.spawn(Level.of(self), _target, radius * 1.3, 1.0)
	army.bones.dirt(_target, 20, 6.0, radius * 0.6)
	DustClouds.puff(self, _target + Vector3.UP * 0.3, radius * 0.7)
	GameEvents.camera_shake_requested.emit(0.55)
	Sfx.play(&"blast", -1.0)
	if leaves_graves:
		for n in _MOST_GRAVES:
			army.graves.add(_target + Vector3.FORWARD.rotated(Vector3.UP, TAU * n / _MOST_GRAVES) * radius * 0.7)
	if wake_time > 0.0:
		_wake_graves()


func _wake_graves() -> void:
	for grave in army.graves.find_near(army.player.global_position, 30.0):
		if woken_count >= _MOST_WOKEN or army.get_count() >= ArmySim.MAX_BODIES:
			return
		var dead: Summon = army.raise_passing(grave.position, wake_time, source)
		if dead == null:
			return
		dead.stay_left = SummonThrows.STAY_TIME
		RiftHoles.open(self, grave.position, 0.8, 0.5)
		woken_count += 1
