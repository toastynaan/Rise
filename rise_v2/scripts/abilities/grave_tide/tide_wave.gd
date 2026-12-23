class_name TideWave
extends Node3D
## The Grave Tide, the last step of the class. The army that was hurled
## rolls back to the player as a wave of bodies and carries the crowd
## along. It breaks a step before the player: near enough to sweep up the
## enemies that press on him, far enough to stay out of the camera.
##
## Made in code with TideWave.roll(). Light enemies are carried and hurt
## when the wave breaks. Heavy ones are knocked over, bosses only hurt.

const _SPEED: float = 13.0
const _MAX_TIME: float = 2.6
## It breaks this far from the player.
const _STOP: float = 2.9
const _HALF_WIDTH: float = 3.4
const _SWEEP: float = 1.5
const _MAX_CARRIED: int = 40
const _CARRY_SPEED: float = 30.0
## The roll of the bodies: how fast, and how high and long the crest is.
const _ROLL: float = 8.0
const _CREST: float = 1.0
const _TURN_RATE: float = 6.0
const _DUST_EVERY: float = 0.11
const _BREAK_RADIUS: float = 3.6
const _BREAK_TIME: float = 0.35

var _army: ArmySim
var _host: Array[Summon] = []
var _hit: HitInfo
var _direction: Vector3
var _age: float = 0.0
var _dust_wait: float = 0.0
## Serials of the enemies it carries, and everything it has struck once.
var _carried: Array[int] = []
var _struck: Dictionary = {}


static func roll(army: ArmySim, host: Array[Summon], from: Vector3, hit: HitInfo) -> void:
	var wave: TideWave = TideWave.new()
	for summon in host:
		if summon in army.summons and summon.is_alive() and army.throws.seize(summon, true):
			wave._host.append(summon)
	if wave._host.is_empty():
		wave.free()
		return
	wave._army = army
	wave._hit = hit
	Level.of(army).add_child(wave)
	wave.global_position = from
	wave._direction = wave._get_way()
	Sfx.play(&"boss_roar", -6.0)
	GameEvents.camera_shake_requested.emit(0.4)


func _physics_process(delta: float) -> void:
	_age += delta
	_direction = _direction.slerp(_get_way(), minf(_TURN_RATE * delta, 1.0)).normalized()
	var nav: NavGrid = _army.horde.nav
	var next: Vector3 = global_position + _direction * _SPEED * delta
	if nav.is_walkable_at(next):
		next.y = nav.height_at(next)
		global_position = next
	_sweep()
	_carry_crowd()
	_roll_host(delta)
	_show(delta)
	var gap: Vector3 = _army.player.global_position - global_position
	gap.y = 0.0
	if gap.length() <= _STOP or _age >= _MAX_TIME:
		_break()


## Straight at the player, or around the walls in between.
func _get_way() -> Vector3:
	var to_player: Vector3 = _army.player.global_position - global_position
	to_player.y = 0.0
	if not _army.horde.nav.has_clear_line(global_position, _army.player.global_position):
		var flow: Vector3 = _army.horde.get_flow_direction(global_position)
		if flow.length_squared() > 0.01:
			return flow.normalized()
	if to_player.length_squared() < 0.01:
		return Vector3.FORWARD
	return to_player.normalized()


## Takes in the light enemies along the whole front, and strikes the rest.
func _sweep() -> void:
	var horde: HordeSim = _army.horde
	var side: Vector3 = _direction.cross(Vector3.UP)
	for lane: float in [-1.0, 0.0, 1.0]:
		var place: Vector3 = global_position + _direction + side * lane * (_HALF_WIDTH - _SWEEP * 0.7)
		for index in horde.query_circle(place, _SWEEP):
			var serial: int = horde.agents.serials[index]
			if _struck.has(serial):
				continue
			if horde.is_agent_heavy(index):
				_struck[serial] = true
				horde.damage_agent(index, _hit, _direction)
				horde.bodies.put_down(index)
			elif _carried.size() < _MAX_CARRIED and horde.agents.throw_marks[index] & ForceThrows.Mark.CARRIED == 0:
				_struck[serial] = true
				_carried.append(serial)
	for enemy in Hits.get_big_enemies(self):
		if not _struck.has(enemy) and enemy.get_flat_distance_to(global_position) <= enemy.radius + _HALF_WIDTH * 0.8:
			_struck[enemy] = true
			enemy.take_hit(_hit, _direction)


## The crowd rides on the front of the wave.
func _carry_crowd() -> void:
	var side: Vector3 = _direction.cross(Vector3.UP)
	for n in _carried.size():
		var index: int = _army.horde.agents.find(_carried[n])
		if index == -1:
			continue
		var phase: float = _age * _ROLL * 0.7 + n * 2.4
		var slot: Vector3 = global_position + side * _spread(n, _carried.size())
		slot += _direction * (1.6 + cos(phase) * 0.6) + Vector3.UP * (0.8 + sin(phase) * 0.7)
		_army.horde.bodies.carry(index, slot, _CARRY_SPEED)


## The army tumbles over itself behind them.
func _roll_host(delta: float) -> void:
	var side: Vector3 = _direction.cross(Vector3.UP)
	for n in _host.size():
		var summon: Summon = _host[n]
		var phase: float = _age * _ROLL + n * 2.4
		var slot: Vector3 = global_position + side * _spread(n, _host.size())
		slot += -_direction * cos(phase) * _CREST + Vector3.UP * (_CREST + sin(phase) * _CREST - 0.2)
		summon.face(_direction)
		_army.throws.carry(summon, summon.position.lerp(slot, minf(10.0 * delta, 1.0)), Basis(Vector3.RIGHT, -phase))


## Spreads body `n` of `total` over the width of the wave.
func _spread(n: int, total: int) -> float:
	return lerpf(-_HALF_WIDTH, _HALF_WIDTH, fmod(n * 0.618 + 0.5 / total, 1.0))


func _show(delta: float) -> void:
	_dust_wait -= delta
	if _dust_wait > 0.0:
		return
	_dust_wait = _DUST_EVERY
	var side: Vector3 = _direction.cross(Vector3.UP)
	var place: Vector3 = global_position + side * randf_range(-_HALF_WIDTH, _HALF_WIDTH)
	DustClouds.puff(self, place - _direction + Vector3.UP * 0.3, 1.0)
	_army.bones.dirt(place + _direction * 1.5, 6, 4.5, 1.2)
	GraveFlash.spawn(Level.of(_army), global_position, 2.6, 0.45)
	GameEvents.camera_shake_requested.emit(0.12)


## The wave falls apart. The crowd comes down on its back.
func _break() -> void:
	var place: Vector3 = global_position
	_army.horde.bodies.force.lob_group(_carried, place, 2.6, _hit.damage, _hit.source, _BREAK_TIME)
	_army.player.impacts.schedule(place, _BREAK_TIME, _hit, _BREAK_RADIUS)
	for n in _host.size():
		var spot: Vector3 = global_position + _direction.cross(Vector3.UP) * _spread(n, _host.size()) + _direction * (0.7 * (n % 3) - 0.6)
		_army.throws.throw_to(_host[n], spot, null, 0.0, SummonThrows.Landing.ON_FEET, _BREAK_TIME, true)
	GraveFlash.spawn(Level.of(_army), place, 4.6, 1.2)
	GameEvents.camera_shake_requested.emit(0.5)
	queue_free()
