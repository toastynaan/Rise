extends Ability
## Arm of the Buried Giant, the ability of the Grave Tide Fusion. A
## skeletal arm as tall as the room breaks through the floor beside the
## thickest group, takes a fistful of light enemies and slams them down on
## the toughest enemy near. Then it sinks. It needs no army.
##
## The arm itself is a GiantArm.
##
## Values read from the data file: cooldown, damage (of the fist), body
## (what each body in it adds, as a share), count (the most it holds),
## range, radius (of the slam), force.

const _GROUP_RADIUS: float = 3.0
## How far from the group and from the target the arm likes to stand.
const _BESIDE: float = 3.4
const _TO_TARGET: float = 4.5
## How far from the group it looks for something to hit.
const _TARGET_RANGE: float = 9.0
const _SPOTS: int = 12
const _PLAYER_GAP: float = 3.0


func _activate() -> bool:
	var army: ArmySim = ArmySim.find(self)
	if army == null:
		return false
	var group: Vector3 = Targeting.densest(self, global_position, value("range", 15.0), _GROUP_RADIUS)
	if not Targeting.found(group):
		return false
	var target: Vector3 = FallingSky.find_target(self, group, _TARGET_RANGE, _GROUP_RADIUS)
	if not Targeting.found(target):
		target = group
	var place: Vector3 = _find_place(army.horde.nav, group, target)
	if not Targeting.found(place):
		return false
	var arm: GiantArm = GiantArm.new()
	arm.army = army
	arm.group = group
	arm.target = target
	arm.capacity = int(value("count", 9.0))
	arm.radius = scaled_area(value("radius", 3.2))
	arm.body_share = value("body", 0.12)
	arm.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 16.0))
	Level.of(self).add_child(arm)
	arm.global_position = place
	return true


## Open floor beside the group, within reach of the target and not on top
## of the player.
func _find_place(nav: NavGrid, group: Vector3, target: Vector3) -> Vector3:
	var best: Vector3 = Targeting.NONE
	var best_score: float = INF
	for n in _SPOTS:
		var angle: float = TAU * n / _SPOTS
		var place: Vector3 = group + Vector3(cos(angle), 0.0, sin(angle)) * _BESIDE
		if not nav.is_walkable_at(place):
			continue
		var score: float = absf(place.distance_to(target) - _TO_TARGET)
		if place.distance_to(global_position) < _PLAYER_GAP:
			score += 10.0
		if score < best_score:
			best_score = score
			best = place
	if Targeting.found(best):
		best.y = nav.height_at(best)
	return best
