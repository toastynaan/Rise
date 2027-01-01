extends Ability
## Flame Aura: a thin line of fire on the ground around the player, always
## there. Whoever is inside burns. It pushes nobody and hits nobody, it only
## sets alight, so it feeds every move that likes burning enemies.
##
##   flame_aura.tres             its numbers, upgrades and forms
##   ../shared/flame_circle.gd   how the line looks
##
## Values read from the data file: radius, status_power (burn damage a
## second), status_time (seconds they go on burning outside), stokes (Stoke:
## how much hotter it burns whoever stays inside), core (Hot Core: how much
## hotter the inner half is), bellows (how much wider it gets at a full run),
## flash_every (Flashover: seconds between two), flash (its damage).
##
## Its forms can all be on at the same time.

const _BEAT: float = 0.2
## Stoke: after this many seconds inside it burns hottest.
const _STOKED_AFTER: float = 3.0
const _CORE_SHARE: float = 0.55
const _WIDEN_SPEED: float = 1.6
## The line is this low, in meters. Nobody should mistake it for a Fire Ring.
const _HEIGHT: float = 0.42
## The most that burst in one Flashover.
const _MOST_FLASHED: int = 14
## A Flashover scorches a thin line: this share of the circle stays green.
const _SCORCH_HOLE: float = 0.93
## Flames that leap up where somebody steps in, and the most in one beat.
const _GREETED_FLAMES: int = 2
const _MOST_GREETED: int = 6

## Everyone inside: how long they have been there, by key.
var _inside: Dictionary = {}
var _beat_wait: float = 0.0
var _flash_wait: float = 2.0
var _wider: float = 0.0
var _age: float = 0.0
var _line: FlameCircle
var _core_line: FlameCircle


## It never fires, so attack speed makes it burn hotter instead.
func get_overflow() -> float:
	return maxf(get_rate(), 1.0)


func _on_upgraded() -> void:
	if _line == null:
		_line = _add_line(_HEIGHT)
	if value("core") > 0.0 and _core_line == null:
		_core_line = _add_line(_HEIGHT * 0.8)


func _add_line(height: float) -> FlameCircle:
	var line: FlameCircle = FlameCircle.new()
	line.rows = 1
	line.half_width = 0.06
	line.gap = 0.34
	line.flame_width = 0.26
	line.height = height
	line.lean = 0.45
	line.sparks_a_second = 5.0
	line.light = 0.06
	add_child(line)
	return line


func _physics_process(delta: float) -> void:
	super(delta)
	_age += delta
	var pace: float = clampf(player.get_horizontal_speed() / MovementFeel.get_feel().run_speed, 0.0, 1.5)
	_wider = move_toward(_wider, value("bellows") * pace, _WIDEN_SPEED * delta)
	_beat_wait -= delta
	if _beat_wait <= 0.0:
		_beat_wait = _BEAT
		_burn_inside()
	if value("flash_every") > 0.0:
		_flash_wait -= delta * get_rate()
		if _flash_wait <= 0.0:
			_flash_wait = value("flash_every") if _flash() else 0.3


func _process(_delta: float) -> void:
	var place: Vector3 = player.get_global_transform_interpolated().origin
	_show(_line, place, get_radius(), 1.0)
	if _core_line != null:
		_core_line.visible = value("core") > 0.0
		_show(_core_line, place, get_radius() * _CORE_SHARE, -1.0)


func _show(line: FlameCircle, place: Vector3, radius: float, way: float) -> void:
	line.radius = radius
	line.way = way
	line.turn = wrapf(_age * 0.5 * way, 0.0, TAU)
	line.lit = clampf(_age / 0.5, 0.0, 1.0)
	line.show_at(place)


func get_radius() -> float:
	return scaled_area(value("radius", 3.6)) * (1.0 + _wider)


func _burn_inside() -> void:
	var radius: float = get_radius()
	# Extra projectiles make it hotter.
	var heat: HitInfo = make_lasting_hit(HitInfo.Kind.BLUNT, 0.0, 0.0)
	heat.status_power *= get_volley_share(1) * (1 + get_extra_count()) * get_overflow()
	var before: Dictionary = _inside
	_inside = {}
	var greeted: int = 0
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		horde.status.burn.credited[definition.id] = true
		for index in horde.query_circle(global_position, radius):
			var key: int = horde.agents.serials[index]
			_inside[key] = float(before.get(key, 0.0)) + _BEAT
			horde.status.burn.ignite(index, heat.status_time, heat.status_power * _get_heat(key, horde.agents.positions[index], radius), definition.id)
			if not before.has(key) and greeted < _MOST_GREETED:
				greeted += 1
				_greet(horde.agents.positions[index])
	for boss in Hits.get_big_enemies(self):
		if boss.get_flat_distance_to(global_position) <= radius + boss.radius:
			var key: int = -boss.get_instance_id()
			_inside[key] = float(before.get(key, 0.0)) + _BEAT
			boss.status.put(Status.Kind.BURNING, heat.status_time, heat.status_power * _get_heat(key, boss.global_position, radius))


## How much hotter than usual the enemy with this key burns.
func _get_heat(key: int, place: Vector3, radius: float) -> float:
	var heat: float = 1.0 + value("stokes") * clampf(_inside[key] / _STOKED_AFTER, 0.0, 1.0)
	if value("core") > 0.0 and place.distance_to(global_position) <= radius * _CORE_SHARE:
		heat *= 1.0 + value("core")
	return heat


## It flares up at the feet of whoever steps in.
func _greet(place: Vector3) -> void:
	for n in _GREETED_FLAMES:
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * 0.3
		FlameBatch.of(self).add(place + out, 0.3, randf_range(0.8, 1.2), out * 0.5, 0.32, 0.05 * n, 1.6)


## Flashover. Everyone who burns in the circle bursts. False if nobody does.
func _flash() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return false
	var radius: float = get_radius()
	var burning: PackedInt32Array = horde.status.burn.find_near(global_position, radius)
	var bosses: Array[BigEnemy] = BurnRules.get_burning_bosses(self).filter(func(boss: BigEnemy) -> bool: return boss.get_flat_distance_to(global_position) <= radius + boss.radius)
	if burning.is_empty() and bosses.is_empty():
		return false
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("flash"), 0.0)
	for index in burning.slice(0, _MOST_FLASHED):
		horde.status.burn.book_burst(horde.agents.positions[index], hit.damage, hit.status_power, definition.id)
	for boss in bosses:
		horde.status.burn.book_burst(boss.global_position, hit.damage, hit.status_power, definition.id)
	FireFx.ring(self, global_position, radius * 1.1)
	BurntGround.burn_ring(self, global_position, radius, 0.5, _SCORCH_HOLE)
	GameEvents.camera_shake_requested.emit(0.1)
	Sfx.play(&"blast", -4.0)
	return true
