class_name BoneBelt
extends RefCounted
## Bone Belt, what Grave Tide makes of Debris Storm. The bones of an open
## grave join the circle in place of a stone. Where they land the summon
## stands up, for its usual Souls. With too few Souls they only hit.
##
## DebrisStorm owns one and keeps the grave in the flying Stone.

const _REACH: float = 2.4
## Seconds between two graves.
const _GAP: float = 0.25

var _wait: float = 0.0


## The grave the player runs past, taken out of the floor. Null if there
## is none.
func lift(player: PlayerController, delta: float) -> Grave:
	_wait -= delta
	if _wait > 0.0:
		return null
	var army: ArmySim = ArmySim.find(player)
	if army == null:
		return null
	var grave: Grave = army.graves.find_nearest(player.global_position, _REACH)
	if grave == null:
		return null
	_wait = _GAP
	army.graves.use(grave)
	army.bones.dirt(grave.position, 8, 5.0, 0.6)
	GraveFlash.spawn(Level.of(player), grave.position, 1.5, 0.7)
	ForceFx.beam(player, player.global_position + Vector3.UP * 1.3, grave.position + Vector3.UP * 0.3, 0.12)
	Sfx.play(&"grasp", -8.0)
	return grave


## The bones came down at `place`.
func land(player: PlayerController, grave: Grave, place: Vector3) -> void:
	var army: ArmySim = ArmySim.find(player)
	if army == null:
		return
	if not army.horde.nav.is_walkable_at(place):
		place = player.global_position
	place.y = army.horde.nav.height_at(place)
	army.bones.burst(place, 9, Vector3.UP * 4.0)
	var summon: Summon = army.recruiter.raise_from_bones(grave, place)
	if summon != null:
		summon.stay_left = SummonThrows.STAY_TIME
		GraveFlash.spawn(Level.of(player), place, 1.8, 0.8)


## The bones as they circle, about a metre wide.
static func make_bundle() -> Mesh:
	var pieces: MeshPieces = MeshPieces.new()
	BoneShapes.add_skull(pieces, Vector3(0.0, 0.2, -0.12), 1.5)
	for n in 5:
		var turn: Vector3 = Vector3(cos(n * 1.3), sin(n * 2.1) * 0.5, sin(n * 1.3)).normalized() * 0.42
		pieces.bone(-turn + Vector3(0.0, -0.08, 0.05), turn + Vector3(0.0, -0.08, 0.05), 0.045, BoneShapes.BONE if n % 2 == 0 else BoneShapes.OLD_BONE)
	return pieces.commit()
