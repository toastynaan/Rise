class_name PortalTraffic
extends RefCounted
## Moves bodies through portals: normal enemies and thrown bodies from near
## to far, summons both ways, experience orbs from far to near. Owned by
## Portals.

## The most enemies that step out in one tick, over all portals' paces.
const _MOST_PER_TICK: int = 3
const _BODIES_PER_TICK: int = 4
const _ORB_RADIUS: float = 4.0
const _ORB_TICKS: int = 12
const _THROW_REACH: float = 12.0
const _FALL_REACH: float = 1.5
## Slides out a little, so that the next one has room.
const _STEP_OUT: float = 3.0

var _horde: HordeSim
var _portals: Portals
var _orbs: XpOrbs
var _march: PortalMarch
var _tick: int = 0


func _init(horde: HordeSim, portals: Portals) -> void:
	_horde = horde
	_portals = portals


func leave() -> void:
	if _march != null and is_instance_valid(_march.army):
		_march.army.orders.erase(_march)
	_march = null


func step(portal: Portal, delta: float) -> void:
	_tick += 1
	portal.allowance = minf(portal.allowance + portal.pace * delta, float(_MOST_PER_TICK))
	var agents: HordeAgents = _horde.agents
	var bodies: int = 0
	for index in _horde.query_circle(portal.near, portal.width * 0.5 + 1.2):
		if not portal.is_touched_by(agents.positions[index], agents.radii[index]):
			if bodies >= _BODIES_PER_TICK or not _has_flown_in(portal, index):
				continue
		if _horde.is_agent_heavy(index):
			_mark_tough(portal, index)
		elif agents.body_flags[index] & HordeBodies.Flag.FLYING:
			if bodies < _BODIES_PER_TICK and _throw_through(portal, index):
				bodies += 1
		elif portal.enemies_left > 0 and portal.allowance >= 1.0:
			send(portal, index)
	for enemy in Hits.get_big_enemies(_horde):
		if portal.is_touched_by(enemy.global_position, enemy.radius):
			_horde.status.rift.corrupt_boss(enemy, portal.corrupt_time, portal.corrupt_share)
			_horde.status.rift.burden_boss(enemy)
	if _tick % _ORB_TICKS == 0:
		_send_orbs(portal)


## Sends one normal enemy through. It comes out Corrupted.
func send(portal: Portal, index: int) -> bool:
	var rift: RiftRules = _horde.status.rift
	if not rift.relocate(index, portal.get_exit(portal.passed)):
		return false
	portal.passed += 1
	portal.enemies_left -= 1
	portal.allowance -= 1.0
	rift.corrupt(index, portal.corrupt_time, portal.corrupt_share)
	var agents: HordeAgents = _horde.agents
	if portal.height > 0.0:
		_horde.bodies.toss(index, portal.far_way * 0.6, portal.landing, portal.source)
		agents.impact_radii[index] = _FALL_REACH
		agents.fall_speeds[index] = 0.0
		agents.positions[index].y += portal.height
		agents.previous_positions[index] = agents.positions[index]
	else:
		agents.knock_x[index] = portal.far_way.x * _STEP_OUT
		agents.knock_z[index] = portal.far_way.z * _STEP_OUT
	if portal.on_enemy.is_valid():
		portal.on_enemy.call(index)
	_portals.enemy_passed.emit(portal, index)
	return true


## Both mouths shut like a blade.
func snap(portal: Portal) -> void:
	var agents: HordeAgents = _horde.agents
	for mouth: Array in [[portal.near, portal.near_way, portal.is_flat], [portal.far, portal.far_way, portal.height > 0.0]]:
		var at: Vector3 = mouth[0]
		for index in _horde.query_circle(at, portal.width * 0.5 + 1.2):
			if not portal.is_at(at, mouth[1], mouth[2], agents.positions[index], agents.radii[index]):
				continue
			portal.snap_hit.execute_below = 1.0
			portal.snap_hit.cut_height = 0.6
			_horde.damage_agent(index, portal.snap_hit, mouth[1])
		for enemy in Hits.get_big_enemies(_horde):
			if portal.is_at(at, mouth[1], mouth[2], enemy.global_position, enemy.radius):
				enemy.take_hit(portal.snap_hit, mouth[1])
	Sfx.play(&"slash", -2.0)


## Tells idle summons where the shorter way to a fight is.
func step_summons() -> void:
	if _march == null:
		var army: ArmySim = ArmySim.find(_portals)
		if army == null:
			return
		_march = PortalMarch.new(army)
		_march.portals = _portals
		army.orders.append(_march)
	if _tick % PortalMarch.THINK_TICKS == 0:
		_march.think()


func _mark_tough(portal: Portal, index: int) -> void:
	_horde.status.rift.corrupt(index, portal.corrupt_time, portal.corrupt_share)
	_horde.status.rift.burden(index)


## A thrown body is faster than it is wide. True if it passed the mouth in
## the last tick.
func _has_flown_in(portal: Portal, index: int) -> bool:
	var agents: HordeAgents = _horde.agents
	if agents.body_flags[index] & HordeBodies.Flag.FLYING == 0:
		return false
	return portal.is_entered(agents.previous_positions[index], agents.positions[index])


## A body that Force threw flies out of the far mouth at the nearest enemy
## there, as fast as it went in.
func _throw_through(portal: Portal, index: int) -> bool:
	var agents: HordeAgents = _horde.agents
	var serial: int = agents.serials[index]
	if portal.trips.has(serial) or agents.throw_marks[index] & ForceThrows.Mark.CARRIED:
		return false
	var spot: Vector3 = RiftSpots.find_open(_horde, portal.far + portal.far_way * 0.5)
	if not spot.is_finite():
		return false
	portal.trips[serial] = true
	var from: Vector3 = agents.positions[index]
	var speed: float = Vector2(agents.knock_x[index], agents.knock_z[index]).length()
	var way: Vector3 = portal.far_way
	var target: Vector3 = Targeting.nearest(_portals, spot, _THROW_REACH)
	if Targeting.found(target) and RiftSpots.flat_distance(spot, target) > 0.3:
		way = RiftSpots.flat(target - spot).normalized()
	spot.y += maxf(from.y - _horde.nav.height_at(from), 0.6)
	agents.positions[index] = spot
	agents.previous_positions[index] = spot
	agents.cells[index] = maxi(_horde.nav.cell_at(spot), 0)
	agents.knock_x[index] = way.x * speed
	agents.knock_z[index] = way.z * speed
	agents.fall_speeds[index] = maxf(agents.fall_speeds[index], 1.5)
	_horde.status.rift.corrupt(index, portal.corrupt_time, portal.corrupt_share)
	VoidFx.blink(_portals, from, portal.far)
	return true


func _send_orbs(portal: Portal) -> void:
	if _orbs == null:
		_orbs = _portals.get_tree().get_first_node_in_group(XpOrbs.GROUP) as XpOrbs
	if _orbs != null:
		_orbs.send(portal.far, _ORB_RADIUS, portal.near)
