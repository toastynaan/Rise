extends ManualSkill
## Ice Ram, the Icebreaker's skill. The player charges behind a prow of ice
## and scoops up normal enemies. Where the charge ends, or at a wall, they
## are all crushed. A heavy enemy or boss stops it, takes the whole impact
## and turns Brittle.
##
## With the "iceberg" trait (Legendary) the prow is larger, the player can
## steer, and enemies it brushes past are Frozen.
##
## Values read from the data file: cooldown, distance, speed, damage, force,
## catch (most enemies carried), status_time (seconds of Brittle).

const _REACH: float = 1.7
const _BRUSH_REACH: float = 3.6
const _BRUSH_FREEZE: float = 2.5
const _STEER: float = 2.6
const _ROW: int = 6
const _GRACE: float = 0.3
## Added to the blow on a heavy enemy or boss for each body carried.
const _PER_BODY: float = 0.12
const _MAX_SPLATS: int = 8

var _run_left: float = 0.0
## True for the tick after the blow, in which the player stands.
var _has_struck: bool = false
var _direction: Vector3 = Vector3.FORWARD
var _last_place: Vector3 = Vector3.ZERO
var _carried: Array[int] = []
var _prow: IceProw
var _horde: HordeSim


func _on_pressed() -> void:
	_horde = HordeSim.find(self)
	if _horde == null:
		return
	_direction = SkillAim.get_flat_direction(player)
	_run_left = value("distance", 14.0)
	_last_place = player.global_position
	_carried.clear()
	player.health.block_damage_for(_run_left / value("speed", 19.0) + _GRACE)
	_prow = IceProw.new()
	_prow.size = 1.45 if _is_iceberg() else 1.0
	Level.of(self).add_child(_prow)
	_prow.follow(player.global_position, _direction)
	Sfx.play(&"dash")
	start_cooldown()


func _exit_tree() -> void:
	if is_instance_valid(_prow):
		_prow.queue_free()


func ignores_crowd() -> bool:
	return _run_left > 0.0


func blocks_jump() -> bool:
	return _run_left > 0.0


func adjust_velocity(velocity: Vector3, _on_floor: bool, delta: float) -> Vector3:
	if _has_struck:
		_has_struck = false
		return Vector3(0.0, velocity.y, 0.0)
	if _run_left <= 0.0:
		return velocity
	var wish: Vector3 = player.get_move_direction()
	if _is_iceberg() and wish.length() > 0.1:
		var turn: float = _direction.signed_angle_to(wish.normalized(), Vector3.UP)
		_direction = _direction.rotated(Vector3.UP, clampf(turn, -_STEER * delta, _STEER * delta))
	(player.get_node("VisualRoot") as PlayerFacing).turn_toward(_direction, delta)
	var speed: float = value("speed", 19.0)
	return Vector3(_direction.x * speed, velocity.y, _direction.z * speed)


func after_move(_on_floor: bool) -> void:
	if _run_left <= 0.0:
		return
	var place: Vector3 = player.global_position
	var step: float = Vector2(place.x - _last_place.x, place.z - _last_place.z).length()
	_last_place = place
	_run_left -= value("speed", 19.0) / Engine.physics_ticks_per_second
	_prow.follow(place, _direction)
	_scoop(place + _direction * 1.3)
	_carry(place)
	if _is_iceberg():
		_brush(place)
	var front: Vector3 = place + _direction * 1.4
	if _meets_big_one(front):
		_run_left = 0.0
	var is_blocked: bool = step < value("speed", 19.0) / Engine.physics_ticks_per_second * 0.35 or not _horde.nav.is_walkable_at(front)
	if _run_left <= 0.0 or is_blocked:
		_crush(front)


func _is_iceberg() -> bool:
	return player.traits.has(&"iceberg")


func _scoop(front: Vector3) -> void:
	var reach: float = _REACH * (1.3 if _is_iceberg() else 1.0)
	for serial in _horde.bodies.force.pick_light(front, reach, int(value("catch", 25.0)) - _carried.size()):
		if serial not in _carried:
			_carried.append(serial)


func _carry(place: Vector3) -> void:
	var side: Vector3 = _direction.cross(Vector3.UP)
	for n in _carried.size():
		var index: int = _horde.agents.find(_carried[n])
		if index == -1:
			continue
		@warning_ignore("integer_division")
		var row: int = n / _ROW
		@warning_ignore("integer_division")
		var slot: Vector3 = place + _direction * (1.9 + (row / 2) * 0.55) + side * ((n % _ROW) - (_ROW - 1) * 0.5) * 0.6
		slot.y += 0.25 + (row % 2) * 0.85
		_horde.bodies.carry(index, slot, value("speed", 19.0) * 2.0)


func _brush(place: Vector3) -> void:
	var ice: IceRules = _horde.status.ice
	for index in _horde.query_circle(place, _BRUSH_REACH):
		if _horde.agents.serials[index] not in _carried and not ice.is_iced(index) and ice.can_freeze(index):
			ice.freeze(index, _BRUSH_FREEZE * player.stats.get_duration_multiplier())


## True if a heavy enemy or a boss stands in the way. It takes the blow.
func _meets_big_one(front: Vector3) -> bool:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * (1.0 + _carried.size() * _PER_BODY), value("force", 14.0))
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(front) <= enemy.radius + 0.9:
			enemy.take_hit(hit, _direction)
			return true
	for index in _horde.query_circle(front, _REACH):
		if _horde.is_agent_heavy(index):
			_horde.damage_agent(index, hit, _direction)
			return true
	return false


func _crush(front: Vector3) -> void:
	_run_left = 0.0
	_has_struck = true
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 14.0))
	hit.status = Status.Kind.NONE
	var gore: DeathDirector = DeathDirector.find(self)
	var splats: int = 0
	for serial in _carried:
		var index: int = _horde.agents.find(serial)
		if index == -1:
			continue
		if gore != null and splats < _MAX_SPLATS:
			splats += 1
			gore.show_wall_hit(_horde.get_agent_position(index), -_direction * 3.0)
		_horde.damage_agent(index, hit, _direction)
		if _horde.get_agent_health(index) > 0.0:
			_horde.bodies.toss(index, _direction * randf_range(3.0, 7.0) + Vector3.UP * 4.0)
	_carried.clear()
	_prow.shatter()
	Destruction.blast(get_tree(), front, 2.4, value("force", 14.0) * 1.5)
	FrostFx.burst(self, front, 3.4)
	IceSpikes.ring(self, front, 1.8, 1.4, 0.25)
	GameEvents.camera_shake_requested.emit(0.5)
	HitStop.stop(0.05)
	Sfx.play(&"impact")
