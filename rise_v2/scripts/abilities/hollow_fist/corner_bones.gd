class_name CornerBones
extends RefCounted
## Bones at the Corner, what Hollow Fist makes of Afterimage. A skeleton
## stands where the image would. It takes hold of the first two enemies that
## chase the player round the corner. It is one of the passing dead.
##
##   CornerBones.leave(ability, image)

const SOURCE: StringName = &"corner_bones"

static var _type: SummonType


static func leave(ability: Ability, image: KiImages.Copy) -> void:
	var army: ArmySim = ArmySim.find(ability)
	if army == null or army.get_count() >= ArmySim.MAX_BODIES:
		return
	var summon: Summon = army.raise_passing(image.place, image.left, SOURCE)
	if summon == null:
		return
	if _type == null:
		_type = army.get_type(ArmySim.Kind.WARRIOR).duplicate()
		# Two hands and no more: the reach below gives them.
		_type.grip = 0
	summon.type = _type
	summon.set_state(Summon.State.STANDING)
	summon.life_left = image.left
	summon.stay_left = image.left
	# With this it reaches for whoever runs past, and holds two.
	summon.reach_left = image.left
	summon.face(-image.way)
	image.body.visible = false
	image.act = _stand.bind(army, summon, ability)
	army.bones.burst(image.place, 5, Vector3.UP * 3.0, 0.9)
	GraveFlash.spawn(Level.of(ability), image.place, 1.2, 0.6)


## Called every tick by KiImages. The image ends when its bones do. With
## Perfect Copy it still ends with a heavy blow.
static func _stand(image: KiImages.Copy, _delta: float, army: ArmySim, summon: Summon, _ability: Ability) -> bool:
	if summon not in army.summons:
		return false
	# It holds its corner.
	summon.position = image.place
	summon.arms = 0.45 if not summon.grips.is_empty() else 0.0
	return true
