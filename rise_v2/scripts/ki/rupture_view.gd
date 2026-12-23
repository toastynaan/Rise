class_name RuptureView
extends Node3D
## The light in the cracks of Ruptured bodies, bosses too: one batch of
## glowing chests, laid over the real ones. Made by KiRules. Visual only.

const _CAPACITY: int = 120
const _FAR: float = 30.0
const _PARTS: Array[int] = [MannequinSpec.Part.PELVIS, MannequinSpec.Part.CHEST, MannequinSpec.Part.HEAD]

var horde: HordeSim

var _batch: MultiMesh


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = preload("res://shaders/ki_cracks.gdshader")
	_batch = PooledBatch.add_to(self, MannequinMesh.build(_PARTS), look, _CAPACITY, false)


func _process(_delta: float) -> void:
	var player: PlayerController = PlayerController.find(self)
	if player == null or not horde.is_running():
		return
	var agents: HordeAgents = horde.agents
	var fraction: float = Engine.get_physics_interpolation_fraction()
	var shown: int = 0
	for index in agents.count:
		if agents.status_flags[index] & (1 << Status.Kind.RUPTURED) == 0 or agents.healths[index] <= 0.0:
			continue
		var place: Vector3 = agents.previous_positions[index].lerp(agents.positions[index], fraction)
		if shown < _CAPACITY and place.distance_squared_to(player.global_position) < _FAR * _FAR:
			_add(shown, place, agents.yaws[index], agents.tilts[index], horde.enemy_types[agents.type_ids[index]].body_scale, agents.serials[index])
			shown += 1
	for enemy in Hits.get_big_enemies(self):
		if shown < _CAPACITY and enemy.status.has(Status.Kind.RUPTURED):
			_add(shown, enemy.get_global_transform_interpolated().origin, enemy.get_yaw(), 0.0, enemy.body_scale, enemy.get_instance_id() % 97)
			shown += 1
	_batch.visible_instance_count = shown


func _add(slot: int, place: Vector3, yaw: float, tilt: float, size: float, number: int) -> void:
	var shape: Basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt) * Basis.from_scale(Vector3(1.06, 1.004, 1.09) * size)
	_batch.set_instance_transform(slot, Transform3D(shape, place))
	_batch.set_instance_custom_data(slot, Color(fmod(number * 0.137, 1.0), 0.9, 0.0, 0.0))
