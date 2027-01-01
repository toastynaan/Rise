extends "res://scripts/abilities/force/debris_storm.gd"
## Maelstrom (Force): Debris Storm and Gravity Well in one. Running pulls
## boulders off the floor, which circle the player. When enough have gathered,
## a well opens under the thickest group, and every boulder rolls into it.
##
## Values read from the data file: those of Debris Storm, and well_radius,
## well_time, crush (damage as the well closes), drop (damage of the fall),
## range.

const _GROUP_RADIUS: float = 4.0
## The share of the stones that must circle before it lets go by itself.
const _ENOUGH: float = 0.75
const _WELL_COLOR: Color = Color(0.85, 0.7, 0.4)


func _physics_process(delta: float) -> void:
	super(delta)
	if _horde == null or not _horde.is_running() or _fling_wait > 0.0:
		return
	if _count_circling() >= _get_most_stones() * _ENOUGH and Targeting.found(_find_group()):
		_fling(player.get_facing_direction())


## The stones go for the well, whichever way the player was running.
func _fling(direction: Vector3) -> void:
	var group: Vector3 = _find_group()
	if Targeting.found(group):
		_open_well(group)
		var way: Vector3 = RiftSpots.flat(group - player.global_position)
		if way.length_squared() > 0.01:
			direction = way.normalized()
	super(direction)


func _find_group() -> Vector3:
	return Targeting.densest(self, player.global_position, value("range", 14.0), _GROUP_RADIUS)


func _open_well(place: Vector3) -> void:
	var well: ForceWell = ForceWell.new()
	well.source = definition.id
	well.radius = scaled_area(value("well_radius", 4.5))
	well.duration = value("well_time", 2.0) * player.stats.get_duration_multiplier()
	well.color = _WELL_COLOR
	well.crush_hit = make_lasting_hit(HitInfo.Kind.BLUNT, value("crush"), 0.0)
	well.drop_damage = make_hit(HitInfo.Kind.BLUNT, value("drop"), 0.0).damage
	Level.of(self).add_child(well)
	well.global_position = place
