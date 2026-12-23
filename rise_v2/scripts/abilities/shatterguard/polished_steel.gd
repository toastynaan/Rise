class_name PolishedSteel
extends RefCounted
## Mirror Ward with the Shatterguard Fusion. The mirror is the flat of a huge
## sword, and each reflection steps out with a blade: a normal enemy that
## survives its charge loses an arm. Used by mirror_ward.gd.

## Where the reflection holds it: out in front, a little to the right.
const _GRIP: Vector3 = Vector3(0.34, 1.15, -0.85)


static func shape(mirror: WardMirror) -> void:
	mirror.mesh = AegisLook.blade()


static func arm(one: AegisReflections.Copy) -> void:
	one.hit.kind = HitInfo.Kind.CUT
	one.hit.takes_arm = true
	one.half_width = 0.95
	var sword: MeshInstance3D = BarrierSteel.make_sword()
	sword.transform = StormSteel.aim(Vector3(-0.15, -0.1, -1.0).normalized(), _GRIP, 1.5)
	one.visual.add_child(sword)
