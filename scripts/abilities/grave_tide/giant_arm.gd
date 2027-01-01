class_name GiantArm
extends Node3D
## One arm of a giant that lies under the floor. It breaks out, closes its
## hand on a group, lifts it, slams it down on a target and sinks.
##
## Made in code by the Arm of the Buried Giant ability: set the values
## below, then add it to the level where the arm breaks through. It frees
## itself when done. GiantArmBones is what it looks like.

enum Step { RUMBLE, RISE, REACH, GRAB, LIFT, SLAM, REST, SINK }

const _TIMES: Array[float] = [0.5, 0.42, 0.34, 0.16, 0.5, 0.17, 0.4, 0.7]
const _LOW: Vector3 = Vector3(0.0, -1.5, 0.0)
## How high the hand rises, and how high it lifts its fistful.
const _TOP: float = 7.4
const _LIFT_TOP: float = 6.6
## The hand closes this high above the floor, and the fist lands so high.
const _GRAB_HEIGHT: float = 1.0
const _FIST_HEIGHT: float = 0.7
const _SINK_DEPTH: float = 9.5
const _GRAB_RADIUS: float = 2.7
const _GRAB_SHARE: float = 0.3
const _CARRY_SPEED: float = 45.0
## Bodies follow the hand upward this many seconds late, so they aim at
## where it will be.
const _CARRY_LEAD: float = 0.16
const _WALL_FORCE: float = 24.0
## It follows the crowd while its hand is open, and the target while it
## holds its fistful: how often it looks, how fast it follows, and how near
## and far it can reach.
const _LOOK_TICKS: int = 6
const _FOLLOW_SPEED: float = 14.0
const _FOLLOW_RANGE: float = 5.0
const _NEAR: float = 1.6
const _FAR: float = 7.6
const _RUMBLE_EVERY: float = 0.07

var army: ArmySim
## Where the group stands, and where the fist comes down. It keeps looking
## for both.
var group: Vector3
var target: Vector3
## The most light enemies it can hold.
var capacity: int = 9
var radius: float = 3.2
## Each body in the fist adds this share of the damage.
var body_share: float = 0.12
var hit: HitInfo

var _step: Step = Step.RUMBLE
var _age: float = 0.0
var _rumble: float = 0.0
var _tick: int = 0
var _group_goal: Vector3
var _target_goal: Vector3
var _held: Array[int] = []
var _old_palm: Vector3
var _bones: GiantArmBones


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_bones = GiantArmBones.new()
	_bones.visible = false
	_group_goal = group
	_target_goal = target
	add_child(_bones)
	GraveFlash.spawn(Level.of(army), global_position, 2.4, 0.7)
	Sfx.play(&"well", -4.0)


func _physics_process(delta: float) -> void:
	_age += delta
	_tick += 1
	_follow(delta)
	var share: float = minf(_age / _TIMES[_step], 1.0)
	_move(share, delta)
	if not _held.is_empty() and _step in [Step.GRAB, Step.LIFT]:
		_carry()
	if share >= 1.0:
		_age = 0.0
		if _step == Step.SINK:
			queue_free()
			return
		_step = (_step + 1) as Step
		_begin()


func _follow(delta: float) -> void:
	var is_looking: bool = _tick % _LOOK_TICKS == 0
	if _step < Step.GRAB:
		if is_looking:
			_group_goal = _clamp_reach(Targeting.densest(self, group, _FOLLOW_RANGE, _GRAB_RADIUS), _group_goal)
		group = group.move_toward(_group_goal, _FOLLOW_SPEED * delta)
	elif _step == Step.LIFT:
		if is_looking:
			_target_goal = _clamp_reach(FallingSky.find_target(self, global_position, _FAR + 1.0, _NEAR), _target_goal)
		target = target.move_toward(_target_goal, _FOLLOW_SPEED * delta)


## Keeps a place within the arm's reach. `old` stands in for none.
func _clamp_reach(place: Vector3, old: Vector3) -> Vector3:
	if not Targeting.found(place):
		return old
	var way: Vector3 = place - global_position
	way.y = 0.0
	if way.length_squared() < 0.01:
		return old
	var result: Vector3 = global_position + way.normalized() * clampf(way.length(), _NEAR, _FAR)
	if not army.horde.nav.is_walkable_at(result):
		return old
	result.y = army.horde.nav.height_at(result)
	return result


func _move(share: float, delta: float) -> void:
	var over_group: Vector3 = _to_arm(group, _GRAB_HEIGHT)
	var on_target: Vector3 = _to_arm(target, _FIST_HEIGHT)
	match _step:
		Step.RUMBLE:
			_rumble -= delta
			if _rumble <= 0.0:
				_rumble = _RUMBLE_EVERY
				army.bones.dirt(global_position, 4, 2.0 + 3.0 * share, 1.1)
		Step.RISE:
			var top: Vector3 = Vector3(-over_group.x * 0.25, _TOP, -over_group.z * 0.25)
			_show(_LOW.lerp(top, ease(share, 0.35)), 0.15, over_group)
		Step.REACH:
			var top: Vector3 = Vector3(-over_group.x * 0.25, _TOP, -over_group.z * 0.25)
			_show(_arc(top, over_group, ease(share, 2.4), 0.6), 0.0, over_group)
		Step.GRAB:
			_show(over_group, share, over_group)
		Step.LIFT:
			var middle: Vector3 = (over_group + on_target) * 0.35
			middle.y = _LIFT_TOP
			_show(over_group.lerp(middle, ease(share, -1.8)), 1.0, middle)
		Step.SLAM:
			var middle: Vector3 = (over_group + on_target) * 0.35
			middle.y = _LIFT_TOP
			_show(_arc(middle, on_target, share * share, 0.5), 1.0, on_target)
		Step.REST:
			_show(on_target, 1.0, on_target)
		Step.SINK:
			_show(on_target, 1.0, on_target)
			_bones.position.y = -_SINK_DEPTH * share * share
			_rumble -= delta
			if _rumble <= 0.0:
				_rumble = _RUMBLE_EVERY * 1.5
				army.bones.dirt(global_position, 3, 2.5, 0.9)


## What happens as a step starts.
func _begin() -> void:
	var level: Node = Level.of(army)
	match _step:
		Step.RISE:
			_bones.visible = true
			army.bones.dirt(global_position, 34, 9.0, 1.2)
			army.sprouts.spears(global_position, 1.5, 9, 1.1, 1.6)
			GraveFlash.spawn(level, global_position, 3.4, 1.2)
			DustClouds.puff(self, global_position + Vector3.UP * 0.3, 1.8)
			Destruction.blast(get_tree(), global_position, 1.6, _WALL_FORCE)
			GameEvents.camera_shake_requested.emit(0.45)
			Sfx.play(&"blast", -6.0)
		Step.GRAB:
			_grab()
		Step.LIFT:
			DustClouds.puff(self, group + Vector3.UP * 0.3, 1.2)
		Step.SLAM:
			# They fall on the arc that ends under the fist.
			army.horde.bodies.force.lob_group(_held, target, radius * 0.45, hit.damage * body_share, hit.source, _TIMES[Step.SLAM])
		Step.REST:
			_slam(level)


## Closes the hand. The rest of the group is only bruised.
func _grab() -> void:
	var bruise: HitInfo = HitInfo.new()
	bruise.damage = hit.damage * _GRAB_SHARE
	bruise.force = 3.0
	bruise.school = hit.school
	bruise.source = hit.source
	Hits.circle(army, group, _GRAB_RADIUS * 0.7, bruise)
	_old_palm = global_position + _bones.get_palm()
	_held = army.horde.bodies.force.pick_light(group, _GRAB_RADIUS, capacity)
	army.bones.dirt(group, 10, 4.0, 1.6)
	GameEvents.camera_shake_requested.emit(0.2)
	Sfx.play(&"grasp")


## Keeps the bodies in the fist, heaped around its palm.
func _carry() -> void:
	var horde: HordeSim = army.horde
	var palm: Vector3 = global_position + _bones.get_palm()
	var climb: float = maxf(palm.y - _old_palm.y, 0.0) * Engine.physics_ticks_per_second * _CARRY_LEAD
	_old_palm = palm
	for n in _held.size():
		var index: int = horde.agents.find(_held[n])
		if index == -1:
			continue
		var angle: float = n * 2.4
		var out: float = 0.35 + 0.65 * sqrt(float(n) / maxi(_held.size(), 1))
		var slot: Vector3 = palm + Vector3(cos(angle) * out, climb - 1.2 + 0.22 * (n % 5), sin(angle) * out)
		horde.bodies.carry(index, slot, _CARRY_SPEED)


func _slam(level: Node) -> void:
	hit.damage *= 1.0 + body_share * _held.size()
	hit.throws = true
	hit.lift = 0.5
	hit.impact_damage = hit.damage * 0.25
	Hits.circle(army, target, radius, hit)
	Destruction.blast(get_tree(), target, radius, _WALL_FORCE)
	for index in army.horde.query_circle(target, radius):
		if army.horde.is_agent_heavy(index):
			army.horde.bodies.put_down(index)
	GraveFlash.spawn(level, target, radius * 1.4, 1.3)
	ForceFx.burst(self, target, radius)
	army.bones.dirt(target, 26, 8.0, radius * 0.6)
	DustClouds.puff(self, target + Vector3.UP * 0.3, 2.0)
	GameEvents.camera_shake_requested.emit(0.75)
	Sfx.play(&"blast")
	_held.clear()


func _show(hand: Vector3, grip: float, toward: Vector3) -> void:
	_bones.pose(hand, grip, Vector3(toward.x, 0.0, toward.z))


## A point of the level as seen from the arm, `height` above the floor.
func _to_arm(place: Vector3, height: float) -> Vector3:
	return place - global_position + Vector3.UP * height


## A way between two points that swings `rise` meters above the straight
## one.
func _arc(from: Vector3, to: Vector3, share: float, rise: float) -> Vector3:
	return from.lerp(to, share) + Vector3.UP * rise * 4.0 * share * (1.0 - share)
