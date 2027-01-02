class_name RainCloud
extends Node3D
## One Blood Rain: a pool of blood that hangs in the air upside down and rains on
## the enemies below. It wounds them all twice a second and wets the floor.
##
## Made in code by blood_rain.gd: set the values below, then add it to the level at
## its place on the floor.

const WOUND_GAP: float = 0.5
const HEIGHT: float = 5.6
const _RISE_TIME: float = 0.35
const _POOL_SHADER: Shader = preload("res://shaders/blood_pool.gdshader")
## Streaks a second for each square meter, and how many at most.
const _STREAKS: float = 9.0
const _MOST_STREAKS: float = 260.0
const _WET_GAP: float = 0.2
## Red Cloud: how fast it drifts, and how far it looks for a crowd.
const _DRIFT: float = 3.4
const _DRIFT_REACH: float = 9.0
const _LOOK_GAP: float = 0.5
## Hard Rain: how many spears of rain fall at once.
const _HARD_DROPS: int = 3
const _HARD_HOLD: float = 0.7
## Red Storm: how much one death adds, and how much all of them together.
const _STORM_TIME: float = 0.35
const _STORM_GROWTH: float = 0.06
const _MOST_STORM: int = 20

var hit: HitInfo
## Hard Rain. Null for none.
var hard_hit: HitInfo
var radius: float = 3.0
var duration: float = 4.0
## Enemies slip on the wet floor.
var slips: bool = false
var follows: bool = false
var grows: bool = false

var _age: float = 0.0
var _wound_wait: float = WOUND_GAP
var _wet_wait: float = 0.0
var _look_wait: float = 0.0
var _streaks_owed: float = 0.0
var _storm_deaths: int = 0
var _goal: Vector3
## Spears of rain on their way: [prey, seconds left].
var _falling: Array[Array] = []
var _horde: HordeSim
var _pool: MeshInstance3D
var _material: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	_horde = HordeSim.find(self)
	_goal = global_position
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	_material.shader = _POOL_SHADER
	_material.set_shader_parameter("churn", 0.35)
	_pool = BloodLook.make_visual(plane, _material)
	_pool.position.y = HEIGHT
	add_child(_pool)
	if grows:
		_horde.agent_killed.connect(_on_killed)
	Sfx.play(&"well", -8.0)


func _process(delta: float) -> void:
	var share: float = smoothstep(0.0, _RISE_TIME, _age) * smoothstep(0.0, _RISE_TIME, duration - _age)
	_pool.scale = Vector3(radius, 1.0, radius) * 1.15 * maxf(share, 0.01)
	_material.set_shader_parameter("opacity", share)
	# The last streaks leave early enough to land before it ends.
	if _age < 0.15 or duration - _age < 0.3:
		return
	_streaks_owed += minf(PI * radius * radius * _STREAKS, _MOST_STREAKS) * delta
	while _streaks_owed >= 1.0:
		_streaks_owed -= 1.0
		RainStreaks.of(self).fall(_pick_place(), HEIGHT)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= duration:
		queue_free()
		return
	if follows:
		_drift(delta)
	_land_hard_drops(delta)
	_wet_wait -= delta
	if _wet_wait <= 0.0:
		_wet_wait = _WET_GAP
		SpilledBlood.of(self).spill(_pick_place(), 0.7)
	_wound_wait -= delta
	if _wound_wait <= 0.0:
		_wound_wait = WOUND_GAP
		_wound_all()


func _wound_all() -> void:
	Hits.circle(self, global_position, radius, hit)
	if slips:
		for index in _horde.query_circle(global_position, radius):
			if randf() < 0.4:
				_horde.bodies.trip(index)
	if hard_hit == null or duration - _age < 0.4:
		return
	var skip: Dictionary = {}
	for n in _HARD_DROPS:
		var prey: Prey = Prey.toughest(self, global_position, radius, skip)
		if prey == null:
			return
		skip[prey.key] = true
		_falling.append([prey, RainStreaks.of(self).fall(prey.get_place(), HEIGHT, true)])


## Hard Rain: each comes down on a body and nails it to the floor.
func _land_hard_drops(delta: float) -> void:
	for n in range(_falling.size() - 1, -1, -1):
		_falling[n][1] -= delta
		if _falling[n][1] > 0.0:
			continue
		var prey: Prey = _falling[n][0]
		_falling.remove_at(n)
		if not prey.is_alive():
			continue
		var place: Vector3 = prey.get_place() + Vector3.UP * prey.get_size()
		if prey.get_index() != -1:
			_horde.bodies.hold(prey.get_index(), _HARD_HOLD)
		prey.strike(hard_hit, Vector3.ZERO)
		BloodSplash.hit(self, place, Vector3.UP, 0.8)
		BloodSplash.shatter(self, place, Vector3.UP, 4, 0.16)
		Sfx.play(&"impact", -12.0)


## Red Cloud: it drifts to where most of them stand.
func _drift(delta: float) -> void:
	_look_wait -= delta
	if _look_wait <= 0.0:
		_look_wait = _LOOK_GAP
		var crowd: Vector3 = Targeting.densest(self, global_position, _DRIFT_REACH, radius)
		if Targeting.found(crowd):
			_goal = crowd
	var step: Vector3 = (_goal - global_position).slide(Vector3.UP).limit_length(_DRIFT * delta)
	global_position += step
	global_position.y = lerpf(global_position.y, _horde.nav.height_at(global_position), 0.1)


## Red Storm.
func _on_killed(death: DeathInfo) -> void:
	if _storm_deaths >= _MOST_STORM or (death.position - global_position).slide(Vector3.UP).length() > radius:
		return
	_storm_deaths += 1
	duration += _STORM_TIME
	radius += _STORM_GROWTH
	BloodFx.tendril(self, death.position + Vector3.UP, global_position + Vector3.UP * HEIGHT, 0.1)


func _pick_place() -> Vector3:
	var place: Vector3 = global_position + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * radius * sqrt(randf())
	place.y = _horde.nav.height_at(place)
	return place
