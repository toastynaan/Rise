class_name WaitingSwordsman
extends RefCounted
## Waiting Swordsman, what Empty Sword makes of Afterimage. The image does
## not punch. It stands with a hand at its hip until four enemies have come
## within 3 m, and cuts them down in one stroke. Then it is gone. When its
## time runs out it strikes whoever is there.
##
##   image.act = WaitingSwordsman.stand.bind(ability)

const REACH: float = 3.0
const MOST: int = 4
const _WORTH: float = 3.5
const _LOOK_TICKS: int = 3
## It strikes this long before its time is up.
const _LAST_MOMENT: float = 0.1
const _CHEST: Vector3 = Vector3(0.0, 1.1, 0.0)
const _PALE: Color = Color(0.93, 0.96, 1.0)
const _DEEP: Color = Color(0.42, 0.52, 0.78)


## Gives a body of KiLook the colour of steel.
static func paint(look: ShaderMaterial) -> void:
	look.set_shader_parameter("pale", _PALE)
	look.set_shader_parameter("deep", _DEEP)
	look.set_shader_parameter("arm_swing", 0.35)


## Called every tick by KiImages. False once it has struck.
static func stand(image: KiImages.Copy, _delta: float, ability: Ability) -> bool:
	if Engine.get_physics_frames() % _LOOK_TICKS != 0 and image.left > _LAST_MOMENT:
		return true
	var foes: Array[Foe] = LightningTargets.around(ability, image.place, ability.scaled_area(REACH))
	if foes.is_empty() or (foes.size() < MOST and image.left > _LAST_MOMENT):
		return true
	foes.sort_custom(func(a: Foe, b: Foe) -> bool:
		return a.get_position().distance_squared_to(image.place) < b.get_position().distance_squared_to(image.place))
	_strike(image, foes.slice(0, MOST), ability)
	return false


static func _strike(image: KiImages.Copy, foes: Array[Foe], ability: Ability) -> void:
	var hit: HitInfo = ability.make_hit(HitInfo.Kind.CUT, image.damage * _WORTH, 2.0)
	hit.takes_leg = true
	# What an image does is no heavy blow, whatever the player's class says.
	hit.school = Schools.School.BLADE
	var level: Node = Level.of(ability)
	for foe in foes:
		var place: Vector3 = foe.get_position()
		var way: Vector3 = RiftSpots.flat(place - image.place).normalized()
		image.way = way if way != Vector3.ZERO else image.way
		foe.strike(hit, image.way)
		SlashFlash.along(level, place + _CHEST, image.way.cross(Vector3.UP) + Vector3.UP * 0.3, 2.4, SlashFlash.THICKNESS, Schools.School.KI)
	BladeArc.spawn(level, image.place + _CHEST, image.way, image.way.cross(Vector3.UP), ability.scaled_area(REACH), 5.6, Schools.School.KI)
	SteelSparks.glint(ability, image.place + _CHEST, 1.6, 4.0)
	ability.player.offense.report_cut(image.way, ability)
	Sfx.play(&"slash", -5.0)
