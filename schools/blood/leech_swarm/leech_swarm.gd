extends Ability
## Leech Swarm: sends a leech at the nearest enemy. It drinks, then flies home and heals
## the player. With more upgrades it is a swarm. See Leech.
##
##   leech_swarm.tres    its numbers, upgrades and forms
##   leech.gd            one leech
##   look/               how it hangs from its host
##
## Values read from the data file: damage (of a bite), cooldown, leeches,
## latch (seconds), heal (for each leech that comes home), size, range.
## Switches: jumps (New Host: it also bites on its way home), circles, queen, burrows (Burrowers), wraiths (Souls that
## each brings home, Wraith Leeches).

const _MOST: int = 34
const _QUEEN_SIZE: float = 2.0
const _QUEEN_RANGE: float = 16.0
const _QUEEN_DAMAGE: float = 2.0
const _MOST_YOUNG: int = 8
const _YOUNG_SIZE: float = 0.6

## Of those that circle the player this many stay. Only the others are sent out again.
const _STAY: int = 5

var _leeches: Array[Leech] = []
var _young: Array[Leech] = []
var _queen: Leech


func _exit_tree() -> void:
	for leech in _leeches + _young + ([_queen] if is_instance_valid(_queen) else []):
		if is_instance_valid(leech):
			leech.queue_free()


## Extra projectiles are further leeches.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	_leeches = _keep_living(_leeches)
	var prey: Prey = Prey.nearest(self, global_position, value("range", 13.0))
	if prey == null:
		return false
	var waiting: Array[Leech] = []
	var busy: int = 0
	for leech in _leeches:
		if leech.state == Leech.State.CIRCLING:
			waiting.append(leech)
		else:
			busy += 1
	var taken: Dictionary = {}
	var own: int = maxi(roundi(value("leeches", 1.0)), 1)
	for n in mini(own + get_extra_count(), _MOST - busy):
		taken[prey.key] = true
		if waiting.size() <= _STAY:
			set_share(n, own)
			var leech: Leech = _make_leech(value("damage"), value("size", 1.0))
			leech.heals = value("heal", 1.0)
			leech.circles = is_on("circles")
			_place(leech, global_position + Vector3.UP)
			_leeches.append(leech)
			leech.hunt(prey)
		else:
			waiting.pop_back().hunt(prey)
		# The next one takes another enemy, or the first again.
		var next: Prey = Prey.nearest(self, global_position, value("range", 13.0), taken)
		if next == null:
			taken.clear()
			next = Prey.nearest(self, global_position, value("range", 13.0))
		if next != null:
			prey = next
	shot_share = 1.0
	if is_on("queen"):
		_send_queen()
	Sfx.play(&"grasp", -7.0)
	return true


func _send_queen() -> void:
	if is_instance_valid(_queen) and _queen.state != Leech.State.GONE:
		return
	var host: Prey = Prey.toughest(self, global_position, _QUEEN_RANGE)
	if host == null:
		return
	_queen = _make_leech(value("damage") * _QUEEN_DAMAGE, _QUEEN_SIZE)
	_queen.gives_birth = _bear_young
	_place(_queen, global_position + Vector3.UP * 1.5)
	_queen.hunt(host)


func _bear_young(place: Vector3) -> void:
	_young = _keep_living(_young)
	if _young.size() >= _MOST_YOUNG:
		return
	var host: Prey = Prey.nearest(self, place, value("range", 13.0), {_queen.get_prey().key: true})
	if host == null:
		return
	var leech: Leech = _make_leech(value("damage") * 0.6, _YOUNG_SIZE)
	leech.heals = value("heal", 1.0) * 0.5
	_place(leech, place)
	_young.append(leech)
	leech.hunt(host)


func _make_leech(damage: float, size: float) -> Leech:
	var leech: Leech = Leech.new()
	leech.player = player
	leech.hit = make_lasting_hit(HitInfo.Kind.BLUNT, damage, 1.0)
	leech.latch_time = value("latch", 2.0)
	leech.size = size
	leech.jumps = is_on("jumps")
	leech.bites_home = is_on("jumps") or is_on("burrows")
	leech.burrows = is_on("burrows")
	leech.souls = int(value("wraiths"))
	return leech


func _place(leech: Leech, at: Vector3) -> void:
	Level.of(self).add_child(leech)
	leech.global_position = at + Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-0.3, 0.3))
	leech.reset_physics_interpolation()


func _keep_living(leeches: Array[Leech]) -> Array[Leech]:
	return leeches.filter(func(leech: Variant) -> bool: return is_instance_valid(leech) and leech.state != Leech.State.GONE)
