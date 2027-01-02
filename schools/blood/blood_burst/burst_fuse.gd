class_name BloodBurstFuse
extends Node3D
## The moment before a Blood Burst: the blood inside an enemy boils up. Boils swell out
## of its body, faster and faster, and blood squirts from between them. It goes with the
## enemy, and stays where the enemy falls.
##
## Made in code by blood_burst.gd: set the values and call light(). When the time is up
## it calls `on_end` with the fuse, and is gone.

## Where the boils are on a body of normal size, and how big each gets, in meters.
const _BOILS: Array[Vector4] = [
	Vector4(0.14, 1.28, 0.1, 0.34), Vector4(-0.17, 1.12, 0.06, 0.3), Vector4(0.05, 0.92, -0.14, 0.36),
	Vector4(-0.08, 1.42, -0.06, 0.26), Vector4(0.18, 0.82, 0.02, 0.24), Vector4(-0.12, 0.84, 0.13, 0.28)]
## Seconds between two squirts at first, and just before it bursts.
const _GAPS: Vector2 = Vector2(0.07, 0.016)

static var _material: ShaderMaterial

var prey: Prey
var seconds: float = 0.35
var on_end: Callable
## What the enemy was when it was lit. A dead one no longer tells.
var size: float = 1.0
var is_tough: bool = false

var _age: float = 0.0
var _next_squirt: float = 0.0
var _boils: Array[MeshInstance3D] = []


func light(source: Node) -> void:
	size = prey.get_size()
	is_tough = prey.is_tough()
	Level.of(source).add_child(self)
	global_position = prey.get_place()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _material == null:
		_material = BloodLook.liquid(0.05, 0.0, 0.7)
	rotation.y = randf() * TAU
	for n in _BOILS.size():
		var boil: MeshInstance3D = BloodLook.make_visual(BloodLook.get_drop(), _material)
		boil.position = Vector3(_BOILS[n].x, _BOILS[n].y, _BOILS[n].z) * size
		boil.scale = Vector3.ONE * 0.001
		add_child(boil)
		_boils.append(boil)


func _physics_process(delta: float) -> void:
	_age += delta
	global_position = prey.get_place()
	if _age < seconds:
		_squirt(_age / seconds)
		return
	if on_end.is_valid():
		on_end.call(self)
	queue_free()


## They come up one after another, and the last moment is the fastest.
func _process(_delta: float) -> void:
	var share: float = clampf(_age / seconds, 0.0, 1.0)
	for n in _boils.size():
		var grown: float = clampf(share * 1.35 - 0.07 * n, 0.0, 1.0)
		var shake: float = 1.0 + 0.12 * sin(_age * 55.0 + n * 2.0) * share
		_boils[n].scale = Vector3.ONE * maxf(_BOILS[n].w * size * grown * grown * shake, 0.001)


func _squirt(share: float) -> void:
	var shed: BloodShed = BloodShed.of(self)
	while _next_squirt <= _age:
		_next_squirt += lerpf(_GAPS.x, _GAPS.y, share)
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		var place: Vector3 = global_position + (out * 0.25 + Vector3.UP * randf_range(0.7, 1.4)) * size
		shed.strings.add(place, out * randf_range(1.5, 4.0) * (0.5 + share) + Vector3.UP * randf_range(0.5, 3.0), randf_range(0.025, 0.045) * size)
