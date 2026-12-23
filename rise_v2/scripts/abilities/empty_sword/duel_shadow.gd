class_name DuelShadow
extends Node3D
## One shadow of The Other Duelist. It waits, runs at a player who runs at
## it, and passes them. A moment later the whole lane between the two places
## they started from is cut. Two thin lines on the floor show that lane.
##
## Set the values, add it to the level, then call appear().

enum Phase { WAIT, RUN, PASSED }

const LONGEST: float = 20.0
const _SPEED: float = 15.0
## How closely the player must run at it, and for how many ticks.
const _AIM: float = 0.86
const _SURE_TICKS: int = 8
const _RUNNING_SPEED: float = 2.0
const _MEET: float = 1.3
const _LONGEST_RUN: float = 2.5
## Seconds between the pass and the cut.
const _LATE: float = 0.16
const _RUN_ON: float = 4.0
const _FADE: float = 0.3
const _CHEST: Vector3 = Vector3(0.0, 1.1, 0.0)
const _LINE_HEIGHT: float = 0.1
const _LINE_WIDTH: float = 0.12

var ability: Ability
var half_width: float = 1.25
var seconds: float = 6.0
## Counted for tests.
var has_cut: bool = false

var _phase: Phase = Phase.WAIT
var _left: float = 0.0
var _sure: int = 0
var _from: Vector3
var _player_from: Vector3
var _way: Vector3
var _body: MeshInstance3D
var _look: ShaderMaterial
var _lines: Array[MeshInstance3D] = []
var _line_look: StandardMaterial3D


func appear(place: Vector3, facing: Vector3) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_way = facing
	_left = seconds
	_from = place
	_body = KiLook.body(0.55)
	_look = _body.material_override
	WaitingSwordsman.paint(_look)
	add_child(_body)
	_line_look = StandardMaterial3D.new()
	_line_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_line_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_line_look.albedo_color = Color(0.75, 0.84, 1.0, 0.6)
	for n in 2:
		var line: MeshInstance3D = SoulLook.show(SlashFlash.get_line_mesh(), _line_look)
		line.top_level = true
		add_child(line)
		_lines.append(line)
	global_position = place
	_turn_to(facing)
	KiFx.ring(self, place, 2.2)
	SteelSparks.glint(self, place + _CHEST, 2.0, 5.0)
	Sfx.play(&"spell", -9.0)


func is_waiting() -> bool:
	return _phase == Phase.WAIT


func _physics_process(delta: float) -> void:
	_left -= delta
	match _phase:
		Phase.WAIT:
			_wait()
		Phase.RUN:
			_run(delta)
		Phase.PASSED:
			_pass_on(delta)


func _wait() -> void:
	var player: PlayerController = ability.player
	var gap: Vector3 = RiftSpots.flat(global_position - player.global_position)
	_turn_to(-gap)
	_show_lane(player.global_position, global_position)
	if player.get_move_direction().dot(gap.normalized()) > _AIM and player.get_horizontal_speed() > _RUNNING_SPEED:
		_sure += 1
	else:
		_sure = 0
	if _sure >= _SURE_TICKS and gap.length() <= LONGEST:
		_phase = Phase.RUN
		_left = _LONGEST_RUN
		_player_from = player.global_position
		_look.set_shader_parameter("leg_swing", 0.9)
		_look.set_shader_parameter("body", 0.8)
		Sfx.play(&"dash", -5.0)
	elif _left <= 0.0:
		_fade_out()


func _run(delta: float) -> void:
	var goal: Vector3 = ability.player.global_position
	var before: Vector3 = global_position
	global_position = before.move_toward(goal, _SPEED * delta)
	_turn_to(goal - before)
	_look.set_shader_parameter("single_walk", Time.get_ticks_msec() * 0.02)
	_show_lane(_player_from, _from)
	if RiftSpots.flat_distance(global_position, goal) > _MEET and _left > 0.0:
		return
	_phase = Phase.PASSED
	_left = _LATE
	KiFx.ring(self, goal, 1.6)
	Sfx.play(&"slash", -4.0)


## It runs on behind the player, and the cut follows.
func _pass_on(delta: float) -> void:
	global_position += _way * _SPEED * delta
	if _left <= 0.0 and not has_cut:
		_cut()
		_fade_out()


func _cut() -> void:
	has_cut = true
	var way: Vector3 = RiftSpots.flat(_player_from - _from).normalized()
	var hit: HitInfo = ability.make_hit(HitInfo.Kind.CUT, ability.value("damage"), ability.value("force", 6.0))
	Hits.strip(self, _from, _player_from, half_width, hit, way)
	var level: Node = Level.of(self)
	var middle: Vector3 = (_from + _player_from) * 0.5
	var length: float = _from.distance_to(_player_from)
	SlashFlash.along(level, middle + _CHEST, way, length * 1.1, 0.16)
	for side: float in [-1.0, 1.0]:
		SlashFlash.along(level, middle + Vector3.UP * 0.6 + way.cross(Vector3.UP) * half_width * side * 0.7, way, length, 0.07)
	SearingEdgeRule.leave(self, _from + Vector3.UP, _player_from + Vector3.UP, hit)
	ability.player.offense.report_cut(way, ability)
	GameEvents.camera_shake_requested.emit(0.35)
	HitStop.stop(0.05)
	Sfx.play(&"judgement", -3.0)


func _turn_to(way: Vector3) -> void:
	way = RiftSpots.flat(way)
	if way.length_squared() > 0.01:
		_way = way.normalized()
		_body.global_basis = Basis.looking_at(_way, Vector3.UP)


func _show_lane(from: Vector3, to: Vector3) -> void:
	var way: Vector3 = to - from
	if way.length() < 0.5:
		return
	var side: Vector3 = RiftSpots.flat(way).normalized().cross(Vector3.UP) * half_width
	for n in 2:
		var middle: Vector3 = (from + to) * 0.5 + side * (n * 2.0 - 1.0) + Vector3.UP * _LINE_HEIGHT
		_lines[n].global_transform = SoulLook.aim(middle, way, Vector3(_LINE_WIDTH, 0.02, way.length()))


func _fade_out() -> void:
	set_physics_process(false)
	var tween: Tween = create_tween()
	tween.tween_property(_look, "shader_parameter/single_strength", 0.0, _FADE).from(1.0)
	tween.parallel().tween_property(_line_look, "albedo_color:a", 0.0, _FADE)
	if _phase == Phase.PASSED:
		tween.parallel().tween_property(self, "global_position", global_position + _way * _RUN_ON, _FADE)
	tween.tween_callback(queue_free)
