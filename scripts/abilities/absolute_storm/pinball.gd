class_name Pinball
extends RefCounted
## Pinball, what Ball Lightning becomes with Absolute Storm. To a flying ball
## Frozen and Brittle enemies are walls. LightningBall does the flying.

## Its path is drawn over the heads of the crowd.
const _OVER: Vector3 = Vector3(0.0, 1.9, 0.0)
const _SKIN: float = 0.45
## A ball that bounces goes for the next statue this near, if one stands on
## the side it bounced to.
const _NEXT: float = 9.0


## The iced enemy that a ball at `place` runs into, or null.
static func find_statue(ball: Node, place: Vector3, radius: float, velocity: Vector3, last: int) -> Foe:
	for foe in _find_iced(ball, place, radius + _SKIN):
		if foe.get_key() != last and (foe.get_position() - place).dot(velocity) > 0.0:
			return foe
	return null


## The ball's new velocity.
static func bounce(ball: Node, statue: Foe, place: Vector3, velocity: Vector3) -> Vector3:
	var out: Vector3 = (place - statue.get_position()).slide(Vector3.UP).normalized()
	if out == Vector3.ZERO:
		return -velocity
	var way: Vector3 = velocity.bounce(out)
	var nav: NavGrid = HordeSim.find(ball).nav
	var best: float = _NEXT
	for foe in _find_iced(ball, place, _NEXT):
		var offset: Vector3 = (foe.get_position() - place).slide(Vector3.UP)
		if foe.get_key() != statue.get_key() and offset.length() < best and offset.length() > 1.0 and offset.dot(out) > 0.0 and nav.has_clear_line(place, foe.get_position()):
			best = offset.length()
			way = offset.normalized() * velocity.length()
	LightningBolts.draw(ball, place + _OVER, place + _OVER + way.normalized() * minf(best, 5.0), 0.3, 0.3, 0.3, AbsoluteStormRule.TINT)
	IceShatter.throw(ball, statue.get_position() + Vector3.UP * 1.4, 2, Vector3.UP * 2.0)
	return way


static func _find_iced(source: Node, place: Vector3, radius: float) -> Array[Foe]:
	var horde: HordeSim = HordeSim.find(source)
	var ice: IceRules = horde.status.ice
	var found: Array[Foe] = []
	for foe in LightningTargets.around(source, place, radius):
		var index: int = foe.get_index()
		if (index != -1 and ice.is_iced(index)) or (index == -1 and ice.get_boss_ice(foe.get_boss()) != null):
			found.append(foe)
	return found
