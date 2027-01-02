extends WaterMove
## Water Pulse: a ring of water bursts from the player when enemies are close. It hurts
## them and pushes them back.
##
##   water_pulse.tres    its numbers, upgrades and forms
##   water_ring.gd       one ring of water
##   pulse_orbs.gd       the balls that circle the player between two pulses
##
## As ice it is Frost Nova: FrostRing in scripts/frost/ runs it, and it freezes.
##
## Values read from the data file: damage, cooldown, radius, force, pulses (how many
## rings follow each other, each one wider), throws (1: light enemies are thrown),
## frost (seconds that water or frost stays on the floor), orbs (how many balls
## circle the player), flood (every so many pulses it goes twice as far)
## and, as ice:
##   catching  1 if enemies that bump into the Frozen freeze too
##   undertow  seconds until the ring rushes back
##   red_rime  1 if Bleeding enemies grow spikes (Red Ice). See RedSpikes
##   muster    how many summons in a plate of ice send out a small ring too
##             (Frozen Legion). See IcePlates

const _PULSE_GAP: float = 0.35
## How much wider each further ring is.
const _PULSE_GROWTH: float = 1.35
const _FLOOD_GROWTH: float = 2.0
const _THROW_LIFT: float = 0.5
const _ORB_SHARE: float = 0.35
const _CATCH_SHARE: float = 0.5
const _MUSTER_DAMAGE: float = 0.6
const _MUSTER_REACH: float = 0.7

var _pulses_left: int = 0
var _pulse_wait: float = 0.0
var _pulse_radius: float = 0.0
## The radius of the last cast's first ring.
var _first_radius: float = 0.0
var _casts: int = 0
var _orbs: PulseOrbs


func _physics_process(delta: float) -> void:
	super(delta)
	_step_orbs()
	if _pulses_left <= 0:
		return
	_pulse_wait -= delta
	if _pulse_wait <= 0.0:
		_pulse_radius *= _PULSE_GROWTH
		_burst(_pulse_radius)
		_pulses_left -= 1
		_pulse_wait = _PULSE_GAP


func _activate() -> bool:
	var radius: float = scaled_area(value("radius", 3.2))
	if not Targeting.found(Targeting.nearest(self, global_position, radius)):
		return false
	_casts += 1
	if is_on("flood") and _casts % int(value("flood")) == 0:
		radius *= _FLOOD_GROWTH
	_first_radius = radius
	_burst(radius)
	_pulses_left = int(value("pulses", 1.0)) - 1
	_pulse_wait = _PULSE_GAP
	_pulse_radius = radius
	return true


## An extra projectile is one more ring, just after.
func _repeat() -> void:
	_burst(_first_radius)


func _burst(radius: float) -> void:
	if is_ice():
		_burst_ice(radius)
		return
	var ring: WaterRing = WaterRing.new()
	ring.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 9.0))
	if is_on("throws"):
		ring.hit = make_throw(value("damage"), value("force", 9.0), _THROW_LIFT)
	ring.reach = radius
	ring.release(self, global_position)
	if value("frost") > 0.0:
		WaterCurrent.pour_pool(self, global_position, radius, value("frost") * player.stats.get_duration_multiplier())
	Sfx.play(&"water_pulse", -6.0)


func _burst_ice(radius: float) -> void:
	var ring: FrostRing = FrostRing.new()
	ring.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	ring.reach = radius
	ring.frost_time = value("frost")
	if is_on("catching"):
		ring.catch_time = ring.hit.status_time * _CATCH_SHARE
	ring.return_after = value("undertow")
	ring.grows_spikes = is_on("red_rime")
	ring.release(self, player)
	if is_on("muster"):
		_muster(int(value("muster")))
	Sfx.play(&"blast", -8.0)


func _muster(most: int) -> void:
	var plates: IcePlates = IcePlates.of(self)
	if plates == null:
		return
	for summon in plates.get_wearers(player.global_position).slice(0, most):
		var ring: FrostRing = FrostRing.new()
		ring.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _MUSTER_DAMAGE, 0.0)
		ring.reach = scaled_area(value("radius")) * _MUSTER_REACH
		ring.release(self, player, summon.position)


## Three Drops. The balls are there for as long as the move has that form.
func _step_orbs() -> void:
	var count: int = int(value("orbs"))
	if count <= 0 or is_ice() or get_parent() != player.loadout:
		if _orbs != null:
			_orbs.queue_free()
			_orbs = null
		return
	if _orbs == null:
		_orbs = PulseOrbs.new()
		_orbs.player = player
		_orbs.count = count
		add_child(_orbs)
	_orbs.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _ORB_SHARE, value("force", 9.0) * 0.7)
	_orbs.radius = scaled_area(value("radius", 3.2)) * 0.72
