class_name Geyser
extends Node3D
## A hole in the ground that throws up everyone who stands on it, the player
## and the swarm alike. It never hurts the player.
##
## It keeps a rhythm that can be read: its mouth glows brighter while it rests,
## a pale ring closes in while it swells, then it bursts. With `lean` it throws
## to one side, so that a row of them is a road through the air. A blast sets
## it off early.
##
## Put it on level ground. `offset` shifts its rhythm against its neighbours.

enum _State { REST, SWELL, BURST }

const _SWELL_SECONDS: float = 1.25
const _BURST_SECONDS: float = 0.7
## Both are thrown only this long after it went off.
const _THROW_SECONDS: float = 0.35
const _BLAST_FORCE: float = 6.0
const _BLAST_REST: float = 2.0
const _TALL: float = 3.0
const _SPOUT_HEIGHT: float = 8.5
const _ENEMY_UP: float = 14.0
const _ENEMY_OUT: float = 4.0
## What the landing costs an enemy, as a share of its health.
const _LAND_SHARE: float = 0.4
const _LEAST_HARM: float = 50.0
const _RING: Color = Color(1.0, 0.86, 0.58)
const _RING_RANGE: float = 48.0
const _SHOW_RANGE: float = 110.0

@export var radius: float = 2.7
@export var period: float = 6.0
@export var offset: float = 0.0
@export var power: float = 18.0
## The flat part of the throw, in m/s.
@export var lean: Vector3 = Vector3.ZERO

var _state: _State = _State.REST
var _time: float = 0.0
var _has_thrown_player: bool = false
var _seen: Dictionary = {}
var _mouth: MeshInstance3D
var _spout: MeshInstance3D
var _horde: HordeSim
var _player: PlayerController


func _ready() -> void:
	add_to_group(BreakableWall.WALL_GROUP)
	_time = offset
	_build()
	_connect.call_deferred()


## Called by Destruction.blast(). It does not break: it goes off.
func try_break(origin: Vector3, reach: float, force: float) -> bool:
	if _state != _State.REST or force < _BLAST_FORCE or _time < _BLAST_REST or origin.distance_to(global_position) > reach + radius:
		return false
	_swell()
	_time = _SWELL_SECONDS * 0.6
	return true


func _physics_process(delta: float) -> void:
	if _horde == null or not _horde.is_running():
		return
	_time += delta
	match _state:
		_State.REST:
			_mouth.scale = Vector3.ONE * lerpf(0.55, 1.0, clampf(_time / period, 0.0, 1.0))
			if _time >= period:
				_swell()
		_State.SWELL:
			_mouth.scale = Vector3.ONE * (1.0 + 0.35 * _time / _SWELL_SECONDS + 0.06 * sin(_time * 40.0))
			if _time >= _SWELL_SECONDS:
				_burst()
		_State.BURST:
			_show_spout(_time / _BURST_SECONDS)
			if _time < _THROW_SECONDS:
				_throw()
			elif _time >= _BURST_SECONDS:
				_spout.hide()
				_change(_State.REST)


func _swell() -> void:
	_change(_State.SWELL)
	if _get_player_gap() < _RING_RANGE:
		Telegraph.circle(Level.of(self), global_position, radius, _SWELL_SECONDS, _RING)


func _burst() -> void:
	_change(_State.BURST)
	_has_thrown_player = false
	_seen.clear()
	_mouth.scale = Vector3.ONE * 0.5
	var gap: float = _get_player_gap()
	if gap > _SHOW_RANGE:
		return
	_spout.show()
	DustClouds.puff(self, global_position + Vector3.UP * 1.0, 2.2, Color(0.62, 0.45, 0.50))
	FireFx.embers(self, global_position + Vector3.UP)
	if gap < _RING_RANGE:
		Sfx.play(&"blast", -16.0 + 8.0 * (1.0 - gap / _RING_RANGE))


func _throw() -> void:
	var gap: Vector3 = _player.global_position - global_position
	if not _has_thrown_player and absf(gap.y) < _TALL and gap.slide(Vector3.UP).length() < radius:
		_has_thrown_player = true
		_player.launch(Vector3.UP * power + lean)
		GameEvents.camera_shake_requested.emit(0.2)
	var agents: HordeAgents = _horde.agents
	for index in _horde.query_circle(global_position, radius + 0.3):
		var serial: int = agents.serials[index]
		if _seen.has(serial) or absf(agents.positions[index].y - global_position.y) > _TALL:
			continue
		_seen[serial] = true
		var out: Vector3 = (agents.positions[index] - global_position).slide(Vector3.UP).normalized() * _ENEMY_OUT
		var up: float = _ENEMY_UP * randf_range(0.8, 1.15)
		_horde.bodies.toss(index, out + lean * 0.8 + Vector3.UP * up, maxf(agents.max_healths[index] * _LAND_SHARE, _LEAST_HARM), &"geyser")


func _show_spout(share: float) -> void:
	var tall: float = sin(minf(share * 1.5, 1.0) * PI * 0.5)
	var wide: float = 1.0 - pow(share, 3.0)
	_spout.scale = Vector3(wide, maxf(tall, 0.05), wide)
	# Its foot stays in the hole while it stretches.
	_spout.position.y = _SPOUT_HEIGHT * 0.5 * _spout.scale.y


func _change(state: _State) -> void:
	_state = state
	_time = 0.0


func _get_player_gap() -> float:
	return _player.global_position.distance_to(global_position)


func _connect() -> void:
	_horde = HordeSim.find(self)
	_player = PlayerController.find(self)


func _build() -> void:
	# A low rim that nobody bumps into, and the glowing mouth in it.
	var rim: MeshInstance3D = MeshInstance3D.new()
	rim.mesh = _get_rim()
	rim.material_override = ForestLook.get_rock()
	add_child(rim)
	var glow: CylinderMesh = CylinderMesh.new()
	glow.top_radius = 0.95
	glow.bottom_radius = 0.95
	glow.height = 0.06
	glow.radial_segments = 9
	_mouth = MeshInstance3D.new()
	_mouth.mesh = glow
	_mouth.material_override = EmberLook.get_coals()
	_mouth.position.y = 0.14
	add_child(_mouth)
	var tube: CylinderMesh = CylinderMesh.new()
	tube.top_radius = 1.6
	tube.bottom_radius = 0.6
	tube.height = _SPOUT_HEIGHT
	tube.radial_segments = 11
	tube.cap_top = false
	tube.cap_bottom = false
	_spout = MeshInstance3D.new()
	_spout.mesh = tube
	_spout.material_override = EmberLook.get_spout()
	_spout.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spout.hide()
	add_child(_spout)
	for part: Node3D in [_mouth, _spout]:
		part.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _get_rim() -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	for n in 8:
		var way: float = TAU * n / 8.0
		var out: Vector3 = Vector3(cos(way), 0.0, sin(way)) * 1.25
		blocks.add_box(out + Vector3.UP * 0.02, Vector3(0.55, 0.34 + 0.14 * (n % 3), 0.85), Basis(Vector3.UP, -way))
	return blocks.make()
