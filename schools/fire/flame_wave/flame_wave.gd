extends Ability
## Flame Wave: a short wave of fire along the ground, at the nearest enemy. It
## burns everyone in its way once and pushes them along. See FlameWaveFront for
## how it moves and looks. All of it is made of the flames in shared/.
##
##   flame_wave.tres       its numbers, upgrades and forms
##   flame_wave_front.gd   one wave on its way
##
## Values read from the data file: damage, cooldown, width (half of it), speed,
## time (seconds it rolls: a faster wave gets further), force, ground (Hot Ground: seconds its way keeps burning),
## widens (1: Wildfront), returns (1: Backwash), waves (Second Wave: how many
## follow each other), breakers (1: Breakers).
##
## Its forms can all be on at the same time.

const _SPREAD: float = 0.42
const _START: float = 0.7
const _WAVE_GAP: float = 0.32
const _GROUND_SHARE: float = 0.25
const _RETURN_SHARE: float = 0.7
## Breakers: how many waves close in, from how far, and the blast in the middle.
const _BREAKERS: int = 3
const _BREAKERS_FROM: float = 0.75
const _CRASH_RADIUS: float = 2.4
const _CRASH_SHARE: float = 1.2
const _CRASH_FLAMES: int = 13

## Waves that are still to come: [seconds, share, what sends them].
var _waiting: Array[Array] = []


func adds_projectiles() -> bool:
	return true


func _physics_process(delta: float) -> void:
	super(delta)
	for n in range(_waiting.size() - 1, -1, -1):
		_waiting[n][0] -= delta
		if _waiting[n][0] <= 0.0:
			var wave: Array = _waiting.pop_at(n)
			shot_share = wave[1]
			(wave[2] as Callable).call()
			shot_share = 1.0


func _activate() -> bool:
	var target: Vector3 = Targeting.nearest(self, global_position, _get_length())
	if not Targeting.found(target):
		return false
	if is_on("breakers"):
		_close_in(target)
		for later in range(1, int(value("waves", 1.0))):
			_waiting.append([later * _WAVE_GAP * 2.0, 1.0, _close_in.bind(target)])
	else:
		_send_fan((target - global_position).slide(Vector3.UP))
	Sfx.play(&"blast", -9.0)
	return true


func _get_length() -> float:
	return scaled_area(value("speed", 13.0) * value("time", 0.62))


## The wave, the extra ones beside it, and those that follow.
func _send_fan(way: Vector3) -> void:
	if way.length_squared() < 0.001:
		way = player.get_facing_direction()
	way = way.normalized()
	for n in 1 + get_extra_count():
		set_share(n, 1)
		var turned: Vector3 = way.rotated(Vector3.UP, get_fan_place(n, 1) * _SPREAD)
		_send(global_position, turned)
		for later in range(1, int(value("waves", 1.0))):
			_waiting.append([later * _WAVE_GAP, shot_share, _send_from_player.bind(turned)])
	shot_share = 1.0


func _send(from: Vector3, way: Vector3) -> void:
	var wave: FlameWaveFront = _make_wave(1.0)
	if is_on("returns"):
		wave.on_end = _roll_back.bind(way, shot_share)
	wave.roll(self, from + way * _START, way)


func _send_from_player(way: Vector3) -> void:
	_send(player.global_position, way)


func _make_wave(strength: float) -> FlameWaveFront:
	var wave: FlameWaveFront = FlameWaveFront.new()
	wave.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * strength, value("force", 7.0))
	wave.speed = value("speed", 13.0)
	wave.length = _get_length()
	wave.half_width = scaled_area(value("width", 1.5))
	wave.widens = is_on("widens")
	if value("ground") > 0.0:
		wave.ground_time = value("ground") * player.stats.get_duration_multiplier()
		wave.ground_hit = make_lasting_hit(HitInfo.Kind.BLUNT, value("damage") * _GROUND_SHARE, 0.0)
	return wave


## Backwash. The same wave comes home, and burns everyone once more.
func _roll_back(place: Vector3, way: Vector3, share: float) -> void:
	if not is_inside_tree():
		return
	var home: Vector3 = (player.global_position - place).slide(Vector3.UP)
	if home.length() < 1.0:
		home = -way
	shot_share = share
	var wave: FlameWaveFront = _make_wave(_RETURN_SHARE)
	shot_share = 1.0
	wave.length = maxf(home.length(), 1.0)
	wave.roll(self, place, home.normalized())


## Breakers. Waves from all sides crash together in the crowd. With Backwash
## one rolls home from there.
func _close_in(target: Vector3) -> void:
	var horde: HordeSim = HordeSim.find(self)
	var away: Vector3 = (global_position - target).slide(Vector3.UP).normalized()
	if away == Vector3.ZERO:
		away = -player.get_facing_direction()
	var count: int = _BREAKERS + get_extra_count()
	var far: float = _get_length() * _BREAKERS_FROM
	for n in count:
		set_share(n, _BREAKERS)
		var out: Vector3 = away.rotated(Vector3.UP, TAU * n / count)
		# From as far as the ground goes.
		# The one on the player's side starts at the player, not behind them.
		var from: Vector3 = target + out * (minf(far, global_position.distance_to(target)) if n == 0 else far)
		while horde != null and not horde.nav.is_walkable_at(from) and from.distance_to(target) > 2.0:
			from -= out
		var wave: FlameWaveFront = _make_wave(1.0)
		wave.length = from.distance_to(target)
		if n == 0:
			wave.on_end = _crash
		wave.roll(self, from, -out)
	shot_share = 1.0


func _crash(place: Vector3) -> void:
	if not is_inside_tree():
		return
	var radius: float = scaled_area(_CRASH_RADIUS)
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _CRASH_SHARE, value("force", 7.0) * 1.4)
	hit.throws = true
	hit.lift = 1.2
	hit.impact_damage = hit.damage * 0.3
	Hits.circle(self, place, radius, hit)
	if is_on("returns"):
		_roll_back(place, player.get_facing_direction(), 1.0)
	var batch: FlameBatch = FlameBatch.of(self)
	for n in _CRASH_FLAMES:
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, n * 2.39996) * sqrt(float(n) / _CRASH_FLAMES)
		batch.add(place + out * radius * 0.8, 0.6, lerpf(2.4, 1.0, out.length()), out * 0.3, 0.6, out.length() * 0.08)
	FireFx.ring(self, place, radius * 1.3)
	FireFx.glow(self, place, radius, 5.0)
	GameEvents.camera_shake_requested.emit(0.15)
	Sfx.play(&"blast", -5.0)
