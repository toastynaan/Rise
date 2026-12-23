class_name MisdirectionRule
extends AegisStep
## The rule of the Misdirection Fusion (Aegis + Void). Runs while the player
## has the "misdirection" trait. See AegisRules.
##
## When the barrier is struck, the attacker's blow also comes out of a small
## rift beside the target, and so does one from each other enemy that touches
## the player, five in all. Each is worth an answer and Corrupts. The barrier
## takes the attacker's blow in full.
##
## The target is the toughest enemy the player can see: in the camera's view,
## behind no wall, within 25 m. A dark ring lies under it.
##
##   MisdirectionRule.find(self)      null without the Fusion
##   rule.get_target()                a Foe, or null
##   rule.swing(foes, 5)              these strike the target out of rifts
##
## Class steps handled here: second_front, the blows also come out beside the
## second toughest. hand_from_nowhere, every fifteenth blow is followed by a
## giant hand. See GiantHand.

const GROUP: String = "misdirection_rule"
const SOURCE: StringName = &"misdirection"
const REACH: float = 25.0
const MOST: int = 5
const HAND_EVERY: int = 15
const _TOUCH: float = 1.7
const _LOOK_TICKS: int = 12
const _CORRUPT_TIME: float = 4.0
const _CORRUPT_SHARE: float = 0.15
const _HEAVY_WEIGHT: float = 1.0e6
const _BOSS_WEIGHT: float = 1.0e9
## The one it is now stays the target unless another is clearly tougher.
const _STAY: float = 1.3
const _TRIES: int = 5
const _EYE: Vector3 = Vector3(0.0, 1.4, 0.0)
const _WALLS: int = 1
const _HAND_WORTH: float = 6.0

var blows: RiftBlows

var _target: Foe
var _second: Foe
var _marks: Array[MeshInstance3D] = []
var _counted: int = 0


static func find(node: Node) -> MisdirectionRule:
	return node.get_tree().get_first_node_in_group(GROUP) as MisdirectionRule


func _enter_tree() -> void:
	add_to_group(GROUP)


func _on_horde_ready() -> void:
	super()
	blows = RiftBlows.of(self)
	for n in 2:
		var mark: MeshInstance3D = VoidLook.make_floor(0.45, 1.2)
		mark.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		mark.hide()
		Level.of(horde).add_child(mark)
		_marks.append(mark)


func _end() -> void:
	for mark in _marks:
		if is_instance_valid(mark):
			mark.queue_free()


func get_target() -> Foe:
	if _target == null or not _target.is_alive():
		_look()
	return _target


func _step(_delta: float) -> void:
	if Engine.get_physics_frames() % _LOOK_TICKS == 0:
		_look()
	_show_mark(_marks[0], _target)
	_show_mark(_marks[1], _second)


func _look() -> void:
	_target = _find_toughest(_target, {})
	_second = null
	if _target != null and player.traits.has(&"second_front"):
		_second = _find_toughest(_second, {_target.get_key(): true})


func _find_toughest(current: Foe, skip: Dictionary) -> Foe:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var here: Vector3 = player.global_position
	var blocked: Dictionary = skip.duplicate()
	for n in _TRIES:
		var best: Foe = _find_heaviest(camera, here, current, blocked)
		if best == null or _is_in_sight(here, best.get_position()):
			return best
		blocked[best.get_key()] = true
	return null


func _find_heaviest(camera: Camera3D, here: Vector3, current: Foe, skip: Dictionary) -> Foe:
	var kept: int = current.get_key() if current != null else 0
	var best_weight: float = 0.0
	var best_boss: BigEnemy = null
	for enemy in Hits.get_big_enemies(self):
		var key: int = -enemy.get_instance_id()
		var weight: float = _BOSS_WEIGHT + enemy.health.max_health * (_STAY if key == kept else 1.0)
		if weight > best_weight and not skip.has(key) and enemy.get_flat_distance_to(here) <= REACH and _is_in_view(camera, enemy.global_position):
			best_weight = weight
			best_boss = enemy
	if best_boss != null:
		return Foe.from_boss(best_boss)
	var agents: HordeAgents = horde.agents
	var best: int = -1
	for index in horde.query_circle(here, REACH):
		var weight: float = agents.healths[index] * (_STAY if agents.serials[index] == kept else 1.0)
		if horde.is_agent_heavy(index):
			weight += _HEAVY_WEIGHT
		if weight > best_weight and not skip.has(agents.serials[index]) and _is_in_view(camera, agents.positions[index]):
			best_weight = weight
			best = index
	return Foe.from_swarm(horde, best) if best != -1 else null


func _is_in_view(camera: Camera3D, place: Vector3) -> bool:
	return camera == null or camera.is_position_in_frustum(place + Vector3.UP)


func _is_in_sight(here: Vector3, place: Vector3) -> bool:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(here + _EYE, place + _EYE, _WALLS)
	return player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _on_struck(blow: AegisBlow) -> void:
	if blow.is_broken:
		return
	var target: Foe = get_target()
	if target == null:
		return
	var skip: Dictionary = {target.get_key(): true}
	_send(blow.place)
	if blow.striker != null:
		skip[blow.striker.get_key()] = true
	var sent: int = 1
	for foe in LightningTargets.around(self, player.global_position, _TOUCH):
		if sent < MOST and not skip.has(foe.get_key()):
			_send(foe.get_position(), 0.03 * sent)
			sent += 1


## Up to `most` of these strike at nothing, and the target feels it.
func swing(foes: Array[Foe], most: int) -> void:
	var target: Foe = get_target()
	if target == null:
		return
	var sent: int = 0
	for foe in foes:
		if sent < most and foe.is_alive() and foe.get_key() != target.get_key():
			_send(foe.get_position(), 0.04 * sent)
			sent += 1


func _send(from: Vector3, delay: float = 0.0) -> void:
	var hit: HitInfo = make_blow(SOURCE, 1.0)
	for foe: Foe in [_target, _second]:
		if foe != null and foe.is_alive():
			blows.land(foe, from, hit, delay)
	_counted += 1
	if _counted >= HAND_EVERY and player.traits.has(&"hand_from_nowhere"):
		_counted = 0
		_reach_out()


## `worth` times an answer. Corrupts.
func make_blow(source: StringName, worth: float) -> HitInfo:
	var hit: HitInfo = aegis.make_hit(source, aegis.get_answer_damage() * worth, 1.0)
	player.offense.add_status(hit, Status.Kind.CORRUPTED, _CORRUPT_TIME, _CORRUPT_SHARE)
	return hit


func _reach_out() -> void:
	var hand: GiantHand = GiantHand.new()
	hand.hit = make_blow(&"hand_from_nowhere", _HAND_WORTH)
	hand.hit.force = 11.0
	hand.hit.throws = true
	hand.radius = GiantHand.RADIUS * player.stats.get_area_multiplier()
	Level.of(horde).add_child(hand)
	hand.reach(_target.get_position(), player.global_position)


func _show_mark(mark: MeshInstance3D, foe: Foe) -> void:
	mark.visible = foe != null and foe.is_alive()
	if not mark.visible:
		return
	var size: float = 0.9 if foe.get_boss() == null else foe.get_boss().radius + 0.7
	mark.global_transform = Transform3D(Basis.from_scale(Vector3(size, 1.0, size)), foe.get_position() + Vector3.UP * 0.07)
