extends WaterMove
## Water Whip: a lash that cracks on the nearest enemy and knocks it aside. It never
## turns to ice. As Dark Water it is nearly black, and whoever survives it is Frozen.
##
##   water_whip.tres    its numbers, upgrades and forms
##   water_lash.gd      one lash: how it flies, whom it hits, how it looks
##
## Values read from the data file: damage, cooldown, reach, force, count (enemies one
## lash hits), twins (1: it cracks again on its way back), dark (1: Dark Water), freeze
## (seconds that freezes), throws (1: whom it hits is flung aside), turn_every (every
## so many times it goes all the way around the player), whips (how many lash out at
## once, each at an enemy of its own).

const _TWIN_SHARE: float = 0.6
const _TWIN_DELAY: float = 0.24
const _THROW_LIFT: float = 0.5
## Whoever a full turn passes counts, up to this many.
const _MOST_IN_TURN: int = 60

var _side: float = 1.0
var _casts: int = 0


## Extra projectiles are further whips.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var reach: float = scaled_area(value("reach", 5.5))
	var own: int = maxi(int(value("whips", 1.0)), 1)
	var foes: Array[Foe] = _pick(reach, own + get_extra_count())
	if foes.is_empty():
		return false
	_casts += 1
	if is_on("turn_every") and _casts % int(value("turn_every")) == 0:
		_lash(foes[0], reach, 1.0, 0.0, true)
	else:
		for n in foes.size():
			set_share(n, own)
			_lash(foes[n], reach, 1.0, n * 0.05, false)
			if is_on("twins"):
				_side = -_side
				_lash(foes[n], reach, _TWIN_SHARE, _TWIN_DELAY + n * 0.05, false)
			_side = -_side
		shot_share = 1.0
	_side = -_side
	Sfx.play(&"water_whip", -7.0)
	return true


## The nearest enemies, bosses first.
func _pick(reach: float, most: int) -> Array[Foe]:
	var found: Array[Foe] = []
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
	for index in near.slice(0, most - found.size()):
		found.append(Foe.from_swarm(horde, index))
	return found


func _lash(foe: Foe, reach: float, share: float, delay: float, is_full_turn: bool) -> void:
	var lash: WaterLash = WaterLash.new()
	lash.player = player
	lash.foe = foe
	lash.reach = reach
	lash.side = _side
	lash.delay = delay
	lash.is_full_turn = is_full_turn
	lash.is_dark = is_on("dark")
	lash.most = _MOST_IN_TURN if is_full_turn else maxi(int(value("count", 1.0)), 1)
	lash.freeze_time = value("freeze") * get_hold_scale()
	if is_on("throws"):
		lash.hit = make_throw(value("damage") * share, value("force", 6.0), _THROW_LIFT)
	else:
		lash.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * share, value("force", 6.0))
	Level.of(self).add_child(lash)
