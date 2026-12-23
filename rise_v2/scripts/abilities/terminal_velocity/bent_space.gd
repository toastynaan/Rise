class_name BentSpace
extends Node3D
## Bent Space: a Gravity Well shrunk to a black point. It holds nobody. The
## player's shots and thrown bodies that pass close swing around it and leave
## toward the toughest enemy, faster. Each is bent once. One point at a time.
##
## Made in code by the Gravity Well ability: set the values below, then add
## it to the level where it hangs over the floor.

const GROUP: StringName = &"bent_space"
const REACH: float = 5.0
const HEIGHT: float = 1.7
const _AIM_REACH: float = 24.0
const _SWING_TIME: float = 0.26
const _TURN: float = PI * 1.25
const _TIGHTEST: float = 1.1
const _FASTER: float = 1.4
const _HARDER: float = 1.3
const _BODY_SPEED: float = 26.0
const _MORE_RANGE: float = 16.0
const _MOST_SHOTS: int = 24
const _MOST_BODIES: int = 14
const _SIZE: float = 0.5


## Something on its way around the point.
class Swing:
	var shot: Node3D
	## Of a body. -1 for a shot.
	var serial: int = -1
	var angle: float
	var radius: float
	var height: float
	var turn: float
	var age: float = 0.0
	var impact: float
	var impact_radius: float
	var source: StringName


var seconds: float = 6.0
## Dealt to whoever stands under the point as it closes. May be null.
var crush_hit: HitInfo
## Shots and bodies it has sent on.
var bent_count: int = 0

var _age: float = 0.0
var _is_ending: bool = false
var _horde: HordeSim
var _swings: Array[Swing] = []
## What was bent already: shots by instance id, bodies by serial made
## negative.
var _bent: Dictionary = {}
var _ball: MeshInstance3D
var _floor: MeshInstance3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# Before shots and bodies move on, and before portals look at them.
	process_physics_priority = -20
	for old in get_tree().get_nodes_in_group(GROUP):
		old.queue_free()
	add_to_group(GROUP)
	_horde = HordeSim.find(self)
	_ball = VoidLook.make_ball(1.4)
	_ball.position.y = HEIGHT
	add_child(_ball)
	_floor = VoidLook.make_floor(0.12, 3.0)
	_floor.position.y = 0.1
	add_child(_floor)
	# It is put in its place right after it has entered the level.
	(func() -> void: VoidFx.implode(self, global_position, REACH)).call_deferred()
	Sfx.play(&"well", -3.0)


func _exit_tree() -> void:
	# The level may be going away as well: no new effects.
	_is_ending = true
	for swing in _swings:
		_let_go(swing)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= seconds and _swings.is_empty():
		_close()
		return
	if _age < seconds:
		_catch_shots()
		_catch_bodies()
	for n in range(_swings.size() - 1, -1, -1):
		if _step(_swings[n], delta):
			_swings.remove_at(n)


func _process(_delta: float) -> void:
	var room: float = ClearView.get_room(self, global_position + Vector3.UP * HEIGHT, 0.4, 1.6)
	var share: float = clampf(_age / 0.2, 0.0, 1.0) * clampf((seconds - _age) / 0.15, 0.0, 1.0)
	var size: float = _SIZE * share * (1.0 + 0.12 * sin(_age * 9.0)) * lerpf(0.3, 1.0, room)
	_ball.scale = Vector3.ONE * maxf(size, 0.01)
	_floor.scale = Vector3(REACH * share, 1.0, REACH * share) * 0.98 + Vector3.UP * 0.02
	VoidLook.set_value(_floor, &"fade", share * 0.55)


func _catch_shots() -> void:
	for node in get_tree().get_nodes_in_group(PortalShots.SHOTS):
		if _swings.size() >= _MOST_SHOTS:
			break
		var shot: Node3D = node as Node3D
		if shot == null or _bent.has(shot.get_instance_id()) or shot.is_queued_for_deletion() or not shot.is_physics_processing():
			continue
		if RiftSpots.flat_distance(shot.global_position, global_position) > REACH:
			continue
		_bent[shot.get_instance_id()] = true
		var swing: Swing = _start(shot.global_position)
		swing.shot = shot
		shot.set_physics_process(false)
		_swings.append(swing)
	_bend_arrows()


## Shards of ice and the arrows of the dead are no nodes. They turn at once.
func _bend_arrows() -> void:
	var shards: FrostShards = get_tree().get_first_node_in_group(&"frost_shards") as FrostShards
	if shards != null:
		for shard: FrostShard in shards.get_all():
			if shard.state == FrostShard.State.FLYING and _claim_small(shard, shard.position):
				shard.direction = _find_way(shard.position)
				shard.range_left += _MORE_RANGE * 0.5
				shard.speed *= _FASTER
	var army: ArmySim = ArmySim.find(self)
	if army == null or army.arrows == null:
		return
	for arrow: DeadArrows.Arrow in army.arrows.get_flying():
		if _claim_small(arrow, arrow.position):
			army.arrows.redirect(arrow, arrow.position, arrow.position + _find_way(arrow.position) * _MORE_RANGE * 0.7)


func _claim_small(shot: Object, place: Vector3) -> bool:
	if _bent.has(shot.get_instance_id()) or RiftSpots.flat_distance(place, global_position) > REACH * 0.6:
		return false
	_bent[shot.get_instance_id()] = true
	bent_count += 1
	return true


func _catch_bodies() -> void:
	var agents: HordeAgents = _horde.agents
	var room: int = _MOST_BODIES - _swings.reduce(func(sum: int, swing: Swing) -> int: return sum + int(swing.serial != -1), 0)
	for index in _horde.query_circle(global_position, REACH):
		if room <= 0:
			return
		var serial: int = agents.serials[index]
		if agents.body_flags[index] & HordeBodies.Flag.FLYING == 0 or _horde.is_agent_heavy(index) or _bent.has(-serial):
			continue
		if agents.throw_marks[index] & (ForceThrows.Mark.CARRIED | ForceThrows.Mark.WAITING):
			continue
		_bent[-serial] = true
		room -= 1
		var swing: Swing = _start(agents.positions[index])
		swing.serial = serial
		swing.impact = maxf(agents.impact_damages[index], 4.0)
		swing.impact_radius = maxf(agents.impact_radii[index], 1.0)
		swing.source = agents.impact_sources[index]
		_swings.append(swing)


func _start(place: Vector3) -> Swing:
	var swing: Swing = Swing.new()
	var out: Vector3 = RiftSpots.flat(place - global_position)
	swing.angle = atan2(out.z, out.x)
	swing.radius = maxf(out.length(), _TIGHTEST)
	swing.height = place.y - global_position.y
	swing.turn = _TURN * (1.0 if randf() < 0.5 else -1.0)
	return swing


## True when it has left.
func _step(swing: Swing, delta: float) -> bool:
	swing.age += delta
	var share: float = clampf(swing.age / _SWING_TIME, 0.0, 1.0)
	var angle: float = swing.angle + swing.turn * share * share
	var radius: float = lerpf(swing.radius, _TIGHTEST, share)
	var place: Vector3 = global_position + Vector3(cos(angle), 0.0, sin(angle)) * radius
	place.y = global_position.y + lerpf(swing.height, HEIGHT if swing.serial != -1 else swing.height, share)
	if swing.serial != -1:
		var index: int = _horde.agents.find(swing.serial)
		if index == -1:
			return true
		_horde.bodies.carry(index, place, 40.0)
	else:
		if not is_instance_valid(swing.shot) or swing.shot.is_queued_for_deletion():
			return true
		VoidFx.thread(self, swing.shot.global_position, place, 0.06)
		swing.shot.global_position = place
	if share < 1.0:
		return false
	_let_go(swing)
	return true


## Sends it at the toughest enemy.
func _let_go(swing: Swing) -> void:
	if swing.serial != -1:
		_throw(swing)
		return
	if not is_instance_valid(swing.shot) or swing.shot.is_queued_for_deletion():
		return
	var shot: Node3D = swing.shot
	shot.set_physics_process(true)
	var place: Vector3 = shot.global_position
	if not _horde.nav.is_walkable_at(place):
		place = Vector3(global_position.x, place.y, global_position.z)
	shot.call(&"pass_portal", place, _find_way(place), _MORE_RANGE)
	if shot.get(&"speed") != null:
		shot.set(&"speed", float(shot.get(&"speed")) * _FASTER)
	bent_count += 1


func _throw(swing: Swing) -> void:
	var index: int = _horde.agents.find(swing.serial)
	if index == -1:
		return
	_horde.bodies.let_go(index)
	_horde.agents.throw_marks[index] = 0
	var target: Foe = LightningTargets.toughest(self, global_position, _AIM_REACH, {swing.serial: true})
	if target == null:
		return
	var goal: Vector3 = target.get_position()
	var time: float = clampf(RiftSpots.flat_distance(goal, _horde.agents.positions[index]) / _BODY_SPEED, 0.22, 0.7)
	_horde.bodies.force.lob(index, goal, swing.impact * _HARDER, swing.impact_radius, swing.source, time)
	if not _is_ending:
		VoidFx.thread(self, global_position + Vector3.UP * HEIGHT, goal + Vector3.UP, 0.05)
	bent_count += 1


func _find_way(place: Vector3) -> Vector3:
	var target: Foe = LightningTargets.toughest(self, global_position, _AIM_REACH)
	var way: Vector3 = Vector3.FORWARD
	if target != null:
		way = RiftSpots.flat(target.get_position() - place)
	return way.normalized() if way.length_squared() > 0.01 else Vector3.FORWARD


func _close() -> void:
	if crush_hit != null:
		Hits.circle(self, global_position, REACH * 0.5, crush_hit)
	VoidFx.implode(self, global_position, REACH * 0.5)
	queue_free()
