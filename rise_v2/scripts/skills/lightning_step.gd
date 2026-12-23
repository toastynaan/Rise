extends ManualSkill
## Lightning Step, the movement skill of both Lightning classes. The player
## becomes a bolt and stands up to 9 m further on. It goes through enemies,
## not walls. A fresh enemy on the way is Shocked and a Shocked one goes
## off. Half a second later thunder strikes the place that was left.
##
## Values read from the data file: cooldown, distance, time, damage and
## radius of the thunder, status_time, status_power.
##
## Trait handled here: two_places_at_once, see TwoPlaces.

const _REACH: float = 1.2
const _GRACE: float = 0.25
const _THUNDER_AFTER: float = 0.5
## The player leaves the dash at about their run speed.
const _END_SPEED: float = 7.0
const _CHEST: Vector3 = Vector3(0.0, 1.0, 0.0)

var _time_left: float = 0.0
var _direction: Vector3 = Vector3.FORWARD
var _start: Vector3
var _is_moving: bool = false


func _on_pressed() -> void:
	_direction = player.get_move_direction()
	if _direction.length() < 0.1:
		_direction = player.get_facing_direction()
	_direction = _direction.normalized()
	_time_left = value("time", 0.1)
	_start = player.global_position
	_is_moving = true
	player.health.block_damage_for(_time_left + _GRACE)
	(player.get_node("VisualRoot") as Node3D).hide()
	LightningFx.burst(self, _start, 1.5)
	Sfx.play(&"dash")
	start_cooldown()


func _exit_tree() -> void:
	if _is_moving:
		(player.get_node("VisualRoot") as Node3D).show()


func ignores_crowd() -> bool:
	return _is_moving


func blocks_jump() -> bool:
	return _is_moving


func adjust_velocity(velocity: Vector3, _on_floor: bool, delta: float) -> Vector3:
	if not _is_moving:
		return velocity
	_time_left -= delta
	if _time_left < -delta * 0.5:
		return _direction * _END_SPEED
	return _direction * value("distance", 9.0) / maxf(value("time", 0.1), delta)


func after_move(_on_floor: bool) -> void:
	if not _is_moving:
		return
	var here: Vector3 = player.global_position
	if _time_left > -0.005:
		return
	_is_moving = false
	(player.get_node("VisualRoot") as Node3D).show()
	LightningBolts.draw(self, _start + _CHEST, here + _CHEST, 0.6, 0.26, 0.8)
	LightningFx.burst(self, here, 1.8)
	_charge_passed(here)
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), 5.0)
	ThunderLater.book(self, _start, _THUNDER_AFTER, value("radius", 2.0) * player.stats.get_area_multiplier(), hit)
	TwoPlaces.leave(player, _start)


func _charge_passed(here: Vector3) -> void:
	var shock: ShockRules = ShockRules.find(self)
	if shock == null:
		return
	var sample: HitInfo = make_hit(HitInfo.Kind.BLUNT, 0.0, 0.0)
	for foe in LightningTargets.along(self, _start, here, _REACH, {}):
		if not shock.discharge_foe(foe):
			shock.shock_foe(foe, sample.status_time, sample.status_power)
		LightningFx.sparks(self, foe.get_position() + _CHEST)
