class_name TurnLights
extends Node3D
## Lights up the enemies whose turn it is to strike: a white mark on the
## floor under each, and a glow over its raised arm. Made by One at a Time.
## Visual only.

const _CAPACITY: int = 8

var horde: HordeSim

var _marks: MultiMesh
var _bodies: MultiMesh


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var disc: TorusMesh = TorusMesh.new()
	disc.inner_radius = 0.5
	disc.outer_radius = 0.62
	disc.rings = 24
	disc.ring_segments = 4
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.85, 0.95, 1.0)
	_marks = PooledBatch.add_to(self, disc, material, _CAPACITY, false)
	var ghost: ShaderMaterial = KiLook.ghost(0.45, false)
	_bodies = PooledBatch.add_to(self, MannequinMesh.build(MannequinSpec.UPPER_PARTS), ghost, _CAPACITY, false)


func _process(_delta: float) -> void:
	var shown: int = 0
	var agents: HordeAgents = horde.agents
	for index in horde.strikes.get_winding():
		if shown >= _CAPACITY or horde.is_agent_heavy(index):
			continue
		var place: Vector3 = agents.previous_positions[index].lerp(agents.positions[index], Engine.get_physics_interpolation_fraction())
		var size: float = horde.enemy_types[agents.type_ids[index]].body_scale
		_marks.set_instance_transform(shown, Transform3D(Basis.from_scale(Vector3(size, 0.3, size)), place + Vector3.UP * 0.05))
		_bodies.set_instance_transform(shown, Transform3D(Basis(Vector3.UP, agents.yaws[index]) * Basis.from_scale(Vector3.ONE * size * 1.05), place))
		_bodies.set_instance_custom_data(shown, Color(0.3, 0.9, -1.6, 0.0))
		shown += 1
	_marks.visible_instance_count = shown
	_bodies.visible_instance_count = shown
