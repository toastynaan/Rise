extends Ability
## Opens a well at the thickest group of enemies and drags them
## together. Gravity Well (Force) is built on it.
##
## Values read from the data file: cooldown, radius, duration, range,
## crush (damage when it closes), release (damage of the outward blast
## when it closes), release_force, pull (how fast enemies are dragged in),
## wells (2 with the Twin Wells form: a second well opens at another
## group).

const _GROUP_RADIUS: float = 4.0
## How many enemies are tried as the middle of a second well.
const _SECOND_SAMPLES: int = 8
const _MOST_SMALL: int = 3
const _SMALL_SIZE: float = 0.6


## Extra projectiles are small wells at other groups.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var target: Vector3 = Targeting.densest(self, global_position, value("range", 16.0), _GROUP_RADIUS)
	if not Targeting.found(target):
		return false

	var radius: float = scaled_area(value("radius", 5.0))
	_open(target, radius)
	if value("wells", 1.0) >= 2.0:
		var second: Vector3 = _find_second(target, radius)
		if Targeting.found(second):
			_open(second, radius)
	for n in get_extra_count(_MOST_SMALL):
		var other: Vector3 = _find_second(target, radius * _SMALL_SIZE)
		if not Targeting.found(other):
			other = target
		set_share(n, 0, _MOST_SMALL)
		_open(other, radius * _SMALL_SIZE)
	shot_share = 1.0
	return true


func _open(target: Vector3, radius: float) -> void:
	var well: WellField = _make_well()
	well.radius = radius
	well.color = get_color()
	well.pull_speed = value("pull", well.pull_speed)
	well.duration = value("duration", 3.0) * player.stats.get_duration_multiplier()
	if value("crush", 0.0) > 0.0:
		well.crush_hit = make_lasting_hit(HitInfo.Kind.BLUNT, value("crush"), 0.0)
	if value("release", 0.0) > 0.0:
		well.release_hit = make_hit(HitInfo.Kind.BLUNT, value("release"), value("release_force", 14.0))
	Level.of(self).add_child(well)
	well.global_position = target


## Override to open another kind of well, with its own values set.
func _make_well() -> WellField:
	return WellField.new()


## The thickest group of enemies that the first well does not reach.
func _find_second(first: Vector3, radius: float) -> Vector3:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return Targeting.NONE
	var in_range: PackedInt32Array = horde.query_circle(global_position, value("range", 16.0))
	var best: Vector3 = Targeting.NONE
	var best_count: int = 0
	for sample in mini(_SECOND_SAMPLES, in_range.size()):
		var position: Vector3 = horde.get_agent_position(in_range[randi() % in_range.size()])
		if position.distance_to(first) < radius * 2.0:
			continue
		var count: int = horde.query_circle(position, _GROUP_RADIUS).size()
		if count > best_count:
			best_count = count
			best = position
	return best
