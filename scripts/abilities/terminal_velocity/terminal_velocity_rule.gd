class_name TerminalVelocityRule
extends TraitRule
## The rule of the Terminal Velocity Fusion (Void + Force). Runs while the
## player has the "terminal_velocity" trait. See VoidRules.
##
## A light body that Force throws does not stop where it lands. It drops
## through the floor or the wall, comes out above the toughest enemy near the
## player and falls again, half as hard again each time. After three falls it
## stays down. An armored body falls only once more. At most 12 fall at once.
##
## ForceThrows tells it of every throw through `force.falls`, which is null
## without the Fusion. Its own drops are part of the same throw and start no
## new one. A body thrown with bodies.toss() does not take part.

const SOURCE: StringName = &"terminal_velocity"
const MOST_FALLING: int = 12
const FALLS: int = 3
const HARD_FALLS: int = 1
const HEIGHT: float = 6.0
const REACH: float = 15.0
const HARDER: float = 1.5
const _LEAST_IMPACT: float = 4.0
const _RADIUS: float = 1.3
const _START_SPEED: float = 5.0
const _SCATTER: float = 0.45
const _STAGGER_TIME: float = 1.8
## A body that has touched the floor without a landing is forgotten.
const _FORGET_TICKS: int = 20
const _IN_USE: int = HordeSteering.IN_AIR


## A body on its way.
class Fall:
	var impact: float
	var left: int
	## True once it has gone through a floor.
	var is_falling: bool = false
	var idle: int = 0


## Drops made since the level began, and bodies that finished all of theirs.
var drop_count: int = 0
var finished_count: int = 0

var _falls: Dictionary = {}
## Serials that land as usual for now, and for how many seconds still.
var _spared: Dictionary = {}
## Serials that met something this tick, and whether it was a wall.
var _landed: Dictionary = {}


static func find(source: Node) -> TerminalVelocityRule:
	return source.get_tree().get_first_node_in_group(SOURCE) as TerminalVelocityRule


func _enter_tree() -> void:
	add_to_group(SOURCE)


func _on_horde_ready() -> void:
	horde.bodies.force.falls = self
	horde.bodies.landed.connect(_on_landed)
	horde.status.rift.settlers.append(_settle)


func _end() -> void:
	if horde.bodies.force.falls == self:
		horde.bodies.force.falls = null
	horde.bodies.landed.disconnect(_on_landed)
	horde.status.rift.settlers.erase(_settle)


## Bodies that are falling out of the air now.
func count_falling() -> int:
	var count: int = 0
	for fall: Fall in _falls.values():
		count += int(fall.is_falling)
	return count


## True while this body is on its way down again.
func is_falling(serial: int) -> bool:
	return _falls.has(serial) and _falls[serial].is_falling


## ForceThrows has thrown this enemy.
func note_throw(index: int) -> void:
	if _spared.has(horde.agents.serials[index]):
		return
	var fall: Fall = Fall.new()
	fall.impact = maxf(horde.agents.impact_damages[index], _LEAST_IMPACT)
	fall.left = HARD_FALLS if horde.is_agent_heavy(index) else FALLS
	_falls[horde.agents.serials[index]] = fall


## However it is thrown in the next seconds, this body lands as usual.
func spare(serial: int, seconds: float) -> void:
	_falls.erase(serial)
	_spared[serial] = seconds


func _on_landed(index: int, _place: Vector3, _speed: float, at_wall: bool) -> void:
	var serial: int = horde.agents.serials[index]
	if _falls.has(serial):
		_landed[serial] = at_wall and _landed.get(serial, true)


func _step(delta: float) -> void:
	for serial: int in _spared.keys():
		_spared[serial] -= delta
		if _spared[serial] <= 0.0:
			_spared.erase(serial)
	for serial: int in _falls.keys():
		var index: int = horde.agents.find(serial)
		var fall: Fall = _falls[serial]
		if index != -1 and horde.agents.body_flags[index] & _IN_USE:
			fall.idle = 0
			continue
		fall.idle += 1
		if index == -1 or fall.idle > _FORGET_TICKS:
			_falls.erase(serial)


## Has the last word on where a body is, after everybody has landed.
func _settle(_delta: float) -> void:
	if _landed.is_empty():
		return
	var falling: int = count_falling()
	for serial: int in _landed:
		var index: int = horde.agents.find(serial)
		var fall: Fall = _falls.get(serial)
		if fall == null or index == -1 or horde.agents.healths[index] <= 0.0:
			_falls.erase(serial)
			continue
		# Pinned to the wall: it falls when it is let go.
		if horde.agents.body_flags[index] & HordeBodies.Flag.HANGING:
			continue
		var at_wall: bool = _landed[serial]
		if fall.left <= 0:
			if not at_wall:
				_finish(index)
		elif fall.is_falling or falling < MOST_FALLING:
			falling += int(not fall.is_falling)
			if not _drop(index, fall):
				_falls.erase(serial)
		elif not at_wall:
			_falls.erase(serial)
	_landed.clear()


## Through the floor and out above the toughest one. False if there is none.
func _drop(index: int, fall: Fall) -> bool:
	var agents: HordeAgents = horde.agents
	var target: Foe = LightningTargets.toughest(self, player.global_position, REACH, {agents.serials[index]: true})
	if target == null:
		return false
	var scatter: Vector2 = Vector2.from_angle(randf() * TAU) * randf() * _SCATTER
	var spot: Vector3 = RiftSpots.find_open(horde, target.get_position() + Vector3(scatter.x, 0.0, scatter.y), 2.0)
	if not spot.is_finite():
		return false
	var from: Vector3 = agents.positions[index]
	fall.is_falling = true
	fall.left -= 1
	fall.impact *= HARDER
	drop_count += 1
	horde.bodies.set_on_floor(index)
	agents.positions[index] = spot + Vector3.UP * HEIGHT
	agents.previous_positions[index] = agents.positions[index]
	agents.cells[index] = maxi(horde.nav.cell_at(spot), 0)
	horde.bodies.toss(index, Vector3.ZERO, fall.impact, SOURCE)
	agents.fall_speeds[index] = -_START_SPEED
	agents.impact_radii[index] = maxf(horde.bodies.force.rules.splash_radius, _RADIUS)
	horde.status.rift.note_move(index, from)
	RiftHoles.open(self, from, 0.95)
	RiftHoles.open(self, spot + Vector3.UP * (HEIGHT + 1.0), 0.85)
	return true


## After the last fall it stays down, however lately it lay there before.
func _finish(index: int) -> void:
	finished_count += 1
	_falls.erase(horde.agents.serials[index])
	horde.agents.down_guards[index] = 0.0
	horde.bodies.put_down(index, _STAGGER_TIME)
	ForceFx.ring(self, horde.agents.positions[index], 1.3)
