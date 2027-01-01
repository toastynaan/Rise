extends ManualSkill
## Exit Wound, the Riftblood Occultist's skill. Everything light near the
## player is dragged into a red tear and thrown out of the most wounded
## enemy in view. See WoundThrow.
##
## Values read from the data file: cooldown, radius, most (bodies), range,
## damage (of each body, on the enemy it comes out of), landing, drop (how
## far off they fall when nobody is wounded), status_time, status_power.
##
## Traits handled here:
##   both_ends_open       the tear stays open for a while
##   wound_in_the_world   for eight seconds one wound is enough for Open
##                        Vein, and what goes in comes out of three enemies

const _TEAR_AHEAD: float = 1.9
const _OPEN_TIME: float = 4.0
const _WIDE_TIME: float = 8.0


func _on_pressed() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or not horde.is_running():
		return
	var center: Vector3 = player.global_position
	var ahead: Vector3 = SkillAim.get_flat_direction(player)
	var radius: float = value("radius", 5.0) * player.stats.get_area_multiplier()
	var reach: float = value("range", 24.0)
	var near: Dictionary = {}
	for index in horde.status.rift.gather(center, radius):
		near[horde.agents.serials[index]] = true
	# Best is an enemy further off, so that they really leave.
	var exit: Prey = Wounded.most_in_view(self, center, reach, near)
	if exit == null:
		exit = Wounded.most_in_view(self, center, reach)
	var thrown: WoundThrow = WoundThrow.new()
	thrown.exit = exit
	thrown.serials = _pick(horde, center, near, exit)
	thrown.drop = _find_drop(horde, center + ahead * value("drop", 10.0), center)
	thrown.body_hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	thrown.body_hit.is_secondary = true
	thrown.landing = make_hit(HitInfo.Kind.BLUNT, value("landing", 14.0), 0.0).damage
	thrown.stays = _OPEN_TIME * player.stats.get_duration_multiplier() if player.traits.has(&"both_ends_open") else 0.0
	var spot: Vector3 = RiftSpots.find_open(horde, center + ahead * _TEAR_AHEAD, 2.0)
	thrown.position = spot if spot.is_finite() else center
	Level.of(self).add_child(thrown)
	_mark_tough(horde, center, radius)
	if player.traits.has(&"wound_in_the_world"):
		_tear_the_world()
	start_cooldown()


## The nearest ones first, up to the most it takes.
func _pick(horde: HordeSim, center: Vector3, near: Dictionary, exit: Prey) -> Array[int]:
	var serials: Array[int] = []
	serials.assign(near.keys())
	if exit != null:
		serials.erase(exit.key)
	var agents: HordeAgents = horde.agents
	serials.sort_custom(func(a: int, b: int) -> bool:
		return agents.positions[agents.find(a)].distance_squared_to(center) < agents.positions[agents.find(b)].distance_squared_to(center))
	return serials.slice(0, int(value("most", 30.0)))


func _find_drop(horde: HordeSim, goal: Vector3, center: Vector3) -> Vector3:
	var place: Vector3 = RiftSpots.find_open(horde, goal)
	return place if place.is_finite() else center


## Heavy enemies and bosses stay, and are Corrupted.
func _mark_tough(horde: HordeSim, center: Vector3, radius: float) -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, 0.0, 0.0)
	for index in horde.query_circle(center, radius):
		if horde.is_agent_heavy(index):
			horde.status.rift.corrupt(index, hit.status_time, hit.status_power)
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(center) <= radius + enemy.radius:
			horde.status.rift.corrupt_boss(enemy, hit.status_time, hit.status_power)


func _tear_the_world() -> void:
	var rule: OpenVeinRule = OpenVeinRule.find(self)
	if rule == null:
		return
	var seconds: float = _WIDE_TIME * player.stats.get_duration_multiplier()
	rule.open_wide(seconds)
	var wound: WorldWound = WorldWound.new()
	wound.player = player
	wound.time_left = seconds
	Level.of(self).add_child(wound)
