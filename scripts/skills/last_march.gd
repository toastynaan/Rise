extends ManualSkill
## Last March, the Stormshade's skill. Every standing soul turns and walks
## where the player aims, strikes everyone it walks through and then stands
## there: the bridge leads the other way now. With none standing, three rise
## beside the player first. See SoulMarch.
##
## Values read from the data file: cooldown, damage, distance, few (souls that
## rise when there are none), status_time, status_power (arc damage).
##
## Traits handled here:
##   open_line                 a current runs through all of them at the end
##   voice_of_the_silent_sky   then each soul calls a bolt from the sky

const _LINE_SHARE: float = 1.2
const _SKY_SHARE: float = 1.6
const _RISE: float = 1.5


func _on_pressed() -> void:
	var souls: StandingSouls = SpiritStormRule.get_souls(self)
	if souls == null:
		return
	var ahead: Vector3 = SkillAim.get_flat_direction(player)
	if souls.nearest(player.global_position, INF) == null:
		_raise(souls, ahead)
	var march: SoulMarch = SoulMarch.new()
	march.hit = _make(value("damage"))
	if player.traits.has(&"open_line"):
		march.line_hit = _make(value("damage") * _LINE_SHARE)
	if player.traits.has(&"voice_of_the_silent_sky"):
		march.sky_hit = _make(value("damage") * _SKY_SHARE)
	march.take(souls, player.global_position, ahead, value("distance", 12.0))
	Level.of(self).add_child(march)
	SoulFx.ring(self, player.global_position, 3.0)
	GameEvents.camera_shake_requested.emit(0.15)
	Sfx.play(&"well", -3.0)
	start_cooldown()


func _raise(souls: StandingSouls, ahead: Vector3) -> void:
	var count: int = int(value("few", 3.0))
	var side: Vector3 = ahead.cross(Vector3.UP)
	var yaw: float = atan2(-ahead.x, -ahead.z)
	for n in count:
		var spot: Vector3 = player.global_position + side * (n - (count - 1) * 0.5) * _RISE
		var soul: StandingSoul = souls.add(spot, yaw, 1.0, null)
		if soul != null:
			SoulFx.tear(self, soul.place, yaw, soul.body)


func _make(damage: float) -> HitInfo:
	return SpiritStormRule.make_side_hit(player, definition.id, damage, value("status_time", 4.0), value("status_power", 4.0))
