class_name RisenFeet
extends SkeletonModifier3D
## Keeps the soles on the ground: on slopes and steps, and while RisenLean
## drops the hips. It bends the knees to make that true.
##
## A child of the Risen's Skeleton3D, named "Feet", after "Lean".

## A foot came down. `place` is in the world.
signal stepped(place: Vector3)

const _SIDES: Array[String] = [".L", ".R"]
## The ground is searched this far above and below his own height.
const _SEARCH: float = 0.55
const _WORLD_LAYER: int = 1
## The height of an ankle whose sole is flat on the ground.
const _ANKLE: float = 0.115
const _STEP_HEIGHT: float = 0.19

var _thighs: Array[int] = []
var _shins: Array[int] = []
var _feet: Array[int] = []
var _heights: Array[float] = [0.0, 0.0]
var _normals: Array[Vector3] = [Vector3.UP, Vector3.UP]
## The same, smoothed, as the feet use them.
var _lifts: Array[float] = [0.0, 0.0]
var _tilts: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _is_down: Array[bool] = [true, true]
var _sink: float = 0.0
var _weight: float = 1.0

@onready var _body: RisenBody = RisenBody.of(self)
@onready var _skeleton: Skeleton3D = get_skeleton()
@onready var _lean: RisenLean = $"../Lean"
@onready var _hips: int = _skeleton.find_bone("hips")


func _ready() -> void:
	set_physics_process(_body.player != null)
	for side in _SIDES:
		_thighs.append(_skeleton.find_bone("thigh" + side))
		_shins.append(_skeleton.find_bone("shin" + side))
		_feet.append(_skeleton.find_bone("foot" + side))


func _physics_process(_delta: float) -> void:
	if not _body.motion.is_on_feet() or not _body.is_visible_in_tree():
		return
	var space: PhysicsDirectSpaceState3D = _body.get_world_3d().direct_space_state
	var floor_height: float = _body.global_position.y
	for n in 2:
		var foot: Vector3 = _skeleton.global_transform * _skeleton.get_bone_global_pose(_feet[n]).origin
		var from: Vector3 = Vector3(foot.x, floor_height + _SEARCH, foot.z)
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * _SEARCH * 2.0, _WORLD_LAYER))
		_heights[n] = 0.0
		_normals[n] = Vector3.UP
		if not hit.is_empty():
			_heights[n] = hit.position.y - floor_height
			_normals[n] = hit.normal


func _process_modification_with_delta(delta: float) -> void:
	var is_on_feet: bool = _body.motion.is_on_feet()
	_weight = move_toward(_weight, 1.0 if is_on_feet else 0.0, delta * 8.0)
	var follow: float = 1.0 - exp(-18.0 * delta)
	for n in 2:
		_lifts[n] = lerpf(_lifts[n], _heights[n] * _weight, follow)
	# Before the hips move: where the clip wants the feet.
	var goals: Array[Transform3D] = []
	for n in 2:
		var goal: Transform3D = _skeleton.get_bone_global_pose(_feet[n])
		goal.origin.y += _lean.drop * _weight
		_watch_step(n, goal.origin)
		goals.append(goal)
	_sink = lerpf(_sink, minf(minf(_lifts[0], _lifts[1]), 0.0), follow)
	var hips: Transform3D = _skeleton.get_bone_global_pose(_hips)
	hips.origin.y += _sink
	_skeleton.set_bone_global_pose(_hips, hips)
	for n in 2:
		_place_foot(n, goals[n], follow)


func _place_foot(n: int, goal: Transform3D, follow: float) -> void:
	goal.origin.y += _lifts[n]
	# A foot near the ground lies along the slope. A lifted one does not.
	var is_low: float = 1.0 - smoothstep(_ANKLE, _ANKLE + 0.16, goal.origin.y - _lifts[n])
	var normal: Vector3 = (_normals[n] * _skeleton.global_basis.orthonormalized()).normalized()
	var tilt: Quaternion = Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP, normal), is_low * _weight)
	_tilts[n] = _tilts[n].slerp(tilt, follow)
	goal.basis = Basis(_tilts[n]) * goal.basis
	_bend_leg(n, goal)


## Turns thigh and shin so that the ankle reaches `goal`. The knee keeps
## pointing where the clip has it.
func _bend_leg(n: int, goal: Transform3D) -> void:
	var thigh: Transform3D = _skeleton.get_bone_global_pose(_thighs[n])
	var shin: Transform3D = _skeleton.get_bone_global_pose(_shins[n])
	var ankle: Vector3 = _skeleton.get_bone_global_pose(_feet[n]).origin
	var upper: float = thigh.origin.distance_to(shin.origin)
	var lower: float = shin.origin.distance_to(ankle)
	var old_way: Vector3 = (ankle - thigh.origin).normalized()
	var way: Vector3 = goal.origin - thigh.origin
	var reach: float = clampf(way.length(), 0.12, (upper + lower) * 0.998)
	way = way.normalized()
	var swing: Quaternion = Quaternion(old_way, way)
	var knee_side: Vector3 = swing * (shin.origin - thigh.origin).slide(old_way)
	if knee_side.length() < 0.001:
		knee_side = Vector3.BACK.slide(way)
	var along: float = (upper * upper + reach * reach - lower * lower) / (2.0 * reach)
	var out: float = sqrt(maxf(upper * upper - along * along, 0.0))
	var knee: Vector3 = thigh.origin + way * along + knee_side.normalized() * out
	var end: Vector3 = thigh.origin + way * reach

	var old_shin: Vector3 = (ankle - shin.origin).normalized()
	thigh.basis = Basis(Quaternion((shin.origin - thigh.origin).normalized(), (knee - thigh.origin).normalized())) * thigh.basis
	shin.basis = Basis(Quaternion(old_shin, (end - knee).normalized())) * shin.basis
	shin.origin = knee
	goal.origin = end
	_skeleton.set_bone_global_pose(_thighs[n], thigh)
	_skeleton.set_bone_global_pose(_shins[n], shin)
	_skeleton.set_bone_global_pose(_feet[n], goal)


func _watch_step(n: int, ankle: Vector3) -> void:
	var was_down: bool = _is_down[n]
	_is_down[n] = ankle.y < _STEP_HEIGHT
	if _is_down[n] and not was_down and _body.motion.stance == RisenMotion.Stance.GROUND:
		var sole: Vector3 = Vector3(ankle.x, _lifts[n] + 0.03, ankle.z)
		stepped.emit(_skeleton.get_global_transform_interpolated() * sole)
