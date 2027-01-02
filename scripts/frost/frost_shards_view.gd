class_name FrostShardsView
extends Node3D
## Draws the ice of FrostShards: splinters in one batch, blocks in another.
## Visual only.

const _MAX_BLOCKS: int = 24
const _MAX_TRAILS: int = 96
## How fast a block rolls over as it flies, in radians a second.
const _TUMBLES: float = 9.0

var shards: FrostShards

var _shard_batch: MultiMesh
var _block_batch: MultiMesh
var _trail_batch: MultiMesh


func _ready() -> void:
	_shard_batch = PooledBatch.add_to(self, FrostLook.get_shard(), FrostLook.crystal(), FrostShards.CAPACITY, false)
	_trail_batch = ShotTrail.make_batch(self, Schools.School.FROST, _MAX_TRAILS)
	_block_batch = PooledBatch.add_to(self, FrostLook.get_chunk(), FrostLook.ice_block(), _MAX_BLOCKS, true)


func _process(_delta: float) -> void:
	var splinters: int = 0
	var blocks: int = 0
	var trails: int = 0
	for shard in shards.get_all():
		if not shard.is_block:
			_draw_splinter(splinters, shard)
			splinters += 1
			if shard.state == FrostShard.State.FLYING and trails < _MAX_TRAILS:
				ShotTrail.write(_trail_batch, trails, _get_place(shard), shard.direction, shard.size * 0.3, 0.5 + shard.speed * 0.07)
				trails += 1
		elif blocks < _MAX_BLOCKS:
			var turn: Basis = Basis(shard.direction.cross(Vector3.DOWN).normalized(), shard.age * _TUMBLES) * Basis.from_euler(Vector3(shard.look_seed * 5.0, shard.look_seed * 9.0, 0.4))
			_write(_block_batch, blocks, Transform3D(turn.scaled(Vector3.ONE * shard.size), _get_place(shard)), shard, 0.1)
			blocks += 1
	_shard_batch.visible_instance_count = splinters
	_trail_batch.visible_instance_count = trails
	_block_batch.visible_instance_count = blocks


func _draw_splinter(slot: int, shard: FrostShard) -> void:
	var side: Vector3 = Vector3.UP if absf(shard.direction.y) < 0.95 else Vector3.RIGHT
	var glow: float = 0.0 if shard.state == FrostShard.State.STUCK else 0.35
	var thick: float = shard.size * 1.15
	var turn: Basis = Basis.looking_at(shard.direction, side).scaled_local(Vector3(thick, thick, shard.size))
	_write(_shard_batch, slot, Transform3D(turn, _get_place(shard)), shard, glow)


## Where it is between two physics ticks.
func _get_place(shard: FrostShard) -> Vector3:
	var ahead: float = Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second
	var place: Vector3 = shard.position
	if shard.state == FrostShard.State.FLYING:
		place += shard.direction * shard.speed * ahead
	elif shard.state == FrostShard.State.FALLING:
		place.y = maxf(place.y - FrostShards.FALL_SPEED * ahead, shard.floor_height)
	return place


func _write(batch: MultiMesh, slot: int, at: Transform3D, shard: FrostShard, glow: float) -> void:
	batch.set_instance_transform(slot, at)
	batch.set_instance_color(slot, shard.tint)
	batch.set_instance_custom_data(slot, Color(shard.look_seed, glow, 0.0, 0.0))
