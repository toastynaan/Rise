extends WaterMove
## Water Spout: a geyser breaks out of the ground under the nearest enemy and throws
## everyone on it into the air.
##
##   water_spout.tres    its numbers, upgrades and forms
##   spout.gd            one geyser
##   ice_spike.gd        what it becomes as ice: one huge spike that stands for a while
##
## Values read from the data file: damage, cooldown, width (its radius), range, spouts
## (how many enemies get one), force (how high it throws), stand (seconds it keeps
## running. Ice: seconds more that the spike stands), rains (1: what went up comes down
## over a wider circle), runs (how many more spouts run on through the crowd) and, as
## ice:
##   thorns    smaller spikes around the big one
##   breaks    shards that fly out when the spike breaks

const _DELAY: float = 0.32
const _STAND_SHARE: float = 0.3
const _RAIN_SHARE: float = 0.5
const _SPIKE_STANDS: float = 0.9
const _SHARD_SHARE: float = 0.55
## What each spout of Running Springs deals that runs on from another.
const _RUN_SHARE: float = 0.6


## Extra projectiles are spouts under more enemies.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var own: int = maxi(int(value("spouts", 1.0)), 1)
	var foes: Array[Foe] = _pick(own + get_extra_count())
	for n in foes.size():
		set_share(n, own)
		if is_ice():
			_raise_spike(foes[n], n * 0.06)
		else:
			_open(foes[n], n * 0.06)
	shot_share = 1.0
	return not foes.is_empty()


## The nearest enemies, no two of them on the same spot.
func _pick(most: int) -> Array[Foe]:
	var found: Array[Foe] = []
	var reach: float = value("range", 11.0)
	var gap: float = scaled_area(value("width", 1.1)) * 1.4
	for boss in Hits.get_big_enemies(self):
		if found.size() < most and boss.get_flat_distance_to(global_position) <= reach + boss.radius:
			found.append(Foe.from_boss(boss))
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return found
	var near: Array[int] = []
	near.assign(horde.query_circle(global_position, reach))
	near.sort_custom(func(a: int, b: int) -> bool:
		return horde.agents.positions[a].distance_squared_to(global_position) < horde.agents.positions[b].distance_squared_to(global_position))
	for index in near:
		if found.size() >= most:
			break
		var place: Vector3 = horde.agents.positions[index]
		if found.all(func(other: Foe) -> bool: return other.get_position().distance_to(place) >= gap):
			found.append(Foe.from_swarm(horde, index))
	return found


func _open(foe: Foe, later: float) -> void:
	var spout: Spout = Spout.new()
	spout.target = foe
	spout.delay = _DELAY + later
	spout.radius = scaled_area(value("width", 1.1))
	spout.hit = make_throw(value("damage"), value("force", 4.4), 2.6)
	if value("stand") > 0.0:
		spout.runs_for = value("stand") * player.stats.get_duration_multiplier()
		spout.again_hit = make_throw(value("damage") * _STAND_SHARE, value("force", 4.4), 2.2)
	if is_on("rains"):
		spout.rain_hit = make_lasting_hit(HitInfo.Kind.BLUNT, value("damage") * _RAIN_SHARE, 2.0)
	if is_on("runs"):
		spout.runs_on = int(value("runs"))
		spout.run_hit = make_throw(value("damage") * _RUN_SHARE, value("force", 4.4), 2.6)
	spout.rise(self)


func _raise_spike(foe: Foe, later: float) -> void:
	var spike: IceSpike = IceSpike.new()
	spike.target = foe
	spike.delay = _DELAY * 0.8 + later
	spike.radius = scaled_area(value("width", 1.1))
	spike.stands = _SPIKE_STANDS + value("stand") * player.stats.get_duration_multiplier()
	spike.thorns = int(value("thorns"))
	spike.breaks_into = int(value("breaks"))
	spike.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 4.4))
	spike.hit.lift = 1.2
	spike.thorn_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _STAND_SHARE, 2.0)
	spike.shard_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _SHARD_SHARE, 2.0)
	spike.rise(self)
