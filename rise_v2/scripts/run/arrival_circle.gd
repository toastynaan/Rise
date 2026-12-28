class_name ArrivalCircle
extends CoreAltar
## The broken teleport circle the player wakes up in. It does the same as the
## core of the old floors: it gives the first power and starts the raid. The
## player does not have to walk anywhere, because they stand in it.

const _RADIUS: float = 6.0
const _STONES: int = 9
## This one is gone: it would stand between the camera and the player.
const _MISSING: int = 2
## The flash of the teleport fades before the question comes.
const _WAIT_SECONDS: float = 1.2

var _waited: float = 0.0


func _ready() -> void:
	touch_radius = _RADIUS + 2.0
	super()


func _process(_delta: float) -> void:
	_light.light_energy = 1.6 + 0.4 * sin(Time.get_ticks_msec() * 0.003)


func _physics_process(delta: float) -> void:
	if _waited == 0.0 and _player != null:
		BlastRing.spawn(Level.of(self), global_position, _RADIUS, color)
	_waited += delta
	if _waited >= _WAIT_SECONDS:
		super(delta)


func _build() -> void:
	super()
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = _RADIUS - 0.35
	ring.outer_radius = _RADIUS
	ring.material = _material
	_orb.mesh = ring
	_orb.position = Vector3.UP * 0.02
	_orb.scale.y = 0.15
	for n in _STONES:
		if n == _MISSING:
			continue
		var angle: float = TAU * n / _STONES
		var stone: MeshInstance3D = MeshInstance3D.new()
		var size: Vector3 = Vector3(1.15, 2.2 + 1.7 * absf(sin(n * 2.3)), 0.9)
		stone.mesh = RuinShapes.make_stone(size)
		stone.material_override = ForestLook.get_rock()
		stone.position = Vector3(cos(angle), 0.0, sin(angle)) * (_RADIUS + 1.0)
		stone.rotation = Vector3(0.12 * sin(n * 1.7), -angle, 0.2 * cos(n * 2.9))
		add_child(stone)
