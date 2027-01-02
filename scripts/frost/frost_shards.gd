class_name FrostShards
extends Node3D
## Every piece of flying, hanging and falling ice in the level: Ice Shards,
## the bars and icicles of Ice Prison, the blocks in the wind of Blizzard.
##
##   var shards: FrostShards = FrostShards.find(self)
##   shards.fly(from, direction, hit)      then set pierce, range_left, ...
##   shards.hang(from, over, hit, 1.0)     flies up, hangs, falls after 1 s
##   shards.hurl(goal, way, hit, 2.0, 1.8) a block 2 m wide flies in, hurts 1.8 m
##   shards.call_back(&"water_bolt", hit)  the stuck ones fly again
##
## At most CAPACITY exist at once. New ones are then left out (null).
## FrostShardsView draws them.

const CAPACITY: int = 190
const MAX_STUCK: int = 20
const _GROUP: String = "frost_shards"
const _SPLINTERS: int = 3
const _SPLINTER_SHARE: float = 0.4
const _SPLINTER_RANGE: float = 6.0
const _SPLINTER_FAN: float = 0.5
const _STUCK_TIME: float = 9.0
const _CALL_RANGE: float = 14.0
const _HANG_SPEED: float = 16.0
const FALL_SPEED: float = 30.0
## A block comes from this far off, this high, in m/s.
const _HURL_RANGE: float = 7.5
const _HURL_HEIGHT: float = 1.0
const _HURL_SPEED: float = 19.0

var _all: Array[FrostShard] = []
var _horde: HordeSim


static func find(source: Node) -> FrostShards:
	var shards: FrostShards = source.get_tree().get_first_node_in_group(_GROUP) as FrostShards
	if shards == null:
		shards = FrostShards.new()
		Level.of(source).add_child(shards)
	return shards


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	_horde = HordeSim.find(self)
	var view: FrostShardsView = FrostShardsView.new()
	view.shards = self
	add_child(view)


func fly(from: Vector3, direction: Vector3, hit: HitInfo) -> FrostShard:
	var shard: FrostShard = _make(from, hit)
	if shard != null:
		shard.direction = direction.normalized()
	return shard


func hang(from: Vector3, over: Vector3, hit: HitInfo, seconds: float) -> FrostShard:
	var shard: FrostShard = _make(from, hit)
	if shard != null:
		shard.state = FrostShard.State.HANGING
		shard.goal = over
		shard.wait = seconds
		shard.direction = (over - from).normalized()
	return shard


## A block of ice that flies `way` with the wind, low over the ground, and breaks at
## `goal`. It hurts nobody before that.
func hurl(goal: Vector3, way: Vector3, hit: HitInfo, width: float, burst: float) -> FrostShard:
	var from: Vector3 = goal - way * _HURL_RANGE
	from.y = _get_floor(from) + _HURL_HEIGHT
	var shard: FrostShard = _make(from, hit)
	if shard != null:
		var flight: Vector3 = goal + Vector3.UP * _HURL_HEIGHT - from
		shard.direction = flight.normalized()
		shard.range_left = flight.length()
		shard.speed = _HURL_SPEED
		shard.is_block = true
		shard.size = width
		shard.burst = burst
	return shard


## Every piece there is, in any state.
func get_all() -> Array[FrostShard]:
	return _all


func count_stuck(source: StringName) -> int:
	var total: int = 0
	for shard in _all:
		if shard.state == FrostShard.State.STUCK and shard.hit.source == source:
			total += 1
	return total


## Sends every stuck shard of one ability at the enemy nearest to it. Each
## flies again only once. Returns how many flew.
func call_back(source: StringName, hit: HitInfo) -> int:
	var total: int = 0
	for shard in _all:
		if shard.state != FrostShard.State.STUCK or shard.hit.source != source:
			continue
		var target: Vector3 = Targeting.nearest(self, shard.position, _CALL_RANGE)
		if not Targeting.found(target):
			continue
		shard.state = FrostShard.State.FLYING
		shard.hit = hit
		shard.direction = (target + Vector3.UP * 1.0 - shard.position).normalized()
		shard.range_left = shard.position.distance_to(target) + 4.0
		shard.pierce = 1
		shard.sticks = false
		shard.passed.clear()
		total += 1
	return total


## A hit with a share of the damage of another, and the same status.
static func weaken(hit: HitInfo, share: float) -> HitInfo:
	var weaker: HitInfo = HitInfo.new()
	weaker.damage = hit.damage * share
	weaker.school = hit.school
	weaker.kind = hit.kind
	weaker.force = hit.force * share
	weaker.is_ice = hit.is_ice
	weaker.status = hit.status
	weaker.status_time = hit.status_time
	weaker.status_power = hit.status_power
	weaker.source = hit.source
	weaker.is_secondary = true
	return weaker


func _make(from: Vector3, hit: HitInfo) -> FrostShard:
	if _all.size() >= CAPACITY:
		return null
	var shard: FrostShard = FrostShard.new()
	shard.position = from
	shard.hit = hit
	_all.append(shard)
	return shard


func _physics_process(delta: float) -> void:
	if _horde == null:
		return
	# Splinters made on the way are moved from the next tick on.
	for n in range(_all.size() - 1, -1, -1):
		var shard: FrostShard = _all[n]
		shard.age += delta
		var is_over: bool = false
		match shard.state:
			FrostShard.State.FLYING:
				is_over = _blow_on(shard, delta) if shard.is_block else _fly_on(shard, delta)
			FrostShard.State.STUCK:
				is_over = shard.age > _STUCK_TIME
			FrostShard.State.HANGING:
				_rise(shard, delta)
			FrostShard.State.FALLING:
				is_over = _fall(shard, delta)
		if is_over:
			_all.remove_at(n)


## Returns true when the shard is gone.
func _fly_on(shard: FrostShard, delta: float) -> bool:
	if shard.fetch != null:
		shard.fetch.guide(shard, delta)
	var step: float = minf(shard.speed * delta, shard.range_left)
	var from: Vector3 = shard.position
	shard.position += shard.direction * step
	shard.range_left -= step
	if _strike_along(shard, from):
		return _leave(shard)
	if shard.range_left > 0.001 and _horde.nav.is_walkable_at(shard.position):
		return false
	shard.position = from
	if shard.fetch != null and shard.fetch.turn(shard):
		return false
	return _leave(shard)


## A block in the wind. Returns true when it broke.
func _blow_on(shard: FrostShard, delta: float) -> bool:
	var step: float = minf(shard.speed * delta, shard.range_left)
	shard.position += shard.direction * step
	shard.range_left -= step
	if shard.range_left > 0.001:
		return false
	Hits.circle(self, shard.position, shard.burst, shard.hit)
	IceShatter.throw(self, shard.position, 5, shard.direction * 6.0 + Vector3.UP * 1.5, shard.size * 0.4)
	FrostFx.burst(self, shard.position + Vector3.DOWN * (_HURL_HEIGHT - 0.2), shard.burst * 1.15)
	GameEvents.camera_shake_requested.emit(0.12)
	Sfx.play(&"impact", -5.0)
	return true


## It is spent. It breaks, or stays in the floor for the next volley (Ice Garden).
## Returns true when it is gone.
func _leave(shard: FrostShard) -> bool:
	if shard.sticks and count_stuck(shard.hit.source) < MAX_STUCK:
		_stick(shard)
		return false
	FrostFx.chips(self, shard.position)
	return true


## Hits what it passes. Returns true when it can pass through no more.
func _strike_along(shard: FrostShard, from: Vector3) -> bool:
	var agents: HordeAgents = _horde.agents
	var push: Vector3 = Vector3(shard.direction.x, 0.0, shard.direction.z).normalized()
	var middle: Vector3 = (from + shard.position) * 0.5
	for index in _horde.query_circle(middle, shard.reach + from.distance_to(shard.position) * 0.5):
		var serial: int = agents.serials[index]
		if shard.passed.has(serial):
			continue
		shard.passed[serial] = true
		var was_iced: bool = _horde.status.ice.is_iced(index)
		_horde.damage_agent(index, shard.hit, push)
		if _pass_through(shard, was_iced, push):
			return true
	for enemy in Hits.get_big_enemies(self):
		var key: int = -enemy.get_instance_id()
		if not shard.passed.has(key) and enemy.get_flat_distance_to(shard.position) <= enemy.radius + shard.reach:
			shard.passed[key] = true
			var was_iced: bool = _horde.status.ice.get_boss_ice(enemy) != null
			enemy.take_hit(shard.hit, push)
			if _pass_through(shard, was_iced, push):
				return true
	return false


func _pass_through(shard: FrostShard, was_iced: bool, push: Vector3) -> bool:
	if was_iced and shard.splits:
		_split(shard, push)
	shard.pierce -= 1
	return shard.pierce < 0


func _split(shard: FrostShard, push: Vector3) -> void:
	var hit: HitInfo = weaken(shard.hit, _SPLINTER_SHARE)
	for n in _SPLINTERS:
		var way: Vector3 = push.rotated(Vector3.UP, (n - 1) * _SPLINTER_FAN + randf_range(-0.15, 0.15))
		var splinter: FrostShard = fly(shard.position, way, hit)
		if splinter == null:
			return
		splinter.passed = shard.passed.duplicate()
		splinter.range_left = _SPLINTER_RANGE
		splinter.pierce = 0
		splinter.size = 0.5
	FrostFx.chips(self, shard.position)


func _stick(shard: FrostShard) -> void:
	shard.state = FrostShard.State.STUCK
	shard.age = 0.0
	shard.position.y = _get_floor(shard.position) + 0.3
	shard.direction = (shard.direction * 0.6 + Vector3.DOWN).normalized()


func _rise(shard: FrostShard, delta: float) -> void:
	shard.position = shard.position.move_toward(shard.goal, _HANG_SPEED * delta)
	if shard.position.distance_to(shard.goal) < 0.5:
		shard.direction = shard.direction.slerp(Vector3(0.02, -1.0, 0.0).normalized(), 0.2).normalized()
	shard.wait -= delta
	if shard.wait <= 0.0:
		shard.state = FrostShard.State.FALLING
		shard.floor_height = _get_floor(shard.position)
		shard.direction = Vector3.DOWN


func _fall(shard: FrostShard, delta: float) -> bool:
	shard.position.y -= FALL_SPEED * delta
	if shard.position.y > shard.floor_height + 0.2:
		return false
	shard.position.y = shard.floor_height + 0.2
	Hits.circle(self, shard.position, shard.burst, shard.hit)
	return _leave(shard)


func _get_floor(place: Vector3) -> float:
	return _horde.nav.height_at(place)
