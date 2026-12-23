class_name IcePrison
extends Node3D
## Bars of ice around one enemy. A heavy enemy is held and Brittle, a boss
## walks on slowed and Brittle, and a normal one is Frozen together with
## everything beside it. The prisoner can still hit what stands next to it.
##
## Made by the Ice Prison ability: set the values, then release().

const BARS: int = 9
## Slow enough to stand still, but the enemy still strikes.
const _HELD_PACE: float = 0.0001
const _BOSS_PACE: float = 0.5
const _BAR_GAP: float = 0.45
const _CLOSE_TIME: float = 0.16
const _BAR_HEIGHT: float = 2.3
const _ICICLE_STEP: float = 0.1
const _ICICLE_RANGE: float = 9.0
const _COFFIN_RADIUS: float = 5.0

var foe: Foe
## Dealt when the bars shut. It freezes.
var hit: HitInfo
var hold_time: float = 3.0
## How far the bars reach when they shut and when they fly.
var reach: float = 1.5
## Share of the damage taken that the ice stores.
var store_share: float = 0.3
## Dealt by the flying bars. Null if they only melt.
var bar_hit: HitInfo
## How many icicles it may still fire, and what each one does.
var icicles: int = 0
var icicle_hit: HitInfo
var is_coffin: bool = false
var size: float = 1.0

var _horde: HordeSim
var _ice: BrittleIce
var _age: float = 0.0
var _radius: float = 1.0
var _next_icicle_at: float = 1.0
var _is_dying: bool = false
var _bars: Node3D


func release(source: Node) -> void:
	Level.of(source).add_child(self)
	global_position = foe.get_position()
	reset_physics_interpolation()


func _ready() -> void:
	_horde = HordeSim.find(self)
	_shut()
	_build_bars()
	IceSpikes.ring(self, global_position, _radius + 0.3, 0.7, 0.4)
	FrostFx.burst(self, global_position, _radius + reach)
	Sfx.play(&"grasp", -5.0)


## The Brittle ice on the prisoner. Null for a normal enemy, and once it broke.
func get_ice() -> BrittleIce:
	return _ice


## Strikes everything the bars close on, and lets the ice grow.
func _shut() -> void:
	var rules: IceRules = _horde.status.ice
	var index: int = foe.get_index()
	var body: float = 1.0
	if index != -1:
		body = _horde.enemy_types[_horde.agents.type_ids[index]].body_scale
		if _horde.is_agent_heavy(index):
			_ice = rules.make_brittle(index, hold_time)
			if _ice != null:
				_ice.pace = _HELD_PACE
				_horde.status.refresh_slow(index)
			else:
				_horde.bodies.hold(index, hold_time)
		else:
			_freeze_beside(rules)
	else:
		var boss: BigEnemy = foe.get_boss()
		body = boss.radius / 0.55
		_ice = rules.make_boss_brittle(boss, hold_time)
		if _ice != null:
			_ice.pace = _BOSS_PACE
	if _ice != null:
		_ice.share = store_share
		if is_coffin:
			_ice.on_break = _burst_coffin
	_radius = (0.45 * body + _BAR_GAP) * lerpf(0.8, 1.0, size)
	size *= maxf(body, 1.0)
	_next_icicle_at = foe.get_health_share() - _ICICLE_STEP
	Hits.circle(self, foe.get_position(), reach, hit)


func _freeze_beside(rules: IceRules) -> void:
	for index in _horde.query_circle(foe.get_position(), reach):
		rules.freeze(index, hold_time)


func _physics_process(delta: float) -> void:
	_age += delta
	if _is_dying:
		return
	if not foe.is_alive():
		# The ice dies with its prisoner. What it stored is not lost.
		if is_coffin and _ice != null and _ice.stored > 0.0:
			_burst_coffin(global_position, minf(_ice.stored, _ice.limit))
		_open()
		return
	global_position = foe.get_position()
	_fire_icicles()
	if _age >= hold_time:
		_open()


func _fire_icicles() -> void:
	while icicles > 0 and foe.get_health_share() <= _next_icicle_at:
		_next_icicle_at -= _ICICLE_STEP
		icicles -= 1
		var target: Vector3 = _find_free_enemy()
		if not Targeting.found(target):
			target = global_position + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * 4.0
		var from: Vector3 = global_position + Vector3.UP * 1.4 * size
		var shard: FrostShard = FrostShards.find(self).fly(from, target + Vector3.UP - from, icicle_hit)
		if shard != null:
			shard.pierce = 0
			shard.size = 1.3
			shard.range_left = from.distance_to(target) + 2.0
			_pass_by_prisoner(shard)


## The nearest enemy that is not iced yet.
func _find_free_enemy() -> Vector3:
	var best: Vector3 = Vector3.INF
	var own: int = foe.get_index()
	for index in _horde.query_circle(global_position, _ICICLE_RANGE):
		if index == own or _horde.status.ice.is_iced(index) or not _horde.status.ice.can_freeze(index):
			continue
		var place: Vector3 = _horde.agents.positions[index]
		if place.distance_squared_to(global_position) < best.distance_squared_to(global_position):
			best = place
	return best


## Its own ice does not hit the prisoner.
func _pass_by_prisoner(shard: FrostShard) -> void:
	shard.passed[foe.get_key()] = true


func is_shut() -> bool:
	return not _is_dying and not is_queued_for_deletion()


## Keeps it shut for at least so many seconds more. For Perch.
func hold_on(seconds: float) -> void:
	hold_time = maxf(hold_time, _age + seconds)


## Breaks it now, as if its time were up. For Perch.
func crack() -> void:
	if is_shut():
		_open()


func _open() -> void:
	_is_dying = true
	_bars.hide()
	if bar_hit != null:
		var shards: FrostShards = FrostShards.find(self)
		for n in BARS:
			var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / BARS)
			var shard: FrostShard = shards.fly(global_position + way * _radius + Vector3.UP * 1.0, way, bar_hit)
			if shard != null:
				shard.size = 1.6
				shard.pierce = 6
				shard.speed = 20.0
				shard.range_left = reach * 3.0
	IceShatter.throw(self, global_position + Vector3.UP * size, 7, Vector3.UP * 2.0, _radius)
	FrostFx.chips(self, global_position + Vector3.UP * size)
	queue_free()


## Glass Coffin: the blow of the break also strikes all who stand near.
func _burst_coffin(place: Vector3, damage: float) -> void:
	var blow: HitInfo = HitInfo.new()
	blow.damage = damage
	blow.school = Schools.School.FROST
	blow.source = hit.source
	blow.force = 9.0
	blow.is_secondary = true
	Hits.circle(self, place, _COFFIN_RADIUS, blow)
	FrostFx.burst(self, place, _COFFIN_RADIUS)
	IceSpikes.ring(self, place, _COFFIN_RADIUS * 0.45, 1.2, 0.2)
	IceSpikes.ring(self, place, _COFFIN_RADIUS * 0.9, 0.9, 0.2)
	IceShatter.throw(self, place + Vector3.UP * 1.4, 14, Vector3.UP * 4.0, 1.0)
	GameEvents.camera_shake_requested.emit(0.4)
	Sfx.play(&"blast", -3.0)


## Bars that lean in and meet above the prisoner.
func _build_bars() -> void:
	_bars = Node3D.new()
	add_child(_bars)
	var batch: MultiMesh = PooledBatch.add_to(_bars, FrostLook.get_spike(), FrostLook.ice(), BARS, false)
	(_bars.get_child(0) as Node3D).physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	var tall: float = _BAR_HEIGHT * minf(size, 2.2)
	for n in BARS:
		var turn: Basis = Basis(Vector3.UP, TAU * n / BARS)
		var lean: Basis = turn * Basis(Vector3.RIGHT, -0.24)
		var wide: float = 0.24 * minf(size, 2.0)
		batch.set_instance_transform(n, Transform3D(lean.scaled_local(Vector3(wide, tall * randf_range(0.85, 1.1), wide)), turn * Vector3(0.0, 0.0, _radius)))
		batch.set_instance_color(n, FrostLook.TINT)
		batch.set_instance_custom_data(n, Color(n * 0.11, 0.3, 0.0, 0.0))
	batch.visible_instance_count = BARS
	_bars.scale = Vector3(1.6, 0.05, 1.6)
	create_tween().tween_property(_bars, "scale", Vector3.ONE, _CLOSE_TIME)
