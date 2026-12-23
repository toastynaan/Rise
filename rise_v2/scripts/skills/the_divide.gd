extends ManualSkill
## The Divide, the class skill of the World Cut line. One cut straight ahead
## splits the room. The two halves draw apart and leave a black gap. Normal
## enemies that run into it hang there. Then it slams shut and cuts them in
## two. See RoomGap.
##
## The gap ends well before the next wall, so the swarm always has a way
## around it.
##
## Values read from the data file: cooldown, damage (of the first cut), slam
## (as it shuts), length, width, time, most (enemies in the gap),
## status_time, status_power.
##
## Traits of the class line:
##   crumbling_edge  while it is open the floor on both sides slides into it
##   edge_of_the_world  as it shuts, three more lines cross it. See
##                      WorldCutRule.slip()

const _FROM_PLAYER: float = 1.6
## Floor that must be left between the end of the gap and a wall.
const _WAY_AROUND: float = 3.0
const _SHORTEST: float = 4.0
const _STEP: float = 0.5
const _FORCE: float = 2.0


func _on_pressed() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var from: Vector3 = player.global_position + way * _FROM_PLAYER
	var gap: RoomGap = RoomGap.new()
	gap.from = from
	gap.to = from + way * _find_length(horde.nav, from, way)
	gap.width = value("width", 3.0) * player.stats.get_area_multiplier()
	gap.seconds = value("time", 2.0)
	gap.most = int(value("most", 40.0))
	gap.cut = make_hit(HitInfo.Kind.CUT, value("damage"), _FORCE)
	gap.slam = make_hit(HitInfo.Kind.CUT, value("slam"), _FORCE)
	gap.crumbles = player.traits.has(&"crumbling_edge")
	gap.has_crossings = player.traits.has(&"edge_of_the_world")
	Level.of(self).add_child(gap)
	player.offense.report_cut(way)
	start_cooldown()


## As long as the room lets it be, with a way around its far end.
func _find_length(nav: NavGrid, from: Vector3, way: Vector3) -> float:
	var most: float = value("length", 20.0)
	var free: float = 0.0
	while free < most + _WAY_AROUND:
		var next: Vector3 = from + way * (free + _STEP)
		if not nav.is_walkable_at(next):
			break
		free += _STEP
	return clampf(free - _WAY_AROUND, _SHORTEST, most)
