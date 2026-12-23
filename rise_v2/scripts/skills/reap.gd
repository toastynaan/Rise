extends ManualSkill
## Reap, the Soulreaper's skill. A scythe sweeps round the player. It hurts
## and Marks everything in reach and executes the Fading.
##
## Values read from the data file: cooldown, damage, radius, force,
## status_time, status_power, harvest (executions of a Full Harvest),
## harvest_cooldown, reaper_reach (how deep the Pale Reaper's half circle is).
##
## Traits handled here:
##   full_harvest     ten executions or more: ready again after two seconds
##   nothing_wasted   each of those also flies out as a loosed soul
##   the_pale_reaper  a giant swings it, far ahead and through marked walls

const _HIT_STOP: float = 0.07
const _WALL_FORCE: float = 24.0
const _WALL_STEP: float = 3.5


func _on_pressed() -> void:
	var origin: Vector3 = player.global_position
	var area: float = player.stats.get_area_multiplier()
	var radius: float = value("radius", 6.5) * area
	var is_giant: bool = player.traits.has(&"the_pale_reaper")
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage"), value("force", 6.0))
	var dead: PackedVector3Array = PackedVector3Array()
	var marks: MarkRules = MarkRules.find(self)
	var reached: Array[Foe] = LightningTargets.around(self, origin, radius)
	if is_giant:
		reached = _get_giant_reach(origin, way, radius, value("reaper_reach", 14.0) * area)
	for foe in reached:
		var push: Vector3 = RiftSpots.flat(foe.get_position() - origin).normalized()
		var stood: Vector3 = foe.get_position()
		# The Fading first, so that the blow itself does not take them.
		if marks.execute_foe(foe, definition.id, push, value("force", 6.0)):
			dead.append(stood)
			continue
		foe.strike(hit, push)
		if foe.is_alive() and marks.execute_foe(foe, definition.id, push, value("force", 6.0)):
			dead.append(stood)
	if is_giant:
		_break_walls(origin, way, value("reaper_reach", 14.0) * area)
		PaleReaper.swing(self, origin, way, value("reaper_reach", 14.0) * area)
	else:
		SoulFx.sweep(self, origin, way, radius, TAU, 0.28)
	SoulFx.flash(self, origin, radius * 1.5)
	GameEvents.camera_shake_requested.emit(0.7 if is_giant else 0.5)
	Sfx.play(&"judgement")
	HitStop.stop(_HIT_STOP)
	start_cooldown()
	if dead.size() >= int(value("harvest", 10.0)):
		_harvest(dead)


func _harvest(dead: PackedVector3Array) -> void:
	if player.traits.has(&"full_harvest"):
		_cooldown_left = minf(_cooldown_left, value("harvest_cooldown", 2.0))
		SoulFx.ring(self, player.global_position, 3.0)
	if player.traits.has(&"nothing_wasted"):
		for n in mini(dead.size(), SoulFlights.MOST_LOOSE):
			SoulFlights.of(self).loose(dead[n], SoulRules.make_loosed(player))


## The half circle ahead, and the usual circle all round.
func _get_giant_reach(origin: Vector3, way: Vector3, radius: float, reach: float) -> Array[Foe]:
	var reached: Array[Foe] = []
	for foe in LightningTargets.around(self, origin, reach):
		var offset: Vector3 = RiftSpots.flat(foe.get_position() - origin)
		if offset.length() <= radius or offset.dot(way) >= 0.0:
			reached.append(foe)
	return reached


func _break_walls(origin: Vector3, way: Vector3, reach: float) -> void:
	var out: float = _WALL_STEP
	while out <= reach:
		var steps: int = maxi(ceili(PI * out / _WALL_STEP), 2)
		for n in steps + 1:
			var side: Vector3 = way.rotated(Vector3.UP, lerpf(-PI * 0.5, PI * 0.5, float(n) / steps))
			Destruction.blast(get_tree(), origin + side * out + Vector3.UP, _WALL_STEP * 0.55, _WALL_FORCE)
		out += _WALL_STEP
