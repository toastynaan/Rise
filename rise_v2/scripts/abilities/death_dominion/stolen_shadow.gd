class_name StolenShadow
extends RefCounted
## Stolen Shadow, what Death Dominion makes of the Shadow Assassin. The stab
## cuts the target's shadow loose. It stands up and fights its owner for six
## seconds. One at a time. The shadow of a heavy enemy or a boss is as strong
## as an Undead Knight, never stronger.
##
## The assassin's ability owns one and calls cut() after a stab.

const SECONDS: float = 6.0
const SOURCE: StringName = &"stolen_shadow"

var _shadow: Summon


## The shadow that stands now, or null.
func get_shadow() -> Summon:
	return _shadow if _shadow != null and _shadow.is_alive() and _shadow.life_left > 0.0 else null


func cut(army: ArmySim, owner: Foe, way: Vector3) -> void:
	var rule: DeathDominionRule = DeathDominionRule.of(army)
	if rule == null or get_shadow() != null or not owner.is_alive():
		return
	var is_strong: bool = owner.get_boss() != null or army.horde.is_agent_heavy(owner.get_index())
	var place: Vector3 = owner.get_position()
	var gap: float = 1.2 + (owner.get_boss().radius if owner.get_boss() != null else 0.0)
	var side: Vector3 = way.cross(Vector3.UP).normalized()
	var kind: int = ArmySim.Kind.KNIGHT if is_strong else ArmySim.Kind.WARRIOR
	for spot: Vector3 in [place + side * gap, place - side * gap, place - way * gap]:
		_shadow = rule.raise_shadow(spot, SECONDS, SOURCE, 1.0, kind)
		if _shadow != null:
			break
	if _shadow == null:
		return
	_shadow.foe = owner
	_shadow.face(place - _shadow.position)
	SoulThreads.of(army).flash(place + Vector3.UP * 0.2, _shadow.position + Vector3.UP * 0.2, 0.3, 0.4)
	SoulFx.tear(army, place, _shadow.yaw)
	GraveFlash.spawn(Level.of(army), _shadow.position, 1.6, 0.5)
