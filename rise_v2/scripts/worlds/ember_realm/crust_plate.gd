class_name CrustPlate
extends StaticBody3D
## A thin plate over lava. It holds for a moment when someone stands on it,
## cracks, and drops into the lava with whoever is on it, enemies too. After a
## while the lava cools and a new plate rises.
##
## Lead the swarm over a field of them: too many enemies on one plate break it,
## and so does a strong blast. A bridge is made of the same plates, see
## BridgePiece.
##
## Put it over a pit with its origin at the height of the banks. NavGrid takes
## it for ground as long as it holds.

signal dropped(plate: CrustPlate)

enum _State { WHOLE, CRACKING, FALLING, GONE, RISING }

const _BLAST_FORCE: float = 14.0
const _FALL_SECONDS: float = 0.75
const _RISE_SECONDS: float = 1.6
const _DEPTH: float = 3.4
## Under a crowd it goes at once, or they would be across before it falls.
const _CROWD_PATIENCE: float = 0.22
const _KICK: float = 3.5
## Plates further from the player than this do not look for feet.
const _AWAKE: float = 55.0
const _LOOK_EVERY: int = 5

static var _plates: Dictionary = {}

## A plate with six corners this far out. With `box` it is a slab instead.
var radius: float = 2.2
var box: Vector3 = Vector3.ZERO
var material: Material
## Seconds it holds under someone's feet.
var patience: float = 0.9
## This many enemies are too heavy. 0 lets them pass.
var enemies: int = 5
## Seconds until a new one rises. 0 for never.
var returns_after: float = 16.0

var _state: _State = _State.WHOLE
var _time: float = 0.0
var _holds: float = 0.0
var _tilt: Vector3 = Vector3.ZERO
var _visual: MeshInstance3D
var _collider: CollisionShape3D
var _horde: HordeSim
var _player: PlayerController


func _ready() -> void:
	add_to_group(BreakableWall.WALL_GROUP)
	collision_mask = 0
	_build()
	_connect.call_deferred()


func is_whole() -> bool:
	return _state == _State.WHOLE


## Called by Destruction.blast().
func try_break(origin: Vector3, reach: float, force: float) -> bool:
	if force < _BLAST_FORCE or _state > _State.CRACKING or _get_reach() + reach < origin.distance_to(global_position):
		return false
	_fall()
	return true


func _physics_process(delta: float) -> void:
	if _horde == null or not _horde.is_running():
		return
	_time += delta
	match _state:
		_State.WHOLE:
			if (Engine.get_physics_frames() + get_index()) % _LOOK_EVERY == 0 and _is_loaded():
				_crack()
		_State.CRACKING:
			_visual.position = Vector3(randf_range(-0.03, 0.03), randf_range(-0.05, 0.0), randf_range(-0.03, 0.03))
			_set_heat(minf(_time / _holds, 1.0))
			if _time >= _holds:
				_fall()
		_State.FALLING:
			_visual.position.y = -_DEPTH * pow(_time / _FALL_SECONDS, 2.0)
			_visual.rotation = _tilt * _time
			if _time >= _FALL_SECONDS:
				_sink()
		_State.GONE:
			if returns_after > 0.0 and _time >= returns_after:
				_rise()
		_State.RISING:
			var share: float = minf(_time / _RISE_SECONDS, 1.0)
			_visual.position.y = -_DEPTH * pow(1.0 - share, 2.0)
			_set_heat(1.0 - share)
			if share >= 1.0:
				_settle()


## True if the player or too many enemies stand on it.
func _is_loaded() -> bool:
	var gap: Vector3 = _player.global_position - global_position
	if gap.length() > _AWAKE:
		return false
	if _player.is_on_floor() and absf(gap.y) < 0.7 and _is_over(_player.global_position):
		_holds = patience
		return true
	_holds = _CROWD_PATIENCE
	if enemies == 0:
		return false
	var count: int = 0
	for index in _horde.query_circle(global_position, _get_reach()):
		if absf(_horde.get_agent_position(index).y - global_position.y) < 0.7:
			count += 1
	return count >= enemies


func _is_over(place: Vector3) -> bool:
	var local: Vector3 = to_local(place)
	if box != Vector3.ZERO:
		return absf(local.x) <= box.x * 0.5 and absf(local.z) <= box.z * 0.5
	return Vector2(local.x, local.z).length() <= radius


func _crack() -> void:
	_change(_State.CRACKING)
	Sfx.play(&"impact", -12.0)
	DustClouds.puff(self, global_position + Vector3.UP * 0.2, 0.7, EmberLook.EMBER)


func _fall() -> void:
	_change(_State.FALLING)
	_set_heat(1.0)
	_tilt = Vector3(randf_range(-0.6, 0.6), 0.0, randf_range(-0.6, 0.6))
	_collider.disabled = true
	_tell_swarm()
	_drop_swarm()
	Sfx.play(&"impact", -4.0)
	GameEvents.camera_shake_requested.emit(0.12)
	dropped.emit(self)


## Whoever stands on it goes down with it, into the lava. That kills as surely
## as walking into a river does.
func _drop_swarm() -> void:
	var agents: HordeAgents = _horde.agents
	for index in _horde.query_circle(global_position, _get_reach()):
		var gap: Vector3 = agents.positions[index] - global_position
		if absf(gap.y) < 0.8 and _is_over(agents.positions[index]):
			_horde.bodies.toss(index, gap.slide(Vector3.UP) * -1.2 + Vector3.UP * _KICK, agents.healths[index] + agents.max_healths[index], &"lava")


func _sink() -> void:
	_change(_State.GONE)
	_visual.hide()
	var surface: Vector3 = Vector3(global_position.x, EmberLook.LAVA_LEVEL + 0.4, global_position.z)
	FireFx.embers(self, surface)
	DustClouds.puff(self, surface, 1.6, EmberLook.EMBER)


func _rise() -> void:
	_change(_State.RISING)
	_visual.rotation = Vector3.ZERO
	_visual.show()


func _settle() -> void:
	_change(_State.WHOLE)
	_visual.position = Vector3.ZERO
	_collider.disabled = false
	_tell_swarm()


func _change(state: _State) -> void:
	_state = state
	_time = 0.0


func _set_heat(heat: float) -> void:
	_visual.set_instance_shader_parameter("heat", heat)


func _get_reach() -> float:
	return maxf(radius, maxf(box.x, box.z) * 0.5)


func _tell_swarm() -> void:
	var reach: float = _get_reach() + 0.5
	_horde.nav.queue_resample(AABB(global_position - Vector3(reach, 1.0, reach), Vector3(reach * 2.0, 2.0, reach * 2.0)))


func _connect() -> void:
	_horde = HordeSim.find(self)
	_player = PlayerController.find(self)


func _build() -> void:
	_collider = CollisionShape3D.new()
	_visual = MeshInstance3D.new()
	if box != Vector3.ZERO:
		radius = 0.0
		var slab: BoxShape3D = BoxShape3D.new()
		slab.size = box
		_collider.shape = slab
		_visual.mesh = WorldMason.get_box(box * Vector3(0.985, 1.0, 0.96))
	else:
		var disc: CylinderShape3D = CylinderShape3D.new()
		disc.radius = radius * 0.95
		disc.height = 0.5
		_collider.shape = disc
		_visual.mesh = _get_plate()
	var thick: float = maxf(box.y, 0.5)
	_collider.position.y = -thick * 0.5
	add_child(_collider)
	# The mesh hangs below its node, so that its top is the origin.
	var holder: Node3D = Node3D.new()
	add_child(holder)
	holder.add_child(_visual)
	if box != Vector3.ZERO:
		holder.position.y = -thick * 0.5
	_visual.material_override = material
	if material == null:
		_visual.material_override = EmberLook.get_crust()
	_visual.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _get_plate() -> Mesh:
	if not _plates.has(radius):
		var blocks: MeshBlocks = MeshBlocks.new()
		blocks.add_drum(Vector3.DOWN * 0.5, radius * 0.82, radius, 0.5, 6)
		_plates[radius] = blocks.make()
	return _plates[radius]
