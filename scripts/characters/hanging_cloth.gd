class_name HangingCloth
extends SkeletonModifier3D
## Lets cloth hang and fly that is made of chains of bones. Their joints fall,
## drag through the air, and are pushed aside by his limbs and by the ground.
##
## Extend it, and name the chains and the limbs in _get_chains() and _get_limbs().
## SnowboundSheet does. A child of the body's Skeleton3D, after everything else.
## The Kindled's cloak works the same way in a script of its own, KindledCloak.

## One chain, from the joint it hangs on down to its free end.
class Chain:
	var bones: PackedInt32Array = PackedInt32Array()
	var lengths: PackedFloat32Array = PackedFloat32Array()
	var joints: PackedVector3Array = PackedVector3Array()
	var speeds: PackedVector3Array = PackedVector3Array()
	## How strongly it goes back to the shape it was drawn in.
	var pull: float
	## How thick the cloth beside it counts when a leg pushes.
	var girth: float


const _GRAVITY: float = 15.0
## How fast cloth loses its speed against the air, per second. Less hangs lower
## while he runs.
const _AIR: float = 2.9
## Faster than this the air does not push it any further, in m/s.
const _MOST_WIND: float = 11.0
const _JUMP_CUT: float = 2.5
const _LONGEST_STEP: float = 0.012
const _MOST_STEPS: int = 4
const _OFF_GROUND: float = 0.03

## Wind that blows all the time, in m/s. For a body that only stands and is
## looked at.
var breeze: Vector3 = Vector3.ZERO

var _chains: Array[Chain] = []
var _limbs: Array[Array] = []
var _last_hips: Vector3 = Vector3.INF
var _time: float = 0.0

@onready var _body: RisenBody = RisenBody.of(self)
@onready var _skeleton: Skeleton3D = get_skeleton()
@onready var _hips: int = _skeleton.find_bone("hips")


## For each chain: name, how many bones, pull and girth.
func _get_chains() -> Array[Array]:
	return []


## For each limb: from bone, to bone, and how thick he is there.
func _get_limbs() -> Array[Array]:
	return []


## Override to keep a joint out of something else. All in the world.
func _keep_out(joint: Vector3) -> Vector3:
	return joint


func _ready() -> void:
	for entry in _get_chains():
		_chains.append(_make_chain(entry[0], entry[1], entry[2], entry[3]))
	for entry in _get_limbs():
		_limbs.append([_skeleton.find_bone(entry[0]), _skeleton.find_bone(entry[1]), entry[2]])


func _make_chain(id: String, count: int, pull: float, girth: float) -> Chain:
	var chain: Chain = Chain.new()
	chain.pull = pull
	chain.girth = girth
	for n in count:
		chain.bones.append(_skeleton.find_bone("%s_%d" % [id, n + 1]))
	for n in range(1, count):
		chain.lengths.append(_skeleton.get_bone_rest(chain.bones[n]).origin.length())
	# Nothing tells how long the last bone is. It is about as long.
	chain.lengths.append(chain.lengths[count - 2] * 1.1)
	chain.joints.resize(count)
	chain.speeds.resize(count)
	return chain


func _process_modification_with_delta(delta: float) -> void:
	if delta <= 0.0:
		return
	_time += delta
	var world: Transform3D = _skeleton.get_global_transform_interpolated()
	var hips: Vector3 = world * _skeleton.get_bone_global_pose(_hips).origin
	var is_new: bool = not _last_hips.is_finite() or hips.distance_to(_last_hips) > _JUMP_CUT
	_last_hips = hips
	var limbs: Array[Array] = _find_limbs(world)
	var ground: Plane = _find_ground()
	for chain in _chains:
		if is_new:
			_hang(chain, world)
		_swing(chain, world, limbs, ground, minf(delta, 0.05))
		_bend(chain, world)


func _find_limbs(world: Transform3D) -> Array[Array]:
	var found: Array[Array] = []
	for limb in _limbs:
		found.append([world * _skeleton.get_bone_global_pose(limb[0]).origin, world * _skeleton.get_bone_global_pose(limb[1]).origin, limb[2]])
	return found


## The ground under him, or a plane far below while he is in the air.
func _find_ground() -> Plane:
	var player: PlayerController = _body.player
	if player == null:
		return Plane(Vector3.UP, _body.global_position.y + _OFF_GROUND)
	if not player.is_on_floor():
		return Plane(Vector3.UP, -100000.0)
	var up: Vector3 = player.get_floor_normal()
	return Plane(up, player.get_global_transform_interpolated().origin + up * _OFF_GROUND)


## Where the end of bone `n` would be if the cloth were stiff, seen from its root.
func _get_rest_way(chain: Chain, n: int, world: Transform3D) -> Vector3:
	return (world.basis * _skeleton.get_bone_global_pose(chain.bones[n]).basis.y).normalized()


func _hang(chain: Chain, world: Transform3D) -> void:
	var root: Vector3 = world * _skeleton.get_bone_global_pose(chain.bones[0]).origin
	for n in chain.bones.size():
		root += _get_rest_way(chain, n, world) * chain.lengths[n]
		chain.joints[n] = root
		chain.speeds[n] = Vector3.ZERO


func _swing(chain: Chain, world: Transform3D, limbs: Array[Array], ground: Plane, delta: float) -> void:
	var steps: int = clampi(ceili(delta / _LONGEST_STEP), 1, _MOST_STEPS)
	var step: float = delta / steps
	var top: Vector3 = world * _skeleton.get_bone_global_pose(chain.bones[0]).origin
	var rests: PackedVector3Array = PackedVector3Array()
	for n in chain.bones.size():
		rests.append(_get_rest_way(chain, n, world))
	for turn in steps:
		var above: Vector3 = top
		for n in chain.joints.size():
			var before: Vector3 = chain.joints[n]
			var speed: Vector3 = chain.speeds[n]
			# The air stands still, so cloth that is pulled along is held back by it.
			speed -= (speed - _get_gust(before)).limit_length(_MOST_WIND) * _AIR * step
			speed += Vector3.DOWN * _GRAVITY * step
			speed += (above + rests[n] * chain.lengths[n] - before) * chain.pull * step * 4.0
			var joint: Vector3 = _hold(above, before + speed * step, chain.lengths[n])
			joint = _hold(above, _push_out(joint, chain.girth, limbs, ground), chain.lengths[n])
			chain.speeds[n] = (joint - before) / step
			chain.joints[n] = joint
			above = joint


## The breeze comes in waves that run through the cloth.
func _get_gust(place: Vector3) -> Vector3:
	if breeze == Vector3.ZERO:
		return breeze
	return breeze * (0.55 + 0.45 * sin(_time * 1.9 + place.x * 3.0 + place.y * 2.2) * sin(_time * 0.7 + 1.0))


func _hold(above: Vector3, joint: Vector3, length: float) -> Vector3:
	return above + (joint - above).normalized() * length


func _push_out(joint: Vector3, girth: float, limbs: Array[Array], ground: Plane) -> Vector3:
	for limb in limbs:
		var near: Vector3 = Geometry3D.get_closest_point_to_segment(joint, limb[0], limb[1])
		var away: Vector3 = joint - near
		var room: float = limb[2] + girth
		if away.length_squared() < room * room and away != Vector3.ZERO:
			joint = near + away.normalized() * room
	joint = _keep_out(joint)
	var over: float = ground.distance_to(joint)
	if over < 0.0:
		joint -= ground.normal * over
	return joint


## Turns the bones so that each points at the joint below it.
func _bend(chain: Chain, world: Transform3D) -> void:
	var back: Basis = world.basis.orthonormalized().transposed()
	var above: Vector3 = world * _skeleton.get_bone_global_pose(chain.bones[0]).origin
	for n in chain.bones.size():
		var pose: Transform3D = _skeleton.get_bone_global_pose(chain.bones[n])
		var way: Vector3 = (back * (chain.joints[n] - above)).normalized()
		pose.basis = Basis(Quaternion(pose.basis.y.normalized(), way)) * pose.basis
		_skeleton.set_bone_global_pose(chain.bones[n], pose)
		above = chain.joints[n]
