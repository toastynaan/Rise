extends WaterMove
## Water Orb: a big, slow ball of water that flies straight at the nearest enemy. It
## bursts on the first one it touches and hurts everyone close.
##
##   water_orb.tres         its numbers, upgrades and forms
##   water_orb_shot.gd      one ball of water in flight
##   frozen_orb.gd          what it becomes as ice: it flies on through the crowd,
##                          throws shards to all sides and freezes those at its end
##
## Values read from the data file: damage, cooldown, orbs, radius (of its burst),
## range, speed, force, pulls (1: it draws enemies near its way in), swallows (how many
## light enemies it takes along), splits (small orbs that fly on from its burst),
## whirlpool (seconds a whirlpool turns where it burst) and, as ice:
##   shards  how many it throws each second
##   hangs   seconds it stays at its end and throws on

const _SPREAD: float = 0.35
const _FLIES_PAST: float = 4.0
const _CHEST: float = 1.05
const _SIZE: float = 0.3
const _SPLIT_SHARE: float = 0.4
const _SPLIT_RANGE: float = 7.0
const _POOL_SHARE: float = 0.1
const _SHARD_SHARE: float = 0.6
## A frozen orb flies this far past the enemy it was aimed at, and never less than
## this in all. So it ends in the crowd, not behind it.
const _ICE_PAST: float = 3.0
const _ICE_LEAST: float = 5.0
const _ICE_SPEED: float = 0.55


func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var target: Vector3 = Portals.aim(self, Targeting.nearest(self, global_position, value("range", 12.0)))
	if not Targeting.found(target):
		return false
	var way: Vector3 = get_way_to(target)
	var own: int = maxi(int(value("orbs", 1.0)), 1)
	for n in own + get_extra_count():
		set_share(n, own)
		var heading: Vector3 = way.rotated(Vector3.UP, get_fan_place(n, own) * _SPREAD)
		if is_ice():
			_send_frozen(heading, (target - global_position).slide(Vector3.UP).length())
		else:
			_shoot(get_hand(heading), heading, target, 1.0)
	shot_share = 1.0
	Sfx.play(&"water_orb", -7.0)
	return true


func _shoot(from: Vector3, way: Vector3, target: Vector3, share: float) -> WaterOrbShot:
	var orb: WaterOrbShot = WaterOrbShot.new()
	orb.speed = value("speed", 10.0)
	orb.max_distance = value("range", 12.0) + _FLIES_PAST
	orb.burst_radius = scaled_area(value("radius", 1.5)) * sqrt(share)
	orb.visual_radius = _SIZE * clampf(orb.burst_radius / 1.5, 0.6, 2.1)
	orb.pulls = is_on("pulls")
	if share >= 1.0:
		orb.swallows = int(value("swallows"))
		orb.on_burst = _after_burst.bind(shot_share)
	Level.of(self).add_child(orb)
	orb.launch(from, way, make_throw(value("damage") * share, value("force", 7.0), 0.6))
	orb.aim_at(target + Vector3.UP * _CHEST)
	return orb


func _after_burst(place: Vector3, share: float) -> void:
	if not is_inside_tree():
		return
	shot_share = share
	if is_on("splits"):
		_split(place)
	if value("whirlpool") > 0.0:
		var pool: Whirlpool = Whirlpool.new()
		pool.radius = scaled_area(value("radius", 1.5)) * 1.5
		pool.seconds = value("whirlpool") * player.stats.get_duration_multiplier()
		pool.hit = make_lasting_hit(HitInfo.Kind.BLUNT, value("damage") * _POOL_SHARE, 0.0)
		pool.open(self, place)
	shot_share = 1.0


## Three Streams. Small orbs fly on, each at an enemy of its own if there are enough.
func _split(place: Vector3) -> void:
	var horde: HordeSim = HordeSim.find(self)
	var near: PackedInt32Array = horde.query_circle(place, _SPLIT_RANGE)
	var count: int = int(value("splits"))
	var turn: float = randf() * TAU
	for n in count:
		var way: Vector3 = WaterFx.around(turn + TAU * n / count)
		var target: Vector3 = place + way * _SPLIT_RANGE
		if not near.is_empty():
			var picked: Vector3 = horde.agents.positions[near[(n * near.size()) / count]]
			if picked.distance_to(place) > 1.0:
				target = picked
				way = (picked - place).slide(Vector3.UP).normalized()
		_shoot(Vector3(place.x, horde.nav.height_at(place) + _CHEST, place.z) + way * 0.9, way, target, _SPLIT_SHARE)


func _send_frozen(way: Vector3, gap: float) -> void:
	var orb: FrozenOrb = FrozenOrb.new()
	orb.player = player
	orb.way = way
	orb.speed = value("speed", 10.0) * _ICE_SPEED
	orb.distance = clampf(gap + _ICE_PAST, _ICE_LEAST, value("range", 12.0) + _ICE_PAST)
	orb.size = _SIZE * clampf(scaled_area(value("radius", 1.5)) / 1.5, 0.8, 2.0) * 1.25
	orb.reach = scaled_area(value("radius", 1.5)) * 1.5
	orb.shards_a_second = value("shards", 7.0)
	orb.hangs = value("hangs") * player.stats.get_duration_multiplier()
	orb.pulls = is_on("pulls")
	orb.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	orb.shard_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _SHARD_SHARE, 1.5)
	# Its shards only chill. The freeze is for its end.
	add_status(orb.shard_hit, Status.Kind.CHILLED, 2.0, 0.35)
	orb.release(self, get_hand(way))
