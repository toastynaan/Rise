class_name WhiteFeathers
extends RefCounted
## White Feathers, Ice Shards with the White Crane Fusion. Each kick throws a
## fan of shards at the enemies below, ahead of the flight. The normal volley
## keeps its own time.
##
##   WhiteFeathers.throw(ice_shards, place, way)

const _EXTRA: int = 4
const _SPREAD: float = 0.24
const _HEIGHT: float = 1.5
const _DOWN: float = -0.3
const _RANGE: float = 9.0


static func throw(ability: Ability, place: Vector3, way: Vector3) -> void:
	var shards: FrostShards = FrostShards.find(ability)
	var hit: HitInfo = ability.make_hit(HitInfo.Kind.BLUNT, ability.value("damage"), ability.value("force", 2.0))
	var count: int = maxi(roundi(ability.value("bolts", 2.0)), 1) + _EXTRA
	for n in count:
		var heading: Vector3 = way.rotated(Vector3.UP, (n - (count - 1) * 0.5) * _SPREAD)
		var shard: FrostShard = shards.fly(place + Vector3.UP * _HEIGHT + heading * 0.5, (heading + Vector3.UP * _DOWN).normalized(), hit)
		if shard == null:
			return
		shard.speed = ability.value("speed", 26.0)
		shard.range_left = _RANGE
		shard.pierce = int(ability.value("pierce", 1.0))
		shard.size = ability.value("size", 1.0) * 1.2
	Sfx.play(&"bolt", -7.0)
