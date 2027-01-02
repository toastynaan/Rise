class_name SpikeBurst
extends MultiMeshInstance3D
## Spikes of hard blood that shoot out of a place, stand for a moment, then break.
## Visual only.
##
##   SpikeBurst.star(self, place, 1.4)           in all directions, out of a body
##   SpikeBurst.thicket(self, ground, 1.0, 0.9)  up out of the floor: size, seconds

const _GROW_TIME: float = 0.07
const _STAR_TIME: float = 0.2
const _BREAK_TIME: float = 0.1
const _STAR_SPIKES: int = 13
const _THICKET_SPIKES: int = 8
const _MOST_PER_TICK: int = 4

static var _last_tick: int = -1
static var _shown: int = 0

var _stays: float = 0.2
var _age: float = 0.0
var _spikes: Array[Transform3D] = []
var _delays: PackedFloat32Array = PackedFloat32Array()
var _size: float = 1.0
var _has_broken: bool = false


static func star(source: Node, place: Vector3, size: float) -> void:
	if not _has_room():
		return
	var burst: SpikeBurst = SpikeBurst.new()
	burst._stays = _STAR_TIME
	burst._size = size
	for n in _STAR_SPIKES:
		# Spread evenly over a ball, a little more to the sides than up.
		var high: float = 1.0 - 2.0 * (n + 0.5) / _STAR_SPIKES
		var flat: float = sqrt(1.0 - high * high)
		var turn: float = n * 2.4 + randf_range(-0.3, 0.3)
		var out: Vector3 = Vector3(cos(turn) * flat, high * 0.8 + 0.1, sin(turn) * flat).normalized()
		burst._add(Vector3.ZERO, out, size * randf_range(0.55, 1.15), size * randf_range(0.8, 1.5), randf() * 0.03)
	Level.of(source).add_child(burst)
	burst.global_position = place


static func thicket(source: Node, place: Vector3, size: float, seconds: float) -> SpikeBurst:
	var burst: SpikeBurst = SpikeBurst.new()
	burst._stays = seconds
	burst._size = size
	burst._add(Vector3.DOWN * 0.15, Vector3(randf_range(-0.15, 0.15), 1.0, randf_range(-0.15, 0.15)).normalized(), size * 1.3, size * 1.2, 0.0)
	for n in _THICKET_SPIKES:
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (n + randf_range(-0.3, 0.3)) / _THICKET_SPIKES)
		var lean: float = randf_range(0.35, 0.95)
		burst._add(out * size * randf_range(0.12, 0.4) + Vector3.DOWN * 0.12, (Vector3.UP + out * lean).normalized(), size * randf_range(0.45, 0.95), size * randf_range(0.6, 1.05), randf_range(0.01, 0.07))
	Level.of(source).add_child(burst)
	burst.global_position = place
	return burst


static func _has_room() -> bool:
	var tick: int = Engine.get_physics_frames()
	if tick != _last_tick:
		_last_tick = tick
		_shown = 0
	_shown += 1
	return _shown <= _MOST_PER_TICK


func _add(from: Vector3, out: Vector3, tall: float, thick: float, delay: float) -> void:
	var side: Vector3 = out.cross(Vector3.UP if absf(out.y) < 0.95 else Vector3.RIGHT).normalized().rotated(out, randf() * TAU)
	_spikes.append(Transform3D(Basis(side * thick, out * tall, side.cross(out) * thick), from))
	_delays.append(delay)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material_override = BloodSpearLook.get_crystal()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = BloodCrystal.get_spike(randi())
	multimesh.instance_count = _spikes.size()
	_place(0.0)


func _process(delta: float) -> void:
	_age += delta
	_place(_age)
	if _age >= _stays and not _has_broken:
		_has_broken = true
		for n in range(0, _spikes.size(), 2):
			var tip: Vector3 = global_position + _spikes[n].origin + _spikes[n].basis.y * randf_range(0.3, 0.8)
			BloodSplash.shatter(self, tip, _spikes[n].basis.y.normalized(), 2, 0.2 * sqrt(_size))
	if _age >= _stays + _BREAK_TIME:
		queue_free()


## They shoot out a little too far and settle back. In the end they get thin.
func _place(age: float) -> void:
	var left: float = clampf((_stays + _BREAK_TIME - age) / _BREAK_TIME, 0.001, 1.0)
	set_instance_shader_parameter("heat", clampf(1.2 - age * 4.0, 0.2, 1.0))
	for n in _spikes.size():
		var share: float = clampf((age - _delays[n]) / _GROW_TIME, 0.0, 1.0)
		var out: float = maxf(1.0 - (1.0 - share) ** 3 + 0.16 * sin(share * PI), 0.001)
		var spike: Transform3D = _spikes[n]
		multimesh.set_instance_transform(n, Transform3D(Basis(spike.basis.x * left * minf(out * 2.0, 1.0), spike.basis.y * out, spike.basis.z * left * minf(out * 2.0, 1.0)), spike.origin))
