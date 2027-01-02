extends WaterMove
## Water Wave: a wave rolls along the ground toward the thickest group. It hurts
## everyone in its way once and carries them off.
##
##   water_wave.tres           its numbers, upgrades and forms
##   water_wave_front.gd        one wave of water: how it rolls, carries and looks
##   forms/glacier_rows.gd     what it becomes as ice: Glacier Breaker, with its forms
##
## Values read from the data file: damage, cooldown, length, width (half of it),
## force, range, lines (waves side by side), stand (seconds that water stays on its
## way and pushes enemies back. Ice: seconds the spikes stay standing), follows (how
## many waves follow each other), tsunami (every so many times a huge one rolls),
## breaks (waves that run out where the huge one ends). What only ice reads is in
## forms/glacier_rows.gd.

const _GROUP_RADIUS: float = 3.0
const _START_GAP: float = 0.8
## Radians between two waves.
const _FAN: float = 0.42
const _WAVE_GAP: float = 0.42
const _FOLLOW_SHARE: float = 0.7
## Tsunami: how much wider, longer and taller it is, and what it deals.
const _TSUNAMI_WIDTH: float = 2.4
const _TSUNAMI_LENGTH: float = 1.5
const _TSUNAMI_HEIGHT: float = 1.75
const _TSUNAMI_SHARE: float = 4.0
const _TSUNAMI_HALF_WIDTH_MOST: float = 6.5
const _BREAK_SHARE: float = 1.5

var _casts: int = 0
## Waves that are still to come: [seconds, share, direction].
var _waiting: Array[Array] = []
var _ice: GlacierRows = GlacierRows.new(self)


## Extra projectiles are further waves.
func adds_projectiles() -> bool:
	return true


func _physics_process(delta: float) -> void:
	super(delta)
	for n in range(_waiting.size() - 1, -1, -1):
		_waiting[n][0] -= delta
		if _waiting[n][0] <= 0.0:
			var later: Array = _waiting.pop_at(n)
			shot_share = later[1]
			_send(global_position, later[2])
			shot_share = 1.0


func _activate() -> bool:
	var target: Vector3 = Targeting.densest(self, global_position, value("range", 12.0), _GROUP_RADIUS)
	if not Targeting.found(target):
		return false
	var direction: Vector3 = (target - global_position).slide(Vector3.UP)
	if direction.length_squared() < 0.0001:
		return false
	direction = direction.normalized()
	_casts += 1
	if is_ice():
		_ice.release(direction, _casts)
		return true
	if is_on("tsunami") and _casts % int(value("tsunami")) == 0:
		_send_tsunami(direction)
		return true
	var own: int = maxi(int(value("lines", 1.0)), 1)
	for n in own + get_extra_count():
		set_share(n, own)
		var way: Vector3 = direction.rotated(Vector3.UP, get_fan_place(n, own) * _FAN)
		_send(global_position, way)
		for later in range(1, int(value("follows", 1.0))):
			_waiting.append([later * _WAVE_GAP, shot_share * _FOLLOW_SHARE, way])
	shot_share = 1.0
	GameEvents.camera_shake_requested.emit(0.12)
	Sfx.play(&"water_wave", -5.0)
	return true


func _send(from: Vector3, way: Vector3) -> void:
	_make_wave(1.0).roll(self, from + way * _START_GAP, way)


func _make_wave(share: float) -> WaterWaveFront:
	var wave: WaterWaveFront = WaterWaveFront.new()
	wave.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * share, value("force", 9.0))
	wave.length = value("length", 8.0)
	wave.half_width = scaled_area(value("width", 1.2))
	wave.stays_wet = value("stand") * player.stats.get_duration_multiplier()
	return wave


## Tsunami. One huge wave in place of the others.
func _send_tsunami(way: Vector3) -> void:
	var wave: WaterWaveFront = _make_wave(_TSUNAMI_SHARE)
	wave.length *= _TSUNAMI_LENGTH
	wave.half_width = minf(wave.half_width * _TSUNAMI_WIDTH, _TSUNAMI_HALF_WIDTH_MOST)
	wave.height *= _TSUNAMI_HEIGHT
	if is_on("breaks"):
		wave.on_end = _break_up
	wave.roll(self, global_position + way * _START_GAP, way)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"water_wave", 0.0)


## Breaking Sea. Where it ends, waves run out to all sides.
func _break_up(place: Vector3, way: Vector3) -> void:
	if not is_inside_tree():
		return
	var count: int = int(value("breaks"))
	for n in count:
		_make_wave(_BREAK_SHARE).roll(self, place, way.rotated(Vector3.UP, TAU * n / count))
	WaterFx.crown(self, place, 3.0, 1.4)
