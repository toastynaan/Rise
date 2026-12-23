extends ManualSkill
## Battering Ram, the Vanguard's skill. For two seconds the player charges
## behind a shield as wide as a doorway, steered with the camera. It gathers up
## normal enemies and crushes them against the first wall it meets, or throws
## them at the end. It breaks marked walls. Heavy enemies are pushed slowly. A
## boss stops it and takes the whole hit.
##
## With the "shield_bearers" trait (Legendary) two shield-bearers of light run
## beside it: three shields wide, and twice as many bodies.
##
## The player is not safe during the charge.
##
## Values read from the data file: cooldown, time, speed, damage, force, catch
## (most bodies), width (meters).

const _TURN: float = 3.4
const _HEAVY_PACE: float = 0.4
const _HEAVY_PUSH: float = 6.0
const _PER_BODY: float = 0.08
const _WALL_WORTH: float = 1.6
const _MOST_SPLATS: int = 8
const _BLOCKED: float = 0.3
const _BRAND_REACH: float = 1.0

var _left: float = 0.0
var _way: Vector3 = Vector3.FORWARD
var _last_place: Vector3
var _pace: float = 1.0
var _grown_ticks: int = 0
var _carried: Array[int] = []
var _boards: Array[MeshInstance3D] = []
var _bearers: Array[MeshInstance3D] = []
var _horde: HordeSim


func is_charging() -> bool:
	return _left > 0.0


func get_carried_count() -> int:
	return _carried.size()


func _on_pressed() -> void:
	_horde = HordeSim.find(self)
	if _horde == null or is_charging():
		return
	_way = SkillAim.get_flat_direction(player)
	_left = value("time", 2.0)
	_last_place = player.global_position
	_pace = 1.0
	_grown_ticks = 0
	_carried.clear()
	_show_boards()
	AegisFx.ring(self, player.global_position, 2.0)
	Sfx.play(&"dash")
	start_cooldown()


func _exit_tree() -> void:
	_hide_boards()


func ignores_crowd() -> bool:
	return is_charging()


func blocks_jump() -> bool:
	return is_charging()


func adjust_velocity(velocity: Vector3, _on_floor: bool, delta: float) -> Vector3:
	if not is_charging():
		return velocity
	var turn: float = _way.signed_angle_to(SkillAim.get_flat_direction(player), Vector3.UP)
	_way = _way.rotated(Vector3.UP, clampf(turn, -_TURN * delta, _TURN * delta))
	(player.get_node("VisualRoot") as PlayerFacing).turn_toward(_way, delta)
	var speed: float = value("speed", 13.0) * _pace
	return Vector3(_way.x * speed, velocity.y, _way.z * speed)


func after_move(_on_floor: bool) -> void:
	if not is_charging():
		return
	var place: Vector3 = player.global_position
	var step: float = RiftSpots.flat_distance(place, _last_place)
	_last_place = place
	_left -= 1.0 / Engine.physics_ticks_per_second
	_grown_ticks += 1
	var front: Vector3 = place + _way * 1.3
	Destruction.blast(get_tree(), front, 1.6, 30.0)
	_scoop(front)
	_carry(place)
	_push_heavies(front)
	_place_boards(place)
	var wanted: float = value("speed", 13.0) * _pace / Engine.physics_ticks_per_second
	if _meet_boss(front):
		_end(front, _way, 0.5)
	elif _grown_ticks > 6 and (step < wanted * _BLOCKED or not _horde.nav.is_walkable_at(front)):
		_crush(front)
	elif _left <= 0.0:
		_end(front, _way, 1.0)


func _has_bearers() -> bool:
	return player.traits.has(&"shield_bearers")


## Half the width of the whole front.
func _get_half_width() -> float:
	return value("width", 2.4) * 0.5 * player.stats.get_area_multiplier() * (3.0 if _has_bearers() else 1.0)


func _get_most() -> int:
	return int(value("catch", 30.0)) * (2 if _has_bearers() else 1)


func _get_side() -> Vector3:
	return _way.cross(Vector3.UP)


func _scoop(front: Vector3) -> void:
	var half: float = _get_half_width()
	for index in _horde.query_circle(front, half + 0.6):
		var serial: int = _horde.agents.serials[index]
		var offset: Vector3 = RiftSpots.flat(_horde.agents.positions[index] - front)
		if _horde.is_agent_heavy(index) or absf(offset.dot(_way)) > _BRAND_REACH or serial in _carried:
			continue
		if _carried.size() >= _get_most():
			return
		_carried.append(serial)
		_horde.status.put(index, Status.Kind.BRANDED, AegisBrand.TIME, 0.0)
		Sfx.play(&"impact", -14.0)


func _carry(place: Vector3) -> void:
	var row: int = maxi(int(_get_half_width() * 2.0 / 0.55), 3)
	for n in _carried.size():
		var index: int = _horde.agents.find(_carried[n])
		if index == -1:
			continue
		@warning_ignore("integer_division")
		var line: int = n / row
		var slot: Vector3 = place + _way * (1.75 + line * 0.5) + _get_side() * ((n % row) - (row - 1) * 0.5) * 0.55
		slot.y += 0.2 + 0.25 * (n % 3)
		_horde.bodies.carry(index, slot, value("speed", 13.0) * 2.2)


func _push_heavies(front: Vector3) -> void:
	_pace = 1.0
	for index in _horde.query_circle(front, _get_half_width()):
		if _horde.is_agent_heavy(index):
			_pace = _HEAVY_PACE
			_horde.agents.knock_x[index] = _way.x * _HEAVY_PUSH
			_horde.agents.knock_z[index] = _way.z * _HEAVY_PUSH


func _meet_boss(front: Vector3) -> bool:
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(front) <= enemy.radius + 0.8:
			enemy.take_hit(make_hit(HitInfo.Kind.BLUNT, value("damage") * (1.0 + _carried.size() * _PER_BODY), value("force", 14.0)), _way)
			HitStop.stop(0.05)
			return true
	return false


func _crush(front: Vector3) -> void:
	var gore: DeathDirector = DeathDirector.find(self)
	for n in mini(_carried.size(), _MOST_SPLATS):
		var index: int = _horde.agents.find(_carried[n])
		if index != -1 and gore != null:
			gore.show_wall_hit(_horde.get_agent_position(index), -_way * 3.0)
	HitStop.stop(0.05)
	_end(front, -_way, _WALL_WORTH)


## Lets go of everybody. `out` is the way they fly.
func _end(front: Vector3, out: Vector3, worth: float) -> void:
	_left = 0.0
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * worth, value("force", 14.0) * 0.4)
	for serial in _carried:
		var index: int = _horde.agents.find(serial)
		if index == -1:
			continue
		_horde.damage_agent(index, hit, out)
		if _horde.agents.healths[index] > 0.0:
			_horde.bodies.toss(index, out * randf_range(8.0, 13.0) + Vector3.UP * randf_range(4.0, 7.0), value("damage") * 0.5, definition.id)
	_carried.clear()
	for index in _horde.query_circle(front, _get_half_width()):
		if _horde.is_agent_heavy(index):
			_horde.damage_agent(index, hit, _way)
	AegisFx.ring(self, front, 2.4)
	AegisFx.pieces(self, front + Vector3.UP, 14, out)
	GameEvents.camera_shake_requested.emit(0.5)
	Sfx.play(&"impact")
	_hide_boards()


func _show_boards() -> void:
	_hide_boards()
	for n in 3 if _has_bearers() else 1:
		var board: MeshInstance3D = SoulLook.show(AegisLook.tower(), AegisLook.light())
		_boards.append(board)
		if n > 0:
			_bearers.append(AegisLook.body(0.3))
	for visual: MeshInstance3D in _boards + _bearers:
		visual.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		Level.of(self).add_child(visual)


func _place_boards(place: Vector3) -> void:
	var width: float = value("width", 2.4) * player.stats.get_area_multiplier()
	var grown: float = minf(_grown_ticks / 8.0, 1.0)
	for n in _boards.size():
		var slot: Vector3 = place + _get_side() * width * [0.0, 1.0, -1.0][n]
		_boards[n].global_transform = SoulLook.aim(slot + _way * 1.15 + Vector3.UP * 1.05, _way, Vector3(width / 0.64 * grown, 2.1, 2.0))
		if n > 0:
			_bearers[n - 1].global_transform = SoulLook.aim(slot, _way, Vector3.ONE)
			var look: ShaderMaterial = _bearers[n - 1].material_override
			look.set_shader_parameter("single_walk", _grown_ticks * 0.35)
			look.set_shader_parameter("leg_swing", 0.9)


func _hide_boards() -> void:
	for visual: MeshInstance3D in _boards + _bearers:
		if is_instance_valid(visual):
			visual.queue_free()
	_boards.clear()
	_bearers.clear()
