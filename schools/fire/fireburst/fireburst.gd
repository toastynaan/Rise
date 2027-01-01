extends Ability
## Fireburst: an enemy close by begins to glow, and bursts from the inside.
## Nothing flies there.
##
##   fireburst.tres        its numbers, upgrades and forms
##   fireburst_fuse.gd     the glow on the enemy, until it goes off
##   look/                 how the glow and the burst look
##
## Values read from the data file: damage, cooldown, range, radius, force,
## fuse (seconds), targets, shards (Shrapnel: burning splinters that fly
## out), again (1: Aftershock), chain (1: Chain Reaction).
##
## Its forms can all be on at the same time.

## Two that are lit together stand at least this far apart, in blast widths.
const _APART: float = 1.1
## A target that is lit twice goes off twice, this long after each other.
const _SAME_GAP: float = 0.16
const _SHARD_SHARE: float = 0.4
const _SHARD_REACH: float = 0.8
const _AGAIN_AFTER: float = 0.3
const _AGAIN_SHARE: float = 0.6
const _AGAIN_SIZE: float = 1.5
## Chain Reaction: how soon the next goes off, how much weaker and smaller it
## is, how often it goes on, and the most of one cast.
const _CHAIN_AFTER: float = 0.13
const _CHAIN_SHARE: float = 0.7
const _CHAIN_SIZE: float = 0.85
const _CHAIN_LENGTH: int = 3
const _MOST_CHAINS: int = 12


## A burst that is still to come.
class Later:
	var seconds: float
	var place: Vector3
	var share: float
	var size: float
	## How many bursts came before it in its chain.
	var link: int
	var is_aftershock: bool


var _later: Array[Later] = []
var _chains_left: int = 0


func adds_projectiles() -> bool:
	return true


func _physics_process(delta: float) -> void:
	super(delta)
	for n in range(_later.size() - 1, -1, -1):
		_later[n].seconds -= delta
		if _later[n].seconds <= 0.0:
			var next: Later = _later.pop_at(n)
			_burst(next.place, next.share, next.size, next.link, next.is_aftershock)


func _activate() -> bool:
	var own: int = int(value("targets", 1.0))
	var total: int = own + get_extra_count()
	var foes: Array[Foe] = _find_near(total)
	if foes.is_empty():
		return false
	_chains_left = _MOST_CHAINS
	for n in total:
		set_share(n, own)
		_light(foes[n % foes.size()], value("fuse", 0.35) + _SAME_GAP * (n / foes.size()))
	shot_share = 1.0
	return true


func _get_radius() -> float:
	return scaled_area(value("radius", 1.7))


## The nearest enemies, not too close to each other.
func _find_near(count: int) -> Array[Foe]:
	var found: Array[Foe] = []
	var reach: float = value("range", 9.0)
	var near: Array[Foe] = []
	for boss in Hits.get_big_enemies(self):
		if boss.get_flat_distance_to(global_position) <= reach + boss.radius:
			near.append(Foe.from_boss(boss))
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		for index in horde.query_circle(global_position, reach):
			near.append(Foe.from_swarm(horde, index))
	var here: Vector3 = global_position
	near.sort_custom(func(a: Foe, b: Foe) -> bool: return a.get_position().distance_squared_to(here) < b.get_position().distance_squared_to(here))
	for foe in near:
		if found.size() >= count:
			break
		if found.all(func(other: Foe) -> bool: return other.get_position().distance_to(foe.get_position()) >= _get_radius() * _APART):
			found.append(foe)
	return found


func _light(foe: Foe, seconds: float) -> void:
	var fuse: FireburstFuse = FireburstFuse.new()
	fuse.foe = foe
	fuse.seconds = seconds
	fuse.on_end = _burst.bind(shot_share, 1.0, 0, false)
	fuse.light(self)


func _burst(place: Vector3, share: float, size: float, link: int, is_aftershock: bool) -> void:
	if not is_inside_tree():
		return
	var radius: float = _get_radius() * size
	shot_share = share
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 8.0))
	hit.lift = 0.7
	hit.shreds = true
	if value("shards") > 0.0 and not is_aftershock:
		_throw_shards(place, radius)
	shot_share = 1.0
	var killed: PackedVector3Array = _strike(place, radius, hit)
	if is_on("chain") and link < _CHAIN_LENGTH:
		for body in killed:
			if _chains_left > 0:
				_chains_left -= 1
				_plan(_CHAIN_AFTER + randf() * 0.08, body, share * _CHAIN_SHARE, _CHAIN_SIZE, link + 1, false)
	if is_on("again") and not is_aftershock and link == 0:
		_plan(_AGAIN_AFTER, place, share * _AGAIN_SHARE, _AGAIN_SIZE, link, true)
	FireburstLook.play(self, place, radius)
	Sfx.play(&"blast", -7.0)


## Burns everyone in the circle. Returns where those stood that it killed.
func _strike(place: Vector3, radius: float, hit: HitInfo) -> PackedVector3Array:
	var killed: PackedVector3Array = PackedVector3Array()
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		Hits.circle(self, place, radius, hit)
		return killed
	var near: PackedInt32Array = horde.query_circle(place, radius)
	var alive: Dictionary = {}
	for index in near:
		alive[index] = horde.agents.healths[index] > 0.0
	Hits.circle(self, place, radius, hit)
	for index in near:
		if alive[index] and horde.agents.healths[index] <= 0.0:
			killed.append(horde.agents.positions[index])
	return killed


func _plan(seconds: float, place: Vector3, share: float, size: float, link: int, is_aftershock: bool) -> void:
	var later: Later = Later.new()
	later.seconds = seconds
	later.place = place
	later.share = share
	later.size = size
	later.link = link
	later.is_aftershock = is_aftershock
	_later.append(later)


## Shrapnel. Splinters that burn whom they land on.
func _throw_shards(place: Vector3, radius: float) -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _SHARD_SHARE, 2.0)
	hit.is_secondary = true
	var count: int = int(value("shards"))
	var first: float = randf() * TAU
	for n in count:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, first + TAU * n / count)
		FlyingEmbers.toss(self, place + Vector3.UP, place + way * (radius + randf_range(1.0, 2.6)), randf_range(0.35, 0.5), hit, _SHARD_REACH, 0.2)
