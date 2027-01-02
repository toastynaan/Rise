class_name LivingMast
extends RefCounted
## Living Mast, what Bone Colossus becomes with Storm Legion. Lightning Strike
## strikes a Colossus that holds somebody. It takes no harm, and the current
## runs down its arms into every enemy it holds.
##
##   var giant: Summon = LivingMast.find(self, from, reach)     or null
##   LivingMast.strike(giant, hit)

const _HOLD_REACH: float = 1.6
const _MOST: int = 14


static func find(source: Node, from: Vector3, reach: float) -> Summon:
	var army: ArmySim = ArmySim.find(source)
	if army == null or not army.has_rule(&"living_mast"):
		return null
	for summon in army.summons:
		if summon.unit == ArmySim.Unit.COLOSSUS and summon.is_up() and summon.position.distance_to(from) <= reach and not _get_held(army, summon).is_empty():
			return summon
	return null


static func strike(source: Node, giant: Summon, hit: HitInfo) -> void:
	var army: ArmySim = ArmySim.find(source)
	var turn: Basis = Basis(Vector3.UP, giant.yaw)
	var top: Vector3 = giant.position + Vector3.UP * 2.0 * giant.size
	LightningBolts.draw(army, top, giant.position + Vector3.UP * 0.6, 0.6, 0.35, 0.8, LightningBolts.COLD)
	giant.flash_left = MannequinSpec.FLASH_TIME * 0.5
	var side: float = 1.0
	for foe in _get_held(army, giant):
		side = -side
		var shoulder: Vector3 = giant.position + turn * Vector3(0.42 * side, 1.4, 0.0) * giant.size
		var hand: Vector3 = giant.position + turn * Vector3(0.5 * side, 0.75, -0.55) * giant.size
		var to: Vector3 = foe.get_position() + Vector3.UP * 1.1
		LightningBolts.draw(army, shoulder, hand, 0.45, 0.32, 0.4, LightningBolts.COLD)
		LightningBolts.draw(army, hand, to, 0.4, 0.32, 0.8)
		LightningFx.sparks(army, to)
		foe.strike(hit, (to - giant.position).slide(Vector3.UP).normalized())


static func _get_held(army: ArmySim, giant: Summon) -> Array[Foe]:
	var held: Array[Foe] = []
	for index in army.horde.query_circle(giant.position, giant.type.radius + _HOLD_REACH):
		if held.size() < _MOST and army.horde.bodies.has(index, HordeBodies.Flag.HELD) and army.horde.agents.healths[index] > 0.0:
			held.append(Foe.from_swarm(army.horde, index))
	return held
