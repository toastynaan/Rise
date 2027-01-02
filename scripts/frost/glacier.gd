class_name Glacier
extends Node3D
## A mass of ice that grinds across the floor. It carries normal enemies
## along and leaves them Frozen where it stops. Heavy enemies and bosses
## are struck, turn Brittle and are left behind.
##
## Made by Glacier Breaker: set the values, then release().

const _SPEED: float = 9.0
const _REACH: float = 2.0
const _MAX_CARRIED: int = 24
const _ROW: int = 5
const _WAKE_GAP: float = 0.9
const _MELT_TIME: float = 1.2

var hit: HitInfo
var direction: Vector3 = Vector3.FORWARD
var distance: float = 10.0
var freeze_time: float = 3.0
## Above 0: it breaks apart into so many rows. `make_row` makes each one.
var burst_rows: int = 0
var make_row: Callable

var _horde: HordeSim
var _run: float = 0.0
var _wake: float = 0.0
var _melt_left: float = _MELT_TIME
var _is_stopped: bool = false
var _carried: Array[int] = []
var _struck: CutOnce = CutOnce.new()
var _mass: Node3D


func release(source: Node, place: Vector3) -> void:
	Level.of(source).add_child(self)
	global_position = place
	reset_physics_interpolation()


func _ready() -> void:
	_horde = HordeSim.find(self)
	rotation.y = atan2(-direction.x, -direction.z)
	_mass = Node3D.new()
	add_child(_mass)
	var material: ShaderMaterial = FrostLook.crystal_single(0.7)
	for n in 15:
		var spike: MeshInstance3D = MeshInstance3D.new()
		spike.mesh = FrostLook.get_tall_spike()
		spike.material_override = material
		var row: int = n % 3
		var tall: float = [1.3, 2.1, 1.7][row] * randf_range(0.8, 1.15)
		var x: float = (floorf(n / 3.0) - 2.0) * 0.72 + randf_range(-0.12, 0.12)
		spike.position = Vector3(x, -0.15, 0.8 - row * 0.75 + absf(x) * 0.3)
		spike.rotation = Vector3(-0.5 - row * 0.16, randf() * 0.6, -x * 0.12)
		spike.scale = Vector3(1.15, tall, 1.15)
		_mass.add_child(spike)
	_mass.scale = Vector3(1.0, 0.05, 1.0)
	create_tween().tween_property(_mass, "scale:y", 1.0, 0.2)
	Sfx.play(&"grasp", -2.0)


func _physics_process(delta: float) -> void:
	if _horde == null:
		queue_free()
		return
	if _is_stopped:
		_melt_left -= delta
		_mass.scale.y = clampf(_melt_left / _MELT_TIME, 0.02, 1.0)
		if _melt_left <= 0.0:
			queue_free()
		return
	var next: Vector3 = global_position + direction * _SPEED * delta
	_run += _SPEED * delta
	if _run >= distance or not _horde.nav.is_walkable_at(next + direction * 1.4):
		_stop()
		return
	next.y = _horde.nav.height_at(next)
	global_position = next
	_struck.strip(self, next, next + direction, _REACH, hit, direction)
	_carry()
	_wake += _SPEED * delta
	if _wake >= _WAKE_GAP:
		_wake = 0.0
		IceSheets.lay(self, next - direction, 1.7, 1.5, hit.source, IceSheet.Look.ICE)
		FrostFx.mist(self, next + Vector3.UP * 0.2, 1.0)
		IceShatter.throw(self, next + direction * 1.2 + Vector3.UP * 0.4, 1, direction * 3.0, 1.2)
		GameEvents.camera_shake_requested.emit(0.08)


func _carry() -> void:
	var front: Vector3 = global_position + direction * 1.2
	for serial in _horde.bodies.force.pick_light(front, _REACH, _MAX_CARRIED - _carried.size()):
		if serial not in _carried:
			_carried.append(serial)
	var side: Vector3 = direction.cross(Vector3.UP)
	for n in _carried.size():
		var index: int = _horde.agents.find(_carried[n])
		if index != -1:
			@warning_ignore("integer_division")
			var row: int = n / _ROW
			var slot: Vector3 = global_position + direction * (1.5 + row * 0.6) + side * ((n % _ROW) - (_ROW - 1) * 0.5) * 0.72
			_horde.bodies.carry(index, slot, _SPEED * 2.0)


func _stop() -> void:
	_is_stopped = true
	for serial in _carried:
		var index: int = _horde.agents.find(serial)
		if index != -1:
			_horde.bodies.let_go(index)
			_horde.status.ice.freeze(index, freeze_time)
	var place: Vector3 = global_position + direction
	FrostFx.burst(self, place, 3.2)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"impact")
	if burst_rows > 0:
		for n in burst_rows:
			var row: IceRow = make_row.call()
			row.direction = direction.rotated(Vector3.UP, TAU * n / burst_rows)
			row.release(self, global_position)
		IceShatter.throw(self, place + Vector3.UP, 16, Vector3.UP * 4.0, 1.2)
		_melt_left = 0.25
