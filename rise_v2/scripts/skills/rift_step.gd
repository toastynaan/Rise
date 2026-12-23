extends ManualSkill
## Rift Step, the movement skill of both Void classes. The player vanishes
## and stands 8 m further on in the direction they run. Walls between do not
## matter, but there must be a way back to where they were. Normal enemies
## at the landing spot trade places with the player. A step into a near
## mouth leads out of the far one.
##
## Values read from the data file: cooldown, distance, radius (who trades
## places), door_time, status_time, status_power.
##
## Trait handled here: left_open. A portal stays where the player was.

const _GRACE: float = 0.35
const _BACK_STEP: float = 0.5
const _LEAST: float = 1.0
## The player goes on at about their run speed.
const _END_SPEED: float = 7.0
const _MOST_SWAPPED: int = 12
const _ROOM: float = 0.45

var _is_due: bool = false
var _direction: Vector3 = Vector3.FORWARD


func _on_pressed() -> void:
	_direction = player.get_move_direction()
	if _direction.length() < 0.1:
		_direction = player.get_facing_direction()
	_direction = _direction.normalized()
	_is_due = true


func ignores_crowd() -> bool:
	return _is_due


func blocks_jump() -> bool:
	return _is_due


func adjust_velocity(velocity: Vector3, _on_floor: bool, _delta: float) -> Vector3:
	if not _is_due:
		return velocity
	_is_due = false
	return _direction * _END_SPEED if _step() else velocity


func _step() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or not horde.is_running():
		return false
	var from: Vector3 = player.global_position
	var portals: Portals = Portals.find(self)
	var door: Portal = portals.find_step(from, _direction, value("distance", 8.0)) if portals != null else null
	var spot: Vector3 = _find_spot(horde, from)
	if door != null:
		spot = RiftSpots.find_open(horde, door.far + door.far_way * 0.8)
	if not spot.is_finite():
		return false
	player.health.block_damage_for(_GRACE)
	_trade_places(horde, spot, from)
	player.global_position = spot + Vector3.UP * 0.05
	player.reset_physics_interpolation()
	VoidFx.blink(self, from, spot)
	VoidFx.ring(self, from, 1.6)
	VoidFx.implode(self, spot, 1.8, false)
	Sfx.play(&"dash")
	if player.traits.has(&"left_open"):
		_leave_door(from)
	start_cooldown()
	return true


## The furthest spot ahead, up to the full distance, where the player fits.
func _find_spot(horde: HordeSim, from: Vector3) -> Vector3:
	var distance: float = value("distance", 8.0)
	while distance >= _LEAST:
		var spot: Vector3 = RiftSpots.on_floor(horde, from + _direction * distance)
		if _fits(horde, spot):
			return spot
		distance -= _BACK_STEP
	return Vector3.INF


func _fits(horde: HordeSim, spot: Vector3) -> bool:
	if not horde.is_reachable(spot):
		return false
	for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var edge: Vector3 = spot + side * _ROOM
		if not horde.nav.is_walkable_at(edge) or absf(horde.nav.height_at(edge) - spot.y) > 0.4:
			return false
	return true


func _trade_places(horde: HordeSim, spot: Vector3, from: Vector3) -> void:
	var rift: RiftRules = horde.status.rift
	var sample: HitInfo = make_hit(HitInfo.Kind.BLUNT, 0.0, 0.0)
	var traded: int = 0
	for index in horde.query_circle(spot, value("radius", 1.4)):
		if traded < _MOST_SWAPPED and rift.relocate(index, from + RiftSpots.slot(traded, 0.45), true):
			traded += 1
			rift.corrupt(index, sample.status_time, sample.status_power)
	rift.burden_tough(spot, value("radius", 1.4))


## The Riftwalker's Left Open.
func _leave_door(from: Vector3) -> void:
	var portals: Portals = Portals.of(self)
	var place: PortalPlace = portals.find_place()
	if place == null:
		return
	var portal: Portal = portals.open(RiftSpots.on_floor(HordeSim.find(self), from), place.far, value("door_time", 5.0) * player.stats.get_duration_multiplier())
	if portal == null:
		return
	portal.near_way = -_direction
	portal.corrupt_time = value("status_time", 4.0)
	portal.corrupt_share = value("status_power", 0.15)
	portal.source = &"left_open"
