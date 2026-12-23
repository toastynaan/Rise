extends Ability
## Will-o'-Wisp (Fire + Soul). One great blue wisp circles the player, 6 m
## away, and burns what it touches. It eats every small wisp it crosses and
## grows. After `full` of them it breaks into as many that hunt, and starts
## again small.
##
## The ability is always on. Its cooldown is the time between two burns of
## the same enemy.
##
## Values read from the data file: damage, cooldown, orbit, spin (radians a
## second), size, full, grow (size added for each one eaten), status_time,
## status_power.

const _HEIGHT: float = 1.1
const _TOUCH: float = 1.25
const _DAMAGE_EACH: float = 0.08
const _EAT_REACH: float = 0.9
const _FLAMES: int = 9

var eaten: int = 0

var _angle: float = 0.0
var _place: Vector3
var _before: Vector3
var _shown_size: float = 0.0
var _cuts: CutOnce = CutOnce.new()


func _ready() -> void:
	_place = _get_goal()
	_before = _place


func get_place() -> Vector3:
	return _place


## How far it burns, in meters.
func get_reach() -> float:
	return scaled_area(_TOUCH * value("size", 1.0) * (1.0 + eaten * value("grow", 0.07)))


func _physics_process(delta: float) -> void:
	# A double has no wisp of its own.
	if player.offense.double_share > 0.0:
		return
	_angle += value("spin", 1.7) * delta
	_before = _place
	_place = _place.lerp(_get_goal(), 1.0 - exp(-9.0 * delta))
	_burn()
	_eat()


func _get_goal() -> Vector3:
	var out: Vector3 = Vector3(cos(_angle), 0.0, sin(_angle)) * value("orbit", 6.0)
	return player.global_position + out + Vector3.UP * _HEIGHT


func _burn() -> void:
	_cuts.again_after = value("cooldown", 0.8) / player.stats.get_school_rate(definition.school)
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * (1.0 + eaten * _DAMAGE_EACH), 0.0)
	var from: Vector3 = Vector3(_before.x, player.global_position.y, _before.z)
	var to: Vector3 = Vector3(_place.x, player.global_position.y, _place.z)
	_cuts.strip(self, from, to, get_reach(), hit, Vector3.ZERO)


func _eat() -> void:
	var count: int = BlueWisps.of(self).take_near(_place, get_reach() * 0.6 + _EAT_REACH)
	if count == 0:
		return
	eaten += count
	BlueFire.of(self).rise(_place + Vector3.DOWN, 1.2, 2.6, 0.35)
	Sfx.play(&"grasp", -14.0)
	if eaten >= int(value("full", 12.0)):
		_break_up()


func _break_up() -> void:
	var wisps: BlueWisps = BlueWisps.of(self)
	for n in eaten:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / eaten)
		wisps.hunt_from(_place + way * 0.8 + Vector3.DOWN * 0.5, way)
		BlueFire.of(self).rise(_place + way * 1.6 + Vector3.DOWN, 1.0, 2.4, 0.5)
	eaten = 0
	SoulFx.ring(self, _place + Vector3.DOWN, 4.0)
	BlueFire.of(self).flash(_place, 10.0)
	GameEvents.camera_shake_requested.emit(0.25)
	Sfx.play(&"blast", -8.0)


func _process(delta: float) -> void:
	if player.offense.double_share > 0.0:
		return
	_shown_size = lerpf(_shown_size, get_reach(), minf(delta * 7.0, 1.0))
	var place: Vector3 = _before.lerp(_place, Engine.get_physics_interpolation_fraction())
	# It passes between the camera and the player once a round.
	var room: float = lerpf(0.25, 1.0, ClearView.get_room(self, place, 0.8, 2.6))
	var back: Vector3 = Vector3(sin(_angle), 0.0, -cos(_angle))
	var fire: BlueFire = BlueFire.of(self)
	for n in _FLAMES:
		# The first ones are its body, the rest its tail.
		var share: float = 1.0 - float(n) / _FLAMES
		var spot: Vector3 = place + back * n * 0.3 * _shown_size
		var size: float = _shown_size * (0.35 + 1.05 * share)
		fire.add(spot + Vector3.DOWN * size * 0.55, size * 1.0, size * 1.75, fmod(n * 0.37, 1.0), (0.4 + share) * room, 0.25)
