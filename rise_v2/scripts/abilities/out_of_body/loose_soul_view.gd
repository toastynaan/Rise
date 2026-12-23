class_name LooseSoulView
extends Node3D
## Draws the souls that are out of their bodies: a pale body that flies on
## its back, with a cord to the one it left. One batch for all of them.
## Made by OutOfBodyRule. Visual only.

const _LIFT: float = 0.35
const _LEAN: float = 0.95
const _CORD: float = 0.09

var rule: OutOfBodyRule

var _batch: MultiMesh
var _time: float = 0.0


func get_count() -> int:
	return _batch.visible_instance_count


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var ghost: ShaderMaterial = SoulLook.ghost_material()
	ghost.set_shader_parameter("body", 0.24)
	ghost.set_shader_parameter("outline", 0.85)
	ghost.set_shader_parameter("fray", Vector2(-0.1, 0.6))
	ghost.set_shader_parameter("leg_swing", 0.4)
	ghost.set_shader_parameter("near_fade", Vector2(2.0, 5.0))
	_batch = PooledBatch.add_to(self, MannequinMesh.build(MannequinSpec.ALL_PARTS), ghost, OutOfBodyRule.MOST, false)


func _physics_process(_delta: float) -> void:
	for soul in rule.souls:
		if soul.foe.is_alive():
			var up: Vector3 = Vector3.UP * OutOfBodyRule.CHEST * soul.size
			SoulThreads.of(self).draw(soul.foe.get_key() * 7 + 3, soul.foe.get_position() + up, soul.place + up, _CORD)


func _process(delta: float) -> void:
	_time += delta
	var fraction: float = Engine.get_physics_interpolation_fraction()
	var shown: int = 0
	for soul in rule.souls:
		if shown >= OutOfBodyRule.MOST:
			break
		var number: int = absi(soul.foe.get_key())
		var place: Vector3 = soul.before.lerp(soul.place, fraction)
		# It faces the one who struck it, and trails behind its own back.
		var way: Vector3 = RiftSpots.flat(soul.place - soul.before)
		if way.length() < 0.02:
			way = soul.way
		if soul.leg == LooseSoul.Leg.HOME:
			way = -way
		var facing: Basis = Basis.looking_at(-way.normalized(), Vector3.UP)
		var lean: float = _LEAN * clampf((soul.place - soul.before).length() / 0.12, 0.25, 1.0)
		var shape: Basis = facing * Basis(Vector3.RIGHT, lean) * Basis.from_scale(Vector3.ONE * soul.size)
		var bob: float = _LIFT + 0.08 * sin(_time * 4.0 + number)
		_batch.set_instance_transform(shown, Transform3D(shape, place + Vector3.UP * bob * soul.size))
		_batch.set_instance_custom_data(shown, Color(fmod(number * 0.137, 1.0), minf(soul.age * 8.0, 1.0), _time * 9.0 + number, 0.0))
		shown += 1
	_batch.visible_instance_count = shown
