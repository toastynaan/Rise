extends Ability
## Ki Wave (Ki). Both palms push a low wave along the floor toward the
## thickest group. It knocks normal enemies down. Heavy enemies and bosses are
## hit but stay up. See KiWaveFront.
##
## Values read from the data file: damage, cooldown, width, distance, down
## (seconds on the floor), speed.
##
## Switches set by tiers:
##   trips       the fallen trip those who run up behind them. See KiTrips
##   two_shores  a second wave rolls out behind the player
##   rolls_back  a wave that meets a wall comes back once
##   wakes       Wake the Floor, with Hollow Fist: open graves under the wave
##               send up the dead. See WokenFloor
##   road        freezes up to so many on its way (Frozen Road, White Crane).
##               See FrozenRoad
##   breath      every so many waves is a beam that is held. See KiBeam
##   carried_off  Fading enemies it knocks down are executed, and each carries
##               it 1 m further, up to this many meters (Borrowed Strength)

const _GROUP_RADIUS: float = 4.0

var _waves: int = 0
var _trips: KiTrips


func _activate() -> bool:
	var target: Vector3 = Targeting.densest(self, global_position, value("distance", 9.0) + 1.0, _GROUP_RADIUS)
	if not Targeting.found(target):
		return false
	var way: Vector3 = RiftSpots.flat(target - global_position)
	way = way.normalized() if way.length_squared() > 0.01 else player.get_facing_direction()
	_waves += 1
	if is_on("breath") and _waves % int(value("breath")) == 0:
		_hold_beam()
		return true
	_roll(way)
	if is_on("two_shores"):
		_roll(-way)
	Sfx.play(&"grasp", -4.0)
	Sfx.play(&"dash", -8.0)
	return true


func _roll(way: Vector3) -> void:
	var wave: KiWaveFront = KiWaveFront.new()
	wave.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 6.0)
	wave.width = scaled_area(value("width", 5.0))
	wave.distance = value("distance", 9.0)
	wave.speed = value("speed", 11.0)
	wave.down_time = value("down", 1.0)
	wave.rolls_back = is_on("rolls_back")
	wave.carried_to = value("carried_off")
	wave.trips = _get_trips()
	if is_on("road"):
		wave.road = FrozenRoad.new(int(value("road")), player.stats.get_duration_multiplier())
	Level.of(self).add_child(wave)
	if is_on("wakes"):
		WokenFloor.follow(self, wave)
	wave.launch(global_position, way)


func _hold_beam() -> void:
	var beam: KiBeam = KiBeam.new()
	beam.player = player
	beam.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * value("breath_damage", 0.45), 5.0)
	beam.length = value("distance", 9.0) * 1.3
	beam.half_width = minf(scaled_area(value("width", 5.0)) * 0.22, 1.6)
	beam.time = value("breath_time", 2.0)
	beam.down_time = value("down", 1.0)
	beam.trips = _get_trips()
	beam.place = global_position
	beam.is_double = player.offense.double_share > 0.0
	Level.of(self).add_child(beam)


func _get_trips() -> KiTrips:
	if not is_on("trips"):
		return null
	if _trips == null:
		_trips = KiTrips.new()
		add_child(_trips)
	return _trips
