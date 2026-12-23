extends Ability
## Rift Prison (Void). Opens a rift under a group that holds it, hurts it
## twice a second and Corrupts it. See RiftCell.
##
## Values read from the data file: damage (each tick), cooldown, radius,
## duration, range, tick, hold (how fast prisoners are dragged inward), and
##   burst    damage when it snaps shut (Maw)
##   hunts    1: opens under the toughest enemy nearby, if there is one
##   refills  1: the dead are replaced (No Empty Cells)
##   pulls    how many badly wounded enemies in view it pulls in (Red Cell)
##   seals    1: no attack made inside leaves it (Sealed Cell)
##   furnace  damage of each flame caught in it (Furnace Cell, with Riftfire)

const _GROUP_RADIUS: float = 3.5


func _activate() -> bool:
	var reach: float = value("range", 13.0)
	var target: Vector3 = Targeting.densest(self, global_position, reach, _GROUP_RADIUS)
	if is_on("hunts"):
		var horde: HordeSim = HordeSim.find(self)
		var foe: Foe = LightningTargets.toughest(self, global_position, reach)
		if foe != null and (foe.get_index() == -1 or horde.is_agent_heavy(foe.get_index())):
			target = foe.get_position()
	if not Targeting.found(target):
		return false
	var cell: RiftCell = RiftCell.new()
	cell.radius = scaled_area(value("radius", 3.2))
	cell.duration = value("duration", 4.0) * player.stats.get_duration_multiplier()
	cell.interval = value("tick", 0.5)
	cell.hold_speed = value("hold", 7.0)
	cell.tick_hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	if value("burst") > 0.0:
		cell.snap_hit = make_hit(HitInfo.Kind.BLUNT, value("burst"), 0.0)
	cell.doubles_tough = is_on("hunts")
	cell.refills = is_on("refills")
	cell.seals = is_on("seals")
	if is_on("pulls"):
		cell.red_cell = RedCell.new(int(value("pulls")))
	Level.of(self).add_child(cell)
	cell.global_position = RiftSpots.on_floor(HordeSim.find(self), target)
	if value("furnace") > 0.0:
		_add_furnace(cell)
	return true


## Furnace Cell. Fire that comes in bounces about until the prison ends.
func _add_furnace(cell: RiftCell) -> void:
	var flames: FurnaceFlames = FurnaceFlames.new()
	flames.radius = cell.radius
	flames.hit = player.offense.make_hit(HitInfo.Kind.BLUNT, value("furnace"), 2.0, Schools.School.FIRE)
	flames.hit.source = &"furnace_cell"
	player.offense.add_status(flames.hit, Status.Kind.BURNING, 3.0, 2.0)
	cell.add_child(flames)
