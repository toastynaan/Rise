extends Ability
## Spatial Collapse (Void). Folds the floor under the thickest group, so
## that everybody ends up on one point, and crushes them. See Collapse.
##
## Values read from the data file: crush, cooldown, radius, range, and
##   hold     seconds that the survivors stay packed
##   wells    2 with Twin Collapse: another group is folded as well
##   release  damage when the space springs open again (Aftermath)
##   press    damage each packed body does to a tough enemy in the middle
##   snapback how many survivors are put back where they stood (Snapback)
##   file     1: Single File, with World Cut: a line instead of a point
##   folds    1: the two thickest groups slam into each other (Folded Room)
##   globe    seconds the group is shut in a ball of ice (Snow Globe, with
##            Frozen Dimension). It is crushed when the ball breaks

const _GROUP_RADIUS: float = 4.0
const _TOUGH_REACH: float = 13.0
const _APART: float = 5.0
## Two groups that meet are crushed harder.
const _SLAM: float = 1.5
const _SNAP_CHARGE: float = 5.0


func _activate() -> bool:
	var reach: float = value("range", 14.0)
	var first: Vector3 = Targeting.densest(self, global_position, reach, _GROUP_RADIUS)
	if not Targeting.found(first):
		return false
	var second: Vector3 = Vector3.INF
	if is_on("folds") or value("wells", 1.0) >= 2.0:
		second = RiftSpots.find_other_group(HordeSim.find(self), global_position, reach + 2.0, first, _APART)
	var tough: Foe = _find_tough() if value("press") > 0.0 else null
	if is_on("folds") and second.is_finite():
		var middle: Vector3 = _find_middle(first, second)
		_open(middle if tough == null else tough.get_position(), [first, second], tough, _SLAM)
		return true
	var ends: Array[Vector3] = [first]
	if tough != null:
		ends.append(tough.get_position())
	_open(ends.back(), ends, tough, 1.0)
	if second.is_finite():
		_open(second, [second], null, 1.0)
	return true


func _open(center: Vector3, ends: Array[Vector3], tough: Foe, strength: float) -> void:
	var collapse: Collapse = Collapse.new()
	collapse.ends = ends
	collapse.radius = scaled_area(value("radius", 4.5))
	collapse.hold = value("hold")
	collapse.globe_time = value("globe")
	collapse.tough = tough
	collapse.crush_hit = make_hit(HitInfo.Kind.BLUNT, value("crush") * strength, 0.0)
	if is_on("file"):
		collapse.file_toward = player
	if value("press") > 0.0:
		collapse.press_hit = make_hit(HitInfo.Kind.BLUNT, value("crush") * value("press"), 0.0)
	if value("release") > 0.0:
		collapse.release_hit = make_hit(HitInfo.Kind.BLUNT, value("release"), 4.0)
	if is_on("snapback"):
		collapse.snapback = Snapback.new()
		collapse.snapback.most = int(value("snapback"))
		collapse.snapback.power = _SNAP_CHARGE * player.stats.get_damage_multiplier(Schools.School.LIGHTNING)
	Level.of(self).add_child(collapse)
	collapse.global_position = center


## A heavy enemy or boss with a crowd near it.
func _find_tough() -> Foe:
	var horde: HordeSim = HordeSim.find(self)
	var foe: Foe = LightningTargets.toughest(self, global_position, _TOUGH_REACH)
	if foe == null or (foe.get_index() != -1 and not horde.is_agent_heavy(foe.get_index())):
		return null
	return foe


## Halfway between them, or at one of them if a wall stands there.
func _find_middle(first: Vector3, second: Vector3) -> Vector3:
	var middle: Vector3 = RiftSpots.find_open(HordeSim.find(self), (first + second) * 0.5, 3.0)
	return middle if middle.is_finite() else first
