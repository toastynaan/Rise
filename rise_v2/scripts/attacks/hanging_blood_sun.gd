class_name HangingBloodSun
extends Node3D
## The sphere of Blood Sun. It drinks the spilled blood below it and draws
## more out of the enemies there, which opens their wounds. It swells and
## glows as it fills. Full, or out of time, it falls as burning rain.
##
## Made in code by the Blood Sun ability: set the values, add it to the
## level, then call rise(). It frees itself.

const _HEIGHT: float = 5.0
const _SMALL: float = 0.45
const _LARGE: float = 1.3
const _DRINK_BEAT: float = 0.1
const _CELLS_PER_BEAT: int = 3
const _WOUND_BEAT: float = 0.45
const _WOUNDED_PER_BEAT: int = 7
const _BLOOD_PER_WOUND: float = 0.8
const _RAIN_TIME: float = 1.5
const _RAIN_REACH: float = 1.3
## The share of the drops that fall where an enemy stands.
const _AIMED: float = 0.6

var radius: float = 5.5
var fill_time: float = 4.5
var full_blood: float = 70.0
var drops: int = 14
var full_drops: int = 44
var wound_damage: float = 10.0
var rain_hit: HitInfo

## What it has drunk, in cells of blood.
var held: float = 0.0

var _age: float = 0.0
var _drink_wait: float = 0.0
var _wound_wait: float = 0.5
var _rain_left: float = -1.0
var _drops_left: int = 0
var _drop_wait: float = 0.0
var _shown: float = 0.0
var _floor: Vector3 = Vector3.ZERO
var _horde: HordeSim
var _body: MeshInstance3D
var _fire: MeshInstance3D
var _crown: MeshInstance3D
var _light: OmniLight3D
## Drops fly to a point one meter over their target.
var _mouth: Node3D


func rise(place: Vector3) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	_floor = place
	global_position = place + Vector3.UP * _HEIGHT
	_body = BloodLook.make_visual(FireLook.sphere(), BloodLook.liquid(0.09, 0.0, 0.7))
	add_child(_body)
	_fire = BloodLook.make_visual(FireLook.sphere(), HellfireLook.ball(2.4))
	add_child(_fire)
	_crown = BloodLook.make_visual(FireLook.tube(), HellfireLook.wall(9.0, 2.5, 0.0))
	add_child(_crown)
	_light = OmniLight3D.new()
	_light.light_color = BloodLook.LIGHT
	_light.omni_range = _HEIGHT * 1.9
	_light.light_energy = 0.0
	add_child(_light)
	_mouth = Node3D.new()
	_mouth.position.y = -1.5
	add_child(_mouth)
	_show()
	Sfx.play(&"well", -5.0)


func get_share() -> float:
	return clampf(held / full_blood, 0.0, 1.0)


func is_raining() -> bool:
	return _rain_left >= 0.0


func _physics_process(delta: float) -> void:
	_age += delta
	if is_raining():
		_rain(delta)
		return
	_drink(delta)
	_draw_from_crowd(delta)
	if held >= full_blood or _age >= fill_time:
		_start_rain()


func _process(_delta: float) -> void:
	_show()


## The blood on the floor below flies up, a few cells at a time.
func _drink(delta: float) -> void:
	_drink_wait -= delta
	if _drink_wait > 0.0:
		return
	_drink_wait = _DRINK_BEAT
	var blood: SpilledBlood = SpilledBlood.of(self)
	var places: PackedVector3Array = blood.get_places(_floor, radius)
	for n in mini(places.size(), _CELLS_PER_BEAT):
		var place: Vector3 = places[randi() % places.size()]
		held += blood.drink(place, 0.0, 1)
		BloodFx.draw_in(self, place, _mouth, 0.26)


func _draw_from_crowd(delta: float) -> void:
	_wound_wait -= delta
	if _wound_wait > 0.0:
		return
	_wound_wait = _WOUND_BEAT
	var below: PackedInt32Array = _horde.query_circle(_floor, radius)
	var start: int = randi()
	for n in mini(below.size(), _WOUNDED_PER_BEAT):
		var index: int = below[(start + n * maxi(below.size() / _WOUNDED_PER_BEAT, 1)) % below.size()]
		_horde.wounds.open(index, 1, wound_damage)
		_draw_thread(_horde.get_agent_position(index))
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(_floor) <= radius + enemy.radius:
			_horde.wounds.open_boss(enemy, 1, wound_damage)
			_draw_thread(enemy.global_position)


func _draw_thread(feet: Vector3) -> void:
	held += _BLOOD_PER_WOUND
	BloodFx.tendril(self, feet + Vector3.UP * 1.2, global_position + Vector3.DOWN * _shown * 0.7, 0.1)
	BloodFx.draw_in(self, feet + Vector3.UP * 1.2, _mouth, 0.22)


func _start_rain() -> void:
	_rain_left = _RAIN_TIME
	_drops_left = roundi(lerpf(drops, full_drops, get_share()))
	BloodFx.burst(self, global_position, 1.5)
	GameEvents.camera_shake_requested.emit(0.2 + 0.2 * get_share())
	Sfx.play(&"spell", -2.0)


## The drops fall one after the other. More than half find somebody.
func _rain(delta: float) -> void:
	_rain_left -= delta
	_drop_wait -= delta
	while _drop_wait <= 0.0 and _drops_left > 0:
		_drop_wait += _RAIN_TIME * 0.85 / roundi(lerpf(drops, full_drops, get_share()))
		_drops_left -= 1
		_let_fall()
	if _drops_left <= 0 and _rain_left <= 0.0:
		queue_free()


func _let_fall() -> void:
	var angle: float = randf() * TAU
	var place: Vector3 = _floor + Vector3(cos(angle), 0.0, sin(angle)) * sqrt(randf()) * radius
	var below: PackedInt32Array = _horde.query_circle(_floor, radius)
	if not below.is_empty() and randf() < _AIMED:
		place = _horde.get_agent_position(below[randi() % below.size()])
	if not _horde.nav.is_walkable_at(place):
		return
	place.y = _horde.nav.height_at(place)
	var from: Vector3 = global_position + Vector3(randf_range(-0.5, 0.5), -0.5, randf_range(-0.5, 0.5)) * _shown
	BloodRain.of(self).toss(from, place, randf_range(0.5, 0.65), rain_hit, _RAIN_REACH, 0.32)


func _show() -> void:
	var share: float = get_share()
	var goal: float = lerpf(_SMALL, _LARGE, sqrt(share)) * smoothstep(0.0, 0.4, _age)
	if is_raining():
		goal *= clampf(_rain_left / _RAIN_TIME, 0.0, 1.0)
	_shown = lerpf(_shown, goal, 0.2)
	var beat: float = 1.0 + 0.05 * sin(_age * 9.0)
	_body.scale = Vector3.ONE * maxf(_shown * beat, 0.01)
	_fire.scale = Vector3.ONE * maxf(_shown * (1.05 + 0.18 * share), 0.01)
	# It starts as blood and ends as fire.
	(_fire.material_override as ShaderMaterial).set_shader_parameter("brightness", 0.12 + 0.85 * share * share + (0.4 if is_raining() else 0.0))
	_crown.scale = Vector3(_shown * 1.05, _shown * 2.6, _shown * 1.05) + Vector3.ONE * 0.01
	_crown.position.y = _shown * 0.75
	(_crown.material_override as ShaderMaterial).set_shader_parameter("opacity", smoothstep(0.15, 0.8, share))
	_light.light_energy = (0.6 + 2.2 * share) * minf(_shown, 1.0)
