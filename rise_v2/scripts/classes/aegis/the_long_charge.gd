extends AegisStep
## The Long Charge, the Vanguard's Mythic: while the player keeps running,
## shields of light join the line beside them, one a second, up to nine. The
## line plows through normal enemies and costs no barrier. Stopping or breaking
## ends it.

const _MOST: int = 9
const _GAP: float = 1.15
const _SPEED: float = 3.5
## Seconds the player may slow down, say in a turn.
const _SLACK: float = 0.35
const _HALF_DEPTH: float = 0.8
const _DAMAGE: float = 12.0
const _FORCE: float = 10.0
const _AGAIN: float = 0.9

var _time: float = 0.0
var _slack: float = 0.0
var _forget: float = 0.0
var _struck: Dictionary = {}
var _shields: Array[MeshInstance3D] = []
var _way: Vector3 = Vector3.FORWARD


func get_count() -> int:
	return mini(int(_time), _MOST)


func _end() -> void:
	for shield in _shields:
		if is_instance_valid(shield):
			shield.queue_free()


func _on_broke(_broken: BarrierBreak) -> void:
	_time = 0.0


func _step(delta: float) -> void:
	_slack = 0.0 if player.get_horizontal_speed() >= _SPEED and player.get_move_direction().length() > 0.1 else _slack + delta
	_time = _time + delta if _slack < _SLACK and barrier.is_up() else 0.0
	_forget -= delta
	if _forget <= 0.0:
		_forget = _AGAIN
		_struck.clear()
	if player.get_horizontal_speed() > 1.0:
		_way = _way.lerp(RiftSpots.flat(player.velocity).normalized(), minf(8.0 * delta, 1.0)).normalized()
	_show()
	if get_count() > 0:
		_plow()


func _get_place(n: int) -> Vector3:
	var side: float = 1.0 if n % 2 == 0 else -1.0
	@warning_ignore("integer_division")
	var step: int = n / 2 + 1
	return player.global_position + _way.cross(Vector3.UP) * side * step * _GAP - _way * step * 0.35 + _way * 0.8


func _plow() -> void:
	var count: int = get_count()
	var left: Vector3 = _get_place(maxi(count - 1 if count % 2 == 0 else count - 2, 0))
	var right: Vector3 = _get_place(count - 1 if count % 2 == 1 else count - 2)
	var hit: HitInfo = aegis.make_hit(&"the_long_charge", _DAMAGE, _FORCE)
	hit.throws = true
	for foe in LightningTargets.along(self, left, right, _HALF_DEPTH, _struck):
		var index: int = foe.get_index()
		if index != -1 and not horde.is_agent_heavy(index):
			foe.strike(hit, _way)


func _show() -> void:
	while _shields.size() < get_count():
		var shield: MeshInstance3D = SoulLook.show(AegisLook.tower(), AegisLook.light())
		Level.of(self).add_child(shield)
		shield.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_shields.append(shield)
	for n in _shields.size():
		_shields[n].visible = n < get_count()
		var grown: float = clampf(_time - n - 1.0, 0.0, 0.25) * 4.0
		_shields[n].global_transform = SoulLook.aim(_get_place(n) + Vector3.UP * 0.95, _way, Vector3.ONE * 1.7 * maxf(grown, 0.05))
		_shields[n].set_instance_shader_parameter("strength", 0.75)
