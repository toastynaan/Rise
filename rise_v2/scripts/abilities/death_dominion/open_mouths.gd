class_name OpenMouths
extends RefCounted
## Open Mouths, what Death Dominion makes of Grave Eruption. Fading enemies
## that stand on a grave as it erupts are pulled under and executed. The next
## summon to climb out of that grave is a wraith.
##
## BoneEruption calls swallow() as it bursts.

const _SOURCE: StringName = &"grave_eruption"
const _GRAVE_REACH: float = 1.6


static func swallow(army: ArmySim, place: Vector3, radius: float) -> void:
	var marks: MarkRules = army.horde.status.marks
	for index in marks.find_fading_near(place, radius):
		var stood: Vector3 = army.horde.agents.positions[index]
		if marks.execute(index, _SOURCE, Vector3.ZERO, 0.0, true):
			army.sprouts.hands(stood, 0.5, 5, 0.3, 1.3)
			army.bones.dirt(stood, 7, 3.0, 0.5)
	var grave: Grave = army.graves.find_nearest(place, _GRAVE_REACH)
	if grave != null and not grave.is_haunted:
		grave.is_haunted = true
		SoulFx.implode(army, grave.position, 1.8)
