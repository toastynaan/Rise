extends ManualSkill
## Ice Slide, the movement skill of both Frost classes. The player shoots
## forward on a ribbon of ice and steers as they slide. The ribbon stays:
## the player runs faster on it, and enemies on it are Chilled.
##
## Values read from the data file: cooldown, speed, time, ribbon_time,
## ribbon_pace (share of speed gained on the ribbon), slow.

const _STEER: float = 3.2
const _SHEET_GAP: float = 1.0
const _SHEET_RADIUS: float = 1.15

var _time_left: float = 0.0
var _direction: Vector3 = Vector3.FORWARD
var _last_sheet: Vector3 = Vector3.INF


func _on_pressed() -> void:
	_direction = player.get_move_direction()
	if _direction.length() < 0.1:
		_direction = player.get_facing_direction()
	_direction = _direction.normalized()
	_time_left = value("time", 0.6)
	_last_sheet = Vector3.INF
	FrostFx.burst(self, player.global_position, 1.8)
	Sfx.play(&"dash")
	start_cooldown()


func _exit_tree() -> void:
	player.stats.set_pace(definition.id, 0.0)


func _physics_process(delta: float) -> void:
	super(delta)
	var is_on: bool = IceSheets.find(self).is_on(player.global_position, definition.id)
	player.stats.set_pace(definition.id, value("ribbon_pace", 0.35) if is_on else 0.0)


func ignores_crowd() -> bool:
	return _time_left > 0.0


func adjust_velocity(velocity: Vector3, _on_floor: bool, delta: float) -> Vector3:
	if _time_left <= 0.0:
		return velocity
	_time_left -= delta
	var wish: Vector3 = player.get_move_direction()
	if wish.length() > 0.1:
		var turn: float = _direction.signed_angle_to(wish.normalized(), Vector3.UP)
		_direction = _direction.rotated(Vector3.UP, clampf(turn, -_STEER * delta, _STEER * delta))
	(player.get_node("VisualRoot") as PlayerFacing).turn_toward(_direction, delta)
	var speed: float = value("speed", 17.0)
	return Vector3(_direction.x * speed, velocity.y, _direction.z * speed)


func after_move(_on_floor: bool) -> void:
	if _time_left <= 0.0:
		return
	var place: Vector3 = player.global_position
	if _last_sheet != Vector3.INF and _last_sheet.distance_to(place) < _SHEET_GAP:
		return
	_last_sheet = place
	var sheet: IceSheet = IceSheets.lay(self, place, _SHEET_RADIUS, value("ribbon_time", 4.0) * player.stats.get_duration_multiplier(), definition.id, IceSheet.Look.ICE)
	if sheet != null:
		sheet.chill_share = value("slow", 0.45)
	var side: Vector3 = _direction.cross(Vector3.UP)
	for hand: float in [-1.0, 1.0]:
		IceSpikes.raise(self, place + side * hand * 0.95, randf_range(0.3, 0.6), 0.3, 0.25, side * hand * 0.8 - _direction * 0.3)
