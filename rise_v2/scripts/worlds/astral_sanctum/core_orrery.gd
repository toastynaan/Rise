class_name CoreOrrery
extends Node3D
## The end of the run: an immense broken ring that stands through its island,
## with the core as a small sun in its middle and three rings that turn around
## it. When the guardian is dead the rings fall into line, and the core comes
## down to where the player can take it.
##
## Its origin is the way down. The seal itself is the kit's ExitSeal. Only for
## the eye, but for two blocks where the great ring meets the ground.

const RADIUS: float = 33.0
const _HEIGHT: float = 24.0
const _CORE_LOW: float = 2.6
const _FALL_SECONDS: float = 3.0
## Radius, thickness, depth and how fast it turns.
const _TURNING: Array[Array] = [[19.5, 1.3, 1.5, 0.10], [14.5, 1.0, 1.2, -0.17], [10.0, 0.8, 1.0, 0.27]]

var _rings: Array[Node3D] = []
var _axes: Array[Vector3] = []
var _core: Node3D
var _run: RunDirector
var _is_open: bool = false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var missing: Array[int] = [7, 8, 9, 20, 27, 28]
	_add(self, AstralShapes.make_ring(RADIUS, 3.6, 4.4, 52, missing), AstralLook.get_bright_marble(), Vector3.UP * _HEIGHT)
	_add(self, AstralShapes.make_band(RADIUS - 2.0, 0.34, 4.9, 96, [13, 14, 15, 16, 50, 51, 52]), AstralLook.get_gold(), Vector3.UP * _HEIGHT)
	for n in _TURNING.size():
		_add_turning(n)
	_add_core()
	_add_feet()
	var beam: LightBeam = LightBeam.make(AstralLook.GOLD)
	add_child(beam)
	_connect.call_deferred()


func _process(delta: float) -> void:
	var pace: float = delta * RuleShifts.world_pace
	for n in _rings.size():
		if not _is_open:
			_rings[n].rotate(_axes[n], _TURNING[n][3] * pace)
	_core.rotate_y(pace * 0.4)
	if not _is_open and _run != null and _run.is_exit_open():
		_open()


func _connect() -> void:
	_run = RunDirector.find(self)


## The rings fall into line and the core comes down.
func _open() -> void:
	_is_open = true
	var tween: Tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	for ring in _rings:
		tween.tween_property(ring, "quaternion", Quaternion.IDENTITY, _FALL_SECONDS)
	tween.tween_property(_core, "position:y", _CORE_LOW, _FALL_SECONDS)
	tween.tween_property(_core, "scale", Vector3.ONE * 0.5, _FALL_SECONDS)
	GameEvents.camera_shake_requested.emit(0.5)
	Sfx.play(&"level_up")


func _add_turning(n: int) -> void:
	var size: Array = _TURNING[n]
	var pivot: Node3D = Node3D.new()
	pivot.position = Vector3.UP * _HEIGHT
	pivot.rotation = Vector3(0.9 * n + 0.5, 0.7 * n, 0.3)
	add_child(pivot)
	_add(pivot, AstralShapes.make_ring(size[0], size[1], size[2], 30 - n * 5, [3 + n]), AstralLook.get_bright_marble(), Vector3.ZERO)
	_add(pivot, AstralShapes.make_band(size[0] - size[1] * 0.6, 0.16, size[2] * 1.15, 48), AstralLook.get_gold(), Vector3.ZERO)
	# A planet that rides on the ring.
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 1.5 - n * 0.3
	ball.height = ball.radius * 2.0
	ball.radial_segments = 14
	ball.rings = 7
	var colors: Array[Color] = [Color(0.36, 0.50, 0.92), Color(0.86, 0.46, 0.62), Color(0.42, 0.86, 0.84)]
	_add(pivot, ball, AstralLook.get_glow(colors[n], 0.35), Vector3(cos(2.0 + n * 1.7), sin(2.0 + n * 1.7), 0.0) * size[0])
	_rings.append(pivot)
	_axes.append(Vector3(0.3 + n * 0.4, 1.0 - n * 0.35, 0.25).normalized())


func _add_core() -> void:
	_core = Node3D.new()
	_core.position = Vector3.UP * _HEIGHT
	add_child(_core)
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 4.2
	ball.height = 8.4
	ball.radial_segments = 32
	ball.rings = 16
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = preload("res://shaders/astral_core.gdshader")
	_add(_core, ball, look, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color(1.0, 0.80, 0.50)
	light.light_energy = 5.0
	light.omni_range = 46.0
	_core.add_child(light)


func _add_feet() -> void:
	var out: float = sqrt(RADIUS * RADIUS - _HEIGHT * _HEIGHT)
	for side: float in [-1.0, 1.0]:
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(4.6, 16.0, 4.6)
		var collider: CollisionShape3D = CollisionShape3D.new()
		collider.shape = box
		collider.rotation.z = -side * 0.62
		var body: StaticBody3D = StaticBody3D.new()
		body.position = Vector3(side * (out + 1.2), 2.0, 0.0)
		body.add_child(collider)
		add_child(body)


func _add(parent: Node3D, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	parent.add_child(part)
	return part
