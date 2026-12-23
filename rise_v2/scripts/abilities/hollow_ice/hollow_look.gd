class_name HollowLook
extends RefCounted
## The ice of the Hollow Ice Fusion: the empty shell of the player, a crown for
## the largest one, and empty suits of armor. Visual only.
##
##   HollowLook.shell()    a node to put on the floor, facing -Z
##   HollowLook.suit()     one mesh, 1.9 m tall, arms held out toward -Z

const _DEEP: Color = Color(0.16, 0.5, 0.78)
const _PALE: Color = Color(0.86, 0.97, 1.0)

static var _suit: ArrayMesh
static var _crown: ArrayMesh
static var _ice: ShaderMaterial


static func shell(size: float = 1.0, is_crowned: bool = false) -> Node3D:
	var root: Node3D = Node3D.new()
	var body: MeshInstance3D = AegisLook.body(0.62)
	tint(body)
	root.add_child(body)
	root.add_child(SoulLook.show(FrostLook.get_cluster(), _get_ice()))
	if is_crowned:
		root.add_child(SoulLook.show(_get_crown(), _get_ice()))
	root.scale = Vector3.ONE * size
	return root


## Turns a body of light into one of ice.
static func tint(body: MeshInstance3D) -> void:
	var look: ShaderMaterial = body.material_override
	look.set_shader_parameter("deep", _DEEP)
	look.set_shader_parameter("pale", _PALE)
	look.set_shader_parameter("body", 0.62)
	look.set_shader_parameter("outline", 1.1)


static func suit() -> ArrayMesh:
	if _suit != null:
		return _suit
	var parts: Array[Array] = []
	for side: float in [-1.0, 1.0]:
		var out: Vector3 = Vector3(side, 0.0, 0.0)
		parts.append([out * 0.15, Vector3.UP, 0.13, 0.62])
		parts.append([out * 0.15 + Vector3.UP * 0.5, (Vector3.UP + out * 0.05).normalized(), 0.15, 0.5])
		parts.append([out * 0.1 + Vector3.UP * 0.92, (Vector3.UP + out * 0.35).normalized(), 0.22, 0.62])
		# Pauldrons, and arms that reach for whoever comes.
		parts.append([out * 0.24 + Vector3.UP * 1.36, (out + Vector3.UP * 0.7).normalized(), 0.17, 0.42])
		parts.append([out * 0.36 + Vector3.UP * 1.38, Vector3(-side * 0.25, -0.15, -1.0).normalized(), 0.1, 0.72])
		# Horns of the helm.
		parts.append([out * 0.1 + Vector3.UP * 1.72, (out * 0.5 + Vector3.UP).normalized(), 0.05, 0.34])
	parts.append([Vector3.UP * 0.86, Vector3.UP, 0.25, 0.68])
	parts.append([Vector3.UP * 1.46, Vector3.UP, 0.15, 0.4])
	parts.append([Vector3(0.0, 1.5, -0.08), Vector3(0.0, -0.4, -1.0).normalized(), 0.09, 0.2])
	_suit = FrostLook.make_crystals(parts)
	return _suit


static func _get_crown() -> ArrayMesh:
	if _crown == null:
		var parts: Array[Array] = []
		for n in 7:
			var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / 7.0)
			parts.append([way * 0.15 + Vector3.UP * 1.72, (Vector3.UP + way * 0.35).normalized(), 0.045, 0.34 if n % 2 == 0 else 0.24])
		_crown = FrostLook.make_crystals(parts)
	return _crown


static func _get_ice() -> ShaderMaterial:
	if _ice == null:
		_ice = FrostLook.ice_single()
	return _ice
