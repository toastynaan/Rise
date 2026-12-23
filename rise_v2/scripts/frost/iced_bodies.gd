class_name IcedBodies
extends Node3D
## The crystals that grow on Frozen and Brittle enemies: a jagged foot that
## holds the statue to the floor, and spikes on its back. All in one batch.
##
## Made by IceRules when the first enemy freezes. Visual only. The ice on
## the skin is drawn by the mannequin shader.

const _CAPACITY: int = 280
const _FAR: float = 48.0
const _GROW_TIME: float = 0.16
## With One Block the ice of neighbours grows into each other.
const _BLOCK_WIDTH: float = 1.75

var horde: HordeSim

var _batch: MultiMesh


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_batch = PooledBatch.add_to(self, FrostLook.get_cluster(), FrostLook.ice(), _CAPACITY, false)


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var ice: IceRules = horde.status.ice
	var agents: HordeAgents = horde.agents
	var eye: Vector3 = camera.global_position
	var fraction: float = Engine.get_physics_interpolation_fraction()
	var wide: float = _BLOCK_WIDTH if ice.block_share > 0.0 else 1.0
	var shown: int = 0
	for i in ice.frozen:
		if shown >= _CAPACITY or i >= agents.count or agents.healths[i] <= 0.0 or not ice.is_frozen(i):
			continue
		var place: Vector3 = agents.previous_positions[i].lerp(agents.positions[i], fraction)
		if place.distance_to(eye) > _FAR:
			continue
		var size: float = horde.enemy_types[agents.type_ids[i]].body_scale
		_add(shown, place, agents.serials[i], size, agents.frosts[i], wide, 0.0)
		shown += 1
	for i in agents.count:
		if shown >= _CAPACITY or not ice.has_brittle():
			break
		if horde.is_agent_heavy(i) and ice.is_brittle(i):
			var coat: BrittleIce = ice.get_ice(i)
			var place: Vector3 = agents.previous_positions[i].lerp(agents.positions[i], fraction)
			_add(shown, place, agents.serials[i], horde.enemy_types[agents.type_ids[i]].body_scale * 1.15, agents.frosts[i], 1.0, coat.get_fill())
			shown += 1
	for enemy in Hits.get_big_enemies(horde):
		var coat: BrittleIce = ice.get_boss_ice(enemy)
		if coat != null and shown < _CAPACITY:
			_add(shown, enemy.get_global_transform_interpolated().origin, enemy.get_instance_id() % 97, enemy.body_scale * 1.15, minf(coat.age / _GROW_TIME, 1.0), 1.0, coat.get_fill())
			shown += 1
	_batch.visible_instance_count = shown


func _add(slot: int, place: Vector3, number: int, size: float, grown: float, wide: float, glow: float) -> void:
	var tall: float = size * smoothstep(0.15, 1.0, grown)
	var turn: Basis = Basis(Vector3.UP, number * 1.7)
	_batch.set_instance_transform(slot, Transform3D(turn.scaled_local(Vector3(tall * wide, tall, tall * wide)), place))
	_batch.set_instance_color(slot, FrostLook.TINT)
	_batch.set_instance_custom_data(slot, Color(fmod(number * 0.137, 1.0), glow * 0.6, 0.0, 0.0))
