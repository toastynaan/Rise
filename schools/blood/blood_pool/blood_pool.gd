extends Ability
## Blood Pool: a pool of blood under the player that goes where they go. It spreads when
## enemies come close and draws back when they are gone. It slows all who stand in it and
## wounds them on every beat. In base nothing stays behind.
##
##   blood_pool.tres       its numbers, upgrades and forms
##   blood_pool_zone.gd    one pool: what it does to those in it
##   pool_hands.gd, pool_grave.gd, pool_tides.gd    forms with a job of their own
##   red_tide.gd           one wave of Red Tide
##   look/                 what a pool looks like
##
## Values read from the data file: damage (each beat), cooldown (seconds between two
## beats), radius, slow (the share of speed it takes), feeds (the share of full health
## for each enemy it wounds), leaves (Deep Pool: seconds the pools behind the player
## stay), left_slow (what those take), tide_every (Red Tide: seconds between two waves),
## tide (their damage).
## Switches: drinks, has_hands, red_grave, twitches (Live Blood), font (Martyr: health it
## takes each second).
##
## Red Grave, with Bloodbound: every ten enemies that die in the pools give
## the army a warrior. The count runs on from pool to pool.

const _MOST_SLOW: float = 0.9
const _TIDE_FORCE: float = 14.0
const _TIDE_WOUNDS: int = 2
const _DEAD_PER_WARRIOR: int = 10
## Deep Pool: how big the pools behind the player are, how far apart for each meter of
## the big one, and how many there are at most.
const _LEFT_SIZE: float = 0.75
const _LEFT_STEP: float = 1.5
const _MOST_LEFT: int = 5

var _drowned: int = 0
var _pool: BloodPoolZone
var _left: Array[BloodPoolZone] = []
## Where the player was when the last pool was left.
var _left_at: Vector3 = Vector3.INF


func _exit_tree() -> void:
	for zone in _left:
		if is_instance_valid(zone):
			zone.queue_free()


func _on_upgraded() -> void:
	if _pool == null:
		_pool = BloodPoolZone.new()
		_pool.follows = true
		_pool.player = player
		_pool.renew = _renew
		_renew()
		add_child(_pool)
	_renew()
	_pool.update_forms()


## Puts the numbers of now into the pool. It asks for them before each beat.
func _renew() -> void:
	_fill(_pool, scaled_area(value("radius", 2.4)), value("slow", 0.3))
	_pool.drinks = is_on("drinks")
	_pool.feeds = value("feeds")
	_pool.has_hands = is_on("has_hands")
	_pool.twitches = is_on("twitches")
	_pool.font = value("font")
	if value("tide_every") > 0.0:
		_pool.tide_every = value("tide_every")
		_pool.tide_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * value("tide", 5.0), _TIDE_FORCE)
		_pool.tide_hit.wounds = _TIDE_WOUNDS


## What every pool has. Extra projectiles make it hit harder.
func _fill(zone: BloodPoolZone, radius: float, slow: float) -> void:
	zone.full_radius = radius
	zone.gap = maxf(value("cooldown", 1.0) / get_rate(), 1.0 / MOST_PER_SECOND)
	zone.hit = make_lasting_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	zone.hit.damage *= get_volley_share(1) * (1 + get_extra_count())
	zone.pace = 1.0 - minf(slow, _MOST_SLOW)
	if is_on("red_grave"):
		zone.on_drowned = _on_drowned


func _physics_process(delta: float) -> void:
	super(delta)
	if value("leaves") > 0.0:
		_leave_pools()


## Deep Pool. Nothing is left where nobody is close.
func _leave_pools() -> void:
	var here: Vector3 = player.global_position
	if not _pool.is_open() or _left_at == Vector3.INF:
		_left_at = here
		return
	if (here - _left_at).slide(Vector3.UP).length() < _pool.full_radius * _LEFT_STEP:
		return
	# Backward, and by number: one that is gone must not be touched.
	for n in range(_left.size() - 1, -1, -1):
		if not is_instance_valid(_left[n]):
			_left.remove_at(n)
	if _left.size() < _MOST_LEFT:
		var zone: BloodPoolZone = BloodPoolZone.new()
		zone.player = player
		_fill(zone, _pool.full_radius * _LEFT_SIZE, value("left_slow"))
		zone.radius = zone.full_radius
		zone.duration = value("leaves") * player.stats.get_duration_multiplier()
		zone.sinks = true
		zone.position = Vector3(_left_at.x, HordeSim.find(self).nav.height_at(_left_at), _left_at.z)
		Level.of(self).add_child(zone)
		_left.append(zone)
	_left_at = here


## Called by a pool for each enemy that dies in it. Returns true when a
## warrior should climb out.
func _on_drowned() -> bool:
	_drowned += 1
	if _drowned < _DEAD_PER_WARRIOR:
		return false
	_drowned -= _DEAD_PER_WARRIOR
	return true
