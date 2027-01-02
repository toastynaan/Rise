class_name IceVolley
extends RefCounted
## Ice Shard, what Water Bolt becomes as ice. Shards pass through the first enemies and
## leave them Chilled. FrostShards moves and draws them. Owned by water_bolt.gd.
##
## Values it reads from the data file:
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

## water_bolt.gd
var _bolt: WaterMove
var _fringe: IcicleFringe


func _init(bolt: WaterMove) -> void:
	_bolt = bolt


## Fires the `number`th volley.
func release(target: Vector3, number: int) -> void:
	var hit: HitInfo = _make_shard_hit(1.0)
	var shards: FrostShards = FrostShards.find(_bolt)
	if _bolt.is_on("stays"):
		shards.call_back(_bolt.definition.id, hit)
	var every: int = int(_bolt.value("chandelier"))
	if every > 0 and number % every == 0:
		_hang(shards)
	else:
		_fire(shards, target, hit)


## Icicle Fringe. Puts the volley on the barrier. False without that form, while the
## player is Broken, or when it is full.
func hang_on_barrier() -> bool:
	var player: PlayerController = _bolt.player
	if not _bolt.is_on("fringe") or _bolt.get_parent() != player.loadout or not player.barrier.is_up():
		return false
	if _fringe == null:
		_fringe = IcicleFringe.new()
		_fringe.player = player
		_bolt.add_child(_fringe)
	return _fringe.add(_bolt.call("get_count"), int(_bolt.value("fringe")), _make_shard_hit(_bolt.get_volley_share(_get_own_count())), _bolt.value("range", 13.0))


func _fire(shards: FrostShards, target: Vector3, hit: HitInfo) -> void:
	var from: Vector3 = _bolt.global_position + Vector3.UP * _HEIGHT
	var way: Vector3 = _bolt.get_way_to(target)
	var own: int = _get_own_count()
	if _bolt.is_on("break_shot") and BreakShot.fly(_bolt, _bolt.value("range", 13.0), hit):
		own -= 1
	var count: int = own + _bolt.get_extra_count()
	_bolt.set_share(own, own)
	var weak_hit: HitInfo = _make_shard_hit(1.0)
	_bolt.shot_share = 1.0
	var spread: float = minf(_bolt.value("spread", 0.22), _MAX_FAN / maxf(count - 1, 1))
	for n in count:
		var heading: Vector3 = way.rotated(Vector3.UP, Ability.get_fan_place(n, own) * spread)
		var shard: FrostShard = shards.fly(from + heading * 0.6, heading, hit if n < own else weak_hit)
		if shard == null:
			break
		_prepare(shard)
		shard.speed = _bolt.value("speed", 26.0)
		shard.range_left = _bolt.value("range", 13.0) + 2.0
		shard.pierce = int(_bolt.value("pierce"))
		if _bolt.is_on("fetch"):
			Fetch.send(shard, _bolt.player)
	Sfx.play(&"bolt", -5.0)


## The whole volley climbs over the thickest group and falls at once.
func _hang(shards: FrostShards) -> void:
	var over: Vector3 = Targeting.densest(_bolt, _bolt.global_position, _bolt.value("range", 13.0), _GROUP_RADIUS)
	if not Targeting.found(over):
		over = _bolt.global_position
	var hit: HitInfo = _make_shard_hit(_HANGING_SHARE * _bolt.get_volley_share(_get_own_count()))
	var count: int = maxi(int(_bolt.call("get_count")) * 2, _LEAST_HANGING)
	for n in count:
		var out: float = sqrt((n + 0.5) / count) * _bolt.scaled_area(_HANG_RADIUS)
		var spot: Vector3 = over + Vector3.RIGHT.rotated(Vector3.UP, n * 2.4) * out
		var shard: FrostShard = shards.hang(_bolt.global_position + Vector3.UP * _HEIGHT, spot + Vector3.UP * (_HANG_HEIGHT + randf_range(-0.4, 0.4)), hit, _HANG_TIME)
		if shard == null:
			break
		_prepare(shard)
		shard.size *= 1.4
	FrostFx.glint(_bolt, over + Vector3.UP * _HANG_HEIGHT, 5.0)
	Sfx.play(&"spell", -5.0)


func _prepare(shard: FrostShard) -> void:
	shard.splits = _bolt.is_on("splinters")
	shard.sticks = _bolt.is_on("stays")
	shard.size = _bolt.value("size", 1.0)


func _make_shard_hit(strength: float) -> HitInfo:
	return _bolt.make_hit(HitInfo.Kind.BLUNT, _bolt.value("damage") * strength, _bolt.value("force", 2.0))


func _get_own_count() -> int:
	return _bolt.call("get_own_count")
