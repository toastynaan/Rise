class_name SiegeGiant
extends RefCounted
## Siege Giant, what Grave Tide makes of Bone Colossus. Every two seconds
## each Colossus picks up what stands next to it, a light enemy or a
## warrior, and throws it at the toughest enemy near.
##
## Owned by the Bone Colossus ability, which calls step() every tick.

const _EVERY: float = 2.0
const _LIFT_TIME: float = 0.4
const _THROW_TIME: float = 0.25
const _REACH: float = 3.2
const _RANGE: float = 14.0
const _NEAREST: float = 4.0
const _RADIUS: float = 2.2
const _FORCE: float = 10.0
const _CARRY_SPEED: float = 16.0
## Moments of a strike the arms stop at: raised, and the end of the blow.
const _RAISED: float = 0.5
const _THROWN: float = 0.8


## What one Colossus is doing.
class Hold:
	var wait: float = 0.5
	## Counts up while it lifts and throws. Below 0 it does neither.
	var age: float = -1.0
	var has_thrown: bool = false
	## The enemy it holds, by serial, or the warrior.
	var enemy: int = -1
	var warrior: Summon


var _holds: Dictionary = {}


## `damage` is what the thrown body does where it lands.
func step(army: ArmySim, damage: float, delta: float) -> void:
	for giant: Summon in _holds.keys():
		if giant not in army.summons:
			_holds.erase(giant)
	for giant in army.summons:
		if giant.unit != ArmySim.Unit.COLOSSUS or not giant.is_up() or giant.is_led:
			continue
		if not _holds.has(giant):
			_holds[giant] = Hold.new()
		_work(army, giant, _holds[giant], damage, delta)


func _work(army: ArmySim, giant: Summon, hold: Hold, damage: float, delta: float) -> void:
	hold.wait -= delta
	if hold.age < 0.0:
		if hold.wait <= 0.0 and giant.strike_age < 0.0:
			hold.wait = _EVERY if _pick_up(army, giant, hold) else 0.2
		return
	hold.age += delta
	if hold.age < _LIFT_TIME:
		giant.arms = lerpf(0.05, _RAISED, hold.age / _LIFT_TIME)
		_carry(army, giant, hold)
	elif not hold.has_thrown:
		hold.has_thrown = true
		_throw(army, giant, hold, damage)
	else:
		giant.arms = lerpf(_RAISED, _THROWN, (hold.age - _LIFT_TIME) / _THROW_TIME)
		if hold.age >= _LIFT_TIME + _THROW_TIME:
			hold.age = -1.0
			giant.arms = 0.0


## Takes the closest body it can throw. Returns false if there is none.
func _pick_up(army: ArmySim, giant: Summon, hold: Hold) -> bool:
	var force: ForceThrows = army.horde.bodies.force
	var light: Array[int] = force.pick_light(giant.position, _REACH, 1)
	var warriors: Array[Summon] = army.throws.pick(giant.position, _REACH, 1)
	hold.enemy = -1
	hold.warrior = null
	if light.is_empty() and warriors.is_empty():
		return false
	var enemy_gap: float = INF
	if not light.is_empty():
		enemy_gap = giant.position.distance_to(army.horde.get_agent_position(army.horde.agents.find(light[0])))
	if not warriors.is_empty() and giant.position.distance_to(warriors[0].position) < enemy_gap:
		hold.warrior = warriors[0]
		army.throws.seize(hold.warrior)
	else:
		hold.enemy = light[0]
	hold.age = 0.0
	hold.has_thrown = false
	# It does not slam with its hands full.
	giant.attack_wait = maxf(giant.attack_wait, _LIFT_TIME + _THROW_TIME)
	return true


func _carry(army: ArmySim, giant: Summon, hold: Hold) -> void:
	var hands: Vector3 = giant.position + Vector3.UP * 1.75 * giant.size + giant.get_forward() * 0.5
	if hold.warrior != null:
		var share: float = clampf(hold.age / _LIFT_TIME, 0.0, 1.0)
		army.throws.carry(hold.warrior, hold.warrior.position.lerp(hands, share), Basis(Vector3.RIGHT, share * PI * 0.5))
		return
	var index: int = army.horde.agents.find(hold.enemy)
	if index != -1:
		army.horde.bodies.carry(index, hands, _CARRY_SPEED)


func _throw(army: ArmySim, giant: Summon, hold: Hold, damage: float) -> void:
	var target: Vector3 = FallingSky.find_target(army, giant.position, _RANGE, _NEAREST)
	if not Targeting.found(target):
		target = giant.position + giant.get_forward() * _NEAREST * 2.0
	giant.face(target - giant.position)
	var hit: HitInfo = army.make_hit(giant, damage)
	hit.force = _FORCE
	if hold.warrior != null:
		hit.damage *= SummonThrows.BURST_SCALE
		army.throws.throw_to(hold.warrior, target, hit, _RADIUS, SummonThrows.Landing.BURST)
	else:
		var index: int = army.horde.agents.find(hold.enemy)
		if index != -1:
			army.horde.bodies.force.lob(index, target, hit.damage, _RADIUS, giant.source)
	Sfx.play(&"grasp", -4.0)
