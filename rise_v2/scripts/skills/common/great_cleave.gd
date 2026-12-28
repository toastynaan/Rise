extends ManualSkill
## Great Cleave, the Warrior's skill. One wide cut through everything in
## front of the player.
##
## Values read from the data file: cooldown, damage, reach, force.

const _HALF_ANGLE: float = 1.25
const _HIT_STOP: float = 0.05
## Its stroke is this much wider than that of a normal cut.
const _WEIGHT: float = 1.9


func _on_pressed() -> void:
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var reach: float = value("reach", 5.0) * player.stats.get_area_multiplier()
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage"), value("force", 9.0))
	var count: int = Hits.arc(self, player.global_position, way, reach, _HALF_ANGLE, hit)
	var side: Vector3 = way.cross(Vector3.UP)
	var middle: Vector3 = player.global_position + Vector3.UP * 1.1
	BladeArc.spawn(Level.of(self), middle, way, side + Vector3.UP * 0.15, reach).widen(_WEIGHT)
	BladeArc.spawn(Level.of(self), middle + Vector3.DOWN * 0.25, way, side + Vector3.UP * 0.1, reach * 0.7)
	DustClouds.puff(self, player.global_position + way * reach * 0.6 + Vector3.UP * 0.2, 0.9)
	player.offense.report_cut(way)
	Sfx.play(&"cleave")
	GameEvents.camera_shake_requested.emit(0.25)
	if count > 0:
		HitStop.stop(_HIT_STOP)
	start_cooldown()
