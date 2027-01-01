class_name SparringGiant
extends RefCounted
## Sparring Giant, what Hollow Fist makes of Bone Colossus. Enemies that are
## knocked into a Colossus are swatted back to the player's feet and lie
## there. Up to six at a time, once every two seconds.
##
## Owned by the Bone Colossus ability, which calls step() every tick.

const EVERY: float = 2.0
const MOST: int = 6
const _GATHER: float = 0.14
const _REACH: float = 1.5
const _SPEED: float = 4.5
const _NEAREST: float = 1.6
const _DOWN: float = 1.6
const _DAMAGE: float = 14.0
const _FLIGHT: float = 0.5


class Glove:
	var wait: float = 0.0
	## Counts down once the first body has come. Below 0 it gathers none.
	var gather: float = -1.0
	var caught: Array[int] = []


## Counted for tests.
var swatted_count: int = 0

var _gloves: Dictionary = {}
## Bodies on their way to the player: [serial, seconds].
var _flying: Array[Array] = []


func step(army: ArmySim, delta: float) -> void:
	_settle(army, delta)
	for giant: Summon in _gloves.keys():
		if giant not in army.summons:
			_gloves.erase(giant)
	for giant in army.summons:
		if giant.unit != ArmySim.Unit.COLOSSUS or not giant.is_up() or giant.is_led:
			continue
		if not _gloves.has(giant):
			_gloves[giant] = Glove.new()
		_work(army, giant, _gloves[giant], delta)


func _work(army: ArmySim, giant: Summon, glove: Glove, delta: float) -> void:
	glove.wait -= delta
	if glove.wait > 0.0:
		if giant.arms > 0.0 and glove.wait < EVERY - 0.3:
			giant.arms = 0.0
		return
	_catch(army.horde, giant, glove)
	if glove.caught.is_empty():
		return
	if glove.gather < 0.0:
		glove.gather = _GATHER
	glove.gather -= delta
	giant.arms = 0.5
	if glove.gather <= 0.0 or glove.caught.size() >= MOST:
		_swat(army, giant, glove)


## Light ones that fly or slide toward it.
func _catch(horde: HordeSim, giant: Summon, glove: Glove) -> void:
	var agents: HordeAgents = horde.agents
	for index in horde.query_circle(giant.position, giant.type.radius + _REACH):
		var serial: int = agents.serials[index]
		if glove.caught.size() >= MOST or glove.caught.has(serial) or horde.is_agent_heavy(index):
			continue
		if agents.throw_marks[index] & ForceThrows.Mark.CARRIED:
			continue
		var speed: Vector3 = Vector3(agents.knock_x[index], 0.0, agents.knock_z[index])
		var toward: Vector3 = RiftSpots.flat(giant.position - agents.positions[index]).normalized()
		if speed.dot(toward) >= _SPEED:
			glove.caught.append(serial)


func _swat(army: ArmySim, giant: Summon, glove: Glove) -> void:
	var horde: HordeSim = army.horde
	var player: PlayerController = army.player
	var way: Vector3 = RiftSpots.flat(giant.position - player.global_position).normalized()
	var hit: HitInfo = army.make_hit(giant, _DAMAGE)
	for n in glove.caught.size():
		var index: int = horde.agents.find(glove.caught[n])
		if index == -1:
			continue
		var aside: Vector3 = way.cross(Vector3.UP) * (n - (glove.caught.size() - 1) * 0.5) * 0.8
		horde.bodies.set_on_floor(index)
		horde.bodies.force.lob(index, player.global_position + way * _NEAREST + aside, hit.damage, 0.0, &"sparring_giant", _FLIGHT)
		_flying.append([glove.caught[n], _FLIGHT + 0.05])
		swatted_count += 1
	glove.caught.clear()
	glove.gather = -1.0
	glove.wait = EVERY
	giant.face(-way)
	giant.arms = 0.8
	KiFx.palm(army, giant.position + Vector3.UP * 1.4 * giant.size - way * 0.9, -way, 1.4)
	GameEvents.camera_shake_requested.emit(0.12)
	Sfx.play(&"impact", -3.0)


## Whoever has landed at the player's feet lies there.
func _settle(army: ArmySim, delta: float) -> void:
	for n in range(_flying.size() - 1, -1, -1):
		_flying[n][1] -= delta
		if float(_flying[n][1]) > 0.0:
			continue
		var index: int = army.horde.agents.find(_flying[n][0])
		_flying.remove_at(n)
		if index != -1:
			army.horde.bodies.set_on_floor(index)
			army.horde.agents.down_guards[index] = 0.0
			army.horde.bodies.put_down(index, _DOWN)
