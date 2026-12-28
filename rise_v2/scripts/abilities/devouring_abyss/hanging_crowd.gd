class_name HangingCrowd
extends Node3D
## One By the Fingertips: the normal enemies that hang from the rim of the
## open hole. They are Marked and harmless. Those that start Fading lose
## their grip and fall. When the hole shrinks the rest climb out.
##
## Class steps:
##   can_lead    the hole goes where the player looks and takes everybody
##               along. New ones drop in as it reaches them (Lead the Pit)
##   gives_back  whoever still hangs at the end falls in, and is thrown up two
##               seconds later, Marked and Fading (What the Pit Gives Back)
##
## Made by the skill: set the values and add it to the level.

const _DEEP: float = 1.15
const _TAKE_TICKS: int = 4
const _INSIDE: float = 0.22
const _PULL: float = 0.3
const _WAIT: float = 2.0
const _THROW: float = 9.0
const _MARK_TIME: float = 10.0
## Under the line at which they fade.
const _UNDER: float = 0.95

var hole: HungryHole
var most: int = 30
var seconds: float = 3.0
var aim_range: float = 16.0
var can_lead: bool = false
var gives_back: bool = false

var _horde: HordeSim
## The serial that hangs in each place along the rim. 0 is a free place.
var _slots: PackedInt32Array
var _tick: int = 0
var _wait: float = 0.0
var _store: RiftStore


func count_hanging() -> int:
	return _slots.size() - _slots.count(0)


func _ready() -> void:
	_horde = HordeSim.find(self)
	_store = RiftStore.new(_horde)
	_slots.resize(most)
	_slots.fill(0)
	_horde.status.rift.settlers.append(_hold)
	_take()


func _exit_tree() -> void:
	if not is_instance_valid(_horde) or _horde.status == null:
		return
	_horde.status.rift.settlers.erase(_hold)
	_let_all_climb()
	_store.let_out(hole.global_position if is_instance_valid(hole) else global_position)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(hole):
		queue_free()
		return
	_tick += 1
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_throw_up()
			queue_free()
		return
	seconds -= delta
	if can_lead:
		hole.led_to = SkillAim.get_ground_point(hole.player, aim_range)
	if _tick % _TAKE_TICKS == 0:
		_take()
	_drop_fading()
	if seconds > 0.0:
		return
	if gives_back and count_hanging() > 0:
		_swallow_rest()
		_wait = _WAIT
		hole.stay(_WAIT + 2.0)
	else:
		_let_all_climb()
		queue_free()


## Everybody normal on the hole loses the floor.
func _take() -> void:
	var agents: HordeAgents = _horde.agents
	for index in _horde.query_circle(hole.global_position, HungryHole.WIDE):
		var serial: int = agents.serials[index]
		if not _horde.status.rift.can_fold(index) or _slots.has(serial):
			continue
		var slot: int = _find_slot(agents.positions[index])
		if slot == -1:
			return
		_slots[slot] = serial
		_horde.bodies.hang(index, -_DEEP, 0.3)
		_horde.status.marks.mark(index)


## The free place nearest to where it stands.
func _find_slot(place: Vector3) -> int:
	var way: Vector3 = place - hole.global_position
	var first: int = posmod(roundi(atan2(way.x, way.z) / TAU * most), most)
	for n in most:
		@warning_ignore("integer_division")
		var step: int = (n + 1) / 2 * (1 if n % 2 == 1 else -1)
		if _slots[posmod(first + step, most)] == 0:
			return posmod(first + step, most)
	return -1


func _get_way(slot: int) -> Vector3:
	var angle: float = TAU * slot / most
	return Vector3(sin(angle), 0.0, cos(angle))


## Where its number is now, or -1 when it is dead or something took it.
func _find(slot: int) -> int:
	if _slots[slot] == 0:
		return -1
	var index: int = _horde.agents.find(_slots[slot])
	if index == -1 or not _horde.bodies.has(index, HordeBodies.Flag.HANGING):
		_slots[slot] = 0
		return -1
	return index


## Runs after everybody has moved.
func _hold(_delta: float) -> void:
	if not is_instance_valid(hole):
		return
	var agents: HordeAgents = _horde.agents
	for slot in _slots.size():
		var index: int = _find(slot)
		if index == -1:
			continue
		var way: Vector3 = _get_way(slot)
		var goal: Vector3 = hole.global_position + way * (hole.radius - _INSIDE)
		var place: Vector3 = agents.positions[index]
		var next: Vector3 = place + RiftSpots.flat(goal - place).limit_length(_PULL)
		if _horde.nav.is_walkable_at(next):
			agents.positions[index] = next
			agents.cells[index] = maxi(_horde.nav.cell_at(next), 0)
		agents.hold_times[index] = 0.3
		agents.spins[index] = 0.0
		agents.tilts[index] = 0.0
		# It clings to the wall in front of it.
		agents.yaws[index] = atan2(-way.x, -way.z)


func _drop_fading() -> void:
	for slot in _slots.size():
		var index: int = _find(slot)
		if index == -1:
			continue
		if _tick % 30 == 0:
			_horde.status.marks.mark(index)
		if _horde.status.marks.is_fading(index) and hole.rule.swallow(index):
			_slots[slot] = 0


## They stand at the edge again, and come up out of it.
func _let_all_climb() -> void:
	for slot in _slots.size():
		var index: int = _find(slot)
		if index == -1:
			continue
		_slots[slot] = 0
		var center: Vector3 = hole.global_position if is_instance_valid(hole) else _horde.agents.positions[index]
		var edge: Vector3 = RiftSpots.find_open(_horde, center + _get_way(slot) * (HungryHole.WIDE + 0.3))
		if edge.is_finite():
			_horde.agents.positions[index] = edge
			_horde.agents.cells[index] = maxi(_horde.nav.cell_at(edge), 0)
		_horde.bodies.set_on_floor(index)
		_horde.agents.positions[index].y -= _DEEP * 0.8


func _swallow_rest() -> void:
	for slot in _slots.size():
		var index: int = _find(slot)
		if index == -1:
			continue
		_slots[slot] = 0
		_horde.bodies.set_on_floor(index)
		SoulFx.tear(self, _horde.agents.positions[index], _horde.agents.yaws[index], _horde.get_body(index))
		_store.take(index)
	VoidFx.implode(self, hole.global_position, HungryHole.WIDE + 0.6)
	Sfx.play(&"well", -6.0)


func _throw_up() -> void:
	var place: Vector3 = hole.global_position
	var agents: HordeAgents = _horde.agents
	var marks: MarkRules = _horde.status.marks
	for serial in _store.spill(place, most):
		var index: int = agents.find(serial)
		if index == -1:
			continue
		marks.mark(index, _MARK_TIME)
		agents.healths[index] = minf(agents.healths[index], agents.max_healths[index] * marks.get_line(index) * _UNDER)
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(0.6, 2.6)
		_horde.bodies.toss(index, way + Vector3.UP * randf_range(0.7, 1.0) * _THROW)
	VoidFx.ring(self, place, HungryHole.WIDE + 1.5)
	SoulFx.ring(self, place, HungryHole.WIDE)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"breach", -5.0)
