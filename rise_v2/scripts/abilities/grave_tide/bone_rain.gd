class_name BoneRain
extends RefCounted
## Bone Rain, the Ossuary Lord's step. The bones of every open grave fly
## along with Hurl the Host. Each heap comes down around the army with an
## impact of its own, and the grave opens again there.

const _RISE_TIME: float = 0.9
const _RADIUS: float = 1.7
const _BONES: int = 10
const _FALL_HEIGHT: float = 7.0
## How long bones take to fall from there.
const _FALL_TIME: float = 0.42


## Takes the bones out of every open grave. They fly up to `middle`.
static func lift(army: ArmySim, middle: Vector3) -> Array[Grave]:
	var graves: Array[Grave] = []
	for grave in army.graves.all:
		if grave.is_open():
			graves.append(grave)
	for grave in graves:
		army.graves.use(grave)
		var way: Vector3 = (middle - grave.position) / _RISE_TIME
		way.y += GibSim.GRAVITY * _RISE_TIME * 0.5
		army.bones.burst(grave.position, _BONES, way)
		army.bones.dirt(grave.position, 6, 5.0, 0.6)
	return graves


## Drops them in a ring just outside `radius`, `time` seconds from now.
static func fall(army: ArmySim, graves: Array[Grave], target: Vector3, radius: float, time: float, hit: HitInfo) -> void:
	var tween: Tween = army.create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_interval(maxf(time - _FALL_TIME, 0.01))
	var spots: Array[Vector3] = []
	for n in graves.size():
		var angle: float = TAU * n / graves.size() + 0.4
		var spot: Vector3 = target + Vector3(cos(angle), 0.0, sin(angle)) * (radius + 0.6 + 0.9 * (n % 2))
		if not army.horde.nav.is_walkable_at(spot):
			spot = target
		spot.y = army.horde.nav.height_at(spot)
		spots.append(spot)
		army.player.impacts.schedule(spot, time + 0.04 * n, hit, _RADIUS)
	tween.tween_callback(func() -> void:
		for spot in spots:
			army.bones.rain(spot, _RADIUS * 0.7, _BONES, _FALL_HEIGHT))
	tween.tween_interval(_FALL_TIME)
	tween.tween_callback(func() -> void:
		for n in graves.size():
			army.graves.add(spots[n], graves[n].unit, graves[n].is_great))
