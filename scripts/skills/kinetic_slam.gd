extends ManualSkill
## Kinetic Slam, the Force class skill. On the ground the player leaps
## first. In the air they dive straight away. The landing sets off a blast
## that throws enemies and breaks walls. A longer fall gives a wider blast.
##
## With the "aftermath" trait everything it threw is dragged back into the
## crater and crushed. See CraterPull.
##
## Values read from the data file: cooldown, damage, force, radius.

enum State { READY, RISING, DIVING }

## Upward speed of the leap when the slam starts on the ground.
const _LEAP_SPEED: float = 11.0
const _DIVE_SPEED: float = 38.0
## Extra blast radius per meter fallen, and its cap.
const _RADIUS_PER_METER: float = 0.5
const _MAX_BONUS_RADIUS: float = 3.0
const _HIT_STOP: float = 0.07
const _LIFT: float = 0.45
const _IMPACT_SHARE: float = 0.5

var _state: State = State.READY
var _wanted: bool = false
var _peak_height: float = 0.0


func _on_pressed() -> void:
	if _state == State.READY:
		_wanted = true


func blocks_jump() -> bool:
	return _state != State.READY


func adjust_velocity(velocity: Vector3, on_floor: bool, _delta: float) -> Vector3:
	var height: float = player.global_position.y
	_peak_height = maxf(_peak_height, height)
	match _state:
		State.READY:
			if _wanted:
				_wanted = false
				_peak_height = height
				if on_floor:
					_state = State.RISING
					velocity.y = _LEAP_SPEED
				else:
					_state = State.DIVING
					velocity.y = -_DIVE_SPEED
		State.RISING:
			# Near the top of the leap, turn it into a dive.
			if velocity.y <= 1.0:
				_state = State.DIVING
				velocity.y = -_DIVE_SPEED
		State.DIVING:
			velocity.y = -_DIVE_SPEED
	return velocity


func after_move(on_floor: bool) -> void:
	if _state != State.DIVING or not on_floor:
		return
	_state = State.READY
	start_cooldown()
	var position: Vector3 = player.global_position
	var bonus: float = clampf((_peak_height - position.y) * _RADIUS_PER_METER, 0.0, _MAX_BONUS_RADIUS)
	var radius: float = (value("radius", 6.0) + bonus) * player.stats.get_area_multiplier()
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force"))
	hit.throws = true
	hit.lift = _LIFT
	hit.impact_damage = hit.damage * _IMPACT_SHARE
	var thrown: Array[int] = []
	if player.traits.has(&"aftermath"):
		thrown = _find_light(position, radius)
	KineticBlast.detonate(self, position, radius, hit)
	ForceFx.burst(self, position, radius)
	if not thrown.is_empty():
		_book_aftermath(position, radius, thrown)
	HitStop.stop(_HIT_STOP)


func _find_light(center: Vector3, radius: float) -> Array[int]:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return []
	return horde.bodies.force.pick_light(center, radius, CraterPull.MAX_BODIES)


func _book_aftermath(center: Vector3, radius: float, thrown: Array[int]) -> void:
	var pull: CraterPull = CraterPull.new()
	pull.bodies = thrown
	pull.reach = radius
	pull.crush_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * 1.5, 6.0)
	Level.of(self).add_child(pull)
	pull.global_position = center
