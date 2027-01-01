class_name RainSword
extends Node3D
## One sword of Sword Rain. It falls out of the sky, cuts everyone where it lands,
## stands in the ground for a while and then breaks.
##
## Made by sword_rain.gd: set the values, add it to the level, call fall().

enum State { WAITING, FALLING, STANDING }

const _FALL_SPEED: float = 46.0
const _FALL_HEIGHT: float = 12.0
## The most it leans, in meters aside for each meter up.
const _SLANT: float = 0.32
## How much of its blade goes into the ground.
const _DEPTH: float = 0.34
const _STREAK_LENGTH: float = 6.0
const _GROUP: StringName = &"rain_swords"
## With more than this many standing, the oldest breaks.
const _MOST_STANDING: int = 40
## Planted: how near one has to come to be cut, and how often it looks.
const _TOUCH: float = 1.1
const _LIGHT: Shader = preload("res://schools/blade/sword_rain/look/foot_light.gdshader")

static var _square: PlaneMesh

var shape: SwordForge.Shape = SwordForge.Shape.WINGED
## The length of its blade.
var length: float = 1.8
var school: int = Schools.School.BLADE
var radius: float = 1.4
var stays: float = 2.0
var hit: HitInfo
## Planted: what it cuts with while it stands. Null if it does not.
var standing_hit: HitInfo
## Breaking Steel: what it cuts with when it breaks. Null if it does not.
var last_hit: HitInfo

var _state: State = State.WAITING
var _wait: float = 0.0
var _place: Vector3 = Vector3.ZERO
var _way: Vector3 = Vector3.DOWN
var _left: float = 0.0
var _flown: float = 0.0
var _stood: float = 0.0
var _sword: SpiritSword
var _streak: SwordStreak
var _light: MeshInstance3D
var _cuts: CutOnce = CutOnce.new()
var _luck: float = randf()


func fall(place: Vector3, delay: float) -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		place.y = horde.nav.height_at(place)
	_place = place
	_wait = delay
	_way = -(Vector3.UP + Vector3(randf() - 0.5, 0.0, randf() - 0.5) * 2.0 * _SLANT).normalized()
	visible = false


func _physics_process(delta: float) -> void:
	match _state:
		State.WAITING:
			_wait -= delta
			if _wait <= 0.0:
				_begin()
		State.FALLING:
			_left -= _FALL_SPEED * delta
			_flown += _FALL_SPEED * delta
			global_position = _get_guard_place(maxf(_left, 0.0))
			_streak.grow(_flown)
			if _left <= 0.0:
				_land()
		State.STANDING:
			_stand(delta)


## Where its guard is while its point is still `above` meters from where it ends.
func _get_guard_place(above: float) -> Vector3:
	return _place - _way * (length * (1.0 - _DEPTH) + above)


func _begin() -> void:
	_state = State.FALLING
	visible = true
	_left = _FALL_HEIGHT
	var spin: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	global_transform = Transform3D(Basis.looking_at(_way, spin), _get_guard_place(_left))
	reset_physics_interpolation()
	_sword = SpiritSword.make(shape, length, school)
	_sword.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(_sword)
	_sword.appear(0.12)
	_streak = SwordStreak.make(length * 0.16, _STREAK_LENGTH, school)
	add_child(_streak)


func _land() -> void:
	_state = State.STANDING
	add_to_group(_GROUP)
	_make_room()
	Hits.circle(self, _place, radius, hit)
	var across: Vector3 = global_basis.x.slide(Vector3.UP).normalized() * radius
	SearingEdgeRule.leave(self, _place - across + Vector3.UP, _place + across + Vector3.UP, hit)
	_streak.let_go()
	_sword.flash(0.25)
	_add_light()
	# Splinters fly up and out of the ground.
	SteelShards.burst(self, _place + Vector3.UP * 0.1, Vector3.UP, 0.95, 9.0 + radius * 2.0, 0.55 * radius, 16, school)
	GroundMarks.crack(self, _place, radius * 0.95, school)
	SteelSparks.glint(self, _place + Vector3.UP * 0.9, 1.6, 5.0)
	GameEvents.camera_shake_requested.emit(0.04)
	Sfx.play(&"blade_plant", -6.0)
	_quiver()


## It trembles in the ground until it is still.
func _quiver() -> void:
	var rest: Basis = _sword.basis
	var axis: Vector3 = Vector3(randf() - 0.5, randf() - 0.5, 0.0).normalized()
	var tremble: Callable = func(age: float) -> void:
		# It turns about its point, which is fast in the ground.
		var turn: Basis = Basis(axis, 0.16 * exp(-age * 6.0) * cos(age * 52.0))
		_sword.transform = Transform3D(turn * rest, Vector3.FORWARD * length - turn * Vector3.FORWARD * length)
	create_tween().tween_method(tremble, 0.0, 0.7, 0.7)


func _add_light() -> void:
	if _square == null:
		_square = PlaneMesh.new()
		_square.size = Vector2(2.0, 2.0)
	_light = MeshInstance3D.new()
	_light.mesh = _square
	_light.material_override = BladePaint.make(_LIGHT, school)
	_light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light.top_level = true
	add_child(_light)
	var lean: Basis = GroundTilt.get_basis(self, _place)
	_light.global_transform = Transform3D(lean.scaled_local(Vector3.ONE * radius), _place + lean.y * 0.07)
	_light.reset_physics_interpolation()
	_show_light(1.0)


func _show_light(left: float) -> void:
	_light.set_instance_shader_parameter("light_now", Vector4(_stood, left, radius, _luck))


func _stand(delta: float) -> void:
	_stood += delta
	_show_light(clampf((stays - _stood) / 0.4, 0.0, 1.0))
	if standing_hit != null:
		_cuts.ring(self, _place, 0.0, _TOUCH, standing_hit)
	if _stood >= stays:
		_break()


func _break() -> void:
	if last_hit != null:
		Hits.circle(self, _place, radius, last_hit)
		SteelShards.burst(self, _place + Vector3.UP * 0.5, Vector3.UP, 1.5, 11.0, 0.6, 14, school)
	_sword.shatter(Vector3.UP * 0.6, 4.5)
	queue_free()


## The oldest one goes when too many stand.
func _make_room() -> void:
	var standing: Array[Node] = get_tree().get_nodes_in_group(_GROUP)
	if standing.size() > _MOST_STANDING:
		var oldest: RainSword = standing[0] as RainSword
		oldest.stays = 0.0
