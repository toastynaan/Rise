extends ManualSkill
## Winter Ride, the Winter Huntsman's skill. The Spirit of Winter bounds to
## the player and takes them on its back. They ride where the camera looks,
## at twice the player's run speed. Normal enemies in the way are Frozen and
## cannot hurt the rider. Tough ones turn Brittle, and can. With no Spirit,
## one comes for the ride.
##
## Values read from the data file: cooldown, damage, time (of the ride),
## freeze (seconds).
##
## Traits handled here:
##   white_pack  six small wolves run beside the rider and stay a while
##   long_night  where the ride ends, the Spirit howls all round. The ice of
##               everyone near breaks, and it hunts on at its full size

const _SPEED_SCALE: float = 2.0
const _STEER: float = 4.5
const _HALF_WIDTH: float = 1.5
const _END_SPEED: float = 7.0
const _SADDLE: float = 0.62
const _PACK: int = 6
const _NIGHT_REACH: float = 18.0
## Normal enemies this near do not get to strike the rider.
const _SAFE_REACH: float = 3.5
const _COMES_FROM: float = 9.0

var _wolf: SpiritWolf
var _left: float = 0.0
var _is_riding: bool = false
## One last tick, in which the player slows to a run.
var _is_ending: bool = false
var _direction: Vector3 = Vector3.FORWARD
var _last: Vector3
var _struck: Dictionary = {}
var _hit: HitInfo
var _horde: HordeSim


func _on_pressed() -> void:
	_horde = HordeSim.find(self)
	if _horde == null or is_instance_valid(_wolf):
		return
	_direction = SkillAim.get_flat_direction(player)
	_wolf = SpiritWolf.find(self)
	if _wolf == null or _wolf.state == SpiritWolf.State.GO:
		if _wolf != null:
			_wolf.remove_from_group("spirit_wolf")
		_wolf = SpiritWolf.call_to(player, RiftSpots.find_open(_horde, player.global_position + _direction * _COMES_FROM))
		_wolf.is_guest = true
	_left = value("time", 3.0)
	_struck.clear()
	_hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	_wolf.carry()
	Sfx.play(&"dash")
	start_cooldown()


func _exit_tree() -> void:
	if _is_riding:
		_seat(0.0)
		if is_instance_valid(_wolf):
			_wolf.let_go()


func is_riding() -> bool:
	return _is_riding


func ignores_crowd() -> bool:
	return _is_riding


func blocks_jump() -> bool:
	return _is_riding


func adjust_velocity(velocity: Vector3, _on_floor: bool, delta: float) -> Vector3:
	if not _is_riding:
		return velocity
	if _is_ending:
		return velocity.slide(Vector3.UP).limit_length(_END_SPEED)
	var wish: float = _direction.signed_angle_to(SkillAim.get_flat_direction(player), Vector3.UP)
	_direction = _direction.rotated(Vector3.UP, clampf(wish, -_STEER * delta, _STEER * delta))
	(player.get_node("VisualRoot") as PlayerFacing).turn_toward(_direction, delta)
	var speed: float = (player.get_node("Walk") as PlayerWalk).run_speed * _SPEED_SCALE
	return Vector3(_direction.x * speed, velocity.y, _direction.z * speed)


func after_move(_on_floor: bool) -> void:
	if not is_instance_valid(_wolf):
		_wolf = null
		_is_riding = false
		return
	if not _is_riding:
		if _wolf.is_carrying():
			_mount()
		return
	if _is_ending:
		_dismount()
		return
	_left -= get_physics_process_delta_time()
	_seat(_SADDLE * _wolf.size)
	_wolf.heading = _direction
	_calm_crowd()
	_run_over(_last, player.global_position + _direction * 1.2)
	_last = player.global_position
	_is_ending = _left <= 0.0


func _mount() -> void:
	_is_riding = true
	_is_ending = false
	_last = player.global_position
	GameEvents.camera_shake_requested.emit(0.2)
	if player.traits.has(&"white_pack"):
		var beside: Vector3 = _direction.cross(Vector3.UP)
		for n in _PACK:
			SnowPack.of(player).join(_last + beside * (2.0 + n / 2) * (1.0 if n % 2 == 0 else -1.0))


func _dismount() -> void:
	_is_riding = false
	_seat(0.0)
	var has_night: bool = player.traits.has(&"long_night")
	if has_night:
		_wolf.is_guest = false
		_wolf.time_left = SpiritWolf.STAY
		_wolf.size_goal = SpiritWolf.MOST_SIZE
		HowlWave.send_round(player, player.global_position, _NIGHT_REACH, make_hit(HitInfo.Kind.BLUNT, value("damage"), 4.0))
		FrostFx.burst(self, player.global_position, 4.0)
		GameEvents.camera_shake_requested.emit(0.5)
	_wolf.let_go()
	_wolf = null


func _run_over(from: Vector3, to: Vector3) -> void:
	var ice: IceRules = _horde.status.ice
	for foe in LightningTargets.along(self, from, to, _HALF_WIDTH, _struck):
		_struck[foe.get_key()] = true
		foe.strike(_hit, _direction)
		if not foe.is_alive():
			continue
		_horde.status.marks.mark_foe(foe)
		if foe.get_index() != -1:
			ice.freeze(foe.get_index(), value("freeze", 3.0))
		else:
			ice.freeze_boss(foe.get_boss(), value("freeze", 3.0))
		FrostFx.chips(self, foe.get_position() + Vector3.UP)


func _calm_crowd() -> void:
	var agents: HordeAgents = _horde.agents
	for index in _horde.query_circle(player.global_position, _SAFE_REACH):
		if not _horde.is_agent_heavy(index):
			agents.attack_cooldowns[index] = maxf(agents.attack_cooldowns[index], 0.25)


## The body sits this high. The player themselves stay on the floor.
func _seat(height: float) -> void:
	(player.get_node("VisualRoot") as Node3D).position.y = height
