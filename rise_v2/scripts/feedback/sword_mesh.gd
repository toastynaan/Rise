class_name SwordMesh
extends RefCounted
## The sword shape used by every flying or circling blade. It is 1.25 m
## long and points along -Z, so look_at() aims it.
##
##   SwordMesh.make_steel()     a real blade (Blade Orbit)
##   SwordMesh.make_phantom()   a see-through one (Phantom Blades)
##   SwordMesh.make_dead()      a sword of the dead (Field of Swords)
##   SwordMesh.make_blood()     a sword of blood (Blood Blades)
##
## Each returns a new MeshInstance3D that shares one mesh and material.

const _TIP: float = -0.85
const _GUARD: float = 0.12
const _HALF_WIDTH: float = 0.06
const _HALF_THICKNESS: float = 0.018
const _STEEL: Color = Color(0.78, 0.83, 0.92)
const _PHANTOM_SHADER: Shader = preload("res://shaders/phantom_steel.gdshader")

static var _mesh: ArrayMesh
static var _steel: StandardMaterial3D
static var _phantom: ShaderMaterial
static var _dead: StandardMaterial3D
static var _blood: ShaderMaterial


static func make_steel() -> MeshInstance3D:
	if _steel == null:
		_steel = StandardMaterial3D.new()
		_steel.albedo_color = _STEEL
		_steel.metallic = 0.6
		_steel.roughness = 0.25
		_steel.emission_enabled = true
		_steel.emission = _STEEL
		_steel.emission_energy_multiplier = 0.35
	return _make(_steel)


## Dark iron with a violet glow, for the swords of the dead.
static func make_dead() -> MeshInstance3D:
	if _dead == null:
		_dead = StandardMaterial3D.new()
		_dead.albedo_color = Color(0.55, 0.52, 0.66)
		_dead.metallic = 0.5
		_dead.roughness = 0.3
		_dead.emission_enabled = true
		_dead.emission = Color(0.4, 0.17, 0.85)
		_dead.emission_energy_multiplier = 0.16
	return _make(_dead)


static func make_blood() -> MeshInstance3D:
	if _blood == null:
		_blood = BloodLook.liquid(0.0, 0.0, 1.6)
	return _make(_blood)


static func make_phantom() -> MeshInstance3D:
	if _phantom == null:
		_phantom = ShaderMaterial.new()
		_phantom.shader = _PHANTOM_SHADER
	return _make(_phantom)


static func _make(material: Material) -> MeshInstance3D:
	if _mesh == null:
		_mesh = _build()
	var sword: MeshInstance3D = MeshInstance3D.new()
	sword.mesh = _mesh
	sword.material_override = material
	sword.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return sword


static func _build() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The blade: a flat diamond in cross-section, narrowing near the tip.
	var shoulder: float = _TIP * 0.8
	_add_tube(tool, _GUARD, shoulder, _HALF_WIDTH, _HALF_WIDTH * 0.8, _HALF_THICKNESS)
	_add_tube(tool, shoulder, _TIP, _HALF_WIDTH * 0.8, 0.0, _HALF_THICKNESS)
	# The guard and the grip.
	_add_tube(tool, _GUARD + 0.05, _GUARD, 0.17, 0.17, 0.035)
	_add_tube(tool, 0.4, _GUARD, 0.025, 0.025, 0.025)
	tool.generate_normals()
	return tool.commit()


## Four faces between two diamonds at `from` and `to` along Z.
static func _add_tube(tool: SurfaceTool, from: float, to: float, width_from: float, width_to: float, thickness: float) -> void:
	var near: Array[Vector3] = _diamond(from, width_from, thickness)
	var far: Array[Vector3] = _diamond(to, width_to, thickness * signf(width_to))
	for n in 4:
		var next: int = (n + 1) % 4
		for corner: Vector3 in [near[n], far[n], near[next], near[next], far[n], far[next]]:
			tool.add_vertex(corner)


static func _diamond(z: float, width: float, thickness: float) -> Array[Vector3]:
	return [Vector3(width, 0.0, z), Vector3(0.0, thickness, z), Vector3(-width, 0.0, z), Vector3(0.0, -thickness, z)]
