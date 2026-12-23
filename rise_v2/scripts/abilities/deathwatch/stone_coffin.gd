class_name StoneCoffin
extends Node3D
## One Sarcophagus. Two halves slam shut around those in `inside`. While it is
## closed, each blow the player takes is dealt inside, five at most. Then the
## front half flies off into the crowd and the rest sinks into the floor.
##
## Set the fields, add it to the level and place it. With a `boss` nobody is
## shut in, and the lid flies at the boss.

const MOST_BLOWS: int = 5
const _SLAM_TIME: float = 0.13
const _APART: float = 1.7
const _HEIGHT: float = 2.5
const _LID_SPEED: float = 26.0
const _LID_REACH: float = 11.0
const _LID_WIDTH: float = 1.15
const _CROWD_REACH: float = 12.0
const _SINK_TIME: float = 0.55
const _SHAKE: float = 0.09

static var _half: ArrayMesh

var player: PlayerController
var inside: Array[Foe] = []
var boss: Foe
var left: float = 3.0
var size: float = 1.0
## func(is_heavy: bool) -> HitInfo
var make_blow: Callable
## func() -> HitInfo
var make_lid: Callable

var blow_count: int = 0

var _age: float = 0.0
var _shake: float = 0.0
var _is_shut: bool = false
var _due: Array[bool] = []
var _back: MeshInstance3D
var _lid: MeshInstance3D
var _way: Vector3 = Vector3.FORWARD
## Below 0 until the lid flies.
var _flown: float = -1.0
var _lid_place: Vector3
var _lid_hit: HitInfo
var _struck: Dictionary = {}
var _horde: HordeSim


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	_back = ForceLook.make_visual(_get_half(), ForceLook.stone())
	_lid = ForceLook.make_visual(_get_half(), ForceLook.stone())
	add_child(_back)
	add_child(_lid)
	player.barrier.struck.connect(_on_struck)
	if boss != null:
		left = 0.25


func is_shut() -> bool:
	return _is_shut and _flown < 0.0


func _exit_tree() -> void:
	_release()


func _physics_process(delta: float) -> void:
	_age += delta
	_shake = move_toward(_shake, 0.0, delta * 0.5)
	if _age >= _SLAM_TIME and not _is_shut:
		_slam()
	if _flown < 0.0:
		left -= delta
		_hold()
		for is_heavy in _due:
			_strike_inside(is_heavy)
		if _is_shut and (left <= 0.0 or (boss == null and inside.all(func(foe: Foe) -> bool: return not foe.is_alive()))):
			_throw_lid()
	else:
		_fly(delta)
	_due.clear()
	_place()


func _slam() -> void:
	_is_shut = true
	GraveFlash.spawn(Level.of(self), global_position, 2.0, 0.7)
	DustClouds.puff(self, global_position, 1.3)
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"impact", -3.0)


## Everyone inside stands packed in the middle and can do nothing.
func _hold() -> void:
	for n in inside.size():
		var index: int = inside[n].get_index()
		if index == -1:
			continue
		var offset: Vector3 = RiftSpots.slot(n, 0.24) if inside.size() > 1 else Vector3.ZERO
		_horde.bodies.carry(index, global_position + offset + Vector3.UP * 0.02, 14.0)


func _on_struck(blow: AegisBlow) -> void:
	if is_shut() and blow_count + _due.size() < MOST_BLOWS:
		_due.append(blow.is_heavy)


func _strike_inside(is_heavy: bool) -> void:
	blow_count += 1
	_shake = _SHAKE
	var hit: HitInfo = make_blow.call(is_heavy)
	for foe in inside:
		foe.strike(hit, _way)
	AegisFx.streak(self, player.global_position, global_position)
	DustClouds.puff(self, global_position + Vector3.UP * 0.8, 0.7)
	Sfx.play(&"impact", -8.0)


func _throw_lid() -> void:
	_flown = 0.0
	_release()
	var goal: Vector3 = RiftSpots.find_group(_horde, global_position, 2.0, _CROWD_REACH)
	if boss != null and boss.is_alive():
		goal = boss.get_position()
	if goal.is_finite() and RiftSpots.flat_distance(goal, global_position) > 0.2:
		_way = RiftSpots.flat(goal - global_position).normalized()
	_lid_place = global_position + Vector3.UP * 0.4
	_lid_hit = make_lid.call()
	DustClouds.puff(self, global_position + Vector3.UP, 1.4)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"blast", -6.0)


func _release() -> void:
	if not is_instance_valid(_horde):
		return
	for foe in inside:
		var index: int = foe.get_index()
		if index != -1:
			_horde.bodies.set_on_floor(index)
	inside.clear()


func _fly(delta: float) -> void:
	var from: Vector3 = _lid_place
	if _flown < _LID_REACH:
		_flown += _LID_SPEED * delta
		_lid_place += _way * _LID_SPEED * delta
		for foe in LightningTargets.along(self, from, _lid_place, _LID_WIDTH * size, _struck):
			foe.strike(_lid_hit, _way)
		if not _horde.nav.is_walkable_at(_lid_place):
			_flown = _LID_REACH
			DustClouds.puff(self, _lid_place, 1.4)
			Destruction.blast(get_tree(), _lid_place, 1.6, 24.0)
	left -= delta
	if left < -_LID_REACH / _LID_SPEED - _SINK_TIME:
		queue_free()


func _place() -> void:
	var room: float = ClearView.get_room(self, global_position + Vector3.UP, 0.7, 1.8)
	var gap: float = lerpf(_APART, 0.0, clampf(_age / _SLAM_TIME, 0.0, 1.0))
	var jolt: Vector3 = Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)) * _shake
	var sunk: float = (1.0 - room) * 1.9
	var flat: Basis = Basis.looking_at(_way) * Basis.from_scale(Vector3.ONE * size)
	if _flown >= 0.0:
		sunk = maxf(sunk, clampf(-left / _SINK_TIME, 0.0, 1.0) * _HEIGHT * size * 1.1)
		var spin: Basis = Basis(Vector3.UP, _flown * 1.1) * flat * Basis(Vector3.RIGHT, -PI * 0.5 * minf(_flown / 2.0, 1.0))
		_lid.global_transform = Transform3D(spin, _lid_place + Vector3.UP * (0.5 + 0.03 * _flown))
		_lid.visible = _flown < _LID_REACH
	else:
		_lid.global_transform = Transform3D(flat, global_position + _way * gap + jolt + Vector3.DOWN * sunk)
	_back.global_transform = Transform3D(flat * Basis(Vector3.UP, PI), global_position - _way * gap + jolt + Vector3.DOWN * sunk)


## Half a standing coffin, open toward +Z, with a cross and a folded pair of
## arms cut on its face.
static func _get_half() -> ArrayMesh:
	if _half == null:
		var pieces: MeshPieces = MeshPieces.new()
		var white: Color = Color.WHITE
		pieces.box(Vector3(0.0, 1.05, -0.72), Vector3(1.5, 2.1, 0.16), white)
		pieces.box(Vector3(0.0, 2.24, -0.72), Vector3(1.02, 0.4, 0.16), white)
		for side: float in [-1.0, 1.0]:
			pieces.box(Vector3(side * 0.72, 1.05, -0.36), Vector3(0.16, 2.1, 0.78), white)
			pieces.box(Vector3(side * 0.58, 2.24, -0.36), Vector3(0.16, 0.5, 0.78), white, Vector3(0.0, 0.0, side * 0.55))
			pieces.box(Vector3(side * 0.2, 1.5, -0.85), Vector3(0.62, 0.14, 0.1), white, Vector3(0.0, 0.0, side * 0.6))
		pieces.box(Vector3(0.0, 2.44, -0.36), Vector3(0.98, 0.14, 0.88), white)
		pieces.box(Vector3(0.0, 1.05, -0.84), Vector3(0.14, 1.7, 0.1), white)
		pieces.ball(Vector3(0.0, 2.02, -0.82), Vector3(0.24, 0.3, 0.14), white)
		_half = pieces.commit()
	return _half
