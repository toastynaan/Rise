class_name GlacierRows
extends RefCounted
## Glacier Breaker, what Water Wave becomes as ice. A row of ice spikes bursts out of
## the ground. It throws what it kills and freezes what survives. Owned by
## water_wave.gd.
##
## Values it reads from the data file, besides those of the wave:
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

## water_wave.gd
var _wave: WaterMove


func _init(wave: WaterMove) -> void:
	_wave = wave


## Sends the rows of the `number`th cast.
func release(direction: Vector3, number: int) -> void:
	var own: int = maxi(int(_wave.value("lines", 1.0)), 1)
	var forks: Array[int] = [int(_wave.value("forks"))]
	for n in own + _wave.get_extra_count():
		_wave.set_share(n, own)
		var row: IceRow = _make_row(1.0)
		row.direction = direction.rotated(Vector3.UP, Ability.get_fan_place(n, own) * _FAN)
		row.forks = forks
		row.release(_wave, _wave.global_position + row.direction * _START_GAP)
	_wave.shot_share = 1.0
	var every: int = int(_wave.value("glacier"))
	if every > 0 and number % every == 0:
		_send_glacier(direction)
	GameEvents.camera_shake_requested.emit(0.25)
	Sfx.play(&"blast", -5.0)


func _make_row(share: float) -> IceRow:
	var damage: float = _wave.value("damage") * share
	var row: IceRow = IceRow.new()
	row.hit = _wave.make_hit(HitInfo.Kind.BLUNT, damage, _wave.value("force", 9.0))
	row.length = _wave.value("length", 8.0)
	row.half_width = _wave.scaled_area(_wave.value("width", 1.2))
	row.stand_time = _wave.value("stand")
	if row.stand_time > 0.0:
		row.stand_hit = _wave.make_lasting_hit(HitInfo.Kind.BLUNT, damage * _STAND_SHARE, 0.0)
		row.stand_hit.status = Status.Kind.CHILLED
		row.stand_hit.status_power = 0.4
	if _wave.value("forks") > 0.0:
		row.wall_force = _WALL_FORCE
	if _wave.is_on("boils"):
		row.on_grown = _set_boiling.bind(row.half_width, share * _wave.shot_share, row.stand_time)
	if _wave.is_on("swords"):
		_set_swords(row)
	if _wave.is_on("fence"):
		row.on_grown = _raise_fence.bind(row.half_width, share * _wave.shot_share, row.stand_time)
	return row


## Row of Swords. What stands between the blades is cut.
func _set_swords(row: IceRow) -> void:
	row.hit.kind = HitInfo.Kind.CUT
	row.stand_hit.kind = HitInfo.Kind.CUT
	row.raise = _plant_sword
	row.on_grown = _report_swords.bind(row.hit)


func _plant_sword(place: Vector3, height: float, width: float, seconds: float, lean: Vector3) -> void:
	IceSwords.plant(_wave, place, height * 1.1, width * 1.3, seconds, lean * 0.5)


func _report_swords(from: Vector3, to: Vector3, hit: HitInfo) -> void:
	SearingEdgeRule.leave(_wave, from + Vector3.UP, to + Vector3.UP, hit)
	_wave.player.offense.report_cut((to - from).normalized(), _wave)


## Boiling Fissure. The spikes wait for fire.
func _set_boiling(from: Vector3, to: Vector3, half_width: float, share: float, seconds: float) -> void:
	var boiling: BoilingRow = BoilingRow.new()
	boiling.hit = _wave.make_other_hit(Schools.School.FIRE, HitInfo.Kind.BLUNT, _wave.value("damage") * share * _JET_SHARE, _JET_FORCE)
	boiling.half_width = half_width
	boiling.time_left = seconds
	boiling.wait(_wave, from, to)


func _raise_fence(from: Vector3, to: Vector3, half_width: float, share: float, seconds: float) -> void:
	var hit: HitInfo = LightningRules.make_hit(_wave.player, _wave.definition.id, _wave.value("damage") * share * _FENCE_SHARE, 0.0, _wave.value("charge", 6.0))
	StormFence.raise(_wave, from, to, half_width, hit, seconds)


func _send_glacier(direction: Vector3) -> void:
	var glacier: Glacier = Glacier.new()
	glacier.hit = _wave.make_hit(HitInfo.Kind.BLUNT, _wave.value("damage") * _GLACIER_SHARE, 0.0)
	# The bodies stay loose while they are carried. They freeze at the end.
	glacier.hit.status = Status.Kind.CHILLED
	glacier.hit.status_power = 0.5
	glacier.direction = direction
	glacier.freeze_time = _wave.value("status_time", 2.0) * 1.5
	glacier.burst_rows = int(_wave.value("ice_age"))
	glacier.make_row = _make_row.bind(_ICE_AGE_SHARE)
	glacier.release(_wave, _wave.global_position + direction * 2.2)
