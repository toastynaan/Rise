extends Ability
## Cross Slash (Blade). Two cuts cross through the thickest group. Whoever
## stands where they meet is cut twice.
##
## Values read from the data file: damage, cooldown, range, length (of each
## cut), width, hang (seconds the cross stays in the air).
## Switches the tiers set:
##   quarters   an enemy killed at the crossing comes apart, and the pieces
##              push back those around it
##   lines      how many cuts go through the point
##   scissors   the cuts start wide apart and close, driving the crowd
##              into the crossing
##   mill       the hanging cross turns
##   warriors   Crossing Swords, with Deathblade: two warriors dash along
##              the cuts. See CrossingSwords
##   queue      Dead Queue, with Storm Edge: the first to walk into the
##              hanging crossing is cut, and this many in line behind it.
##              See DeadQueue
##
## The cross itself is a CrossCut.

const _GROUP_RADIUS: float = 2.6


## Extra projectiles are further cuts through the point.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var center: Vector3 = Targeting.densest(self, global_position, value("range", 11.0), _GROUP_RADIUS)
	if not Targeting.found(center):
		return false
	var direction: Vector3 = center - global_position
	direction.y = 0.0
	if direction.length_squared() < 0.01:
		direction = player.get_facing_direction()
	direction = direction.normalized()

	var cross: CrossCut = CrossCut.new()
	var own: int = maxi(int(value("lines")), 2)
	var make_cut: Callable = _make_cut.bind(get_volley_share(own))
	cross.line_count = own + get_extra_count()
	cross.length = scaled_area(value("length"))
	cross.half_width = scaled_area(value("width"))
	cross.hang_time = value("hang")
	cross.closes = is_on("scissors")
	cross.turns = is_on("mill")
	cross.quarters = is_on("quarters")
	cross.queue = int(value("queue"))
	cross.make_cut = make_cut
	Level.of(self).add_child(cross)
	cross.start(center, direction)
	var army: ArmySim = ArmySim.find(self)
	if is_on("warriors") and army != null:
		CrossingSwords.send(army, center, cross.get_ways(direction), cross.length, make_cut)
	player.offense.report_cut(direction, self)
	return true


func _make_cut(strength: float) -> HitInfo:
	return make_hit(HitInfo.Kind.CUT, value("damage") * strength, 2.5)
