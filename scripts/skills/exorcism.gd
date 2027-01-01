extends ManualSkill
## Exorcism, the Soulthrower's skill. One great push in the direction the
## player aims. It knocks the souls out of up to 40 enemies, Marked or not,
## and carries them twice as far. All of them come home at the same moment.
## See OutOfBodyRule.
##
## Values read from the data file: cooldown, damage, range, width (half the
## width of the push at the player), spread (how much wider it gets with each
## meter), force, time (seconds the souls are out).

const _REACH_SCALE: float = 2.0


func _on_pressed() -> void:
	var rule: OutOfBodyRule = OutOfBodyRule.find(self)
	if rule == null:
		return
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var here: Vector3 = player.global_position
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 12.0))
	hit.throws = true
	hit.impact_damage = hit.damage * 0.5
	var time: float = value("time", 2.4) * player.stats.get_duration_multiplier()
	for foe in _find(here, way):
		rule.knock(foe, way, OutOfBodyRule.REACH * _REACH_SCALE, time)
		foe.strike(hit, way)
	var reach: float = value("range", 12.0)
	SoulFx.ring(self, here, 3.0)
	SoulFx.sweep(self, here, way, 5.0, PI * 0.9, 0.3)
	for side in 5:
		var angle: float = (side - 2) * 0.17
		ForceFx.beam(self, here + Vector3.UP, here + Vector3.UP + way.rotated(Vector3.UP, angle) * reach, 0.14)
	ForceFx.burst(self, here + way * 2.0, 3.5)
	SoulFx.flash(self, here, 9.0)
	GameEvents.camera_shake_requested.emit(0.45)
	Sfx.play(&"blast", -2.0)
	start_cooldown()


## Those in the push, the nearest first.
func _find(here: Vector3, way: Vector3) -> Array[Foe]:
	var found: Array[Foe] = []
	for foe in LightningTargets.around(self, here, value("range", 12.0)):
		var offset: Vector3 = RiftSpots.flat(foe.get_position() - here)
		var ahead: float = offset.dot(way)
		if ahead > -0.5 and absf(offset.cross(way).y) <= value("width", 2.5) + maxf(ahead, 0.0) * value("spread", 0.3):
			found.append(foe)
	found.sort_custom(func(a: Foe, b: Foe) -> bool:
		return a.get_position().distance_squared_to(here) < b.get_position().distance_squared_to(here))
	return found
