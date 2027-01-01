extends ManualSkill
## Exhume, the Gravekeeper's class skill. Every open grave in reach
## bursts, throws light enemies up and gives out one of the passing dead.
## The graves are used up. If fewer than three are open, new ones open in
## front of the player to make three.
##
## Values read from the data file: cooldown, range, damage, radius, lift,
## life (seconds the dead fight).
##
## Trait handled here:
##   one_body   with six graves or more the dead climb out as one Bone
##              Colossus

const _MIN_GRAVES: int = 3
const _ONE_BODY_GRAVES: int = 6
const _FORCE: float = 7.0
const _FRONT: float = 4.0
const _SPREAD: float = 0.6
## Seconds between the nearest grave bursting and the next one.
const _RIPPLE: float = 0.05
const _DELAY: float = 0.3


func _on_pressed() -> void:
	var army: ArmySim = ArmySim.find(self)
	if army == null:
		return
	var open: Array[Grave] = army.graves.find_near(player.global_position, value("range", 20.0))
	open.append_array(_dig_missing(army, _MIN_GRAVES - open.size()))
	if open.is_empty():
		return
	var is_one_body: bool = open.size() >= _ONE_BODY_GRAVES and player.traits.has(&"one_body")
	for n in open.size():
		var grave: Grave = open[n]
		var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage", 20.0), _FORCE)
		hit.lift = value("lift", 1.6)
		hit.throws = true
		BoneEruption.spawn(army, grave.position, value("radius", 1.8), hit, _DELAY + n * _RIPPLE)
		army.graves.use(grave)
		if not is_one_body:
			army.raise_passing(grave.position, value("life", 10.0), definition.id)
	if is_one_body:
		army.raise_passing(open[0].position, value("life", 10.0), definition.id, ArmySim.Kind.COLOSSUS)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"boss_roar", -8.0)
	start_cooldown()


## Opens graves in an arc before the player.
func _dig_missing(army: ArmySim, amount: int) -> Array[Grave]:
	var dug: Array[Grave] = []
	var forward: Vector3 = SkillAim.get_flat_direction(player)
	for n in amount:
		var turn: float = (n - (amount - 1) * 0.5) * _SPREAD
		var grave: Grave = army.graves.add(player.global_position + forward.rotated(Vector3.UP, turn) * _FRONT)
		if grave != null:
			dug.append(grave)
	return dug
