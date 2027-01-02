class_name ShieldWall
extends ArmyOrder
## Shield Wall, Raise Warrior's Epic tier. When the crowd closes in from one
## side, the warriors form a line there. The line turns as the player
## runs. It holds and pushes, but the swarm may still walk around its ends.
##
## Active with the "shield_wall" rule. See ArmySim.set_rule().

const _LOOK_TICKS: int = 12
## Enemies further than this do not count, in meters.
const _RANGE: float = 10.0
const _MIN_ENEMIES: int = 8
## How one-sided the crowd must be: 0 is all around, 1 is one direction.
const _MIN_FOCUS: float = 0.42
const _DISTANCE: float = 3.4
const _SPACING: float = 1.0
## The ends of the line bend back toward the player.
const _BEND: float = 0.09
const _MAX_IN_ROW: int = 9
const _ROW_GAP: float = 1.1

## Close enough to its place to brace, and how much wider it gets, in
## meters.
const _IN_PLACE: float = 0.8
const _BRACE: float = 0.22

var _direction: Vector3 = Vector3.ZERO
var _is_formed: bool = false
var _tick: int = 0
## Each warrior's place in the line: x to the side, y forward.
var _slots: Dictionary = {}


func is_active() -> bool:
	return _is_formed


func get_pace() -> float:
	return 1.35


func step(_delta: float) -> void:
	_tick += 1
	if _tick % _LOOK_TICKS != 0:
		return
	_is_formed = false
	for warrior: Summon in _slots:
		warrior.body.brace = 0.0
	if not army.has_rule(&"shield_wall"):
		return
	var threat: Vector3 = _find_threat()
	if threat == Vector3.ZERO:
		return
	if _direction == Vector3.ZERO or _direction.dot(threat) < -0.6:
		_direction = threat
	_direction = _direction.lerp(threat, 0.5).normalized()
	_assign_slots()
	_is_formed = _slots.size() >= 3
	if _is_formed:
		_brace()


func get_place(summon: Summon) -> Vector3:
	if not _slots.has(summon):
		return Vector3.INF
	var slot: Vector2 = _slots[summon]
	var side: Vector3 = _direction.cross(Vector3.UP)
	return army.player.global_position + _direction * slot.y + side * slot.x


## Those who stand in their place close the gaps to the next one.
func _brace() -> void:
	for warrior: Summon in _slots:
		if warrior.position.distance_to(get_place(warrior)) < _IN_PLACE:
			warrior.body.brace = _BRACE


## The side the crowd presses from, or zero when it is all around.
func _find_threat() -> Vector3:
	var origin: Vector3 = army.player.global_position
	var total: Vector3 = Vector3.ZERO
	var enemies: PackedInt32Array = army.horde.query_circle(origin, _RANGE)
	if enemies.size() < _MIN_ENEMIES:
		return Vector3.ZERO
	for index in enemies:
		var way: Vector3 = army.horde.get_agent_position(index) - origin
		way.y = 0.0
		total += way.normalized()
	if total.length() / enemies.size() < _MIN_FOCUS:
		return Vector3.ZERO
	return total.normalized()


## Gives every warrior the place closest to where it stands already:
## sorted from one end of the line to the other.
func _assign_slots() -> void:
	_slots.clear()
	var warriors: Array[Summon] = army.get_warriors()
	var side: Vector3 = _direction.cross(Vector3.UP)
	warriors.sort_custom(func(a: Summon, b: Summon) -> bool:
		return a.position.dot(side) < b.position.dot(side))
	var rows: int = ceili(float(warriors.size()) / _MAX_IN_ROW)
	for n in warriors.size():
		@warning_ignore("integer_division")
		var column: int = n / rows
		var row: int = n % rows
		@warning_ignore("integer_division")
		var columns: int = (warriors.size() + rows - 1) / rows
		var x: float = (column - (columns - 1) * 0.5) * _SPACING
		_slots[warriors[n]] = Vector2(x, _DISTANCE - x * x * _BEND + row * _ROW_GAP)
