class_name KindledCloak
extends SkeletonModifier3D
## Lets the cloak of the Kindled hang and fly. It is made of chains of bones:
## three behind, one in front, one on each arm and six in the robe. Their joints
## fall, drag through the air, and are pushed aside by his limbs and by the ground.
##
## A child of his Skeleton3D, named "Cloak", after everything else. The bones are
## made by art_source/the_kindled/cloak_bones.py.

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


## Name, bones, pull and girth.
const _CHAINS: Array[Array] = [
	["cape_m", 3, 9.0, 0.05], ["cape_l", 3, 13.0, 0.04], ["cape_r", 3, 13.0, 0.04],
	["apron", 2, 26.0, 0.10],
	["wing_l", 2, 7.0, 0.02], ["wing_r", 2, 7.0, 0.02],
	["robe_fl", 2, 24.0, 0.035], ["robe_fr", 2, 24.0, 0.035], ["robe_sl", 2, 30.0, 0.03], ["robe_sr", 2, 30.0, 0.03],
	["robe_bl", 2, 22.0, 0.035], ["robe_br", 2, 22.0, 0.035],
]
## From bone to bone, and how thick he is there: legs, forearms and back.
const _LIMBS: Array[Array] = [
	["thigh.L", "shin.L", 0.085], ["thigh.R", "shin.R", 0.085], ["shin.L", "foot.L", 0.062], ["shin.R", "foot.R", 0.062], ["hips", "chest", 0.125],
	["forearm.L", "hand.L", 0.05], ["forearm.R", "hand.R", 0.05],
]
const _GRAVITY: float = 15.0
## How fast cloth loses its speed against the air, per second.
const _AIR: float = 5.2
## Faster than this the air does not push it any further, in m/s.
const _MOST_WIND: float = 11.0
const _JUMP_CUT: float = 2.5
const _LONGEST_STEP: float = 0.012
const _MOST_STEPS: int = 4
const _OFF_GROUND: float = 0.03

var _chains: Array[Chain] = []
var _limbs: Array[Array] = []
var _last_hips: Vector3 = Vector3.INF
var _last_time: float = 0.0

@onready var _body: RisenBody = RisenBody.of(self)
@onready var _skeleton: Skeleton3D = get_skeleton()
@onready var _hips: int = _skeleton.find_bone("hips")


func _ready() -> void:
	for entry in _CHAINS:
		var chain: Chain = Chain.new()
		chain.pull = entry[2]
		chain.girth = entry[3]
		for n in int(entry[1]):
			chain.bones.append(_skeleton.find_bone("%s_%d" % [entry[0], n + 1]))
		for n in chain.bones.size():
			if n + 1 < chain.bones.size():
				chain.lengths.append(_skeleton.get_bone_rest(chain.bones[n + 1]).origin.length())
			else:
				# Nothing tells how long the last bone is. It is about as long.
				chain.lengths.append(chain.lengths[n - 1] * 1.1)
		chain.joints.resize(chain.bones.size())
		chain.speeds.resize(chain.bones.size())
		_chains.append(chain)
	for entry in _LIMBS:
		_limbs.append([_skeleton.find_bone(entry[0]), _skeleton.find_bone(entry[1]), entry[2]])


func _process_modification_with_delta(delta: float) -> void:
	if delta <= 0.0:
		return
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


## Where the end of bone `n` would be if the cloth were stiff, seen from `root`.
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
			speed -= speed.limit_length(_MOST_WIND) * _AIR * step
			speed += Vector3.DOWN * _GRAVITY * step
			speed += (above + rests[n] * chain.lengths[n] - before) * chain.pull * step * 4.0
			var joint: Vector3 = _hold(above, before + speed * step, chain.lengths[n])
			joint = _hold(above, _push_out(joint, chain.girth, limbs, ground), chain.lengths[n])
			chain.speeds[n] = (joint - before) / step
			chain.joints[n] = joint
			above = joint


func _hold(above: Vector3, joint: Vector3, length: float) -> Vector3:
	return above + (joint - above).normalized() * length


func _push_out(joint: Vector3, girth: float, limbs: Array[Array], ground: Plane) -> Vector3:
	for limb in limbs:
		var near: Vector3 = Geometry3D.get_closest_point_to_segment(joint, limb[0], limb[1])
		var away: Vector3 = joint - near
		var room: float = limb[2] + girth
		if away.length_squared() < room * room and away != Vector3.ZERO:
			joint = near + away.normalized() * room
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
