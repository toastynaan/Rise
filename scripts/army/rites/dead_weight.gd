class_name DeadWeight
extends ArmyRite
## Dead Weight, a passive. A warrior that falls keeps its grip: the
## enemies it held drag its bones along, half as fast for four seconds.

const _TIME: float = 4.0
## How far away an enemy it held can be, in meters, and how many.
const _REACH: float = 1.8
const _MAX_HELD: int = 5
const _MAX_SHOWN: int = 32
## The bones trail this far behind the enemy, in meters.
const _BEHIND: float = 0.75

var _bones: MultiMesh


func _init(owner_army: ArmySim) -> void:
	super(owner_army)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://shaders/bone_prop.gdshader")
	_bones = PooledBatch.add_to(army, _make_bones(), material, _MAX_SHOWN, true)


func on_fall(summon: Summon, _grave: Grave) -> void:
	if summon.unit != ArmySim.Unit.WARRIOR or not army.has_trait(&"dead_weight"):
		return
	var agents: HordeAgents = army.horde.agents
	# Its own blows may have pushed them out of touch, so look around.
	var left: int = _MAX_HELD
	for index in army.horde.query_circle(summon.position, _REACH):
		if left > 0 and agents.healths[index] > 0.0 and agents.body_flags[index] & HordeBodies.Flag.HELD:
			army.horde.bodies.drag(index, _TIME)
			left -= 1


func step(_delta: float) -> void:
	if not army.has_trait(&"dead_weight"):
		return
	var agents: HordeAgents = army.horde.agents
	var flags: PackedInt32Array = agents.body_flags
	var shown: int = 0
	for index in agents.count:
		if flags[index] & HordeBodies.Flag.DRAGGING == 0 or shown >= _MAX_SHOWN:
			continue
		var yaw: float = agents.yaws[index]
		var place: Vector3 = agents.positions[index] + Vector3(sin(yaw), 0.0, cos(yaw)) * _BEHIND
		# They jerk along with every step.
		var turn: Basis = Basis(Vector3.UP, yaw + 0.25 * sin(agents.walk_phases[index]))
		_bones.set_instance_transform(shown, Transform3D(turn, place))
		_bones.set_instance_color(shown, Color(1.0, 1.0, 1.0, 0.6))
		shown += 1
	_bones.visible_instance_count = shown


## A skull, a few ribs and two arms still holding on.
static func _make_bones() -> Mesh:
	var pieces: MeshPieces = MeshPieces.new()
	BoneShapes.add_skull(pieces, Vector3(0.05, 0.16, 0.1), 1.0)
	for n in 4:
		pieces.rod(Vector3(-0.2, 0.05, 0.3 + 0.1 * n), Vector3(0.0, 0.2, 0.3 + 0.1 * n), 0.02, BoneShapes.BONE)
		pieces.rod(Vector3(0.0, 0.2, 0.3 + 0.1 * n), Vector3(0.2, 0.05, 0.3 + 0.1 * n), 0.02, BoneShapes.BONE)
	pieces.bone(Vector3(-0.2, 0.1, 0.25), Vector3(-0.12, 0.25, -0.35), 0.028, BoneShapes.BONE)
	pieces.bone(Vector3(0.2, 0.1, 0.25), Vector3(0.12, 0.3, -0.35), 0.028, BoneShapes.BONE)
	pieces.bone(Vector3(0.0, 0.08, 0.2), Vector3(0.0, 0.08, 0.95), 0.03, BoneShapes.OLD_BONE)
	return pieces.commit()
