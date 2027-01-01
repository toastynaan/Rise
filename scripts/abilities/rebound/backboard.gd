extends Ability
## Backboard (Force + Ki). A pane of force stands behind the thickest group.
## Balls and thrown bodies bounce off it toward the player. Enemies walk
## through it. See BackboardPane.
##
## Values read from the data file: damage (of a body that lands), cooldown,
## time (seconds it stands), width, range.

const _GROUP_RADIUS: float = 4.0
const _BEHIND: float = 2.5


func _activate() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return false
	var here: Vector3 = player.global_position
	var target: Vector3 = Targeting.densest(self, here, value("range", 12.0), _GROUP_RADIUS)
	if not Targeting.found(target):
		return false
	var way: Vector3 = RiftSpots.flat(target - here).normalized()
	if way == Vector3.ZERO:
		way = player.get_facing_direction()
	var pane: BackboardPane = BackboardPane.new()
	pane.ability = self
	pane.half_width = scaled_area(value("width", 7.0)) * 0.5
	pane.seconds = value("time", 4.0) * player.stats.get_duration_multiplier()
	Level.of(self).add_child(pane)
	pane.stand(RiftSpots.on_floor(horde, target + way * _BEHIND), -way)
	return true
