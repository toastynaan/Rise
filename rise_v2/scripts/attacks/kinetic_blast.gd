class_name KineticBlast
extends RefCounted
## A round shockwave: hurts and launches enemies, breaks walls, shows a
## ring and shakes the camera.
##
## Used by Kinetic Slam and Kinetic Leap. Call KineticBlast.detonate().

## A blast with this much force shakes the camera as hard as it can.
const _FULL_SHAKE_FORCE: float = 28.0


## Sets off a blast at `origin`. `source` is any node in the level. `hit`
## comes from PlayerOffense.make_hit(). Returns how many enemies were hit.
static func detonate(source: Node, origin: Vector3, radius: float, hit: HitInfo) -> int:
	var enemies_hit: int = Hits.circle(source, origin, radius, hit)
	Destruction.blast(source.get_tree(), origin, radius, hit.force)
	BlastRing.spawn(Level.of(source), origin, radius)
	GameEvents.camera_shake_requested.emit(clampf(hit.force / _FULL_SHAKE_FORCE, 0.15, 1.0))
	Sfx.play(&"blast")
	return enemies_hit
