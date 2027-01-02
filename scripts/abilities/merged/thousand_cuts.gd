extends "res://schools/blade/blade_orbit/blade_orbit.gd"
## Thousand Cuts (Blade): Blade Orbit and Cross Slash in one. Two rings of slashes
## race round the player. Every few seconds four long cuts cross through the
## thickest group and turn there like a mill.
##
## Values read from the data file: those of Blade Orbit, and cross_every (seconds
## between two crosses), cross_damage, lines, length, width, hang (seconds the
## cross stays), range.

const _GROUP_RADIUS: float = 2.6
const _CROSS_FORCE: float = 2.5


var _cross_wait: float = 0.6


func _physics_process(delta: float) -> void:
	super(delta)
	_cross_wait -= delta * get_rate()
	if _cross_wait <= 0.0 and _cross():
		_cross_wait = value("cross_every", 6.0)


func _cross() -> bool:
	var center: Vector3 = Targeting.densest(self, player.global_position, value("range", 13.0), _GROUP_RADIUS)
	if not Targeting.found(center):
		return false
	var way: Vector3 = RiftSpots.flat(center - player.global_position)
	if way.length_squared() < 0.01:
		way = player.get_facing_direction()
	var cross: CrossCut = CrossCut.new()
	cross.line_count = int(value("lines", 4.0))
	cross.length = scaled_area(value("length", 8.0))
	cross.half_width = scaled_area(value("width", 0.8))
	cross.hang_time = value("hang", 3.0)
	cross.turns = true
	cross.quarters = true
	cross.make_cut = _make_cross_cut
	Level.of(self).add_child(cross)
	cross.start(center, way.normalized())
	player.offense.report_cut(way.normalized(), self)
	return true


func _make_cross_cut() -> HitInfo:
	return make_hit(HitInfo.Kind.CUT, value("cross_damage"), _CROSS_FORCE)
