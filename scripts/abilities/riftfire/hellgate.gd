extends Ability
## Hellgate (Riftfire: Fire + Void). A great rift opens in the air over the
## thickest crowd and pours fire. The curtain follows the player's movement:
## run left, and it sweeps left. One gate at a time. See HellgateFall.
##
## Values read from the data file: damage (twice a second), cooldown, range,
## width, duration, ground (share of the damage on the burning floor),
## status_time, status_power.

const _GROUP_RADIUS: float = 3.5


func _activate() -> bool:
	if HellgateFall.find(self) != null:
		return false
	var target: Vector3 = Targeting.densest(self, global_position, value("range", 15.0), _GROUP_RADIUS)
	if not Targeting.found(target):
		return false
	var gate: HellgateFall = HellgateFall.new()
	gate.width = scaled_area(value("width", 8.0))
	gate.time_left = value("duration", 4.0) * player.stats.get_duration_multiplier()
	gate.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 3.0)
	gate.floor_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * value("ground", 0.3), 0.0)
	gate.open(self, RiftSpots.on_floor(HordeSim.find(self), target))
	GameEvents.camera_shake_requested.emit(0.2)
	Sfx.play(&"well", -2.0)
	return true
