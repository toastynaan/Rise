class_name Spout
extends Node3D
## One geyser of Water Spout. Water turns on the ground first and follows its enemy.
## Then it breaks out and throws light enemies straight up.
##
## Made in code by water_spout.gd: set the values and call rise().

const _HEIGHT: float = 3.1
const _HEIGHT_MOST: float = 4.4
const _AGAIN_GAP: float = 0.38
const _RAIN_DELAY: float = 0.75
const _RAIN_WIDTH: float = 2.1
const _RUN_REACH: float = 6.0
const _RUN_DELAY: float = 0.13
const _FLOW_GAP: float = 0.06
## How long the first blow is seen to run.
const _SHOWS: float = 0.2

var target: Foe
var delay: float = 0.32
var radius: float = 1.1
var hit: HitInfo
## Seconds it keeps running, and what that does to whoever steps on it.
var runs_for: float = 0.0
var again_hit: HitInfo
## Cloudburst: what the falling water does. Null for none.
var rain_hit: HitInfo
## Running Springs: how many more break out from here on.
var runs_on: int = 0
var run_hit: HitInfo
## Those who had one already, by key. All springs of a row share it.
var had: Dictionary = {}

var _age: float = 0.0
var _has_erupted: bool = false
var _again_wait: float = _AGAIN_GAP
var _flow_wait: float = 0.0
var _rain_wait: float = INF
var _place: Vector3
var _ripple: WaterSwirl
var _horde: HordeSim


func rise(source: Node) -> void:
	_horde = HordeSim.find(source)
	had[target.get_key()] = true
	_place = target.get_position()
	position = _place
	Level.of(source).add_child(self)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ripple = WaterSwirl.make(0.2, 0.2, 1.4)
	_ripple.position.y = 0.1
	add_child(_ripple)


func _physics_process(delta: float) -> void:
	_age += delta
	if not _has_erupted:
		_follow()
		if _age >= delay:
			_erupt()
		return
	var flowing: float = _age - delay
	if flowing < maxf(runs_for, _SHOWS):
		_flow(delta)
	if flowing < runs_for:
		_strike_again(delta)
	_rain_wait -= delta
	if _rain_wait <= 0.0:
		_rain()
	if flowing >= maxf(runs_for, _SHOWS) and _rain_wait == INF:
		queue_free()


func _follow() -> void:
	_place = target.get_position()
	_place.y = _horde.nav.height_at(_place)
	global_position = _place
	var share: float = clampf(_age / delay, 0.0, 1.0)
	_ripple.show_at(radius * lerpf(1.0, 0.5, share), radius * 0.5 * share + 0.05)
	WaterFx.spray(self, _place + WaterFx.around(randf() * TAU) * radius * 0.5, Vector3.UP * randf_range(2.0, 5.0) * share, 1.0)


func _erupt() -> void:
	_has_erupted = true
	_ripple.let_go(0.25)
	Hits.circle(self, _place, radius, hit)
	WaterFx.crown(self, _place, radius, 0.9)
	_show_column(1.0)
	if rain_hit != null:
		_rain_wait = _RAIN_DELAY
	if runs_on > 0:
		_run_on()
	GameEvents.camera_shake_requested.emit(0.1)
	Sfx.play(&"water_spout", -6.0)


## A tall middle and shorter lobes around it, and splinters that shoot up out of it.
func _show_column(strength: float) -> void:
	var lobes: WaterLobes = WaterLobes.of(self)
	var shed: WaterShed = WaterShed.of(self)
	var tall: float = minf(_HEIGHT * (0.7 + radius * 0.3), _HEIGHT_MOST) * strength
	lobes.add(_place, radius * 1.3, tall, Vector3.ZERO, 0.5)
	_show_head(tall, 0.05)
	for n in 4:
		var out: Vector3 = WaterFx.around(randf() * TAU)
		lobes.add(_place + out * radius * 0.35, radius * randf_range(0.8, 1.1), tall * randf_range(0.4, 0.75), out * randf_range(0.05, 0.16), 0.46, randf() * 0.05)
	for n in 5:
		var out: Vector3 = WaterFx.around(randf() * TAU)
		shed.jets.add(_place + out * radius * 0.3 + Vector3.UP * tall * 0.4, Vector3.UP * randf_range(6.0, 11.0) * strength + out * randf_range(0.5, 2.5), randf_range(0.05, 0.09), 0.0, _place.y + 0.04)
		shed.drops.add(_place + out * radius * 0.3 + Vector3.UP * tall * 0.7, Vector3.UP * randf_range(2.0, 6.0) + out * randf_range(1.0, 4.0), randf_range(0.03, 0.06), 0.0, _place.y + 0.04)


## Where the water turns over and falls to all sides.
func _show_head(tall: float, late: float) -> void:
	var turn: float = randf() * TAU
	for n in 7:
		var out: Vector3 = WaterFx.around(turn + TAU * n / 7.0)
		var size: float = radius * randf_range(0.6, 0.9)
		WaterLobes.of(self).add(_place + Vector3.UP * tall * randf_range(0.55, 0.78) + out * radius * 0.25, size * 1.35, size * 0.8, out * randf_range(0.2, 0.45), 0.45, late, out * 2.2 + Vector3.DOWN * 1.6)


func _flow(delta: float) -> void:
	_flow_wait -= delta
	if _flow_wait > 0.0:
		return
	_flow_wait += _FLOW_GAP
	var out: Vector3 = WaterFx.around(randf() * TAU)
	var tall: float = minf(_HEIGHT * (0.7 + radius * 0.3), _HEIGHT_MOST)
	WaterLobes.of(self).add(_place + out * radius * 0.25, radius * randf_range(1.0, 1.25), tall * randf_range(0.6, 0.95), out * 0.06, 0.4)
	WaterShed.of(self).drops.add(_place + Vector3.UP * tall * 0.8, Vector3.UP * 3.0 + out * randf_range(1.0, 4.0), randf_range(0.03, 0.06), 0.0, _place.y + 0.04)


func _strike_again(delta: float) -> void:
	_again_wait -= delta
	if _again_wait <= 0.0:
		_again_wait += _AGAIN_GAP
		Hits.circle(self, _place, radius, again_hit)


## Cloudburst. What went up comes down.
func _rain() -> void:
	_rain_wait = INF
	var wide: float = radius * _RAIN_WIDTH
	Hits.circle(self, _place, wide, rain_hit)
	var shed: WaterShed = WaterShed.of(self)
	for n in 16:
		var spot: Vector3 = _place + WaterFx.around(n * 2.39996) * wide * sqrt((n + 0.5) / 16.0)
		shed.jets.add(spot + Vector3.UP * 3.0, Vector3.DOWN * 9.0, 0.06, -0.12 + randf() * 0.08, spot.y + 0.04)
		if n % 3 == 0:
			WaterFx.crown(self, spot, 0.5, 0.5)
	Sfx.play(&"water_splash", -9.0)


## Running Springs. The next one breaks out under the nearest enemy that had none.
func _run_on() -> void:
	var best: int = -1
	var nearest: float = INF
	for index in _horde.query_circle(_place, _RUN_REACH):
		var far: float = _horde.agents.positions[index].distance_to(_place)
		if far > radius and far < nearest and not had.has(_horde.agents.serials[index]):
			nearest = far
			best = index
	if best == -1:
		return
	var next: Spout = Spout.new()
	next.target = Foe.from_swarm(_horde, best)
	next.delay = _RUN_DELAY
	next.radius = radius
	next.hit = run_hit
	next.run_hit = run_hit
	next.runs_on = runs_on - 1
	next.had = had
	next.rise(self)
