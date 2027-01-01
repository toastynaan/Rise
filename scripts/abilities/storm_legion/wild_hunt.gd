extends Ability
## Wild Hunt (Lightning + Necromancy). Four riders of bone and lightning
## gallop from the player to each open grave in turn and back. They trample
## all in their way, and their hooves wake the graves. With no graves they
## ride once through the thickest group. The ride itself is a HuntRide.
##
## Values read from the data file: damage, cooldown, range, graves (most
## they visit), riders, charge (arc damage), force.

const _PAST_GROUP: float = 5.0

var _ride: HuntRide


func _activate() -> bool:
	var army: ArmySim = ArmySim.find(self)
	if army == null or army.player == null or is_instance_valid(_ride):
		return false
	var stops: Array[Vector3] = _find_stops(army)
	if stops.is_empty():
		return false
	var ride: HuntRide = HuntRide.new()
	ride.army = army
	ride.stops = stops
	ride.hit = LightningRules.make_hit(player, definition.id, value("damage"), value("force", 9.0), value("charge", 7.0))
	ride.hit.damage *= player.stats.get_summon_damage_multiplier()
	ride.hit.throws = true
	ride.hit.lift = 0.45
	ride.hit.impact_damage = ride.hit.damage * 0.3
	ride.half_width = scaled_area(1.0)
	ride.most_riders = int(value("riders", 4.0))
	Level.of(self).add_child(ride)
	if not ride.begin():
		return false
	_ride = ride
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"boss_roar", -10.0)
	return true


## The graves in the order they are ridden to, each the nearest to the last
## with a clear way between them.
func _find_stops(army: ArmySim) -> Array[Vector3]:
	var nav: NavGrid = army.horde.nav
	var stops: Array[Vector3] = []
	var left: Array[Grave] = army.graves.find_near(global_position, value("range", 20.0))
	var at: Vector3 = player.global_position
	while stops.size() < int(value("graves", 5.0)):
		left.sort_custom(func(a: Grave, b: Grave) -> bool:
			return a.position.distance_squared_to(at) < b.position.distance_squared_to(at))
		var next: Grave = null
		for grave in left:
			if nav.has_clear_line(at, grave.position):
				next = grave
				break
		if next == null:
			break
		left.erase(next)
		stops.append(next.position)
		at = next.position
	if not stops.is_empty():
		return stops
	var group: Vector3 = Targeting.densest(self, at, value("range", 20.0) * 0.8, 3.0)
	if not Targeting.found(group) or not nav.has_clear_line(at, group):
		return stops
	stops.append(group)
	var beyond: Vector3 = group + (group - at).slide(Vector3.UP).normalized() * _PAST_GROUP
	if nav.has_clear_line(group, beyond):
		stops[0] = beyond
	return stops
