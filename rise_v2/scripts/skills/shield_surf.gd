extends ManualSkill
## Shield Surf, the movement skill of both Aegis classes. The player rides a
## shield over the heads of the crowd and steers it. Everything ridden over is
## hurt and Branded. Jump ends the ride early with a high leap. Ground attacks
## miss, but arrows and the leaps of bosses still hit.
##
## Values read from the data file: cooldown, time, speed, damage, leap (speed
## upward), width.

const _HEIGHT: float = 1.95
const _CLIMB: float = 11.0
const _TURN: float = 6.0
const _DROP_SPEED: float = 14.0
const _LONGEST_FALL: float = 1.5

var _left: float = 0.0
var _fall_left: float = 0.0
var _wants_leap: bool = false
var _way: Vector3 = Vector3.FORWARD
var _last_place: Vector3
var _struck: Dictionary = {}
var _board: MeshInstance3D


func is_riding() -> bool:
	return _left > 0.0


func _ready() -> void:
	(player.get_node("Input") as PlayerInput).jump_pressed.connect(leap)
	_board = SoulLook.show(AegisLook.kite(), AegisLook.light())
	_board.top_level = true
	_board.visible = false
	add_child(_board)


func _exit_tree() -> void:
	EnemyAttacks.passes_under = false


## Ends the ride with a high jump. Does nothing while the player walks.
func leap() -> void:
	_wants_leap = is_riding()


func _on_pressed() -> void:
	if is_riding():
		return
	_way = player.get_move_direction()
	_way = _way.normalized() if _way.length() > 0.1 else player.get_facing_direction()
	_left = value("time", 1.5)
	_fall_left = 0.0
	_last_place = player.global_position
	_struck.clear()
	_wants_leap = false
	EnemyAttacks.passes_under = true
	AegisFx.ring(self, player.global_position, 1.6)
	Sfx.play(&"dash")
	start_cooldown()


func ignores_crowd() -> bool:
	return is_riding() or _fall_left > 0.0


func blocks_jump() -> bool:
	return is_riding()


func adjust_velocity(velocity: Vector3, _on_floor: bool, delta: float) -> Vector3:
	if not is_riding():
		if _fall_left > 0.0:
			return Vector3(_way.x * value("speed", 11.0), -_DROP_SPEED, _way.z * value("speed", 11.0))
		return velocity
	_left -= delta
	var steer: Vector3 = player.get_move_direction()
	if steer.length() > 0.1:
		_way = _way.lerp(steer.normalized(), minf(_TURN * delta, 1.0)).normalized()
	var speed: float = value("speed", 11.0)
	if _wants_leap:
		_stop()
		AegisFx.ring(self, player.global_position, 2.0)
		return Vector3(_way.x * speed, value("leap", 14.0), _way.z * speed)
	if _left <= 0.0:
		_stop()
		_fall_left = _LONGEST_FALL
	var horde: HordeSim = HordeSim.find(self)
	var place: Vector3 = player.global_position
	var up: float = clampf((horde.nav.height_at(place) + _HEIGHT - place.y) * 12.0, -6.0, _CLIMB)
	return Vector3(_way.x * speed, up, _way.z * speed)


func after_move(on_floor: bool) -> void:
	if _fall_left > 0.0:
		_fall_left -= 1.0 / Engine.physics_ticks_per_second
		if on_floor or _fall_left <= 0.0:
			_fall_left = 0.0
			DustClouds.puff(self, player.global_position, 0.6)
	if not is_riding():
		return
	var place: Vector3 = player.global_position
	(player.get_node("VisualRoot") as PlayerFacing).turn_toward(_way, 1.0 / Engine.physics_ticks_per_second)
	for foe in LightningTargets.along(self, _last_place, place, value("width", 1.2), _struck):
		foe.strike(make_hit(HitInfo.Kind.BLUNT, value("damage"), 4.0), _way)
		AegisFx.stamp(self, foe.get_position() + Vector3.UP * 0.4, _way, 0.7)
		Sfx.play(&"impact", -13.0)
	_last_place = place


func _process(_delta: float) -> void:
	_board.visible = is_riding()
	if is_riding():
		var lying: Basis = Basis.looking_at(_way, Vector3.UP) * Basis(Vector3.RIGHT, -PI * 0.46)
		_board.global_transform = Transform3D(lying * Basis.from_scale(Vector3.ONE * 1.9), player.get_global_transform_interpolated().origin + Vector3.DOWN * 0.08)


func _stop() -> void:
	_left = 0.0
	_wants_leap = false
	EnemyAttacks.passes_under = false
