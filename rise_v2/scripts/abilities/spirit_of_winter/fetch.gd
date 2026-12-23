class_name Fetch
extends RefCounted
## Fetch, Ice Shards with the Spirit of Winter Fusion. Guides one shard: it
## bends through the crowd to the Spirit, which catches it in its jaws and
## throws it back to the player. With no Spirit it turns back where its
## flight ends. FrostShards calls guide() every tick and turn() at the end.

const _TURN: float = 5.5
const _CATCH: float = 1.3
const _FURTHEST: float = 20.0
const _HOME: float = 1.2
const _BACK_SPEED: float = 1.15

var player: PlayerController
var is_back: bool = false
## Caught by the Spirit, for tests.
var was_caught: bool = false


static func send(shard: FrostShard, for_player: PlayerController) -> void:
	var fetch: Fetch = Fetch.new()
	fetch.player = for_player
	shard.fetch = fetch
	shard.pierce = 1000
	shard.sticks = false
	if SpiritWolf.find(for_player) != null:
		shard.range_left = _FURTHEST


func guide(shard: FrostShard, delta: float) -> void:
	var goal: Vector3
	if is_back:
		goal = player.global_position + Vector3.UP * 1.1
		if shard.position.distance_to(goal) < _HOME:
			shard.range_left = 0.0
			return
	else:
		var wolf: SpiritWolf = SpiritWolf.find(player)
		if wolf == null:
			return
		goal = wolf.get_mouth()
		if shard.position.distance_to(goal) < _CATCH + 0.4 * wolf.size:
			was_caught = true
			wolf.snap()
			FrostFx.glint(wolf, goal, 3.0)
			_throw_back(shard)
			return
	var way: Vector3 = (goal - shard.position).normalized()
	# Nearly the opposite way has no turn of its own.
	if shard.direction.dot(way) < -0.95:
		way = way.rotated(Vector3.UP, 0.5)
	shard.direction = shard.direction.slerp(way, minf(_TURN * (3.0 if is_back else 1.0) * delta, 1.0)).normalized()


## The end of its flight. True if it goes on.
func turn(shard: FrostShard) -> bool:
	if is_back:
		return false
	_throw_back(shard)
	return true


func _throw_back(shard: FrostShard) -> void:
	is_back = true
	shard.direction = (player.global_position + Vector3.UP * 1.1 - shard.position).normalized()
	shard.speed *= _BACK_SPEED
	shard.range_left = _FURTHEST + 6.0
	# Everybody can be hit once more.
	shard.passed.clear()
	Sfx.play(&"bolt", -12.0)
