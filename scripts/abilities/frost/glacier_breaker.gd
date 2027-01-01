extends Ability
## Glacier Breaker (Frost). A row of ice spikes bursts out of the ground
## toward the thickest group of enemies. It throws what it kills and
## freezes what survives.
##
## Values read from the data file: damage, cooldown, length, width (half
## the row's width), force, range, lines (further rows fan out to either
## side), and
##   stand    seconds the spikes stay standing
##   forks    how often the rows of one cast may fork
##   glacier  every so many casts a Glacier follows
##   ice_age  rows the Glacier breaks into
##   boils    1 with Boiling Fissure (Thermal Shock): spikes that fire touches
##            shatter into scalding jets. See BoilingRow
##   swords   1 with Row of Swords (Cold Steel): the spikes are sword blades
##            that cut. See IceSwords
##   fence    1 with Storm Fence (Absolute Storm): lightning runs along the
##            standing spikes. See StormFence

const _GROUP_RADIUS: float = 3.0
## The row starts this far in front of the player, in meters.
const _START_GAP: float = 1.0
## Radians between two rows.
const _FAN: float = 0.42
const _STAND_SHARE: float = 0.25
const _WALL_FORCE: float = 30.0
const _GLACIER_SHARE: float = 1.5
const _ICE_AGE_SHARE: float = 0.7
const _JET_SHARE: float = 1.1
const _FENCE_SHARE: float = 0.7
const _JET_FORCE: float = 4.0

var _casts: int = 0


## Extra projectiles are further rows.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var target: Vector3 = Targeting.densest(self, global_position, value("range", 12.0), _GROUP_RADIUS)
	if not Targeting.found(target):
		return false
	var direction: Vector3 = target - global_position
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		return false
	direction = direction.normalized()

	_casts += 1
	var own: int = maxi(int(value("lines", 1.0)), 1)
	var forks: Array[int] = [int(value("forks"))]
	for n in own + get_extra_count():
		set_share(n, own)
		var row: IceRow = _make_row(1.0)
		row.direction = direction.rotated(Vector3.UP, get_fan_place(n, own) * _FAN)
		row.forks = forks
		row.release(self, global_position + row.direction * _START_GAP)
	shot_share = 1.0
	var every: int = int(value("glacier"))
	if every > 0 and _casts % every == 0:
		_send_glacier(direction)
	GameEvents.camera_shake_requested.emit(0.25)
	Sfx.play(&"blast", -5.0)
	return true


func _make_row(share: float) -> IceRow:
	var row: IceRow = IceRow.new()
	row.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * share, value("force", 9.0))
	row.length = value("length", 8.0)
	row.half_width = scaled_area(value("width", 1.2))
	row.stand_time = value("stand")
	if row.stand_time > 0.0:
		row.stand_hit = make_lasting_hit(HitInfo.Kind.BLUNT, value("damage") * share * _STAND_SHARE, 0.0)
		row.stand_hit.status = Status.Kind.CHILLED
		row.stand_hit.status_power = 0.4
	if value("forks") > 0.0:
		row.wall_force = _WALL_FORCE
	if is_on("boils"):
		row.on_grown = _set_boiling.bind(row.half_width, share * shot_share, row.stand_time)
	if is_on("swords"):
		_set_swords(row)
	if is_on("fence"):
		row.on_grown = _raise_fence.bind(row.half_width, share * shot_share, row.stand_time)
	return row


## Row of Swords. What stands between the blades is cut.
func _set_swords(row: IceRow) -> void:
	row.hit.kind = HitInfo.Kind.CUT
	row.stand_hit.kind = HitInfo.Kind.CUT
	row.raise = _plant_sword
	row.on_grown = _report_swords.bind(row.hit)


func _plant_sword(place: Vector3, height: float, width: float, seconds: float, lean: Vector3) -> void:
	IceSwords.plant(self, place, height * 1.1, width * 1.3, seconds, lean * 0.5)


func _report_swords(from: Vector3, to: Vector3, hit: HitInfo) -> void:
	SearingEdgeRule.leave(self, from + Vector3.UP, to + Vector3.UP, hit)
	player.offense.report_cut((to - from).normalized(), self)


## Boiling Fissure. The spikes wait for fire.
func _set_boiling(from: Vector3, to: Vector3, half_width: float, share: float, seconds: float) -> void:
	var boiling: BoilingRow = BoilingRow.new()
	boiling.hit = make_other_hit(Schools.School.FIRE, HitInfo.Kind.BLUNT, value("damage") * share * _JET_SHARE, _JET_FORCE)
	boiling.half_width = half_width
	boiling.time_left = seconds
	boiling.wait(self, from, to)


func _raise_fence(from: Vector3, to: Vector3, half_width: float, share: float, seconds: float) -> void:
	var hit: HitInfo = LightningRules.make_hit(player, definition.id, value("damage") * share * _FENCE_SHARE, 0.0, value("charge", 6.0))
	StormFence.raise(self, from, to, half_width, hit, seconds)


func _send_glacier(direction: Vector3) -> void:
	var glacier: Glacier = Glacier.new()
	glacier.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _GLACIER_SHARE, 0.0)
	# The bodies stay loose while they are carried. They freeze at the end.
	glacier.hit.status = Status.Kind.CHILLED
	glacier.hit.status_power = 0.5
	glacier.direction = direction
	glacier.freeze_time = value("status_time", 2.0) * 1.5
	glacier.burst_rows = int(value("ice_age"))
	glacier.make_row = _make_row.bind(_ICE_AGE_SHARE)
	glacier.release(self, global_position + direction * 2.2)
