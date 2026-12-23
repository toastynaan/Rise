extends ManualSkill
## Last Order, the Wraithcaller's skill. The enemies that died near in the
## last five seconds stand up as shadows and march in the direction the
## player aims, striking all they meet. With no recent dead, three rise
## beside the player. They are passing dead, and kills by them raise nothing.
## See DeathDominionRule.
##
## Values read from the data file: cooldown, range (how near they died),
## most, least, time (seconds they fight), march (meters they march),
## strength (of their blows, 1 is a skeleton warrior).

const _PACE: float = 0.55
const _STEP: float = 1.0


func _on_pressed() -> void:
	var rule: DeathDominionRule = DeathDominionRule.of(self)
	if rule == null:
		return
	var here: Vector3 = player.global_position
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var places: PackedVector3Array = rule.take_recent(here, value("range", 15.0), int(value("most", 14.0)))
	if places.is_empty():
		for n in int(value("least", 3.0)):
			places.append(here + way * 1.8 + way.cross(Vector3.UP) * (n - 1.0) * 1.5)
	var time: float = value("time", 8.0) * player.stats.get_duration_multiplier()
	var risen: int = 0
	for place in places:
		var summon: Summon = rule.raise_shadow(place, time, definition.id, value("strength", 1.6))
		if summon == null:
			continue
		risen += 1
		summon.haste = _PACE
		summon.march_to = _find_end(place, way)
		summon.face(way)
	if risen == 0:
		return
	SoulFx.ring(self, here, 5.0)
	SoulFx.flash(self, here, 8.0)
	GraveFlash.spawn(Level.of(self), here, 5.0, 0.5)
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"judgement", -3.0)
	start_cooldown()


## As far as the floor allows.
func _find_end(from: Vector3, way: Vector3) -> Vector3:
	var nav: NavGrid = HordeSim.find(self).nav
	var end: Vector3 = from
	for n in int(value("march", 18.0) / _STEP):
		var next: Vector3 = end + way * _STEP
		if not nav.is_walkable_at(next):
			break
		end = next
	return end
