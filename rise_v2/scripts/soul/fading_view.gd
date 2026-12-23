class_name FadingView
extends Node3D
## The souls that hang half out of Fading enemies: a pale upper body that
## has slipped up and back out of the grey one, and sways. One batch for all
## of them, bosses too.
##
## Made by MarkRules when the first enemy fades. Visual only. The grey skin
## is in the mannequin shader.

const _CAPACITY: int = 260
const _FAR: float = 45.0
const _RISE: float = 0.62
const _BACK: float = 0.3
const _LEAN: float = 0.42
const _SLIP_TIME: float = 0.4
## The lowest value of HordeAgents.soul_looks that is Fading.
const _GREY: int = 2 << 22

var horde: HordeSim

var _batch: MultiMesh
var _time: float = 0.0


func get_count() -> int:
	return _batch.visible_instance_count


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var ghost: ShaderMaterial = SoulLook.ghost_material()
	ghost.set_shader_parameter("body", 0.13)
	ghost.set_shader_parameter("outline", 0.62)
	ghost.set_shader_parameter("fray", Vector2(0.78, 1.32))
	ghost.set_shader_parameter("near_fade", Vector2(1.8, 4.5))
	_batch = PooledBatch.add_to(self, MannequinMesh.build(MannequinSpec.UPPER_PARTS), ghost, _CAPACITY, false)


func _process(delta: float) -> void:
	_time += delta
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye: Vector3 = camera.global_position
	var agents: HordeAgents = horde.agents
	var fraction: float = Engine.get_physics_interpolation_fraction()
	var shown: int = 0
	var empties: OutOfBodyRule = OutOfBodyRule.find(self)
	for i in horde.status.marks.fading:
		if shown >= _CAPACITY:
			break
		if empties != null and i < agents.count and empties.is_empty(agents.serials[i]):
			continue
		if i >= agents.count or agents.healths[i] <= 0.0 or agents.soul_looks[i] < _GREY:
			continue
		var place: Vector3 = agents.previous_positions[i].lerp(agents.positions[i], fraction)
		if place.distance_squared_to(eye) > _FAR * _FAR:
			continue
		var out: float = minf(agents.fade_times[i] / _SLIP_TIME, 1.0)
		_add(shown, place, agents.yaws[i], horde.enemy_types[agents.type_ids[i]].body_scale, agents.serials[i], out)
		shown += 1
	for enemy in Hits.get_big_enemies(self):
		if shown < _CAPACITY and horde.status.marks.is_boss_fading(enemy):
			_add(shown, enemy.get_global_transform_interpolated().origin, enemy.get_yaw(), enemy.body_scale, enemy.get_instance_id() % 97, 1.0)
			shown += 1
	_batch.visible_instance_count = shown


func _add(slot: int, place: Vector3, yaw: float, size: float, number: int, out: float) -> void:
	var own: float = fmod(number * 0.618, 1.0) * TAU
	var sway: float = sin(_time * 2.6 + own) * 0.16
	var facing: Basis = Basis(Vector3.UP, yaw)
	var shape: Basis = facing * Basis.from_euler(Vector3(_LEAN * out + 0.08 * sin(_time * 1.9 + own), 0.0, sway)) * Basis.from_scale(Vector3.ONE * size)
	var lift: Vector3 = Vector3(0.0, _RISE + 0.07 * sin(_time * 3.1 + own), _BACK) * out * size
	_batch.set_instance_transform(slot, Transform3D(shape, place + facing * lift))
	_batch.set_instance_custom_data(slot, Color(fmod(number * 0.137, 1.0), out, _time * 3.0 + own, 0.0))
