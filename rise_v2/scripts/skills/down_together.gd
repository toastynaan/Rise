extends ManualSkill
## Down Together, the class skill of the Rift Legion line. Every summon grabs
## the nearest normal enemy and falls backward through the floor with it. A
## second later all of them drop out of the air where the player aims, the
## enemies first and the dead on top. See LegionFall. With fewer than three
## summons, passing dead make up the number.
##
## Values read from the data file: cooldown, range, gather (how far summons
## are taken from), damage (of the landing), body (what each summon adds, as
## a share), radius, force, fall (damage each falling enemy takes and deals),
## life (seconds of the passing dead).
##
## Traits of the class line:
##   hollow_roads   where they fall and where they land, graves stay open
##   every_grave    as they land, one of the passing dead climbs out of
##                  every open grave

const _LEAST: int = 3
const _CIRCLE: float = 2.0

var _fall: LegionFall


func _on_pressed() -> void:
	var army: ArmySim = ArmySim.find(self)
	if army == null or is_instance_valid(_fall):
		return
	var host: Array[Summon] = _gather(army)
	if host.is_empty():
		return
	_fall = LegionFall.new()
	_fall.army = army
	_fall.host = host
	_fall.range_limit = value("range", 22.0)
	_fall.radius = value("radius", 3.6) * player.stats.get_area_multiplier()
	_fall.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 9.0))
	_fall.hit.damage *= 1.0 + value("body", 0.08) * (host.size() - 1)
	_fall.fall_damage = make_hit(HitInfo.Kind.BLUNT, value("fall"), 0.0).damage
	_fall.source = definition.id
	_fall.leaves_graves = player.traits.has(&"hollow_roads")
	if player.traits.has(&"every_grave"):
		_fall.wake_time = value("life", 10.0)
	Level.of(self).add_child(_fall)
	start_cooldown()


func _gather(army: ArmySim) -> Array[Summon]:
	var host: Array[Summon] = []
	for summon in army.summons:
		if summon.is_up() and summon.position.distance_to(player.global_position) <= value("gather", 16.0) and army.throws.seize(summon, true):
			host.append(summon)
	for n in range(host.size(), _LEAST):
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / _LEAST)
		var spot: Vector3 = RiftSpots.find_open(army.horde, player.global_position + way * _CIRCLE, 2.0)
		var dead: Summon = army.raise_passing(spot, value("life", 10.0), definition.id) if spot.is_finite() else null
		if dead != null and army.throws.seize(dead, true):
			host.append(dead)
	return host
