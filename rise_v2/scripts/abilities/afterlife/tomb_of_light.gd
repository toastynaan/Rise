class_name TombOfLight
extends Node3D
## One Locked Tomb. It holds up to ten light enemies and hurts everybody inside
## with each blow the player takes. If the barrier breaks, its doors burst open
## and the Fading inside are executed. A heavy enemy walks out after a second.
## A boss is Marked and hears the echoes, but is not held.
##
## Set the fields, add it to the level, then call lock().

const RADIUS: float = 2.5
const _GATHER: float = 4.0
const _HEAVY_TIME: float = 1.0
const _PULL_TIME: float = 0.35
const _PULL: float = 8.0
const _RISE: float = 0.22
const _FADE: float = 0.35
const _WALL: float = 2.3

var first: Foe
var left: float = 4.0
var most: int = 10
var echo: HitInfo
var source: StringName = &"locked_tomb"
## Counted for tests.
var echo_count: int = 0
var executed_count: int = 0

var _inside: Array[Foe] = []
var _boss: Foe
var _time: float = 0.0
var _is_over: bool = false
## Above 0 once the doors are open, the seconds since.
var _open_time: float = 0.0
var _has_burst: bool = false
var _flash: float = 0.0
var _echoes_due: int = 0
var _look: ShaderMaterial
var _house: MeshInstance3D
var _doors: Array[MeshInstance3D] = []
var _barrier: AegisBarrier
var _horde: HordeSim

static var _house_mesh: Mesh
static var _door_mesh: Mesh


func lock(place: Vector3, seen_from: Vector3) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	_barrier = AegisBarrier.find(self)
	_barrier.struck.connect(_on_struck)
	_barrier.broke.connect(_on_broke)
	global_position = RiftSpots.on_floor(_horde, place)
	var way: Vector3 = RiftSpots.flat(seen_from - place)
	rotation.y = atan2(-way.x, -way.z)
	_choose()
	_build()
	SoulFx.ring(self, global_position, RADIUS * 1.2)
	Sfx.play(&"impact", -5.0)
	Sfx.play(&"raise", -8.0)


func get_inside() -> Array[Foe]:
	return _inside


func _choose() -> void:
	var marks: MarkRules = _horde.status.marks
	if first.get_boss() != null:
		_boss = first
		marks.mark_boss(first.get_boss())
	else:
		_inside.append(first)
		var is_heavy: bool = _horde.is_agent_heavy(first.get_index())
		_horde.bodies.hold(first.get_index(), minf(_HEAVY_TIME, left) if is_heavy else left)
	var near: Array[Vector2] = []
	for index in _horde.query_circle(global_position, _GATHER):
		if not _horde.is_agent_heavy(index) and _horde.agents.serials[index] != first.get_key():
			near.append(Vector2(_horde.agents.positions[index].distance_squared_to(global_position), index))
	near.sort()
	for n in mini(near.size(), most):
		var index: int = int(near[n].y)
		_inside.append(Foe.from_swarm(_horde, index))
		_horde.bodies.hold(index, left)


func _physics_process(delta: float) -> void:
	_time += delta
	left -= delta
	_flash = move_toward(_flash, 0.0, delta * 3.5)
	_show(delta)
	if _is_over:
		if _open_time > _FADE:
			queue_free()
		return
	for n in _echoes_due:
		_echo()
	_echoes_due = 0
	_keep()
	if left <= 0.0:
		_open(false)


## Drags the light ones in, and forgets whoever has got out.
func _keep() -> void:
	for n in range(_inside.size() - 1, -1, -1):
		var foe: Foe = _inside[n]
		var index: int = foe.get_index()
		if index == -1:
			_inside.remove_at(n)
			continue
		var offset: Vector3 = RiftSpots.flat(global_position - foe.get_position())
		var is_heavy: bool = _horde.is_agent_heavy(index)
		if offset.length() > (RADIUS + 0.6 if _time > _PULL_TIME * 2.0 or is_heavy else _GATHER + 1.0):
			_inside.remove_at(n)
		elif not is_heavy and offset.length() > RADIUS * 0.65 and _time < _PULL_TIME * 2.0:
			var pull: Vector3 = offset.normalized() * _PULL
			_horde.agents.knock_x[index] = pull.x
			_horde.agents.knock_z[index] = pull.z


func _on_struck(_blow: AegisBlow) -> void:
	_echoes_due += 1


func _echo() -> void:
	echo_count += 1
	_flash = 1.0
	for foe in _inside:
		foe.strike(echo, Vector3.ZERO)
	if _boss != null and _boss.is_alive():
		_boss.strike(echo, Vector3.ZERO)
	SoulFx.ring(self, global_position, RADIUS)
	Sfx.play(&"grasp", -9.0)


func _on_broke(_broken: BarrierBreak) -> void:
	if not _is_over:
		for n in _echoes_due:
			_echo()
		_echoes_due = 0
		_open(true)


func _open(bursts: bool) -> void:
	_is_over = true
	_has_burst = bursts
	_open_time = 0.001
	_barrier.struck.disconnect(_on_struck)
	_barrier.broke.disconnect(_on_broke)
	var marks: MarkRules = _horde.status.marks
	for foe in _inside:
		var index: int = foe.get_index()
		if index == -1:
			continue
		var out: Vector3 = RiftSpots.flat(foe.get_position() - global_position).normalized()
		if bursts and not _horde.is_agent_heavy(index) and marks.execute(index, source, out, 9.0):
			executed_count += 1
		else:
			_horde.agents.hold_times[index] = minf(_horde.agents.hold_times[index], 0.05)
	if bursts:
		SoulFx.ring(self, global_position, RADIUS * 2.0)
		SoulFx.flash(self, global_position, 8.0)
		DustClouds.puff(self, global_position, 1.2)
		GameEvents.camera_shake_requested.emit(0.4)
		Sfx.play(&"breach", -3.0)


func _show(delta: float) -> void:
	if _is_over:
		_open_time += delta
	var rise: float = clampf(_time / _RISE, 0.0, 1.0)
	rise = 1.0 - (1.0 - rise) * (1.0 - rise)
	# It sinks out of the air and shuts its doors.
	_house.position.y = (1.0 - rise) * 3.0
	_look.set_shader_parameter("body", 0.05 + 0.22 * _flash)
	_look.set_shader_parameter("single_strength", rise * clampf(1.0 - _open_time / _FADE, 0.0, 1.0) * lerpf(0.2, 1.0, ClearView.get_room(self, global_position + Vector3.UP * 1.4, 1.6, 4.0)))
	for n in 2:
		var side: float = -1.0 if n == 0 else 1.0
		var door: MeshInstance3D = _doors[n]
		var turn: float = (1.0 - rise) * 1.6
		door.position = Vector3(side * 0.95, _house.position.y, -_WALL)
		if _has_burst:
			# Torn off, they fly out to both sides.
			door.position += Vector3(side * 5.0, 2.5 - _open_time * 9.0, -9.0) * _open_time
			turn = _open_time * 9.0
		elif _is_over:
			turn = _open_time * 4.0
		door.rotation.y = side * turn


func _build() -> void:
	if _house_mesh == null:
		_house_mesh = _make_house()
		var pieces: MeshPieces = MeshPieces.new()
		pieces.box(Vector3(0.47, 1.15, 0.0), Vector3(0.9, 2.2, 0.12), Color.WHITE)
		pieces.box(Vector3(0.47, 1.15, -0.05), Vector3(0.5, 1.6, 0.12), Color.WHITE)
		_door_mesh = pieces.commit()
	_look = SoulLook.ghost_material(true)
	_look.set_shader_parameter("deep", SoulLook.DEEP)
	_look.set_shader_parameter("pale", Color(0.9, 1.0, 0.94))
	_look.set_shader_parameter("outline", 0.6)
	_look.set_shader_parameter("fray", Vector2(-9.0, -8.0))
	_look.set_shader_parameter("near_fade", Vector2(3.5, 8.0))
	_house = SoulLook.show(_house_mesh, _look)
	add_child(_house)
	for n in 2:
		var door: MeshInstance3D = SoulLook.show(_door_mesh, _look)
		# The mesh hangs from its left edge. The right door is turned about.
		door.scale.x = 1.0 if n == 0 else -1.0
		add_child(door)
		_doors.append(door)
	_show(0.0)


## A low tomb: pillars, a lintel and a gabled roof. Its door is toward -Z.
static func _make_house() -> Mesh:
	var pieces: MeshPieces = MeshPieces.new()
	var color: Color = Color.WHITE
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 0.0, 1.0]:
			pieces.rod(Vector3(x * _WALL, 0.0, z * _WALL), Vector3(x * _WALL, 2.3, z * _WALL), 0.2, color)
			pieces.box(Vector3(x * _WALL, 0.1, z * _WALL), Vector3(0.6, 0.2, 0.6), color)
		pieces.box(Vector3(x * _WALL, 2.42, 0.0), Vector3(0.5, 0.26, _WALL * 2.0 + 0.6), color)
		pieces.rod(Vector3(x * 1.0, 0.0, -_WALL), Vector3(x * 1.0, 2.3, -_WALL), 0.14, color)
		pieces.box(Vector3(0.0, 2.42, x * _WALL), Vector3(_WALL * 2.0, 0.26, 0.5), color)
		# The two slopes of a gable at each end, and the ridge between them.
		for end: float in [-1.0, 1.0]:
			pieces.rod(Vector3(x * (_WALL + 0.3), 2.5, end * _WALL), Vector3(0.0, 3.5, end * _WALL), 0.14, color)
	pieces.rod(Vector3(0.0, 3.5, -_WALL), Vector3(0.0, 3.5, _WALL), 0.14, color)
	return pieces.commit()
