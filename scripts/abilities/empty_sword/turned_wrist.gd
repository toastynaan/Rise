class_name TurnedWrist
extends Node
## Turned Wrist (Phantom Blades, with Empty Sword). A phantom hand catches
## the arm of the enemy the player passes and turns its next strike onto its
## neighbor. The blow meant for the player is spent. With no neighbor a
## normal enemy loses the arm.
##
## Phantom Blades makes it as a child and sets `ability` and `make_cut`.
##
##   wrist.turn(foe, 1)   false if there is nothing to turn or to take

const _REACH: float = 2.6
const _HOLD: float = 0.3
const _HOLD_GUARD: float = 0.6
## Seconds from the grip to the blow.
const _LATE: float = 0.1
## Seconds until the caught enemy can strike at the player again.
const _SPENT: float = 1.6
const _HEAVY_WORTH: float = 2.0
const _CHEST: Vector3 = Vector3(0.0, 1.2, 0.0)

var ability: Ability
var make_cut: Callable
## Counted for tests.
var turn_count: int = 0
var arm_count: int = 0

## Blows on their way: [seconds left, striker, victim, worth].
var _blows: Array[Array] = []


func turn(foe: Foe, neighbors: int) -> bool:
	var horde: HordeSim = HordeSim.find(self)
	var index: int = foe.get_index()
	if index == -1:
		return false
	var place: Vector3 = foe.get_position()
	var skip: Dictionary = {foe.get_key(): true}
	var worth: float = 1.0
	if horde.is_agent_heavy(index):
		worth = _HEAVY_WORTH
	for n in neighbors:
		var victim: Foe = LightningTargets.nearest(self, place, _REACH, skip)
		if victim == null:
			break
		skip[victim.get_key()] = true
		_blows.append([_LATE, foe, victim, worth])
		turn_count += 1
	if skip.size() == 1:
		return _take_arm(horde, index, place)
	horde.strikes.cancel(index)
	horde.agents.attack_cooldowns[index] = maxf(horde.agents.attack_cooldowns[index], _SPENT)
	horde.bodies.hold(index, _HOLD, _HOLD_GUARD)
	_show_grip(place)
	return true


func _take_arm(horde: HordeSim, index: int, place: Vector3) -> bool:
	if horde.is_agent_heavy(index) or horde.bodies.has(index, HordeBodies.Flag.MAIMED):
		return false
	_show_grip(place)
	horde.bodies.maim(index, RiftSpots.flat(place - ability.player.global_position).normalized())
	arm_count += 1
	return true


func _show_grip(place: Vector3) -> void:
	var way: Vector3 = RiftSpots.flat(place - ability.player.global_position)
	if way.length() < 0.1:
		way = Vector3.FORWARD
	KiFx.palm(self, place + _CHEST - way.normalized() * 0.3, way.normalized(), 0.5)
	Sfx.play(&"grasp", -14.0)


func _physics_process(delta: float) -> void:
	for n in range(_blows.size() - 1, -1, -1):
		_blows[n][0] -= delta
		if float(_blows[n][0]) <= 0.0:
			_land(_blows[n][1], _blows[n][2], _blows[n][3])
			_blows.remove_at(n)


func _land(striker: Foe, victim: Foe, worth: float) -> void:
	if not striker.is_alive() or not victim.is_alive():
		return
	var from: Vector3 = striker.get_position()
	var to: Vector3 = victim.get_position()
	var way: Vector3 = RiftSpots.flat(to - from).normalized()
	var hit: HitInfo = make_cut.call()
	hit.damage *= worth
	HordeSim.find(self).agents.yaws[striker.get_index()] = atan2(-way.x, -way.z)
	KiFx.punch(self, from + _CHEST, to + _CHEST, 1.0, false)
	SlashFlash.along(Level.of(self), to + _CHEST, way.cross(Vector3.UP) + Vector3.UP * 0.5, 1.7, SlashFlash.THICKNESS, Schools.School.KI)
	victim.strike(hit, way)
	ability.player.offense.report_cut(way, ability)
	Sfx.play(&"slash", -9.0)
