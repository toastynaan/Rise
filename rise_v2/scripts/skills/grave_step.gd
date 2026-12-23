extends ManualSkill
## Grave Step, the movement skill of both Necromancy classes. The player
## sinks into the floor and climbs out further on. Nothing can hurt them on
## the way. Every summon close by comes up beside them, and a grave stays
## open where they sank.
##
## Values read from the data file: cooldown, distance, time.
##
## Trait handled here:
##   endless_graveyard   comes up at any grave the player looks at

const _SUMMON_RANGE: float = 10.0
const _GRAVE_RANGE: float = 30.0
## How close to a grave the player must look, in meters.
const _GRAVE_AIM: float = 2.5
const _SINK_DEPTH: float = 2.1
const _SINK_TIME: float = 0.1
const _RISE_TIME: float = 0.22
## Safe for a moment after coming up, in seconds.
const _GRACE: float = 0.3
const _TRAIL_TICKS: int = 3

var _time_left: float = 0.0
var _direction: Vector3 = Vector3.FORWARD
var _army: ArmySim
var _tick: int = 0


func _on_pressed() -> void:
	_army = ArmySim.find(self)
	if _army == null:
		return
	_direction = player.get_move_direction()
	if _direction.length() < 0.1:
		_direction = player.get_facing_direction()
	_direction = _direction.normalized()
	_time_left = value("time", 0.35)
	player.health.block_damage_for(_time_left + _GRACE)
	start_cooldown()
	var start: Vector3 = player.global_position
	var target: Grave = _find_target()
	_army.graves.add(start)
	_show(start)
	_sink_body()
	if target != null:
		player.global_position = target.position + Vector3.UP * 0.1
		player.reset_physics_interpolation()
		_direction = Vector3.ZERO
		_bring_army(start, target.position)
	else:
		_bring_army(start, _find_end(start))
	Sfx.play(&"raise", -2.0)


func ignores_crowd() -> bool:
	return _time_left > 0.0


func blocks_jump() -> bool:
	return _time_left > 0.0


func adjust_velocity(velocity: Vector3, _on_floor: bool, delta: float) -> Vector3:
	if _time_left <= 0.0:
		return velocity
	_time_left -= delta
	_tick += 1
	# The earth heaves along the way.
	if _tick % _TRAIL_TICKS == 0 and _direction != Vector3.ZERO:
		_army.bones.dirt(player.global_position, 4, 3.5, 0.5)
	if _time_left <= 0.0:
		_rise_body()
	var pace: float = value("distance", 8.0) / value("time", 0.35)
	return Vector3(_direction.x * pace, velocity.y, _direction.z * pace)


## The open grave the player looks at, or null.
func _find_target() -> Grave:
	if not player.traits.has(&"endless_graveyard"):
		return null
	return _army.graves.find_nearest(SkillAim.get_ground_point(player, _GRAVE_RANGE), _GRAVE_AIM)


## Where the way ahead ends, for the summons that follow.
func _find_end(start: Vector3) -> Vector3:
	var end: Vector3 = start
	for n in int(value("distance", 8.0)):
		if not _army.horde.nav.is_walkable_at(end + _direction):
			break
		end += _direction
	return end


func _bring_army(start: Vector3, end: Vector3) -> void:
	for summon in _army.summons:
		if not summon.is_up() or summon.is_led or summon.position.distance_to(start) > _SUMMON_RANGE:
			continue
		var place: Vector3 = end + Vector3(cos(summon.home_angle), 0.0, sin(summon.home_angle)) * randf_range(1.8, 3.2)
		if not _army.horde.nav.is_walkable_at(place):
			place = end
		place.y = _army.horde.nav.height_at(place)
		summon.sink(place)


func _show(place: Vector3) -> void:
	GraveFlash.spawn(Level.of(self), place, 2.2, 0.8)
	_army.sprouts.hands(place, 0.6, 5, 0.35, 0.9)
	_army.bones.dirt(place, 14, 5.0, 0.7)


## Only the look of the player sinks. The body stays on the floor.
func _sink_body() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(player.get_node("VisualRoot"), "position:y", -_SINK_DEPTH, _SINK_TIME)


func _rise_body() -> void:
	_show(player.global_position)
	var tween: Tween = create_tween()
	tween.tween_property(player.get_node("VisualRoot"), "position:y", 0.0, _RISE_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
