class_name SoulShard
extends BoltShot
## One shard of Soul Shards. A BoltShot in the shape of a crystal that can
## fly on after a kill and stick in a tough enemy.

const _SEEK_REACH: float = 10.0

## A shard that kills flies on to one more, once.
var seeks: bool = false
## How many in one tough enemy tear out together. 0 is never.
var sticks: int = 0
var tear_share: float = 0.0


func _burst() -> void:
	var near: PackedInt32Array = _horde.query_circle(global_position, burst_radius)
	var tough: Foe = _find_tough(near) if sticks > 0 else null
	super()
	SoulFx.ring(self, global_position + Vector3.DOWN * 0.9, burst_radius * 1.2)
	if tough != null and tough.is_alive():
		StuckShards.of(self).stick(tough, _hit, sticks, tear_share)
		bursts = 1
		return
	if not seeks:
		return
	for index in near:
		if _horde.agents.healths[index] <= 0.0:
			_fly_on()
			return


func _find_tough(near: PackedInt32Array) -> Foe:
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(global_position) <= burst_radius + enemy.radius:
			return Foe.from_boss(enemy)
	for index in near:
		if _horde.is_agent_heavy(index):
			return Foe.from_swarm(_horde, index)
	return null


func _fly_on() -> void:
	var marks: MarkRules = _horde.status.marks
	var best: int = -1
	var best_score: float = INF
	for index in _horde.query_circle(global_position, _SEEK_REACH):
		var score: float = RiftSpots.flat_distance(_horde.agents.positions[index], global_position)
		if marks.is_fading(index):
			score -= _SEEK_REACH
		if _horde.agents.healths[index] > 0.0 and score < best_score:
			best_score = score
			best = index
	if best == -1:
		return
	seeks = false
	bursts += 1
	var way: Vector3 = RiftSpots.flat(_horde.agents.positions[best] - global_position)
	if way.length_squared() > 0.01:
		rotate_y(_direction.signed_angle_to(way.normalized(), Vector3.UP))
		_direction = way.normalized()
	max_distance = maxf(max_distance, _travelled + _SEEK_REACH + 2.0)


func _add_visual() -> void:
	var size: float = 1.0 + burst_radius * 0.55
	var crystal: MeshInstance3D = SoulLook.show(SoulLook.shard(), _get_crystal_look())
	crystal.scale = Vector3(0.95, 0.95, 1.05) * size
	add_child(crystal)
	var tail: MeshInstance3D = SoulLook.show(SoulLook.wisp(), _get_tail_look())
	tail.scale = Vector3(0.55, 0.55, 1.7) * size
	add_child(tail)
	basis = Basis.looking_at(_direction, Vector3.UP)


static var _crystal_look: StandardMaterial3D
static var _tail_look: ShaderMaterial


static func _get_crystal_look() -> StandardMaterial3D:
	if _crystal_look == null:
		_crystal_look = StandardMaterial3D.new()
		_crystal_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_crystal_look.albedo_color = Color(0.6, 1.0, 0.82)
	return _crystal_look


## A wisp without a batch: it has no colour of its own to read.
static func _get_tail_look() -> ShaderMaterial:
	if _tail_look == null:
		_tail_look = SoulLook.ghost_material(true)
		_tail_look.set_shader_parameter("body", 0.26)
		_tail_look.set_shader_parameter("outline", 0.1)
		_tail_look.set_shader_parameter("fray", Vector2(-3.0, -2.0))
		_tail_look.set_shader_parameter("single_strength", 0.7)
	return _tail_look
