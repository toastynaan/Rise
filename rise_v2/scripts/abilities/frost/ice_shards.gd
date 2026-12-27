extends Ability
## Ice Shards (Frost). A fan of shards at the nearest enemy. They pass
## through the first enemies and leave them Chilled.
##
## Values read from the data file: damage, cooldown, bolts, spread, pierce,
## range, force, speed, size, and the switches
##   splinters   a hit on a Frozen or Brittle enemy splits the shard
##   stays       spent shards stick in the floor and fly again
##   chandelier  every so many volleys fall from above instead
##   break_shot  one shard strikes a Frozen enemy into the most others
##               (Glacial Cataclysm). See BreakShot
##   feathers    each kick off an enemy throws some too (White Crane). See
##               WhiteFeathers
##   fringe      so many wait on the barrier for a blow (Hollow Ice). See
##               IcicleFringe
##   fetch       they fly to the Spirit of Winter and back. See Fetch

const _HEIGHT: float = 1.1
const _GROUP_RADIUS: float = 3.0
const _HANG_HEIGHT: float = 5.0
const _HANG_TIME: float = 1.0
const _HANG_RADIUS: float = 3.2
const _LEAST_HANGING: int = 12
const _HANGING_SHARE: float = 2.0
const _MAX_FAN: float = 2.6

var _volleys: int = 0
var _fringe: IcicleFringe


## Extra projectiles are shards of the same volley.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	if is_on("fringe") and _hang_on_barrier():
		return true
	var target: Vector3 = Portals.aim(self, Targeting.nearest(self, global_position, value("range", 13.0)))
	if not Targeting.found(target):
		return false
	var hit: HitInfo = _make_shard_hit(1.0)
	var shards: FrostShards = FrostShards.find(self)
	if is_on("stays"):
		shards.call_back(definition.id, hit)
	_volleys += 1
	var every: int = int(value("chandelier"))
	if every > 0 and _volleys % every == 0:
		_hang(shards)
	else:
		_fire(shards, target, hit)
	return true


func _fire(shards: FrostShards, target: Vector3, hit: HitInfo) -> void:
	var from: Vector3 = global_position + Vector3.UP * _HEIGHT
	var way: Vector3 = target - global_position
	way.y = 0.0
	if way.length_squared() < 0.0001:
		way = player.get_facing_direction()
	way = way.normalized()
	var own: int = _get_own_count()
	if is_on("break_shot") and BreakShot.fly(self, value("range", 13.0), hit):
		own -= 1
	var count: int = own + get_extra_count()
	set_share(own, own)
	var weak_hit: HitInfo = _make_shard_hit(1.0)
	shot_share = 1.0
	var spread: float = minf(value("spread", 0.22), _MAX_FAN / maxf(count - 1, 1))
	for n in count:
		var heading: Vector3 = way.rotated(Vector3.UP, get_fan_place(n, own) * spread)
		var blow: HitInfo = hit
		if n >= own:
			blow = weak_hit
		var shard: FrostShard = shards.fly(from + heading * 0.6, heading, blow)
		if shard == null:
			break
		_prepare(shard)
		shard.speed = value("speed", 26.0)
		shard.range_left = value("range", 13.0) + 2.0
		shard.pierce = int(value("pierce", 1.0))
		if is_on("fetch"):
			Fetch.send(shard, player)
	Sfx.play(&"bolt", -5.0)


## The whole volley climbs over the thickest group and falls at once.
func _hang(shards: FrostShards) -> void:
	var over: Vector3 = Targeting.densest(self, global_position, value("range", 13.0), _GROUP_RADIUS)
	if not Targeting.found(over):
		over = global_position
	var hit: HitInfo = _make_shard_hit(_HANGING_SHARE * get_volley_share(_get_own_count()))
	var count: int = maxi(_get_count() * 2, _LEAST_HANGING)
	for n in count:
		var out: float = sqrt((n + 0.5) / count) * scaled_area(_HANG_RADIUS)
		var spot: Vector3 = over + Vector3.RIGHT.rotated(Vector3.UP, n * 2.4) * out
		var shard: FrostShard = shards.hang(global_position + Vector3.UP * _HEIGHT, spot + Vector3.UP * (_HANG_HEIGHT + randf_range(-0.4, 0.4)), hit, _HANG_TIME)
		if shard == null:
			break
		_prepare(shard)
		shard.size *= 1.4
	FrostFx.glint(self, over + Vector3.UP * _HANG_HEIGHT, 5.0)
	Sfx.play(&"spell", -5.0)


## Puts the volley on the barrier. False while Broken, or when it is full.
func _hang_on_barrier() -> bool:
	if get_parent() != player.loadout or not player.barrier.is_up():
		return false
	if _fringe == null:
		_fringe = IcicleFringe.new()
		_fringe.player = player
		add_child(_fringe)
	return _fringe.add(_get_count(), int(value("fringe")), _make_shard_hit(get_volley_share(_get_own_count())), value("range", 13.0))


func _prepare(shard: FrostShard) -> void:
	shard.splits = is_on("splinters")
	shard.sticks = is_on("stays")
	shard.size = value("size", 1.0)


func _make_shard_hit(strength: float) -> HitInfo:
	return make_hit(HitInfo.Kind.BLUNT, value("damage") * strength, value("force", 2.0))


## The shards of one volley, without the extra ones.
func _get_own_count() -> int:
	return maxi(roundi(value("bolts", 2.0)), 1)


func _get_count() -> int:
	return _get_own_count() + get_extra_count()
