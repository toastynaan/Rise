class_name Urgan
extends NamedDead
## Urgan, the barbarian: half of a broken sword in one hand, claws on the other. Grave
## Hands' Epic form. He walks into the thickest group and smashes it. Every few seconds
## he leaps into the middle of another one.

const _LEAP_REACH: float = 13.0
## He does not leap to somebody he already stands beside.
const _LEAST_LEAP: float = 3.5
const _LEAP_TIME: float = 0.85
const _LEAP_RADIUS: float = 3.4
const _LEAP_DAMAGE: float = 46.0
const _GROUP: float = 3.0

var _is_leaping: bool = false


func _init() -> void:
	kind = ArmySim.Kind.URGAN
	title = "URGAN, THE ACCURSED"
	skill_every = 5.0


func _begin_skill() -> bool:
	var place: Vector3 = Targeting.densest(army, summon.position, _LEAP_REACH, _GROUP)
	if not Targeting.found(place) or place.distance_to(summon.position) < _LEAST_LEAP:
		return false
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, _LEAP_DAMAGE, 11.0)
	hit.lift = 0.9
	hit.throws = true
	var from: Vector3 = summon.position
	if army.throws.throw_to(summon, place, hit, _LEAP_RADIUS, SummonThrows.Landing.ON_FEET, _LEAP_TIME, true) <= 0.0:
		return false
	_is_leaping = true
	army.bones.dirt(from, 8, 5.0, 0.8)
	NecroFx.rise(army, from, 1.3)
	Sfx.play(&"boss_roar", -10.0)
	return true


func _step(_delta: float) -> void:
	if _is_leaping and summon.state != Summon.State.THROWN:
		_is_leaping = false
		_come_down()


func _come_down() -> void:
	var place: Vector3 = summon.position
	# The second half of a strike: the sword is already in the ground.
	summon.strike_age = summon.type.wind_up + 0.001
	army.sprouts.spears(place, _LEAP_RADIUS * 0.8, 14, 1.3, 0.35)
	army.bones.dirt(place, 16, 7.0, 1.4)
	NecroFx.burst(army, place, _LEAP_RADIUS)
	GroundMarks.crack(army, place, _LEAP_RADIUS, Schools.School.NECROMANCY)
	GameEvents.camera_shake_requested.emit(0.26)
	Sfx.play(&"blast", -6.0)
