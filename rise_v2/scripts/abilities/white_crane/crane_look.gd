class_name CraneLook
extends RefCounted
## The shapes of a crane of ice: one wing, and the body with its long neck.
## Used by SnowCrane and by the wings the player has in flight. Visual only.
##
## A wing grows from its root toward +X and is 1 m long. Mirror it with a
## negative X scale for the left side. The body looks along -Z.

const _FEATHERS: int = 9

static var _wing: ArrayMesh
static var _body: ArrayMesh
static var _ice: ShaderMaterial


static func make_wing() -> MeshInstance3D:
	if _wing == null:
		var parts: Array[Array] = [[Vector3.ZERO, Vector3(1.0, 0.12, -0.12).normalized(), 0.05, 0.75]]
		for n in _FEATHERS:
			var share: float = float(n) / (_FEATHERS - 1)
			var root: Vector3 = Vector3(0.08 + share * 0.52, 0.03 + share * 0.05, 0.0)
			# The last feathers point outward, the first ones back.
			var way: Vector3 = Vector3(lerpf(0.15, 1.0, share * share), 0.0, lerpf(1.0, 0.15, share)).normalized()
			parts.append([root, way, 0.05, lerpf(0.36, 0.52, share)])
		_wing = FrostLook.make_crystals(parts)
	return _show(_wing)


static func make_body() -> MeshInstance3D:
	if _body == null:
		_body = FrostLook.make_crystals([
			[Vector3(0.0, 0.0, 0.3), Vector3.FORWARD, 0.13, 0.75],
			[Vector3(0.0, 0.02, -0.25), Vector3(0.0, 0.25, -1.0).normalized(), 0.05, 0.6],
			[Vector3(0.0, 0.15, -0.76), Vector3(0.0, -0.1, -1.0).normalized(), 0.05, 0.36],
			[Vector3(-0.05, 0.0, 0.25), Vector3(-0.15, -0.05, 1.0).normalized(), 0.05, 0.5],
			[Vector3(0.05, 0.0, 0.25), Vector3(0.15, -0.05, 1.0).normalized(), 0.05, 0.5],
			[Vector3(0.0, -0.08, 0.2), Vector3(0.0, -0.12, 1.0).normalized(), 0.025, 0.8],
		] as Array[Array])
	return _show(_body)


static func _show(mesh: ArrayMesh) -> MeshInstance3D:
	if _ice == null:
		_ice = FrostLook.ice_single(2.2)
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = _ice
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return visual
