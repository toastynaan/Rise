class_name AbyssLook
extends RefCounted
## The black heart of Heart of the Abyss: four wet lobes and two torn
## vessels, nearly black, with a red shine on their edges. Visual only.

const _DEEP: Color = Color(0.012, 0.0, 0.016)
const _BRIGHT: Color = Color(0.16, 0.0, 0.05)

## Each lobe: place, size, lean.
const _LOBES: Array[Array] = [
	[Vector3(-0.23, 0.2, 0.0), Vector3(0.6, 0.8, 0.58), 0.5],
	[Vector3(0.24, 0.16, 0.02), Vector3(0.66, 0.9, 0.6), -0.5],
	[Vector3(0.0, -0.2, 0.0), Vector3(0.66, 1.05, 0.56), 0.0],
	[Vector3(0.05, 0.02, 0.2), Vector3(0.5, 0.75, 0.4), 0.2],
]


static func make_heart() -> Node3D:
	var heart: Node3D = Node3D.new()
	var material: ShaderMaterial = BloodLook.liquid(0.035, 0.0, 1.1)
	material.set_shader_parameter("deep", _DEEP)
	material.set_shader_parameter("bright", _BRIGHT)
	for lobe in _LOBES:
		var visual: MeshInstance3D = BloodLook.make_visual(BloodLook.get_drop(), material)
		visual.position = lobe[0]
		visual.scale = lobe[1]
		visual.rotation.z = lobe[2]
		heart.add_child(visual)
	for side in [-1.0, 1.0]:
		var pipe: CylinderMesh = CylinderMesh.new()
		pipe.top_radius = 0.06
		pipe.bottom_radius = 0.12
		pipe.height = 0.5
		var visual: MeshInstance3D = BloodLook.make_visual(pipe, material)
		visual.position = Vector3(side * 0.12, 0.66, 0.0)
		visual.rotation.z = -side * 0.4
		heart.add_child(visual)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color(1.0, 0.16, 0.2)
	light.light_energy = 0.8
	light.omni_range = 5.5
	light.light_specular = 0.2
	heart.add_child(light)
	return heart
