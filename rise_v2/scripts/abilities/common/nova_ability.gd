extends Ability
## A ring that bursts outward from the player and hits everything it
## reaches. Flame Nova and Frost Nova are this script with different
## numbers. It only fires when an enemy is in reach.
##
## Values read from the data file: damage, cooldown, radius, force,
## pulses (2 or more: further rings follow the first, each one wider).

## Seconds between two rings of one cast.
const _PULSE_GAP: float = 0.35
## How much wider each further ring is.
const _PULSE_GROWTH: float = 1.35

var _pulses_left: int = 0
var _pulse_wait: float = 0.0
var _pulse_radius: float = 0.0
## The radius of the last cast's first ring.
var _first_radius: float = 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	if _pulses_left <= 0:
		return
	_pulse_wait -= delta
	if _pulse_wait <= 0.0:
		_pulse_radius *= _PULSE_GROWTH
		_burst(_pulse_radius)
		_pulses_left -= 1
		_pulse_wait = _PULSE_GAP


func _activate() -> bool:
	var radius: float = scaled_area(value("radius", 3.5))
	if not Targeting.found(Targeting.nearest(self, global_position, radius)):
		return false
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
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 4.0))
	Hits.circle(self, global_position, radius, hit)
	BlastRing.spawn(Level.of(self), global_position, radius, get_color())
	Sfx.play(&"blast", -8.0)
