class_name CrossCut
extends Node3D
## Cuts that cross in one point, and may hang there in the air.
##
## Made in code by Cross Slash: create it, set the values below, add it to
## the level, then call start(). It frees itself. At most two hang at once:
## a third ends the oldest.
##
## In order:
##   Closing   only with `closes`: the blades swing in from both sides and
##             drag the crowd to the middle.
##   Slash     every line cuts once, all at the same moment.
##   Hanging   the lines stay. An enemy that walks into one is cut once.
##             With `turns` they go round, and can cut it again each second.
##             With `queue` only the crossing cuts, and it is a trap. See
##             DeadQueue. The turning cross does both.

const GROUP: StringName = &"hanging_crosses"
const _MOST_HANGING: int = 2
const _HEIGHT: float = 1.0
const _CLOSE_TIME: float = 0.28
const _CLOSE_PULL: float = 12.0
## The angle between the two lines of a plain cross, in radians.
const _CROSS_ANGLE: float = 1.2
const _TURN_SPEED: float = 1.3
const _HANG_EVERY_TICKS: int = 4
const _MILL_AGAIN: float = 1.0
const _TRAP_AGAIN: float = 1.0
## Pieces that fly off a body cut at the crossing push this hard.
const _PIECE_FORCE: float = 10.0
const _PIECE_REACH: float = 3.2
const _THICKNESS: float = 0.06
const _SHEET_HEIGHT: float = 1.9
const _SHEET_SHADER: Shader = preload("res://shaders/blade_pane.gdshader")

static var _sheet_material: ShaderMaterial

var line_count: int = 2
var length: float = 6.0
var half_width: float = 0.7
var hang_time: float = 0.0
var closes: bool = false
var turns: bool = false
var quarters: bool = false
## Dead Queue: how many the cut runs through. 0 without it.
var queue: int = 0
## Makes a finished HitInfo for one cut.
var make_cut: Callable

var _blades: Array[Node3D] = []
var _angles: PackedFloat32Array = PackedFloat32Array()
var _close_left: float = 0.0
var _hang_left: float = 0.0
var _has_slashed: bool = false
var _tick: int = 0
var _hang_cuts: CutOnce = CutOnce.new()
var _trap_wait: float = 0.0
## Who stood at the crossing when the trap was set.
var _inside: Dictionary = {}


## `direction` is the flat way from the player to the cross.
func start(center: Vector3, direction: Vector3) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_position = center
	var middle: float = atan2(-direction.x, -direction.z)
	for n in line_count:
		if line_count == 2:
			_angles.append(middle + (n - 0.5) * _CROSS_ANGLE)
		else:
			_angles.append(middle + (n + 0.5) * PI / line_count)
		var blade: MeshInstance3D = MeshInstance3D.new()
		blade.mesh = SlashFlash.get_line_mesh()
		blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(blade)
		_blades.append(blade)
	if closes:
		_close_left = _CLOSE_TIME
	_place_blades()


## The flat ways of the cuts, all leading along `direction`. The ones
## closest to it come first.
func get_ways(direction: Vector3) -> Array[Vector3]:
	var ways: Array[Vector3] = []
	for n in line_count:
		var way: Vector3 = _way_of(n)
		ways.append(way if way.dot(direction) >= 0.0 else -way)
	ways.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.dot(direction) > b.dot(direction))
	return ways


func _physics_process(delta: float) -> void:
	if not make_cut.is_valid():
		# The ability it belongs to was taken away.
		queue_free()
		return
	_tick += 1
	if _close_left > 0.0:
		_close_left -= delta
		var horde: HordeSim = HordeSim.find(self)
		if horde != null:
			horde.pull_circle(global_position, length * 0.55, _CLOSE_PULL)
	elif not _has_slashed:
		_has_slashed = true
		_slash()
	else:
		_hang(delta)
	_place_blades()


func _slash() -> void:
	var living_before: int = _count_at_crossing()
	for n in line_count:
		var cuts: CutOnce = CutOnce.new()
		var way: Vector3 = _way_of(n)
		if quarters:
			var hit: HitInfo = make_cut.call()
			hit.shreds = true
			cuts.ring(self, global_position, 0.0, _get_crossing_radius(), hit)
		cuts.strip(self, _end_of(n, -1.0), _end_of(n, 1.0), half_width, make_cut.call(), way)
		SearingEdgeRule.leave(self, _end_of(n, -1.0) + Vector3.UP * _HEIGHT, _end_of(n, 1.0) + Vector3.UP * _HEIGHT, make_cut.call())
		SlashFlash.along(Level.of(self), global_position + Vector3.UP * _HEIGHT, way + Vector3.UP * randf_range(-0.12, 0.12), length * 1.25, 0.09)
	if quarters and _count_at_crossing() < living_before:
		_push_with_pieces()
	SteelSparks.glint(self, global_position + Vector3.UP * 1.4, 1.6, 5.0)
	Sfx.play(&"slash", -1.0)
	if hang_time <= 0.0:
		queue_free()
	else:
		_start_hanging()


func _start_hanging() -> void:
	_hang_left = hang_time
	var hanging: Array[Node] = get_tree().get_nodes_in_group(GROUP)
	if hanging.size() >= _MOST_HANGING:
		(hanging[0] as Node3D).remove_from_group(GROUP)
		hanging[0].queue_free()
	add_to_group(GROUP)
	if turns:
		_hang_cuts.again_after = _MILL_AGAIN
	if queue > 0:
		_set_trap()
	for n in line_count:
		_hang_cuts.strip(self, _end_of(n, -1.0), _end_of(n, 1.0), half_width, null, Vector3.ZERO)
		_add_sheet(_blades[n])


func _hang(delta: float) -> void:
	_hang_left -= delta
	if _hang_left <= 0.0:
		queue_free()
		return
	if turns:
		for n in line_count:
			_angles[n] += _TURN_SPEED * delta
	if queue > 0:
		_watch_trap(delta)
		if not turns:
			return
	if _tick % _HANG_EVERY_TICKS != 0:
		return
	for n in line_count:
		var push: Vector3 = _way_of(n)
		if turns:
			# A sail pushes the way it moves.
			push = Vector3.UP.cross(push)
		_hang_cuts.strip(self, _end_of(n, -1.0), _end_of(n, 1.0), half_width * 0.7, make_cut.call(), push)


func _set_trap() -> void:
	_inside.clear()
	for foe in LightningTargets.around(self, global_position, _get_crossing_radius()):
		_inside[foe.get_key()] = true


## A plain cross springs once and is spent. The Mill sets its trap again.
func _watch_trap(delta: float) -> void:
	_trap_wait -= delta
	if _trap_wait > 0.0 or not DeadQueue.spring(self, global_position, _get_crossing_radius(), queue, make_cut, _inside):
		return
	_trap_wait = _TRAP_AGAIN
	_set_trap()
	if not turns:
		queue = 0
		_hang_left = minf(_hang_left, 0.3)


func _push_with_pieces() -> void:
	var push: HitInfo = HitInfo.new()
	push.force = _PIECE_FORCE
	push.is_secondary = true
	Hits.circle(self, global_position, _PIECE_REACH, push)
	GameEvents.camera_shake_requested.emit(0.12)


func _count_at_crossing() -> int:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return 0
	return horde.query_circle(global_position, _get_crossing_radius()).size()


func _get_crossing_radius() -> float:
	return half_width * 1.4


func _way_of(line: int) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, _angles[line])


func _end_of(line: int, side: float) -> Vector3:
	return global_position + _way_of(line) * length * 0.5 * side


func _place_blades() -> void:
	# While closing, the blades come in from the sides and swing shut.
	var open: float = clampf(_close_left / _CLOSE_TIME, 0.0, 1.0)
	var thickness: float = _THICKNESS
	if _has_slashed and _hang_left < 0.3:
		thickness *= maxf(_hang_left / 0.3, 0.02)
	for n in _blades.size():
		var side: float = signf(n - (line_count - 1) * 0.5)
		var way: Vector3 = _way_of(n).rotated(Vector3.UP, side * open * 0.7)
		var offset: Vector3 = way.cross(Vector3.UP) * side * open * length * 0.45
		var turned: Basis = Basis.looking_at(way, Vector3.UP) * Basis.from_scale(Vector3(thickness, thickness, length))
		_blades[n].global_transform = Transform3D(turned, global_position + Vector3.UP * (_HEIGHT + 0.12 * n) + offset)


## A faint upright pane under and over a hanging line, so it reads as a
## wall of blade from any angle.
func _add_sheet(blade: Node3D) -> void:
	if _sheet_material == null:
		_sheet_material = ShaderMaterial.new()
		_sheet_material.shader = _SHEET_SHADER
	var quad: QuadMesh = QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_X
	quad.size = Vector2(0.9, _SHEET_HEIGHT / _THICKNESS)
	var sheet: MeshInstance3D = MeshInstance3D.new()
	sheet.mesh = quad
	sheet.material_override = _sheet_material
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blade.add_child(sheet)
