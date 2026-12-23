extends ManualSkill
## The Bottom Falls Out, the class skill of the Terminal Velocity line. The
## floor opens under the crowd the player aims at and light enemies fall out
## of sight. A second later they shoot out of the air beside the player, the
## way the camera looks. See EndlessFall.
##
## If nobody falls, a slab of stone is fired. See FlyingSlab. While the hole
## is open it is a portal pair and counts toward the two.
##
## Values read from the data file: cooldown, range, radius, most (enemies),
## fall (seconds), damage (of each landing body), slab (damage of the stone).
##
## Traits of the class line:
##   endless_fall        the floor opens a second time, under the thickest
##                       group in reach
##   point_of_no_return  where the first body lands a black hole opens,
##                       holds everybody near and crushes them

const _FORCE: float = 14.0
const _SECOND_REACH: float = 18.0


func _on_pressed() -> void:
	var again: Callable = _open_again if player.traits.has(&"endless_fall") else Callable()
	if _open(SkillAim.get_ground_point(player, value("range", 20.0)), again):
		start_cooldown()


## `on_fired` is called once everybody who fell has been fired.
func _open(place: Vector3, on_fired: Callable) -> bool:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return false
	var spot: Vector3 = RiftSpots.find_open(horde, place, 5.0)
	if not spot.is_finite():
		return false
	var fall: EndlessFall = EndlessFall.new()
	fall.player = player
	fall.radius = value("radius", 3.6) * player.stats.get_area_multiplier()
	fall.most = int(value("most", 25.0))
	fall.fall_time = value("fall", 1.0)
	fall.impact = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0).damage
	fall.slab_hit = make_hit(HitInfo.Kind.BLUNT, value("slab"), _FORCE)
	fall.source = definition.id
	fall.on_fired = on_fired
	if player.traits.has(&"point_of_no_return"):
		fall.hole_hit = make_hit(HitInfo.Kind.BLUNT, value("hole", 45.0), 0.0)
	Level.of(self).add_child(fall)
	fall.open(spot)
	return true


## Master of the Endless Fall.
func _open_again() -> void:
	var horde: HordeSim = HordeSim.find(self)
	var next: Vector3 = RiftSpots.find_group(horde, player.global_position, 0.0, _SECOND_REACH)
	if next.is_finite():
		_open(next, Callable())
