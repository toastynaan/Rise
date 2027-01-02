class_name SnowboundBoard
extends SkeletonModifier3D
## Carries the snowboard of the Snowbound. It hangs on his back while he runs and
## fights, and flips under his feet when he slides. A jump out of a slide takes
## it along. Without a player around him he holds it beside him.
##
## It also leans him with the hill and into a turn while he rides.
##
## A child of his Skeleton3D, named "Board", before "Sheet". The board itself is a
## part of his model that hangs on the bone "board". See board.py in
## art_source/the_snowbound/.

enum Place { BACK, FEET, HAND }

## Where the board is in skeleton space while he stands straight, nose up and
## its picture away from him.
const _ON_BACK: Vector3 = Vector3(0.0, 1.235, -0.255)
const _BACK_TILT: float = 0.42
const _IN_HAND: Vector3 = Vector3(0.53, 0.785, 0.12)
const _HAND_TILT: float = 0.10
## From an ankle down to the middle of the board.
const _UNDER_ANKLE: float = 0.151
const _FLIP_TIME: float = 0.16
## Half the size of the board, for keep_in_front().
const _HALF: Vector2 = Vector2(0.17, 0.78)
const _LEAN_FOLLOWS: float = 12.0
## How far he leans into a turn, in radians for each radian a second.
const _CARVE: float = 0.16
const _MOST_CARVE: float = 0.50

var place: Place = Place.BACK

var _from: Transform3D
var _moved: float = 1.0
var _now: Transform3D
var _tilt: Quaternion = Quaternion.IDENTITY
var _last_yaw: float = 0.0
var _turning: float = 0.0
## The board in the world, for the sheet.
var _in_world: Transform3D

@onready var _body: RisenBody = RisenBody.of(self)
@onready var _skeleton: Skeleton3D = get_skeleton()
@onready var _bone: int = _skeleton.find_bone("board")
@onready var _root: int = _skeleton.find_bone("root")
@onready var _chest: int = _skeleton.find_bone("chest")
@onready var _left: int = _skeleton.find_bone("foot.L")
@onready var _right: int = _skeleton.find_bone("foot.R")


func _ready() -> void:
	if _body.player == null:
		place = Place.HAND


func _process_modification_with_delta(delta: float) -> void:
	_lean(delta)
	var next: Place = _find_place()
	if next != place:
		place = next
		_from = _now
		_moved = 0.0
	_moved = minf(_moved + delta / _FLIP_TIME, 1.0)
	var goal: Transform3D = _get_goal()
	_now = goal
	if _moved < 1.0:
		var share: float = smoothstep(0.0, 1.0, _moved)
		_now = _from.interpolate_with(goal, share)
		# It swings out to the side and not through him.
		_now.origin += Vector3.RIGHT * sin(share * PI) * 0.45
	_skeleton.set_bone_global_pose(_bone, _now * _skeleton.get_bone_global_rest(_bone))
	_in_world = _skeleton.get_global_transform_interpolated() * _now


## Keeps a point of the cloth between him and the board on his back.
func keep_in_front(joint: Vector3, room: float) -> Vector3:
	if place != Place.BACK or _moved < 1.0:
		return joint
	var at: Vector3 = _in_world.affine_inverse() * joint
	if absf(at.x) > _HALF.x or absf(at.z) > _HALF.y or at.y > room or at.y < -0.6:
		return joint
	return _in_world * Vector3(at.x, room, at.z)


func _find_place() -> Place:
	if _body.player == null:
		return Place.HAND
	match _body.motion.stance:
		RisenMotion.Stance.SLIDE:
			return Place.FEET
		RisenMotion.Stance.AIR:
			# Whoever jumps off a slide still stands on it.
			return place
	return Place.BACK


func _get_goal() -> Transform3D:
	match place:
		Place.FEET:
			return _get_under_feet()
		Place.HAND:
			return _standing(_IN_HAND, _HAND_TILT)
	var chest: Transform3D = _skeleton.get_bone_global_pose(_chest) * _skeleton.get_bone_global_rest(_chest).affine_inverse()
	return chest * _standing(_ON_BACK, _BACK_TILT)


## Nose up, the side with the bindings ahead.
func _standing(at: Vector3, tilt: float) -> Transform3D:
	var basis: Basis = Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP)
	return Transform3D(Basis(Vector3.BACK, tilt) * basis, at)


## Always where the feet are, so it follows them in every clip.
func _get_under_feet() -> Transform3D:
	var left: Vector3 = _skeleton.get_bone_global_pose(_left).origin
	var right: Vector3 = _skeleton.get_bone_global_pose(_right).origin
	var ahead: Vector3 = (left - right).normalized()
	var up: Vector3 = (Basis(_tilt) * Vector3.UP).slide(ahead).normalized()
	return Transform3D(Basis(up.cross(ahead), up, ahead), (left + right) * 0.5 - up * _UNDER_ANKLE)


## Turns all of him around the point he stands on.
func _lean(delta: float) -> void:
	var player: PlayerController = _body.player
	if player == null or delta <= 0.0:
		return
	var yaw: float = _body.global_rotation.y
	_turning = lerpf(_turning, angle_difference(_last_yaw, yaw) / delta, 1.0 - exp(-8.0 * delta))
	_last_yaw = yaw
	var wanted: Quaternion = Quaternion.IDENTITY
	if _body.motion.stance == RisenMotion.Stance.SLIDE:
		var carve: float = clampf(_turning * _CARVE, -_MOST_CARVE, _MOST_CARVE)
		var up: Vector3 = Vector3.UP
		if player.is_on_floor():
			up = (player.get_floor_normal() * _skeleton.global_basis.orthonormalized()).normalized()
		wanted = Quaternion(Vector3.UP, up) * Quaternion(Vector3.BACK, -carve)
	_tilt = _tilt.slerp(wanted, 1.0 - exp(-_LEAN_FOLLOWS * delta))
	var root: Transform3D = _skeleton.get_bone_global_rest(_root)
	_skeleton.set_bone_global_pose(_root, Transform3D(Basis(_tilt)) * root)
