extends "res://scripts/abilities/common/shot_ability.gd"
## Soul Shards (Soul). Shards of soul fly at random enemies and Mark them.
## They hit harder for every Soul the player holds. See SoulShard.
##
## Values read from the data file, on top of the shared bolt values:
##   soul_bonus  share of damage added for each Soul held: 0.02 is 2%
##   seeks       1: Fading enemies first, and a shard that kills flies on to
##               one more (Easy Prey)
##   sticks      this many in one tough enemy tear out together (Splinters)
##   tear        their damage, as a multiple of all of them (Splinters)
##   requiem     Souls for one extra shard in every fifth volley (Requiem)
##   graves      this many shards wait around the player (Fifty Graves)
##   torches     how often a shard passes fire on (Torchbearers, Soulflame)

const _REQUIEM_EVERY: int = 5
const _MOST_EXTRA: int = 10

var _volley: int = 0
var _graves: GraveShards


func _exit_tree() -> void:
	if is_instance_valid(_graves):
		_graves.queue_free()


func _on_upgraded() -> void:
	if value("graves") > 0.0 and player.offense.double_share <= 0.0 and _graves == null and is_inside_tree():
		_graves = GraveShards.new()
		_graves.player = player
		Level.of(self).add_child(_graves)
	if _graves != null:
		_graves.most = int(value("graves"))


func _activate() -> bool:
	var targets: Array[Vector3] = _find_targets(value("range", 13.0))
	if targets.is_empty():
		# Nobody near, but perhaps a portal that leads to somebody.
		targets.append(Portals.aim(self, Targeting.NONE))
		if not Targeting.found(targets[0]):
			return false
	var count: int = maxi(int(value("bolts", 2.0)), 1)
	# A double's volley is not one of the player's.
	if player.offense.double_share <= 0.0:
		_volley += 1
	if value("requiem") > 0.0 and _volley % _REQUIEM_EVERY == 0:
		count += mini(floori(player.souls.current / value("requiem")), _MOST_EXTRA)
		SoulFx.ring(self, global_position, 2.2)
	for n in count:
		_launch_at(Portals.aim(self, targets[n] if n < targets.size() else targets[randi() % targets.size()]))
	Sfx.play(&"bolt", -7.0)
	return true


func _get_damage() -> float:
	return value("damage") * (1.0 + player.souls.current * value("soul_bonus", 0.02))


func _launch(direction: Vector3) -> void:
	var shard: SoulShard = _make_torch() if is_on("torches") else SoulShard.new()
	shard.speed = value("speed", 22.0)
	shard.max_distance = value("range", 13.0) + 4.0
	shard.burst_radius = scaled_area(value("burst", 0.9))
	shard.bursts = maxi(int(value("pierce", 1.0)), 1)
	shard.seeks = is_on("seeks")
	shard.sticks = int(value("sticks"))
	shard.tear_share = value("tear")
	Level.of(self).add_child(shard)
	shard.launch(global_position + Vector3.UP * _BOLT_HEIGHT, direction, make_hit(HitInfo.Kind.BLUNT, _get_damage(), value("force", 3.0)))
	_aim_bolt(shard, direction)


func _make_torch() -> TorchShard:
	var torch: TorchShard = TorchShard.new()
	torch.lights_left = int(value("torches"))
	torch.fire_hit = SoulflameRule.make_hit(player)
	torch.fire_hit.source = definition.id
	return torch


## Everybody in range in a random order. With Easy Prey the Fading first.
func _find_targets(reach: float) -> Array[Vector3]:
	var fading: Array[Vector3] = []
	var others: Array[Vector3] = []
	var marks: MarkRules = MarkRules.find(self)
	var horde: HordeSim = HordeSim.find(self)
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(global_position) <= reach + enemy.radius:
			others.append(enemy.global_position)
	for index in horde.query_circle(global_position, reach):
		if is_on("seeks") and marks.is_fading(index):
			fading.append(horde.agents.positions[index])
		else:
			others.append(horde.agents.positions[index])
	fading.shuffle()
	others.shuffle()
	fading.append_array(others)
	return fading
