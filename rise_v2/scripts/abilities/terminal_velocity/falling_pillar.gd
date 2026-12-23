class_name FallingPillar
extends Node3D
## The pillar of Bottomless Pillar. It falls on a group, goes through the
## floor, falls on the next one, and shatters at the end. Each fall hits
## harder. Heavy enemies and bosses are hit by it at most twice.
##
## Made by bottomless_pillar.gd: set the values, add it to the level, call
## start().

enum Step { WAITING, FALLING, SINKING, BROKEN }

const _WAIT_TIME: float = 0.34
const _DROP: float = 11.0
const _FALL_TIME: float = 0.3
const _SINK_TIME: float = 0.2
const _HARDER: float = 1.3
const _LAST_SCALE: float = 1.5
const _MOST_ON_TOUGH: int = 2
const _NEXT_GAP: float = 4.0
const _LENGTH: float = 6.5
const _WIDTH: float = 0.85
const _WALL_FORCE: float = 24.0
const _RUBBLE: int = 12
const _RUBBLE_TIME: float = 1.3
const _HOLE_ABOVE: float = 7.5

static var _shaft: ArrayMesh
static var _rock: ArrayMesh

var player: PlayerController
var range_limit: float = 16.0
var radius: float = 2.2
var falls: int = 4
var hit: HitInfo

## Landings so far.
var landings: int = 0

var _step: Step = Step.WAITING
var _age: float = 0.0
var _place: Vector3
## By key of a tough enemy: how often the pillar has hit it.
var _tough_hits: Dictionary = {}
var _look: MeshInstance3D
var _rubble: MultiMesh
var _rubble_speeds: Array[Vector3] = []


func start(place: Vector3) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_look = ForceLook.make_visual(_get_shaft(), ForceLook.stone())
	_look.visible = false
	add_child(_look)
	_aim(place)


func _physics_process(delta: float) -> void:
	_age += delta
	match _step:
		Step.WAITING:
			if _age >= _WAIT_TIME:
				_next(Step.FALLING)
				_look.show()
		Step.FALLING:
			if _age >= _FALL_TIME:
				_land()
		Step.SINKING:
			if _age >= _SINK_TIME:
				_look.hide()
				_aim(_find_next())
		Step.BROKEN:
			if _age >= _RUBBLE_TIME:
				queue_free()


func _process(delta: float) -> void:
	var height: float = 0.0
	match _step:
		Step.FALLING:
			var share: float = clampf(_age / _FALL_TIME, 0.0, 1.0)
			height = _DROP * (1.0 - share * share)
		Step.SINKING:
			height = -_LENGTH * 1.05 * clampf(_age / _SINK_TIME, 0.0, 1.0)
		Step.BROKEN:
			_move_rubble(delta)
			return
	_look.position = _place + Vector3.UP * height
	# A pillar between the camera and the player gets thin.
	var room: float = ClearView.get_room(self, _look.position + Vector3.UP * 1.5, 0.8, 2.2)
	_look.scale = Vector3(lerpf(0.35, 1.0, room), 1.0, lerpf(0.35, 1.0, room))


func _next(step: Step) -> void:
	_step = step
	_age = 0.0


func _aim(place: Vector3) -> void:
	if not place.is_finite():
		queue_free()
		return
	_place = RiftSpots.on_floor(HordeSim.find(self), place)
	_next(Step.WAITING)
	Telegraph.circle(Level.of(self), _place, radius, _WAIT_TIME + _FALL_TIME, VoidLook.TINT)
	RiftHoles.open(self, _place + Vector3.UP * _HOLE_ABOVE, radius * 0.8, _WAIT_TIME + _FALL_TIME * 0.5)


func _land() -> void:
	landings += 1
	var is_last: bool = landings > falls
	var reach: float = radius * (_LAST_SCALE if is_last else 1.0)
	_strike(reach, is_last)
	Destruction.blast(get_tree(), _place, reach, _WALL_FORCE)
	ForceFx.burst(self, _place, reach)
	DustClouds.puff(self, _place + Vector3.UP * 0.3, reach * 0.6)
	GameEvents.camera_shake_requested.emit(0.5 if is_last else 0.3)
	Sfx.play(&"blast", 0.0 if is_last else -5.0)
	hit = PortalShots.copy_hit(hit, _HARDER)
	if is_last:
		_shatter()
		return
	RiftHoles.open(self, _place, radius * 0.75, _SINK_TIME)
	_next(Step.SINKING)


func _strike(reach: float, is_last: bool) -> void:
	var horde: HordeSim = HordeSim.find(self)
	if is_last:
		hit.force *= _LAST_SCALE
	for foe in LightningTargets.around(self, _place, reach):
		var index: int = foe.get_index()
		if index == -1 or horde.is_agent_heavy(index):
			var count: int = _tough_hits.get(foe.get_key(), 0)
			if count >= _MOST_ON_TOUGH:
				continue
			_tough_hits[foe.get_key()] = count + 1
		var away: Vector3 = RiftSpots.flat(foe.get_position() - _place)
		foe.strike(hit, away.normalized() if away.length_squared() > 0.01 else Vector3.FORWARD)


## The next group, or the same one if there is no other.
func _find_next() -> Vector3:
	var horde: HordeSim = HordeSim.find(self)
	var next: Vector3 = RiftSpots.find_other_group(horde, player.global_position, range_limit, _place, _NEXT_GAP)
	if not next.is_finite():
		next = Targeting.densest(self, player.global_position, range_limit, radius)
		if not Targeting.found(next):
			# Nobody is left. It still comes down, where it was.
			return _place
	return next


func _shatter() -> void:
	_next(Step.BROKEN)
	_look.hide()
	if _rock == null:
		_rock = ForceLook.make_rock()
	_rubble = PooledBatch.add_to(self, _rock, ForceLook.stone(), _RUBBLE, true)
	_rubble.visible_instance_count = _RUBBLE
	for n in _RUBBLE:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / _RUBBLE + randf_range(-0.2, 0.2))
		_rubble_speeds.append(way * randf_range(2.5, 6.0) + Vector3.UP * randf_range(4.0, 8.0))


## Drawn from its age alone, so it costs nothing to keep.
func _move_rubble(_delta: float) -> void:
	var fade: float = clampf((_RUBBLE_TIME - _age) / 0.35, 0.01, 1.0)
	for n in _RUBBLE:
		var at: Vector3 = _rubble_speeds[n] * _age + Vector3.DOWN * GibSim.GRAVITY * 0.5 * _age * _age
		at.y = maxf(at.y + 1.0 + 0.35 * (n % 4), 0.2)
		var turned: Basis = Basis(_rubble_speeds[n].normalized(), _age * 7.0 + n).scaled(Vector3.ONE * (0.55 + 0.25 * (n % 3)) * fade)
		_rubble.set_instance_transform(n, Transform3D(turned, _place + at))


## A fluted column with a broken foot and a wide head. Its foot is at 0.
static func _get_shaft() -> ArrayMesh:
	if _shaft != null:
		return _shaft
	var tool: SurfaceTool = SurfaceTool.new()
	for part: Array in [
		[_WIDTH * 0.75, _WIDTH, 0.6, 0.3, 7],
		[_WIDTH, _WIDTH * 0.92, _LENGTH - 1.4, _LENGTH * 0.5 - 0.1, 12],
		[_WIDTH * 0.95, _WIDTH * 1.35, 0.5, _LENGTH - 0.55, 12],
		[_WIDTH * 1.45, _WIDTH * 1.45, 0.35, _LENGTH - 0.15, 4],
	]:
		var piece: CylinderMesh = CylinderMesh.new()
		piece.bottom_radius = part[0]
		piece.top_radius = part[1]
		piece.height = part[2]
		piece.radial_segments = part[4]
		piece.rings = 1
		tool.append_from(piece, 0, Transform3D(Basis.IDENTITY, Vector3.UP * float(part[3])))
	_shaft = tool.commit()
	return _shaft
